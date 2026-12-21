# Lab: Username Enumeration via Subtly Different Responses

**Difficulty:** Practitioner  
**Category:** Authentication  
**Status:** Solved  
**Vulnerability:** Username Enumeration + Password Brute Force

## 1. Vulnerability Overview

This lab contains an authentication vulnerability that allows attackers to enumerate valid usernames through subtle differences in login failure responses.

Although the application displays almost identical error messages for valid and invalid usernames, a small difference in punctuation reveals whether a username exists.

Once a valid username is identified, an attacker can perform a password brute-force attack to discover the corresponding password and gain unauthorized access to the account.

The attack involves two stages:

1. Enumerate valid usernames by comparing login responses.
2. Brute-force the password associated with a valid username.

## 2. Initial Login Request Analysis

First, I intercepted a login request using Caido and sent it to the Replay interface for manual testing.

Example request:

```http
POST /login HTTP/1.1
Host: LAB-ID.web-security-academy.net
Content-Type: application/x-www-form-urlencoded

username=wiener&password=peter
```

I then changed the username to a random value while keeping the password unchanged.

```http
POST /login HTTP/1.1
Host: LAB-ID.web-security-academy.net
Content-Type: application/x-www-form-urlencoded

username=abc&password=peter
```

Both requests returned:

```http
HTTP/1.1 200 OK
```

The visible error message was:

```html
<p class=is-warning>Invalid username or password.</p>
```

At first glance, both responses appeared identical.

However, this did not establish that the application was handling both usernames identically. Further response comparison was necessary.

## 3. Identifying the Response Difference

During automated username testing, I found a response with a subtle difference.

For the username `anaheim`, the response contained:

```html
<p class=is-warning>Invalid username or password </p>
```

Notice the difference:

**Response for the previous test usernames:**

```text
Invalid username or password.
```

**Response for anaheim:**

```text
Invalid username or password
```

The first message ends with a full stop (`.`), whereas the second does not.

This difference indicates that the application follows different response-generation paths depending on whether the supplied username exists.

The password was still incorrect, so authentication had not succeeded. However, the response difference provided an indication that `anaheim` was a valid username.

### Important Observation: HTML Comments

Some responses also contained:

```html
<!-- -->
```

Initially, this looked like another possible indicator.

However, the comment appeared inconsistently across responses, including responses with the same error-message punctuation.

Therefore, I did not use the HTML comment as the enumeration indicator.

The reliable observation in this lab was the punctuation difference in the error message.

## 4. Automated Username Enumeration Using Caido

After identifying the response difference manually, I automated username testing.

**Configuration:**

- Target endpoint: `POST /login`
- Attack type: Single-variable username testing
- Payload position: `username`
- Password: `peter` (fixed)
- Payload source: PortSwigger candidate usernames wordlist

Candidate usernames:

https://portswigger.net/web-security/authentication/auth-lab-usernames

I used the following Caido filter to identify responses that did not contain the standard error message:

```text
resp.raw.ncont:"Invalid username or password."
```

### Filter Breakdown

| Component | Meaning |
|---|---|
| `resp` | HTTP response |
| `raw` | Complete raw response |
| `ncont` | Does not contain |
| `"Invalid username or password."` | Exact text being matched |

The filter effectively selects responses that do not contain the exact error message, including its final full stop.

Since the `anaheim` response contained the message without the full stop, it appeared in the filtered results.

**Identified username:**

```text
anaheim
```

### Why This Technique Works

The application returns HTTP 200 for failed login attempts regardless of whether the username is valid or invalid.

Therefore, filtering only by HTTP status code would not distinguish the two cases.

Instead, inspecting the response body reveals a difference that can be used as an enumeration oracle.

## 5. Password Brute Force

After identifying `anaheim` as a valid username, I moved to password testing.

This time, I kept the username fixed and tested candidate passwords.

**Configuration:**

- Target endpoint: `POST /login`
- Attack type: Single-variable password testing
- Username: `anaheim` (fixed)
- Payload position: `password`
- Payload source: PortSwigger candidate passwords wordlist

Candidate passwords:

https://portswigger.net/web-security/authentication/auth-lab-passwords

During automated testing, I identified a response returning:

```http
HTTP/1.1 302 Found
Location: /my-account?id=anaheim
Set-Cookie: session=NEW_SESSION_TOKEN; Secure; HttpOnly; SameSite=None
```

The successful credentials were:

```text
Username: anaheim
Password: taylor
```

### Why Was the 302 Response Important?

In this lab, unsuccessful login attempts returned HTTP 200 with an error message.

The successful login returned:

```http
HTTP/1.1 302 Found
```

The `Location` header indicated that the application was redirecting the authenticated user to their account page.

This was a strong indication of successful authentication.

However, a 302 response alone is not universally proof of successful login. The redirect destination and resulting authenticated session must also be verified.

## 6. Authentication Verification

After identifying the credentials, I followed the redirect.

The server had issued a new session cookie:

```http
Set-Cookie: session=NEW_SESSION_TOKEN
```

I then accessed:

```http
GET /my-account?id=anaheim HTTP/1.1
Host: LAB-ID.web-security-academy.net
Cookie: session=NEW_SESSION_TOKEN
```

