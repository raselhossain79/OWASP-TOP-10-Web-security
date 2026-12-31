# Lab: Inconsistent Handling of Exceptional Input

**Difficulty:** Practitioner  
**Category:** Business Logic Vulnerabilities  
**Platform:** PortSwigger Web Security Academy  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates a business logic vulnerability caused by inconsistent handling of exceptionally long email addresses during account registration.

The application allowed users to register with email addresses longer than its storage capacity. However, the registration and email verification processes handled the original email address differently from the account storage process.

The application used the complete email address for verification but truncated the stored email address at 255 characters.

By carefully controlling the input length, it was possible to make the stored email address end with the trusted domain:

```text
@dontwannacry.com
```

The application subsequently trusted this stored email address when determining administrative privileges.

This allowed an ordinary user to gain administrative access and delete another user.

## 2. Initial Reconnaissance

I started by registering a normal account through:

```http
GET /register
```

### Registration Request

```http
POST /register HTTP/1.1
Content-Type: application/x-www-form-urlencoded

csrf=<CSRF_TOKEN>&username=test&email=attacker%40exploit-server.net&password=test
```

### Response

```http
HTTP/1.1 200 OK
```

The application responded:

```text
Please check your emails for your account registration link
```

I opened the PortSwigger Exploit Server email client and retrieved the verification email.

The email contained a registration confirmation link with a temporary registration token.

After accessing the verification link, the application confirmed:

```text
Account registration successful!
```

I then logged in using the registered credentials.

## 3. Initial Access Control Testing

After successful authentication, I attempted to access the administrative endpoint directly.

### Request

```http
GET /admin HTTP/1.1
Cookie: session=<SESSION_COOKIE>
```

### Response

```http
HTTP/1.1 401 Unauthorized
```

The response contained:

```text
Admin interface only available if logged in as a DontWannaCry user
```

This revealed that administrative access was restricted to users associated with the `DontWannaCry` email domain.

This observation suggested that the application might use the user's email address to determine administrative privileges.

However, no privilege escalation had been demonstrated yet.

## 4. Source and Sink Identification

The investigation focused on how the application processed email addresses across different components.

| Component | Observed Behavior |
|---|---|
| Registration handler | Accepted the submitted email address |
| Email verification | Sent the confirmation email to the submitted address |
| Account storage | Truncated the email address at 255 characters |
| Authorization logic | Used the stored email address to determine administrative access |

**Potential source:** The user-controlled `email` parameter in the registration request.

**Storage boundary:** The 255-character limit.

**Security-sensitive decision:** Domain-based authorization.

The inconsistency between the original email address and its stored representation became the primary investigation target.

## 5. Vulnerability Investigation

### Test 1: Normal Registration

I initially created an account using a normal email address.

Registration, email verification and login worked as expected.

This established the baseline behavior.

### Test 2: 100-Character Local Part

I registered another account using 100 `a` characters before the `@` symbol.

Example:

```text
[100 a characters]@exploit-server.net
```

After completing email verification and logging in, I inspected the account profile.

The complete email address was displayed.

No truncation was observed.

### Test 3: 200-Character Local Part

I repeated the registration process using 200 `a` characters before the email domain.

Example:

```text
[200 a characters]@exploit-server.net
```

The account was successfully registered and verified.

However, the account profile displayed a truncated email address:

```text
aaaaaaaa...@exploit-serve
```

The original email address exceeded 255 characters, while the stored representation stopped at 255 characters.

This provided evidence of an input-length handling inconsistency.

**Key observation:** The application accepted an email address longer than its storage capacity without rejecting it.

## 6. Understanding the Root Cause

The application processed the original email address and the stored email address differently.

The observed behavior can be represented as:

```text
User-controlled email
        |
        v
Registration handler
        |
        +----------------------+
        |                      |
        v                      v
Email verification       Account storage
        |                      |
        v                      v
Original email           255-character truncation
        |                      |
        v                      v
Verification succeeds    Modified email stored
                               |
                               v
                       Authorization check
                               |
                               v
                       Incorrect trust decision
```

The security failure occurred because the application trusted a modified version of an email address without ensuring that the stored identity represented the email address whose ownership had actually been verified.

