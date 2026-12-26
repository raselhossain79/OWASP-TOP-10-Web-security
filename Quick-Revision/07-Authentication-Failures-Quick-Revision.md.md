# Authentication Failures — Quick Revision Sheet

> **Purpose:** Rapidly rebuild the mental model for authentication testing and recall the practical attack patterns covered in the PortSwigger labs. Use the full A07 notes and individual lab reports for payload-by-payload detail. This sheet is designed for short revision sessions, not as a replacement for the full notes.

## 1. Core mental model

Authentication answers **“Who are you?”** It verifies an identity using credentials or another factor. Session management remembers that verified identity across later requests. Authorization then decides what that identity is allowed to access or do.

A useful flow to keep in your head is:

```text
Identify account → verify password → verify additional factor (if enabled)
                → issue authenticated session → maintain/recover access
```

Authentication failures occur when an attacker can impersonate an account, bypass a required factor, continue guessing despite protections, or abuse recovery/persistent-login logic to obtain or retain access.

**The central testing question:**

**Can I make the application accept an identity, password, MFA state, reset token, or persistent-login credential that should not be accepted?**

Do not treat every authentication weakness as a login-form problem. Password reset, password change, “remember me”, MFA verification, and alternate login endpoints are all authentication surfaces.

## 2. The main attack families

| Area | What to look for | Core question |
|---|---|---|
| Username enumeration | Different messages, subtle response differences, timing, account-lock behavior | Can I distinguish a real account from a nonexistent one? |
| Password attacks | Brute force, credential stuffing, password spraying, weak password choices | Can weak or reused credentials be accepted? |
| Rate-limit / lockout bypass | IP headers, counter-reset logic, request batching, alternate endpoints | Is the protection measuring the real number of credential checks? |
| Persistent login / session | Remember-me cookies, predictable tokens, session rotation and invalidation | Can a token restore or preserve authentication unexpectedly? |
| Password reset | Token validation, account binding, host-header poisoning, reset-flow logic | Can I obtain or misuse a reset token for another account? |
| MFA / 2FA | Skipped verification step, client-controlled identity, weak code limits | Can I reach an authenticated state without completing the second factor? |
| Offline password cracking | Exposed password hashes and weak hash storage | Did another weakness expose hashes that can be cracked offline? |

### Lab-pattern index

Use the lab names as memory anchors; revisit the matching writeup only when a specific request sequence or payload needs refreshing.

- **Username enumeration:** different responses; subtly different responses; response timing; account-lock behavior.
- **Brute-force protection:** IP-block / forwarded-header behavior; multiple credentials in one request; password verification through the change-password endpoint.
- **MFA:** simple 2FA bypass; broken 2FA verification logic; 2FA code brute force.
- **Other authentication mechanisms:** stay-logged-in cookie brute force; offline password cracking; password-reset broken logic; password-reset poisoning via middleware.

## 3. Username enumeration — recognize the oracle

An **oracle** is any observable behavior that reveals whether a username exists. The message may look identical while another part of the response differs.

| Oracle | What changes | How to investigate |
|---|---|---|
| Different responses | “Invalid username” vs. “Incorrect password” | Compare a clearly fake username with a known/likely valid username using the same wrong password. |
| Subtle response differences | Same visible message, but different status, body length, headers, whitespace, or redirect | Compare raw responses; sort/filter by status and length. Inspect `Location` and other headers. |
| Response timing | Valid usernames trigger additional password-hash work and may take longer | Send repeated samples for each candidate; compare averages and discard network outliers. One slow request is not evidence. |
| Account-lock behavior | Only an existing account accumulates a lockout counter | Use a controlled, small number of failed attempts and compare the next response. Stop before unnecessarily locking a real account. |

**Key lesson:** The browser-rendered message is only one data point. Inspect the raw response and compare the same request conditions. A `302` may be a useful oracle in a particular lab, but it is not a universal rule that every redirect means a valid username.

## 4. Password attacks and brute-force defenses

### Know the difference

- **Brute force:** Try candidate passwords against one known username.
- **Credential stuffing:** Try username/password pairs already obtained from another breach. The credentials are reused, not guessed from scratch.
- **Password spraying:** Try a small set of common passwords against many usernames to avoid repeatedly triggering a per-account threshold.
- **Weak password policy:** Predictable patterns satisfy superficial complexity rules, making targeted dictionaries effective.
- **Offline cracking:** Crack hashes locally after obtaining them. This is different from online login guessing; the original hash exposure or weak storage may be a separate vulnerability (often involving information disclosure or cryptographic failures).

