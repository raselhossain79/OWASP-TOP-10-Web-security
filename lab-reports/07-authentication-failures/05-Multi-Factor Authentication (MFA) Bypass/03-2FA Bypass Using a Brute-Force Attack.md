# Lab: 2FA Bypass Using a Brute-Force Attack

**Difficulty:** Expert  
**Vulnerability:** Weak Multi-Factor Authentication (MFA) Implementation  
**Category:** Authentication Failures  
**Tools:** Burp Suite (Proxy, Macro, Session Handling Rules, Intruder)

## 1. Vulnerability Overview

This lab demonstrates how an attacker can brute-force a four-digit MFA verification code when the application does not properly enforce account-level brute-force protection.

The application allows users to authenticate using their username and password before requesting a second authentication factor (MFA code).

However, the implementation contains a critical weakness:

- The MFA code contains only four numeric digits (`0000–9999`).
- After two incorrect MFA attempts, the application terminates the current authentication session and redirects the user to the login page.
- Re-authentication allows the attacker to obtain a new session and continue testing MFA codes.
- The failed-attempt restriction is effectively limited to the current authentication session rather than being enforced across the account.

As a result, an attacker with valid credentials can bypass the session-based attempt restriction by repeatedly authenticating and brute-forcing the MFA code.

## 2. Initial Reconnaissance and Request Analysis

**Victim credentials:**

```text
Username: carlos
Password: montoya
```

After authenticating with the provided credentials, the application redirects the user to the second-factor verification page.

The relevant HTTP requests are:

### Step 1: Retrieve the Login Page

```http
GET /login HTTP/2
```

The response contains a dynamically generated CSRF token.

### Step 2: Authenticate with Valid Credentials

```http
POST /login HTTP/2

csrf=LOGIN_CSRF_TOKEN&username=carlos&password=montoya
```

Successful authentication creates a pending 2FA authentication session.

The server returns a session cookie.

### Step 3: Retrieve the MFA Verification Page

```http
GET /login2 HTTP/2
Cookie: session=NEW_SESSION
```

The response contains another CSRF token required for MFA verification.

### Step 4: Submit an Incorrect MFA Code

```http
POST /login2 HTTP/2

csrf=MFA_CSRF_TOKEN&mfa-code=1111
```

**First incorrect attempt:**

The application returns:

```http
HTTP/2 200 OK
```

The response body contains:

```html
<p class=is-warning>Incorrect security code</p>
```

The application allows another attempt within the current authentication session.

**Second incorrect attempt:**

After submitting another incorrect code, the application terminates the pending authentication session and returns the login page.

The response also sets a new session cookie.

This behavior confirms that the application enforces a very restrictive attempt limit at the session level.

## 3. Identifying the Core Weakness

The main problem is that the application uses session termination as its primary brute-force protection.

However, terminating a session does not prevent an attacker from authenticating again using already-obtained credentials.

The authentication process can therefore be repeated:

```text
Valid credentials
       |
       v
Pending MFA authentication
       |
       v
Two incorrect OTP attempts
       |
       v
Session terminated
       |
       v
Authenticate again
       |
       v
New pending MFA session
       |
       v
Continue testing OTP codes
```

During the attack, the session and CSRF token need to be refreshed. The MFA verification code remains usable across the repeated authentication attempts during its validity period.

This makes the session-level restriction ineffective against a persistent brute-force attack.

## 4. Exploitation: Automating Re-Authentication with Burp Macro

Manually logging in after every two incorrect attempts would make the brute-force process impractical.

To automate this process, I used Burp Suite's Macro and Session Handling Rules.

### 4.1 Creating the Macro

I created a Macro containing three HTTP requests in the following order:

| Order | Request | Purpose |
|---|---|---|
| 1 | GET `/login` | Retrieve the login page and fresh CSRF token |
| 2 | POST `/login` | Authenticate using Carlos's credentials |
| 3 | GET `/login2` | Retrieve the MFA page and fresh MFA CSRF token |

