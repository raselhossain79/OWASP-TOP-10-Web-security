# Lab: User ID Controlled by Request Parameter with Password Disclosure

**Difficulty:** Apprentice  
**Category:** Broken Access Control — IDOR  
**OWASP Top 10:** A01:2021 — Broken Access Control  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates a Broken Access Control vulnerability caused by an application trusting a user-controlled request parameter to identify which account information should be displayed.

The account page uses the `id` parameter to retrieve user information. However, the application fails to properly verify whether the authenticated user is authorized to access the requested account.

As a result, an authenticated user can modify the `id` parameter and access another user's account page.

The vulnerability becomes more severe because the account page contains the user's existing password inside a masked HTML password input field. Although the browser visually masks the password, its actual value is still included in the HTTP response.

By changing the account identifier from `wiener` to `administrator`, it is possible to retrieve the administrator's password, authenticate as the administrator, and delete another user.

## 2. Initial Investigation

After logging in with the provided credentials:

- Username: `wiener`
- Password: `peter`

I navigated to the account page and intercepted the request using Caido.

### Original Request

```http
GET /my-account?id=wiener HTTP/1.1
Host: LAB-ID.web-security-academy.net
Cookie: session=YOUR_SESSION_COOKIE
```

### Initial Observations

The request contains two important components:

- `id=wiener`: Identifies which user's account information should be retrieved.
- `session=...`: Maintains the authenticated session.

The important observation was that the username was supplied through a client-controlled request parameter.

This raised an access control testing opportunity: determine whether changing the account identifier would allow access to another user's information.

## 3. Source & Sink Identification

### Source

```http
GET /my-account?id=wiener
```

The `id` parameter is the source of user-controlled input.

An attacker can modify this value to request a different account.

### Sink

The server uses the supplied identifier to retrieve and render account information.

One particularly sensitive output is the password field:

```html
<input required type=password name=password value='REDACTED'/>
```

The password is included directly in the HTTP response body.

**Important:** The exact backend implementation is not visible from the HTTP response. However, the observed behavior establishes that the application uses the supplied account identifier to return another user's account information without adequate authorization enforcement.

## 4. Vulnerable Behavior Analysis

The application correctly authenticated the original user through the session cookie, but it did not properly enforce account-level authorization.

The expected behavior should be:

- Wiener can access Wiener's account.
- Wiener cannot access the administrator's account.
- Only an appropriately authorized user can access another user's sensitive account information.

Instead, the application allowed the requested account to be changed simply by modifying the `id` parameter.

This indicates a missing or ineffective server-side ownership/authorization check.

## 5. Proof of Concept (PoC)

### Step 1: Intercept the Account Request

With the normal Wiener account session, intercept:

```http
GET /my-account?id=wiener HTTP/1.1
```

Send the request to Repeater.

### Step 2: Modify the User ID

Change the `id` parameter from `wiener` to `administrator`.

```http
GET /my-account?id=administrator HTTP/1.1
Host: LAB-ID.web-security-academy.net
Cookie: session=YOUR_WIENER_SESSION
```

Keep the original authenticated session cookie unchanged.

### Step 3: Analyze the Response

The server returned:

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
```

The response contained:

```html
<h1>My Account</h1>