### Rate-limit investigation

First establish whether a control exists. Use a controlled test account and a small number of attempts. Record:

- The threshold and time window.
- Whether the counter is keyed by account, source IP, session, device, or a combination.
- What the application returns when the threshold is reached: status, body, headers, and delay.
- What resets the counter: time, successful login, a new session, or another event.
- Whether a separate authentication-adjacent endpoint has weaker protection.

Common bypass patterns from the labs:

1. **Forwarded-IP trust:** The application trusts a client-supplied `X-Forwarded-For` value (or a similar header) without confirming that it came from a trusted proxy. This is implementation-dependent; it does not bypass a correctly configured CDN/WAF edge limit automatically.
2. **Counter-reset logic:** A successful login to a working account resets a counter that also protects attempts against another account. To prove this, interleave the successful working-account login with target-account guesses and show that the reset happens before the normal threshold. Do not confuse a reset caused by a successful login with a lockout timer that simply expired.
3. **Multiple credentials per request:** A JSON endpoint accepts a password array even though it should accept one string. One HTTP request can then trigger multiple password checks while a request-counting limiter sees only one request. The important weakness is counting HTTP requests instead of credential-verification operations.
4. **Alternate endpoint:** The normal login form is protected, but a password-change endpoint also verifies the current password and has weaker or missing throttling.

**Do not assume:** Every application trusts `X-Forwarded-For`, every limiter is IP-based, or every JSON login accepts arrays. Derive each test from observed behavior.

## 5. Password-change and password-reset flows

### Password brute force through password change

The change-password endpoint may ask for a username and current password while the attacker already has a valid session. If the endpoint fails to apply equivalent protections, it can become an alternate password-verification oracle.

**Lab reasoning to remember:**

1. Capture the legitimate change-password request while logged in with the controlled account.
2. Identify the username, current-password, and new-password fields.
3. Test one variable at a time. The Caido filter below uses `ncont` (“does not contain”), so it isolates responses that do **not** contain `Current password is incorrect`. In the lab, a promising candidate instead reached the later “new passwords do not match” validation, suggesting that the current password had passed validation.
4. Treat that response as a candidate only, not proof.
5. Log out and manually authenticate as the target account with the candidate password to confirm it.

Caido filter used during the lab:

```text
resp.raw.ncont:"Current password is incorrect"
```

### Password-reset broken logic

A reset token must be securely tied to the account and reset operation for which it was issued. A dangerous logic flaw occurs when the application accepts a valid token but trusts a separate client-controlled username to decide which account to update.

**Lab reasoning to remember:** A reset link/token issued through the controlled `wiener` flow was reused while the reset request named `carlos`. The test demonstrated why the token and target account must be bound together server-side. The token’s presence alone does not prove it belongs to the username in the request.

Check that reset tokens are:

- High entropy, short-lived, single-use, and invalidated after a successful reset.
- Bound to the intended account and reset transaction.
- Not interchangeable between users or between separate reset attempts.
- Protected from leakage through URLs, logs, referrers, analytics, and third-party resources.

### Password-reset poisoning through host headers

If an application builds the absolute reset URL from an untrusted `Host` or forwarded-host header, an attacker may be able to influence the link sent to a victim.

**Attack chain to remember:**

1. Trigger a password-reset email for a controlled/victim test account.
2. Test whether a supplied host header (for example, `X-Forwarded-Host`) changes the host in the generated reset link.
3. The victim must receive the email and click the poisoned link; merely sending the header is not enough to demonstrate token capture.
4. When the victim follows the link, the reset token may be sent to an attacker-controlled host or an out-of-band interaction endpoint.
5. Use the captured token only within the authorized lab/test scope, then prove whether it can reset the intended account.

**Real-engagement evidence:** An OAST service or Burp Collaborator can help confirm the out-of-band interaction. Preserve evidence that the email was generated with the manipulated host and that the victim/test user followed the link. Do not claim account takeover from the header alone.

## 6. MFA / 2FA — test the state transition, not just the code

A correct MFA flow should not consider a user fully authenticated after the password step alone. The server must maintain a pending-authentication state and only issue full access after successful verification of the second factor.

