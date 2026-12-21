# Lab: Username Enumeration via Different Responses

**Difficulty:** Apprentice  
**Vulnerability:** Username Enumeration and Password Brute Force  
**Status:** Solved  
**Platform:** PortSwigger Web Security Academy

## 1. Vulnerability Overview

This lab is vulnerable to username enumeration and password brute-force attacks.

The application returns different error messages depending on whether the submitted username exists:

- An invalid username returns `Invalid username`.
- A valid username with an incorrect password returns `Incorrect password`.

This difference allows an attacker to identify valid usernames by analyzing authentication responses.

After identifying a valid username, an attacker can use a password wordlist to attempt authentication. In this lab, the target account uses a predictable password that can be identified from the provided candidate password list.

The combination of username enumeration and insufficient protection against password brute-force attacks allows an attacker to compromise an account.

## 2. Lab Objective

The objective was to:

1. Enumerate a valid username using different authentication responses.
2. Brute-force the password associated with that username.
3. Successfully authenticate and access the user's account page.

## 3. Initial Request Analysis

First, I submitted a login request using a random username and password.

**Request:**

```http
POST /login HTTP/1.1
Host: LAB-ID.web-security-academy.net
Content-Type: application/x-www-form-urlencoded

username=aa&password=aa
```

**Response:**

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
Content-Length: 3244
```

The response body contained:

```html
<p class=is-warning>Invalid username</p>
```

This indicated that the submitted username `aa` was not recognized by the application.

An important observation was that the application returned HTTP `200 OK` even though authentication failed.

Therefore, the HTTP status code alone was not sufficient to identify the authentication result. The response body needed to be analyzed.

## 4. Username Enumeration

### 4.1 Testing a Different Username

I kept the password unchanged and modified only the username.

**Request:**

```http
POST /login HTTP/1.1

username=au&password=aa
```

**Response:**

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
Content-Length: 3246
```

The response body contained:

```html
<p class=is-warning>Incorrect password</p>
```

This response was different from the previous one.

### 4.2 Comparing the Responses

| Username | Password | Response | Interpretation |
|---|---|---|---|
| `aa` | `aa` | Invalid username | Username does not exist |
| `au` | `aa` | Incorrect password | Username is recognized |

The application appeared to validate the username before checking the password.

This created an authentication response oracle:

- `Invalid username` indicates that the username was not found.
- `Incorrect password` indicates that the username exists but the password is incorrect.

**Identified valid username:**

```text
au
```

### 4.3 Automating Username Enumeration

Manually testing every candidate username is inefficient. Burp Suite and Caido can automate the process and identify responses containing specific error messages.

#### Method A: Burp Suite Intruder — Grep-Match

1. Send the captured login request to Intruder.
2. Select only the username value as the payload position.
3. Keep the password unchanged.
4. Load the provided Candidate usernames wordlist.
5. Open the `Settings` tab.
6. Find the `Grep - Match` section.
7. Add the following expressions:

```text
Invalid username
Incorrect password
```

8. Start the attack.

Intruder creates separate result columns for the configured expressions.

Example result:

| Username | Invalid username | Incorrect password |
|---|---|---|
| aa | Matched | Not matched |
| admin | Matched | Not matched |
| au | Not matched | Matched |
| test | Matched | Not matched |

Sorting the results by these columns makes it easy to identify responses with different error messages.

**Additional technique — Grep-Extract:**

Burp's `Grep - Extract` can extract a specific section of a response, such as the authentication error message, into a separate results column.

This is useful when response messages are more complex and need to be compared directly.

#### Method B: Caido — Automate and Extractors

Caido provides a similar workflow using Automate and custom Extractors.

**Step 1: Send the request to Automate**

- Select the captured login request.
- Right-click and choose `Send to Automate`.
- Alternatively, use `Ctrl + M`.

**Step 2: Configure the username payload**

Select the username value in the request body and click `+ Add Placeholder`.

Original request body:

```http
username=aa&password=aa
```

The username placeholder should be configured so that the resulting request is equivalent to:

```http
username=§aa§&password=aa
```

In the Payload tab:

- Type: `Simple List`
- Load the Candidate usernames wordlist.
- Keep the password parameter unchanged.

**Step 3: Configure Extractors**

Open the `Extractors` tab in the Automate session.

Create two extractors using the following regular expressions:

Extractor 1 — Invalid username:

```regex
(Invalid username)
```

Extractor 2 — Incorrect password:

```regex
(Incorrect password)
```

The parentheses create capture groups for the matching error text.

Use the `Body` test field to test each regex against a sample response before running the session.

Once configured, the extractors create custom columns in the Automate results table. These columns help identify which responses contain the corresponding error messages.

**Step 4: Analyze the results**

Look for:

- Responses matching `Invalid username`.
- Responses matching `Incorrect password`.
- Responses that do not match either expression.

A response containing `Incorrect password` is a candidate for a valid username, but it should still be manually verified.

**Additional Caido technique — HTTPQL**

When reviewing recorded HTTP traffic, HTTPQL can also filter responses based on their content.

To find responses that do not contain the invalid-username message:

```text
resp.raw.ncont:"Invalid username"
```

To find responses containing the incorrect-password message:

```text
resp.raw.cont:"Incorrect password"
```

This is useful for filtering recorded traffic without opening each response individually. For an active Automate wordlist attack, Extractors are more suitable because they create result columns directly in the attack session.

## 5. Password Brute Force

After identifying the valid username, the next step was to identify its password.

The username remained fixed while the password parameter was replaced with values from the provided Candidate passwords wordlist.