<p>Your username is: administrator</p>
```

This confirmed that the application returned the administrator's account page while the request was still authenticated using Wiener's session.

### Step 4: Identify the Password Disclosure

While inspecting the response HTML, I found the following password input:

```html
<input required type=hidden name=csrf value='REDACTED'/>
<input required type=password name=password value='REDACTED'/>
```

The actual administrator password was present in the `value` attribute.

Although the browser displays password inputs as masked characters, the underlying value remains readable in the HTTP response.

This exposed the administrator's existing password without requiring any password guessing or brute force.

### Step 5: Authenticate as Administrator

Using the recovered administrator credentials, I logged out of Wiener’s account and logged in as:

```text
Username: administrator
Password: [Recovered administrator password]
```

The application accepted the credentials and granted access to the administrator account.

### Step 6: Delete Carlos

After authenticating as administrator:

1. Navigated to the administrative interface.
2. Located the user `carlos`.
3. Clicked the Delete action associated with that user.
4. Confirmed that the user was deleted.

The lab displayed the successful completion status.

**Result: Lab Solved.**

## 6. Technical Explanation: Why Was the Password Exposed?

The relevant HTML element was:

```html
<input type="password" name="password" value="example123"/>
```

The `type="password"` attribute is a browser-side presentation feature.

It only masks the characters displayed in the input field. It does not encrypt, hide, or remove the actual value from the HTML source.

For example:

| Browser Display | HTTP Response |
|---|---|
| •••••••••• | `value="example123"` |

Anyone who can access the response can inspect the HTML and retrieve the underlying value.

Therefore, storing or rendering an existing account password inside an HTML page creates a sensitive information disclosure vulnerability.

An application should never retrieve and display a user's existing plaintext password. Passwords should be stored using an appropriate password-hashing algorithm and should never be recoverable by the application for display.

## 7. Attack Flow

The complete exploitation chain was:

1. Authenticate as a normal user (`wiener`).
2. Intercept the account request.
3. Identify the user-controlled `id` parameter.
4. Replace `wiener` with `administrator`.
5. Receive the administrator's account page.
6. Inspect the HTML response.
7. Extract the disclosed administrator password.
8. Authenticate as administrator.
9. Access the administrative interface.
10. Delete the user `carlos`.

**Attack Chain:**

```text
Authenticated User
       |
       v
GET /my-account?id=wiener
       |
       v
Modify id=administrator
       |
       v
Unauthorized Account Access
       |
       v
Administrator Password Disclosure
       |
       v
Administrator Account Compromise
       |
       v
Access Admin Interface
       |
       v
Delete User Carlos
```

## 8. Impact

This vulnerability can have a much greater impact than simple unauthorized account-page access.

### Account Information Disclosure

An attacker can retrieve sensitive information belonging to other users by manipulating the account identifier.

### Credential Disclosure

The application exposes the administrator's existing password directly in the HTTP response.

### Administrator Account Compromise

An attacker can use the disclosed password to authenticate as the administrator, assuming the credentials are valid and no additional authentication controls prevent access.

### Privilege Escalation

A low-privileged authenticated user can gain administrative access by exploiting the combination of missing access control and password disclosure.

### Unauthorized Administrative Actions

After gaining administrator access, an attacker may perform privileged operations such as deleting users or modifying application data, depending on the application's functionality.

The overall impact can include confidentiality, integrity, and availability consequences.

## 9. Remediation

### 1. Enforce Server-Side Authorization

Never trust a user-controlled identifier as proof of authorization.

Every request involving account-specific information must verify that the authenticated user is authorized to access the requested resource.

For example:

```javascript
if (requestedUserId !== authenticatedUser.id &&
    !authenticatedUser.isAdmin) {
    return forbidden();
}
```

This is illustrative pseudocode. Authorization must be implemented and enforced server-side.

### 2. Never Return Existing Passwords

Applications should never include existing passwords in HTML responses, including masked password fields.

### 3. Use Secure Password Hashing

Store passwords using an appropriate password-hashing algorithm such as Argon2id, bcrypt, or scrypt.

Passwords should not be stored in plaintext or reversible form.

### 4. Apply Least Privilege

Users should only access the information and functionality required for their roles.

Administrative operations must require explicit authorization checks.

### 5. Implement Proper Security Testing

Test account ownership enforcement by modifying user identifiers and checking whether unauthorized data is returned.

## 10. Key Learning Points

- A user-controlled ID parameter is an important indicator for potential IDOR vulnerabilities.
- Authentication and authorization are different security concepts.
- Having a valid session does not mean a user is authorized to access every account.
- A `200 OK` response alone does not establish a vulnerability; the returned content must be examined.
- A masked HTML password field does not protect the underlying password value.
- Sensitive information in HTTP responses can turn an access control flaw into a complete account compromise.
- Always inspect the complete HTTP response body, not just what the browser visually displays.
- Validate the real security impact of an access control issue instead of stopping after confirming unauthorized data access.

## 11. References

- PortSwigger Web Security Academy — Broken Access Control
- PortSwigger Web Security Academy — User ID controlled by request parameter with password disclosure
- OWASP Top 10: A01:2021 — Broken Access Control
- OWASP Web Security Testing Guide — Testing for Insecure Direct Object References (IDOR)

---

**Final Result:** Successfully obtained the administrator's password through an IDOR vulnerability, authenticated as administrator, and deleted the user `carlos`.