The actual source code and precise storage implementation were not available, so the underlying database column type or truncation mechanism could not be confirmed.

## 7. Exploitation: Privilege Escalation

The previous tests established that the application truncated long email addresses at 255 characters.

The next step was to control what remained within that 255-character boundary.

The trusted domain identified during reconnaissance was:

```text
@dontwannacry.com
```

### Character Calculation

| Component | Length |
|---|---:|
| Required prefix | 238 |
| `@dontwannacry.com` | 17 |
| Total | 255 |

Therefore:

```text
238 + 17 = 255
```

I created a new account using the following email structure:

```text
[238 a characters]@dontwannacry.com.<exploit-server-domain>
```

The complete email address used an Exploit Server-controlled subdomain, allowing the verification email to be received through the PortSwigger email client.

After completing registration and logging in, I inspected the account profile.

The stored email address ended with:

```text
@dontwannacry.com
```

The trailing Exploit Server domain had been removed due to truncation.

This confirmed that the stored email address had been modified in a way that affected the application's authorization decision.

### Authorization Bypass

The application recognized the account as a trusted `DontWannaCry` user.

The administrative navigation link became visible in the authenticated account interface.

This indicated that the manipulated stored email address had influenced the application's authorization decision.

## 8. Accessing the Administrative Panel

I accessed:

```http
GET /admin HTTP/1.1
```

This time, the server returned:

```http
HTTP/1.1 200 OK
```

The administrative panel displayed a list of registered users.

The user list included:

```text
wiener
carlos
test
test2
test3
test4
```

This confirmed that the account had successfully gained administrative access.

## 9. Final Exploitation: Deleting the Target User

The administrative panel contained a deletion link for each user.

To satisfy the lab objective, I accessed:

```http
GET /admin/delete?username=carlos HTTP/1.1
```

The server redirected the browser:

```http
HTTP/1.1 302 Found
Location: /admin
```

After following the redirect, the application displayed:

```text
User deleted successfully!
```

The user `carlos` was no longer present in the administrative user list.

**Result: Lab successfully solved.**

## 10. Impact

The vulnerability allowed an unprivileged user to obtain administrative privileges by exploiting inconsistent email processing.

Potential real-world consequences depend on how the application uses email addresses for identity and authorization decisions.

Possible impacts include:

- Unauthorized administrative or privileged account access.
- Unauthorized organization or tenant membership.
- Access to internal functionality restricted by email domain.
- Unauthorized access to sensitive organizational resources.
- Account identity confusion across registration, recovery and authorization workflows.

An email truncation issue alone does not automatically establish these impacts. The security impact must be demonstrated through actual unauthorized privilege or resource access.

## 11. Root Cause

The underlying security problem was inconsistent input processing across application components.

The application:

1. Accepted an exceptionally long email address.
2. Used the complete address during email verification.
3. Stored a truncated version of the address.
4. Used the truncated address for authorization decisions.

The application failed to maintain consistency between the verified email identity and the identity subsequently trusted by its authorization logic.

**Primary security weakness:** Improper validation and inconsistent handling of user-controlled input.

## 12. Remediation

The application should enforce consistent email processing throughout registration, verification, storage and authorization.

### 1. Enforce Input-Length Restrictions

Reject email addresses that exceed the application's supported length instead of silently truncating them.

### 2. Validate Before Storage

Validate the email address against a consistent canonical representation before processing and storing it.

### 3. Verify the Canonical Stored Identity

The email address used for verification must be the same canonical address later associated with the account.

### 4. Avoid Email-Only Privilege Assignment

Do not grant administrative privileges solely because an email address ends with a trusted domain.

Use explicit role assignment and server-side authorization controls.

### 5. Separate Authentication from Authorization

Successful authentication must not automatically imply administrative authorization.

### 6. Enforce Consistent Identity Handling

Registration, email verification, account updates, password recovery and authorization must use consistent normalization and validation rules.

## 13. Key Learning Points

