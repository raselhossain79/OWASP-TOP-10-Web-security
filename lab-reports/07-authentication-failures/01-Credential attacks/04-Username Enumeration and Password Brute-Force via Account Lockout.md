# Username enumeration via account Lockout

**Difficulty:** Practitioner  
**Category:** Authentication — Username Enumeration / Password Brute-Force  
**Tool:** Caido  
**Lab:** [PortSwigger — Username enumeration via account lock](https://portswigger.net/web-security/authentication/password-based/lab-username-enumeration-via-account-lock)

## 1. Vulnerability Overview

This lab demonstrates a username enumeration vulnerability caused by flawed account-locking logic.

The application attempts to protect user accounts by temporarily locking them after multiple failed login attempts. However, the implementation introduces two weaknesses:

1. A valid username produces a different response after reaching the account-lock threshold, allowing username enumeration.
2. The application still accepts the correct password even when the account is supposedly locked, allowing password brute-force attempts to continue.

By combining these behaviors, an attacker can identify a valid username, discover its password, and access the account.

## 2. Lab Objective

- Enumerate a valid username.
- Brute-force the password associated with that username.
- Log in and access the victim's account page.

## 3. Initial Request Analysis

First, I intercepted a normal login request using Caido.

**Request:**

```http
POST /login HTTP/1.1
Host: <lab-host>
Content-Type: application/x-www-form-urlencoded

username=aaaaaaaaaaaa&password=sssssss
```

**Initial response:**

```http
HTTP/1.1 200 OK
Content-Length: 3236
```

Response body:

```text
Invalid username or password.
```

Repeated attempts with the same invalid credentials produced the same response.

Response time fluctuated slightly, but the response length and error message remained consistent. Therefore, response timing was not used as the primary detection signal.

## 4. Username Enumeration via Account Lockout

### 4.1 Understanding the Lockout Behavior

The application responds differently depending on whether the supplied username exists.

After multiple incorrect password attempts:

- Invalid usernames continue returning the normal error message.
- Valid usernames trigger an account-lock message after the threshold is reached.

The observed responses were:

**Normal authentication failure:**

```text
Invalid username or password.
```

**Account lockout response:**

```text
You have made too many incorrect login attempts.
Please try again in 1 minute(s).
```

This difference provides a username enumeration oracle.

### 4.2 Caido Automate Configuration

I sent the captured login request to Caido Automate.

**Attack strategy:** Matrix

**Payload position 1 — Username**

- Selected the username value.
- Added a Simple List payload source.
- Loaded the PortSwigger candidate username wordlist.

Wordlist:

https://portswigger.net/web-security/authentication/auth-lab-usernames

**Payload position 2 — Null payload**

- Created a second placeholder at an empty position in the request.
- Selected Null payloads.
- Configured 5 payloads.

The purpose of the Null payloads was to repeat the same username and incorrect password five times.

Conceptually, the generated requests looked like this:

```http
username=candidate1&password=sssssss
username=candidate1&password=sssssss
username=candidate1&password=sssssss
username=candidate1&password=sssssss
username=candidate1&password=sssssss
```

The same process was repeated for each candidate username.

**Why five attempts?**

The five attempts were used to observe the application's account-lock behavior, not because five is a universal lockout threshold.

### 4.3 Response Analysis

Most candidate usernames returned:

```http
HTTP/1.1 200 OK
Content-Length: 3236
```

With the response body:

```text
Invalid username or password.
```

However, the candidate username `ak` produced different responses.

Observed behavior:

| Attempt | Response | Content-Length |
|---|---|---:|
| 1 | Invalid username or password | 3236 |
| 2 | Invalid username or password | 3236 |
| 3 | Invalid username or password | 3236 |
| 4 | Account lockout message | 3288 |
| 5 | Account lockout message | 3288 |

The response body changed after the first three failed attempts.

### 4.4 Caido Response Filtering

I used the following filter to exclude responses containing the normal authentication failure message:

```text
resp.raw.ncont:"Invalid username or password."
```

This helped isolate the responses containing the account-lock message.

I also compared the response lengths:

| Response type | Content-Length |
|---|---:|
| Normal authentication failure | 3236 |
| Account lockout response | 3288 |

The 52-byte difference was caused by the additional lockout message.

**Result: Valid username identified — `ak`**

The response body was the primary evidence, while Content-Length provided a convenient way to distinguish the responses.

## 5. Password Brute-Force

### 5.1 Understanding the Logic Flaw

After identifying `ak` as a valid username, I moved to password brute-forcing.

The interesting behavior was that the account-lock mechanism did not consistently prevent authentication attempts.

Even after the account entered the locked state, the application continued checking the supplied password.

This meant a correct password could still produce a successful authentication response.

### 5.2 Caido Configuration

I reused the login request and fixed the username.

**Request:**

```http
POST /login HTTP/1.1
Content-Type: application/x-www-form-urlencoded

username=ak&password=sssssss
```

**Payload configuration:**

- Username: `ak` (static value).
- Password: Dynamic payload position.
- Payload source: Simple List.
- Wordlist: PortSwigger candidate passwords.

Wordlist:

https://portswigger.net/web-security/authentication/auth-lab-passwords

Only the password value was selected as the payload position.

### 5.3 Password Wordlist Testing

The first three incorrect password attempts returned the normal authentication failure message:

```text
Invalid username or password.
```

After the account-lock threshold was reached, subsequent incorrect passwords returned:

```text
You have made too many incorrect login attempts.
Please try again in 1 minute(s).
```

However, one password candidate produced a different response.

### 5.4 Response Filtering in Caido

I used this filter:

```text
resp.raw.ncont:"You have made too many incorrect login attempts. Please try again in 1 minute(s)."
```

This excluded responses containing the lockout message.

However, this filter alone was not sufficient to identify the correct password because the first three incorrect attempts also returned the normal authentication failure message.

Therefore, I additionally compared the response bodies and Content-Length values.

### 5.5 Identifying the Correct Password

The candidate password `daniel` produced the following response:

```http
HTTP/1.1 200 OK
Content-Length: 3158
```

Unlike the incorrect-password responses, its response body did not contain an authentication error message.

It also had the shortest response length observed during the password attack.

| Response behavior | Result |
|---|---|
| First three incorrect passwords | Normal authentication error |
| Subsequent incorrect passwords | Account-lock message |
| Correct password | No authentication error |
| Correct password response length | 3158 |

**Result:**

- Username: `ak`
- Password: `daniel`

**Important:** HTTP 200 alone was not sufficient to identify the correct password because the application returned HTTP 200 for incorrect credentials too. The absence of an error message, combined with the distinct response length, provided the useful signal.

## 6. Attack Flow

1. Intercepted the normal login request.
2. Identified the application's standard authentication failure response.
3. Configured Caido Matrix with a username wordlist and five Null payloads.
4. Observed repeated login attempts for each username.
5. Identified `ak` through the different account-lock response.
6. Fixed the username and configured the password wordlist.
7. Used the lockout response as a filtering condition.
8. Compared response bodies and Content-Length values.
9. Identified `daniel` as the correct password.
10. Logged in using the discovered credentials after the lockout period and accessed the account page.

## 7. Root Cause

The application has two related authentication weaknesses.

**A. Username-dependent lockout behavior**

The application returns different error messages depending on whether the submitted username belongs to an existing account.

This exposes account existence through repeated authentication failures.

**B. Inconsistent account-lock enforcement**

The application does not consistently prevent authentication while an account is supposedly locked.

A correct password can still be accepted, allowing an attacker to continue testing password candidates despite the lockout mechanism.

Together, these flaws undermine the application's account protection mechanism.

## 8. Potential Impact

An attacker could:

- Enumerate valid user accounts.
- Identify valid credentials through automated password guessing.
- Bypass the intended protection provided by account locking.
- Gain unauthorized access to an account if its password is discovered.

The overall impact depends on the application's authentication controls, account privileges, and the sensitivity of accessible data.

## 9. Remediation

### 9.1 Use Generic Authentication Responses

Return consistent error messages for invalid usernames, incorrect passwords, and locked accounts where appropriate.

Avoid exposing account existence through different response bodies or response lengths.

### 9.2 Enforce Account Protection Consistently

Ensure the account-protection state is enforced throughout the authentication flow.

A correct password must not silently bypass an active security restriction.

### 9.3 Implement Progressive Rate Limiting

Use progressive delays, risk-based throttling, and appropriate request limits to slow automated authentication attempts.

Avoid relying exclusively on permanent account lockouts because attackers could abuse them to cause denial of service against legitimate users.

### 9.4 Implement Multi-Factor Authentication

MFA adds another authentication layer and reduces the likelihood that a compromised password alone will provide account access.

## 10. Key Learning Points

- Account lockout behavior can act as a username enumeration oracle.
- Repeated authentication attempts can expose differences between valid and invalid usernames.
- Matrix testing can combine username candidates with repeated Null payloads.
- Response body analysis is more meaningful than relying only on HTTP status codes.
- Content-Length differences can help identify responses with different server-side behavior.
- Response filters can reduce large result sets, but filters must be interpreted carefully.
- A locked account should not accept the correct password while the lockout is active.
- Account protection should be evaluated as part of the complete authentication workflow, not merely by checking whether an account-lock message exists.

**Final Credentials:**

```text
Username: ak
Password: daniel
```

**Lab Status:** Solved