The Macro was configured to handle dynamic parameters and cookies.

**Important configuration details:**

- Extract the login CSRF token from the first response and use it in the login request.
- Capture the new session cookie returned after successful authentication.
- Use the authenticated session when requesting `/login2`.
- Extract the fresh MFA CSRF token from the final response.

The Macro was tested to ensure that its final response successfully displayed the MFA verification page.

### 4.2 Understanding Why the Macro Works

Every Macro execution performs a complete authentication sequence.

```text
GET /login
     |
     v
Extract fresh login CSRF token
     |
     v
POST /login
     |
     v
Authenticate as Carlos
     |
     v
Receive authenticated session
     |
     v
GET /login2
     |
     v
Extract fresh MFA CSRF token
     |
     v
Ready for another MFA attempt
```

This eliminates the need to manually repeat the login process after the application terminates the previous authentication session.

### 4.3 Creating the Session Handling Rule

After creating the Macro, I configured a Session Handling Rule.

**Configuration:**

| Setting | Value |
|---|---|
| Rule Name | MFA Re-Authentication |
| Tools Scope | Intruder only |
| URL Scope | Include all URLs |
| Rule Action | Run a macro |
| Macro | Previously created login Macro |

The purpose of this rule is to automatically execute the Macro before each relevant Intruder request.

Consequently, every MFA attempt receives a fresh authenticated session and CSRF token.

### 4.4 Why Single Concurrent Request Was Necessary

I configured the Intruder Resource Pool with:

```text
Maximum concurrent requests: 1
```

This was important because the Macro repeatedly updates the session and CSRF state.

Running multiple requests concurrently could introduce session and cookie conflicts.

Since the Cookie Jar is shared within the Burp project, multiple parallel authentication sequences could interfere with one another.

Keeping concurrency at one ensured that the authentication sequence and subsequent MFA request were processed sequentially.

## 5. Intruder Configuration

After configuring the Macro and Session Handling Rule, I sent the MFA verification request to Intruder.

### 5.1 Base Request

```http
POST /login2 HTTP/2
Host: LAB-HOST

csrf=FRESH_CSRF_TOKEN&mfa-code=1111
```

### 5.2 Payload Position

Only the MFA code parameter was selected as the payload position.

```http
csrf=FRESH_CSRF_TOKEN&mfa-code=§1111§
```

### 5.3 Attack Configuration

**Attack Type:** Sniper

**Payload Type:** Numbers

| Setting | Value |
|---|---:|
| From | 0 |
| To | 9999 |
| Step | 1 |
| Min integer digits | 4 |
| Max integer digits | 4 |
| Max fraction digits | 0 |

This generated all possible four-digit combinations:

```text
0000
0001
0002
0003
...
9998
9999
```

A total of 10,000 possible combinations were tested.

The Macro was automatically executed before each Intruder request through the Session Handling Rule.

## 6. Successful Exploitation and Evidence

During the brute-force attack, Intruder eventually discovered the correct MFA verification code:

```text
1968
```

The successful request was:

```http
POST /login2 HTTP/2
Host: LAB-HOST
Cookie: session=VALID_SESSION

csrf=FRESH_CSRF_TOKEN&mfa-code=1968
```

### Server Response

```http
HTTP/2 302 Found

Location: /my-account?id=carlos

Set-Cookie: session=NEW_AUTHENTICATED_SESSION; Secure; HttpOnly; SameSite=None

Content-Length: 0
```

### Why This Confirmed Success

The response contained two important indicators:

**1. HTTP 302 Found**

The server did not return the usual incorrect-security-code response.

Instead, it redirected the authenticated user.

**2. Location Header**

```http
Location: /my-account?id=carlos
```

This confirmed that authentication was successful and the application was redirecting to Carlos's account page.

The server also issued a new authenticated session cookie.

**Result:** Successfully bypassed the MFA verification mechanism and accessed Carlos's account.

## 7. Attack Flow