- Exceptionally long input can expose inconsistencies between application components.
- Database storage limits can become security-relevant when the application silently truncates user-controlled data.
- Email verification does not automatically guarantee that the stored account identity is trustworthy.
- Domain-based authorization requires careful validation.
- Authentication and authorization are separate security mechanisms.
- Boundary-value testing can reveal business logic flaws that ordinary input testing misses.
- Real-world impact must be established by demonstrating unauthorized access, privilege assignment or resource manipulation.

## 14. Real-World Testing: Email Verification Infrastructure

In a real engagement, the PortSwigger Exploit Server will not be available. A controlled email receiving mechanism is required.

### Option 1: Burp Collaborator

Burp Collaborator supports DNS, HTTP and SMTP interactions.

In supported Burp versions, received SMTP emails can be exported as `.eml` files.

**Workflow:**

1. Generate a unique Collaborator payload.
2. Use the payload domain as the suffix of a test email's domain.
3. Submit the registration request to the authorized target.
4. Return to the Collaborator tab and click `Poll now`.
5. Look for an SMTP interaction.
6. Select the SMTP interaction and export the email as `.eml`.
7. Open the exported file in Thunderbird or another email client to inspect the verification link.

Documentation:

https://portswigger.net/burp/documentation/desktop/tools/collaborator

**Important:** Public Collaborator is shared infrastructure. Avoid using it for sensitive real-world registration or password-reset emails. A private Collaborator server is preferable for sensitive engagements.

### Option 2: Private Burp Collaborator

A private Collaborator server can be deployed using:

- A VPS.
- A dedicated domain or subdomain.
- DNS configuration.
- Appropriate firewall and service configuration.
- Burp Professional configured to use the private server.

PortSwigger provides the Collaborator server implementation with Burp Suite Professional's executable.

Documentation:

https://portswigger.net/burp/documentation/collaborator/server/private

### Option 3: Mailosaur or Controlled Catch-All Mailbox

Mailosaur provides test inboxes for receiving registration emails, OTPs and password-reset messages.

Website:

https://mailosaur.com/

Alternatively, a personally controlled domain can be configured with:

- Wildcard DNS/MX records where required.
- Catch-all email routing.
- A controlled mailbox or mail server.

This allows testing with different email addresses without creating individual mailboxes.

**Important limitation:** A normal catch-all mailbox does not automatically support every nested subdomain structure. Confirm that the provider supports the required routing before using it for email truncation testing.

### Why Normal Gmail Is Not Enough

A normal Gmail account cannot automatically receive messages sent to arbitrary addresses under an unrelated domain.

For example:

```text
user@company.com.random.example.net
```

Receiving these messages requires control over the destination domain's DNS and mail routing.

## 15. Real Engagement Testing Methodology

For this vulnerability class, follow this investigation sequence:

```text
1. Identify email-based trust decisions
              |
2. Inspect registration and verification
              |
3. Test input-length boundaries
              |
4. Compare submitted vs verified vs stored email
              |
5. Identify truncation or normalization
              |
6. Investigate authorization dependencies
              |
7. Demonstrate unauthorized access safely
              |
8. Document actual business impact
```

Do not assume that discovering truncation automatically means privilege escalation.

You must identify a security-sensitive decision that trusts the modified value.

If an administrative panel is inaccessible externally, investigate other authorized ways to demonstrate the same trust failure, such as organization membership, role assignment or access to protected API resources.

If no security-sensitive functionality is affected, email truncation alone may not qualify as a meaningful security vulnerability.

## 16. References

| Resource | Purpose |
|---|---|
| https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-inconsistent-handling-of-exceptional-input | Original lab |
| https://portswigger.net/burp/documentation/desktop/tools/collaborator | Burp Collaborator |
| https://portswigger.net/burp/documentation/collaborator/server/private | Private Collaborator |
| https://owasp.org/www-project-web-security-testing-guide/ | OWASP Web Security Testing Guide |

---

## Final Takeaway

The most important lesson from this lab is that validating input at one stage does not guarantee that it remains safe throughout the application.

Registration, email delivery, storage and authorization must all operate on a consistent representation of the same verified identity.

The investigation demonstrated how a storage-related input-handling inconsistency could become an authorization vulnerability.

**Key testing mindset:** Compare submitted input, verified identity, stored data and authorization decisions instead of testing each component in isolation.