### 5.1 Request Configuration

```http
POST /login HTTP/1.1

username=au&password=§aa§
```

Only the password parameter was configured as the payload position.

The candidate password wordlist was loaded into the automation tool.

### 5.2 Identifying Failed Attempts

For response analysis, the following error message was used:

```text
Incorrect password
```

In Burp Intruder, this can be configured under `Grep - Match`.

In Caido, an Extractor can be configured with:

```regex
(Incorrect password)
```

Responses matching this expression indicate failed password attempts for the identified username.

Responses without this error message should be investigated further. The absence of the error alone does not prove successful authentication.

### 5.3 Identifying the Correct Password

One request produced a different response.

**Request:**

```http
POST /login HTTP/1.1

username=au&password=monitor
```

**Response:**

```http
HTTP/1.1 302 Found
Location: /my-account?id=au
Set-Cookie: session=NEW_SESSION_VALUE; Secure; HttpOnly; SameSite=None
```

This response was significantly different from the previous failed login responses.

Important observations:

- The application returned `302 Found` instead of the previous `200 OK`.
- The `Location` header redirected the user to `/my-account?id=au`.
- The application issued a new session cookie.

The identified password was:

```text
monitor
```

## 6. Successful Authentication Verification

A successful login should not be confirmed solely because the application returns a redirect.

I followed the redirect and inspected the account page.

**Request:**

```http
GET /my-account?id=au HTTP/1.1
Host: LAB-ID.web-security-academy.net
Cookie: session=AUTHENTICATED_SESSION
```

**Response:**

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
```

The response body contained:

```html
<h1>My Account</h1>

<p>Your username is: au</p>

<p>Your email is:
    <span id="user-email">au@normal-user.net</span>
</p>
```

The navigation section also contained:

```html
<a href="/logout">Log out</a>
```

These observations confirmed that the account page was accessible after authentication.

**Final credentials identified:**

```text
Username: au
Password: monitor
```

The lab displayed the solved status.

## 7. Attack Flow

The complete attack followed this sequence:

1. Capture the login request.
2. Submit an invalid username and observe the error response.
3. Replace the username while keeping the password unchanged.
4. Compare response messages to identify valid usernames.
5. Automate username enumeration using a candidate wordlist.
6. Keep the identified username fixed.
7. Replace the password with candidate values from a password wordlist.
8. Identify a response that differs from the failed-login behavior.
9. Follow the redirect and verify access to the authenticated account page.

## 8. Why the Vulnerability Exists

The primary issue is that the application reveals whether an account exists through different authentication error messages.

Instead of returning a generic authentication failure, it distinguishes between:

- An unknown username.
- An existing username with an incorrect password.

This information disclosure makes targeted password attacks easier.

The weak or predictable password and insufficient protection against repeated password attempts further contribute to the account compromise.

## 9. Impact

An attacker may:

- Enumerate valid user accounts.
- Build a list of existing usernames.
- Perform targeted password-guessing attacks.
- Gain unauthorized access to user accounts when passwords are weak or predictable.
- Access account-specific information and functionality.
- Potentially perform further actions according to the privileges of the compromised account.

The severity of the combined attack depends on password strength, account protections, accessible account data, and the privileges of compromised users.

## 10. Remediation

**1. Use generic authentication error messages**

Return the same message for invalid usernames and incorrect passwords.

For example:

```text
Invalid username or password.
```

**2. Apply rate limiting**

Limit repeated authentication attempts based on appropriate signals such as account, source, and session.

**3. Implement intelligent brute-force protection**

Use progressive delays, risk-based challenges, and appropriate account protection mechanisms.

Avoid relying exclusively on permanent account lockouts, as they can be abused for denial of service.

**4. Enforce strong password policies**

Encourage unique passwords and block commonly used or compromised passwords.

**5. Implement Multi-Factor Authentication**

MFA adds another authentication layer, making account compromise harder even when a password is discovered.

**6. Avoid timing-based username enumeration**

Authentication processing should avoid significant timing differences that reveal whether an account exists.

## 11. Key Learning Points

- Different authentication error messages can create a username enumeration vulnerability.
- HTTP status codes alone are not always sufficient to distinguish authentication outcomes.
- Response body comparison is important when investigating authentication behavior.
- Burp Intruder's Grep-Match identifies responses containing specified expressions.
- Burp's Grep-Extract can extract interesting response content into result columns.
- Caido Automate Extractors can identify and extract response content into custom result columns.
- Caido HTTPQL can filter recorded requests and responses by content.
- A valid username can be identified without knowing its password.
- Once a valid username is known, targeted password testing becomes possible.
- A redirect is an important success indicator, but authenticated resource access should be verified.
- Always inspect session-cookie behavior after authentication.

## 12. References

- [PortSwigger Web Security Academy — Username enumeration via different responses](https://portswigger.net/web-security/authentication/password-based/lab-username-enumeration-via-different-responses)
- [PortSwigger Documentation — Enumerating usernames](https://portswigger.net/burp/documentation/desktop/testing-workflow/vulnerabilities/authentication-mechanisms/enumerating-usernames)
- [Burp Suite Documentation — Intruder attack settings](https://portswigger.net/burp/documentation/desktop/tools/intruder/configure-attack/settings)
- [Caido Documentation — Automate Extractors](https://docs.caido.io/app/guides/automate_extractors)
- [Caido Documentation — Sending Payloads from a Wordlist](https://docs.caido.io/app/guides/automate_wordlists)
- [Caido Documentation — HTTPQL](https://docs.caido.io/app/reference/httpql.html)