```text
Obtain Valid Credentials
          |
          v
Authenticate as Carlos
          |
          v
Reach MFA Verification Page
          |
          v
Configure Burp Macro
          |
          v
Configure Session Handling Rule
          |
          v
Configure Intruder
          |
          v
Generate 4-Digit OTP Payloads
          |
          v
Send MFA Verification Request
          |
          v
Macro Executes Before Each Attempt
          |
          v
Fresh Session + Fresh CSRF Token
          |
          v
Test Next OTP
          |
          v
     Correct OTP?
       /      \
     No        Yes
     |          |
     v          v
 Continue    HTTP 302
 Brute Force  Found
                |
                v
         Access Carlos's
           Account
```

## 8. Real-World Impact

A similar vulnerability in a real application could allow an attacker with valid primary credentials to bypass MFA protections through repeated OTP guessing.

Potential impacts include:

- Unauthorized access to user accounts.
- Exposure of sensitive personal or financial information.
- Unauthorized actions performed under the victim's identity.
- Account takeover when the MFA code is successfully discovered.
- Increased risk against accounts protected by short numeric verification codes.

The vulnerability becomes particularly serious when session-level restrictions can be bypassed by repeatedly re-authenticating.

## 9. Remediation

**1. Implement Account-Level MFA Attempt Limits**

MFA failure counters should be enforced at the account and authentication-challenge level rather than relying exclusively on individual sessions.

Creating a new session must not reset the account's effective brute-force protection.

**2. Apply Progressive Delays**

Introduce increasing delays after consecutive failed MFA attempts.

For example:

```text
First failures     → Normal response
Repeated failures  → Short delay
Further failures   → Longer delay
Excessive failures → Temporary restriction
```

Progressive delays should complement other security controls rather than being the only defense.

**3. Use Short-Lived, One-Time Verification Codes**

Verification codes should expire quickly and become invalid after successful use.

They should also be securely bound to the intended user and authentication transaction.

**4. Implement Effective Rate Limiting**

Apply rate limits across relevant dimensions, including:

- User account.
- Authentication challenge.
- Source IP and device signals.

Avoid relying solely on IP-based restrictions, since attackers may distribute requests across different sources.

**5. Monitor Suspicious Authentication Behavior**

Log repeated MFA failures, repeated session creation, and unusual authentication patterns.

Use these signals to detect and respond to brute-force attempts.

**6. Avoid Lockout-Only Defenses**

Permanent or easily triggered account lockouts can introduce denial-of-service risks.

Use progressive delays, risk-based restrictions, monitoring, and account-level rate limiting together.

## 10. Key Learning Points

- A valid username and password do not automatically mean MFA is secure.
- Four-digit verification codes have a limited search space of 10,000 combinations.
- Session termination is not sufficient protection against brute-force attacks.
- MFA attempt restrictions must remain effective across newly created sessions.
- Burp Macro can automate complex multi-request authentication workflows.
- Session Handling Rules determine when a Macro should execute.
- Dynamic CSRF tokens and session cookies must be refreshed during automated authentication.
- Burp's Cookie Jar and Session Handling Tracer are important when troubleshooting session-dependent attacks.
- Resource Pool concurrency settings matter when requests share authentication state.
- A `302 Found` response with a redirect to the victim's account page can provide evidence of successful authentication.

## 11. References

- [PortSwigger Web Security Academy – Multi-Factor Authentication](https://portswigger.net/web-security/authentication/multi-factor)
- [PortSwigger – Burp Macros](https://portswigger.net/burp/documentation/desktop/settings/sessions/macros)
- [PortSwigger – Session Handling Rules](https://portswigger.net/burp/documentation/desktop/settings/sessions/session-handling-rules)
- [PortSwigger – Burp Intruder](https://portswigger.net/burp/documentation/desktop/tools/intruder)
- [OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html)

---

**Lab Status:** Solved  
**Successful MFA Code:** `1968`  
**Final Evidence:** `HTTP/2 302 Found` → `/my-account?id=carlos`