| Pattern | What fails | What to verify |
|---|---|---|
| Simple 2FA bypass | The first-factor session can request a protected page or skip the `/login2` step | After password submission, replay the protected-page request without submitting an MFA code. Confirm whether the account page truly grants access. |
| Broken verification logic | The server trusts a client-controlled value (such as a `verify` cookie) to identify the account whose MFA is being checked | Change only the relevant state value in a controlled test and check whether verification is still bound to the correct pending user. |
| MFA brute force | A short numeric code can be guessed because attempts are not adequately limited | Establish the code format, response oracle, and attempt controls. Confirm success by reaching the target account with a fully authenticated session. |

**MFA implementation checklist:**

- Bind the pending challenge to the correct user and pre-authentication session on the server.
- Do not use a client-editable username or cookie as proof of which account is completing MFA.
- Expire challenges and codes; make successful codes single-use.
- Apply per-account and per-challenge attempt controls, monitoring, and progressive delays.
- Do not rely only on hard account lockouts: an attacker may deliberately lock out a victim and create a denial-of-service condition.
- Rotate or upgrade the session state after MFA succeeds; a pre-authentication session must not become a full session just because the password was correct.

## 7. Persistent-login cookies and session reminders

A **session cookie** and a **remember-me / stay-logged-in cookie** may serve different purposes. Removing the session cookie does not necessarily log the user out if a valid persistent-login cookie remains and the server uses it to create a new authenticated session.

In the stay-logged-in lab, the persistent cookie was inspected/decoded and its predictable structure helped expose the password-derived value. The key lesson is to treat persistent-login tokens as authentication credentials, not harmless preferences.

When investigating:

- Identify every authentication-related cookie, not just the cookie named `session`.
- Test the effect of removing each cookie separately, then together.
- Check whether the application silently creates a new session from a remember-me token.
- Verify whether tokens are unpredictable, revocable, time-limited, and rotated appropriately.
- Check that logout invalidates the persistent token as well as the active session.
- Confirm that session identifiers are regenerated after login and privilege changes to reduce session-fixation risk.

**Scope note:** Session fixation and raw session-token entropy are important general test areas, but the notes for this topic did not identify a dedicated standalone PortSwigger lab for classic session fixation. Do not report a fixation flaw without proving that a preselected session identifier survives authentication and can be used by another party.

## 8. Practical investigation workflow

1. **Map the full authentication surface:** Login, MFA, logout, remember-me, password change, forgot-password, reset-token submission, and any alternate or API login routes.
2. **Create a baseline:** Use a controlled account. Capture the exact request, cookies, response body, status, headers, redirect, and resulting session state.
3. **Identify the trust value:** Username, password, cookie, hidden field, reset token, host header, MFA code, or request structure.
4. **Form one hypothesis:** For example, “the reset token is not bound to the submitted username” or “the application counts requests instead of password checks.”
5. **Change one variable:** Keep the rest of the request stable so the response difference has meaning.
6. **Compare raw responses:** Body text, response length, status, `Location`, `Set-Cookie`, headers, and timing. Use repeated timing samples where necessary.
7. **Validate independently:** Manually log in, access the account page, or check the changed password/session using the controlled account. A response anomaly is a lead, not a confirmed finding.
8. **Assess the real impact:** Determine whether the result enables account enumeration, unauthorized authentication, account takeover, persistent access, or denial of service.
9. **Document and clean up:** Redact tokens/passwords, preserve the minimum evidence, restore test credentials where possible, and stop before affecting real users.

## 9. Caido / Burp reminders

- **Caido Replay:** Best for manually changing one request element and understanding why the response changes.
- **Caido HTTPQL:** Use focused filters to reduce response noise. Example from the counter-reset lab:

```text
resp.code.eq:302 AND req.raw.cont:"username=carlos"
```

  This filters to redirects whose original request targeted `carlos`; still inspect the response `Location` and verify the account. A `302` from the working account is not the target-account success.
- **Burp Repeater:** Keep baseline and modified requests side by side. Preserve separate copies for the legitimate account, target account, and unauthenticated state.
- **Burp Intruder:** Useful for comparing username candidates and testing ordered request sequences. For paired username/password lists use Pitchfork; when a counter-reset sequence depends on order, use sequential execution (one concurrent request) so requests do not race.
- **Hydra:** More suitable for simple static login forms and network services. For dynamic CSRF tokens, JSON bodies, custom headers, or multi-step login flows, a captured-request tool such as Burp Intruder is usually more adaptable.