The server returned:

```http
HTTP/1.1 200 OK
```

The response body contained:

```html
<h1>My Account</h1>

<div id=account-content>
    <p>Your username is: anaheim</p>
    <p>Your email is:
        <span id="user-email">anaheim@normal-user.net</span>
    </p>
</div>
```

This confirmed that authentication had succeeded and the account page was accessible using the discovered credentials.

The lab displayed the solved status.

## 7. Root Cause

The root cause is inconsistent authentication failure responses.

The application reveals different error-message formatting depending on username validity.

Although the application attempts to provide a generic error message, the punctuation difference creates an information disclosure channel.

An attacker can automate requests and distinguish valid usernames from invalid ones without successfully authenticating.

This information can then be combined with password brute-force attacks to compromise accounts.

### 7.1 Developer Intent vs. Implementation Mistake

An important question is whether the developer intentionally introduced this response difference or whether it happened accidentally.

In a real application, this kind of difference could result from an implementation oversight rather than an intentional decision to disclose username validity.

For example, consider the following hypothetical backend logic:

```javascript
if (!userExists(username)) {
    return "Invalid username or password.";
}

if (!passwordMatches(username, password)) {
    return "Invalid username or password";
}
```

Here, the application follows two different validation paths:

- Username does not exist: The error message ends with a full stop.
- Username exists but password is incorrect: The error message has no final full stop.

The developer might have intended to display the same generic error message in both cases but accidentally introduced a formatting inconsistency while implementing the separate conditions.

**Important:** This is illustrative pseudocode, not the actual source code of the PortSwigger lab. Since this was a black-box assessment, the internal implementation and developer's actual intentions could not be confirmed.

There is also an important distinction between intentional logic and unintended information disclosure:

| Behavior | Possible developer intention |
|---|---|
| Separate username and password validation paths | Intentional |
| Different error-message formatting | Potentially accidental |
| Exposing username validity through response differences | Unintended security consequence |

The important lesson is that developers may intentionally implement different internal validation paths without intending to expose their results to external users.

### How to Think About This During Real Engagements

As a penetration tester, I do not need access to the source code or knowledge of the developer's intentions to identify this vulnerability.

Instead, I focus on observable application behavior:

1. Submit a login request with an invalid username and an incorrect password.
2. Submit another request with a potentially valid username and the same incorrect password.
3. Compare response bodies, punctuation, whitespace, response lengths, and other observable differences.
4. Repeat the tests to establish whether the difference is consistent.
5. Determine whether the difference reliably reveals username validity.

This is a black-box testing approach: identify an externally observable difference, establish what information it reveals, and demonstrate its security impact.

## 8. Complete Attack Flow

```text
Intercept POST /login
        |
        v
Compare failed login responses
        |
        v
Identify subtle error-message difference
        |
        v
Automate username enumeration
        |
        v
Identify valid username: anaheim
        |
        v
Keep username fixed
        |
        v
Automate password brute force
        |
        v
Identify password: taylor
        |
        v
Receive HTTP 302 redirect
        |
        v
Follow redirect with new session cookie
        |
        v
Access /my-account?id=anaheim
        |
        v
Authentication successfully verified
```

## 9. Security Impact

Successful exploitation can lead to:

- Username enumeration.
- Targeted password brute-force attacks.
- Account compromise when weak or predictable passwords are used.
- Unauthorized access to private account information.
- Potentially further account-level actions depending on the compromised user's permissions.

The overall impact depends on the application's password policy, rate limiting, account protection mechanisms, and the privileges of the compromised account.

## 10. Remediation

**1. Normalize Authentication Responses**

Return identical error messages for invalid usernames and incorrect passwords.

For example:

```text
Invalid username or password.
```

Ensure that punctuation, whitespace, response structure, and other observable differences remain consistent.

**2. Implement Rate Limiting**

Limit repeated login attempts based on appropriate combinations of account, source, and risk signals.

**3. Implement Account Protection**

Use progressive delays or other appropriate protections against automated credential attacks.

Avoid relying exclusively on account lockouts, as these can introduce denial-of-service risks.

**4. Implement Multi-Factor Authentication**

Require an additional authentication factor to reduce the risk of account compromise through password attacks.

**5. Monitor Authentication Activity**

Detect unusual login patterns, repeated failed attempts, and automated username or password testing.

## 11. Key Learning Points

- HTTP 200 responses do not necessarily indicate identical application behavior.
- Username enumeration can happen through small differences in response content.
- Punctuation, whitespace, response length, and HTML structure can act as enumeration indicators.
- A generic error message does not guarantee protection against username enumeration.
- Different internal code paths can unintentionally expose information through inconsistent responses.
- In black-box testing, the observable behavior matters more than knowing the developer's actual intention.
- Automated response filtering can help identify subtle differences across large numbers of requests.
- Once a valid username is discovered, password brute-force testing can be performed against that account.
- A 302 redirect can be a useful authentication-success indicator, but it must be verified.
- Always follow the redirect and confirm that the resulting session provides authenticated access.

**Final Credentials Identified:**

```text
Username: anaheim
Password: taylor
```

**Final Result:** Successfully enumerated a valid username, discovered its password through brute-force testing, and accessed the authenticated account page.
