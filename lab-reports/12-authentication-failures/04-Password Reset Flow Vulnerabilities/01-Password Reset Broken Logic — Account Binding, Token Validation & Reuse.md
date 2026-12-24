# Password Reset Broken Logic — Account Binding, Token Validation & Reuse

**Lab:** Password reset broken logic  
**Difficulty:** Apprentice  
**Category:** Authentication — Password Reset Vulnerabilities  
**Status:** Solved

## 1. Vulnerability Overview

The password reset functionality contains multiple logic flaws that allow an attacker to change another user's password without possessing a legitimate reset authorization for that account.

The testing identified three weaknesses:

1. The reset token is not properly bound to the account for which it was generated.
2. The application accepts password reset requests even when the reset token is empty.
3. A reset link/token remains reusable after a successful password reset instead of being invalidated.

These weaknesses can allow unauthorized password changes and account takeover.

## 2. Initial Reconnaissance

I started by navigating to the login page and selecting **Forgot your password?**

My testing account:

```text
Username: wiener
Password: peter
```

Target account:

```text
Username: carlos
```

I requested a password reset for `wiener` and opened the reset link received through the lab email client.

After entering a new password, I captured the resulting POST request using Caido.

This gave me a legitimate reset token generated for my own account, which I could use to investigate the server-side validation logic.

## 3. Source & Sink Identification

**Source:**

The password reset token received through the reset email.

```text
temp-forgot-password-token
```

**User-controlled parameters:**

```text
username
new-password-1
new-password-2
temp-forgot-password-token
```

**Sink:**

The server-side password reset operation that updates the selected user's password.

The main testing objective was to determine whether the application correctly validated the reset token and associated it with the intended account before updating the password.

## 4. Vulnerable Logic Analysis

### Test 1 — Changing the Username While Keeping a Valid Token

After capturing the password reset request for `wiener`, I kept the original valid token but modified the username parameter to `carlos`.

**Modified request:**

```http
POST /forgot-password?temp-forgot-password-token=VALID_WIENER_TOKEN HTTP/1.1
Host: YOUR-LAB-ID.web-security-academy.net
Content-Type: application/x-www-form-urlencoded

temp-forgot-password-token=VALID_WIENER_TOKEN&username=carlos&new-password-1=carlos&new-password-2=carlos
```

**Observation:**

The server accepted the request and returned:

```http
HTTP/1.1 302 Found
Location: /
```

It also issued a new session cookie.

I subsequently navigated to the login page and authenticated using:

```text
Username: carlos
Password: carlos
```

The login succeeded, and the lab was marked as solved.

**Why did this work?**

The reset token was originally generated for `wiener`, but the application allowed me to change the target username to `carlos` without enforcing the relationship between the token and its associated account.

This indicates a missing account-binding check.

A secure implementation must derive the target account from the validated reset token rather than trusting a client-controlled username parameter.

### Test 2 — Removing the Reset Token Entirely

Next, I wanted to determine whether the application actually enforced the presence and validity of the reset token.

I removed the token value from both the URL parameter and the request body.

I also cleared the Referer URL to ensure the original token was not present there.

**Modified request:**

```http
POST /forgot-password?temp-forgot-password-token= HTTP/1.1
Host: YOUR-LAB-ID.web-security-academy.net
Content-Type: application/x-www-form-urlencoded
Referer: https://YOUR-LAB-ID.web-security-academy.net/forgot-password?temp-forgot-password-token=

temp-forgot-password-token=&username=carlos&new-password-1=peter&new-password-2=peter
```

**Observation:**

Even with an empty token in both locations and an empty Referer token, the application accepted the password reset request.

I was able to change Carlos's password again.

**Why did this work?**

The application was not enforcing proper reset-token validation before performing the password update.

The server should reject a reset request if the token is missing, invalid, expired, or otherwise unauthorized.

Accepting an empty token demonstrates a serious failure in the password reset authorization logic.

### Test 3 — Reset Token Reuse

I also tested whether a reset link/token became invalid after successfully changing the password.

**Testing process:**

1. Used the reset link generated for my account.
2. Successfully performed a password reset.
3. Reused the same reset link/token.
4. Repeated the password reset operation.

**Observation:**

The same reset link/token remained usable after a successful password reset. Repeating the operation continued to work.

**Why is this a vulnerability?**

A password reset token should generally be single-use.

After a successful password change, the application should invalidate the token so it cannot authorize another password reset.

The observed behavior indicates that successful token consumption was not properly enforced.

**Important distinction:** This test demonstrates missing single-use invalidation. It does not independently establish whether the token has a time-based expiration mechanism.

## 5. Payload Breakdown

| Parameter | Purpose |
|---|---|
| `temp-forgot-password-token` | Carries the password reset authorization token |
| `username` | Identifies the account targeted by the reset operation |
| `new-password-1` | Supplies the new password |
| `new-password-2` | Confirms the new password |

Important testing variations:

| Test | Modification | Expected secure behavior |
|---|---|---|
| Account binding | Change `username` to another account | Reject the request |
| Missing token | Submit an empty token | Reject the request |
| Token reuse | Submit an already-used token | Reject the request |

## 6. Attack Flow

```text
Request Password Reset for Wiener
              |
              v
Receive Legitimate Reset Link
              |
              v
Capture POST Request in Caido
              |
              v
Modify username to Carlos
              |
              v
Submit Password Reset Request
              |
              v
Server Accepts Request
              |
              v
Login as Carlos
              |
              v
Unauthorized Account Access
```

Additional validation:

```text
Remove Token from URL
          |
          v
Remove Token from Request Body
          |
          v
Clear Referer Token
          |
          v
Submit Reset Request
          |
          v
Password Reset Still Succeeds
```

## 7. Impact

An attacker who can exploit these weaknesses may be able to:

- Reset another user's password using a reset token issued for a different account.
- Bypass the intended password reset authorization process when empty tokens are accepted.
- Reuse previously consumed reset links if token invalidation is missing.
- Take over victim accounts and gain access to their private information and account functionality.

The overall impact can be account takeover.

## 8. Remediation

1. **Bind tokens to accounts:** Associate every reset token with a specific user on the server side. Never trust a client-supplied username to select the account being reset.

2. **Enforce token validation:** Reject missing, empty, invalid, expired, or otherwise unauthorized tokens before processing password changes.

3. **Implement single-use tokens:** Invalidate the reset token immediately after a successful password change.

4. **Implement expiration:** Set a short, appropriate lifetime for reset tokens and reject tokens after expiration.

5. **Use cryptographically secure tokens:** Generate unpredictable, high-entropy reset tokens and store them securely, preferably using a hash.

6. **Invalidate related sessions when appropriate:** Consider revoking existing authenticated sessions after a successful password reset.

## 9. Key Learning Points

- Possessing a valid reset token does not automatically authorize changing every user's password.
- Reset tokens must be securely associated with the correct account.
- Token presence and token validity must be checked server-side.
- Empty-token testing can reveal missing validation logic.
- A successful password reset should consume and invalidate its token.
- A `302 Found` response alone does not prove account takeover; verify the result by authenticating as the target account.
- Test password reset functionality as carefully as the normal authentication flow.

## 10. Tools & Evidence

**Tools used:**
- Caido — HTTP request interception and Replay.
- PortSwigger Web Security Academy — Vulnerable lab environment.
- Browser — Password reset and account takeover verification.

**Evidence collected:**
- Original password reset request.
- Modified request using Wiener's valid token with Carlos's username.
- Successful password reset response.
- Empty-token request with Referer cleared.
- Repeated reset-link testing.
- Successful authentication as Carlos.

**Final Result:** Lab Solved.