**Response interpretation:** `200 OK` may contain an error page; `302 Found` may be a successful login or just an intermediate redirect. Always correlate the request identity, `Location`, cookies, and the account reached afterward.

## 10. Common mistakes and false positives

- Treating a different error message, response length, or status code as proof without repeating the comparison under controlled conditions.
- Using one timing sample instead of repeated measurements and averages.
- Assuming a `302` alone proves the target account authenticated; another account or an intermediate step may also redirect.
- Filtering on status code without correlating the request body to the username being tested.
- Continuing a brute-force run after an account has already entered a lockout state; all later attempts may be misleading.
- Assuming a successful login to a working account reset a counter when the original lockout timer may simply have expired.
- Assuming `X-Forwarded-For` or `X-Forwarded-Host` is trusted by every application or proxy.
- Treating a token as valid for any account because the server accepted the token parameter; verify token-to-user binding.
- Claiming password-reset poisoning without showing that the generated email contained the manipulated host and that the victim/test user clicked the link.
- Removing only the session cookie while leaving a remember-me cookie active, then concluding logout/session invalidation is working.
- Treating a candidate password discovered by a response filter as confirmed before manually logging in as the target user.
- Running high-volume tests against real users or accounts without explicit scope and agreed rate limits.

## 11. Impact and remediation

Depending on the weakness, authentication failures can lead to username disclosure, unauthorized account access, account takeover, persistent unauthorized access, exposure of password hashes, or denial of service through account lockout.

**Primary remediation:**

- Use generic login and recovery responses that do not disclose whether an account exists; make processing behavior as consistent as practical.
- Enforce layered rate limits based on account and trusted source signals, and count each credential verification rather than only HTTP requests.
- Use progressive delays, monitoring, and risk-based controls. Do not rely exclusively on hard lockouts.
- Store passwords with a modern, purpose-built password-hashing scheme and unique salts; protect hashes and credential material from disclosure.
- Generate reset tokens with strong randomness, bind them to one account and one operation, expire them, and invalidate them after use.
- Build reset URLs from a trusted canonical origin, not arbitrary client-supplied host headers.
- Require server-side MFA state binding, one-time codes, short validity windows, and per-account attempt limits.
- Protect remember-me tokens, support revocation, rotate sessions after authentication, and invalidate all relevant tokens on logout/password reset.
- Apply equivalent controls to login, password change, reset, MFA, and API authentication endpoints.

## 12. Interview explanation

> “I test authentication as a complete workflow rather than focusing only on the login form. I map username/password checks, rate limiting, persistent-login cookies, password-reset flows, and MFA. I capture a baseline request, identify the value or state the server trusts, and change one variable at a time while comparing raw responses. I look for enumeration oracles, weak attempt controls, reset-token/account-binding flaws, host-header poisoning, and MFA state bypasses. I do not rely on a status code or an unusual message alone: I manually verify the resulting account, session, or password change using controlled accounts. I then assess the impact and recommend consistent server-side validation, layered throttling, secure token handling, and properly bound MFA/session state.”

## 13. Quick self-check

1. How are brute force, credential stuffing, and password spraying different?
2. What are the four common username-enumeration oracles?
3. Why is a response-length difference not automatically proof of a valid username?
4. How do you distinguish IP-based limiting from per-account limiting?
5. Why must you test what resets a failed-login counter, not only what increments it?
6. Why can a password array bypass a limiter that counts HTTP requests?
7. Why is a valid reset token not sufficient unless it is bound to the correct account?
8. What must happen between a poisoned reset email being generated and the token being captured?
9. Why might removing the `session` cookie fail to log a user out?
10. What server-side state must be bound before MFA can be considered complete?
11. Why is a `302` response insufficient proof of a successful login?
12. How do you independently validate a password candidate found through the change-password endpoint?
13. Why can hard account lockouts create a denial-of-service risk?
14. Why should login, reset, password-change, and MFA endpoints be tested as separate attack surfaces?

**Recall target:** Authentication surface → identity/credential oracle → control and state boundary → controlled request comparison → independent account/session verification → impact and remediation.
