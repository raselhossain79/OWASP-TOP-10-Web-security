# Lab: Username Enumeration via Response Timing

**Difficulty:** Practitioner  
**Category:** Authentication — Username Enumeration  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates username enumeration through response-time differences during authentication.

The application returns a generic error message for both valid and invalid usernames:

```text
Invalid username or password.
```

Therefore, traditional username enumeration through different error messages or HTTP status codes is not possible.

However, the application introduces a timing side-channel:

- Invalid usernames are rejected relatively quickly.
- Valid usernames trigger additional password-processing operations.
- The processing time increases depending on the length of the supplied password.

The lab also implements IP-based brute-force protection. However, the application trusts the client-controlled `X-Forwarded-For` header when identifying the request source, allowing the rate-limit protection to be bypassed by changing its value.

**Lab objective:**
1. Identify a valid username using response-time differences.
2. Brute-force the corresponding password.
3. Log in and access the user's account page.

## 2. Initial Investigation

Started by submitting invalid credentials through the login form while capturing the request using Burp Suite.

The intercepted request was:

```http
POST /login HTTP/1.1
Host: LAB-HOST
Content-Type: application/x-www-form-urlencoded

username=aaaaaaaa&password=aaaaaaaa
```

Sent the request to Burp Repeater to inspect the response.

The application returned:

```http
HTTP/1.1 200 OK
```

Response body:

```text
Invalid username or password.
```

The same generic error message was returned regardless of whether the supplied username was valid or invalid.

This suggested that response content and status code were not sufficient to distinguish valid usernames.

The next step was to investigate response timing.

## 3. Timing-Based Username Enumeration

### 3.1 Understanding the Timing Difference

The application handles valid and invalid usernames differently during authentication.

**Invalid username:**

1. The application searches for the supplied username.
2. No matching account is found.
3. Authentication is rejected without performing the normal password verification process.

**Valid username:**

1. The application searches for the supplied username.
2. A matching account is found.
3. The application performs password verification.
4. Authentication is rejected if the password is incorrect.

The additional password-processing operation creates a measurable timing difference.

### 3.2 Baseline Timing Comparison

Used the known lab account `wiener` to establish a baseline.

The following tests were performed:

| Username | Password | Recorded response time |
|---|---|---:|
| wiener | Short password | 1773 ms |
| wiener | Short password | 1974 ms |
| wiener | Short password | 1921 ms |
| Invalid username | Short password | 890 ms |
| Invalid username | Short password | 888 ms |

The valid username consistently took longer to process than the invalid username.

This confirmed that response timing could be used as an enumeration oracle.

### 3.3 Why Use a Long Password?

A password approximately 100 characters long was used during username enumeration.

The purpose was to amplify the timing difference between valid and invalid usernames.

For this lab's implementation, password-processing time increases with the length of the supplied password when a valid username is provided.

Example:

```http
username=ap&password=a
```

Compared with:

```http
username=ap&password=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
```

The longer password causes additional processing in the lab's authentication flow.

For invalid usernames, the application skips the corresponding password-verification path.

Therefore, using the same long password for every candidate username makes the timing difference easier to observe.

**Important:** This is specific to the lab's implementation. Password verification does not universally become proportionally slower as password length increases. For example, bcrypt's computational cost is primarily controlled by its configured work factor.

## 4. Bypassing IP-Based Brute-Force Protection

After sending several incorrect login attempts, the application started returning:

```text
You have made too many incorrect login attempts.
Please try again in 30 minute(s).
```

This indicated that IP-based brute-force protection had been triggered.

### 4.1 Identifying the X-Forwarded-For Header

The lab hint suggested that the application supported the `X-Forwarded-For` header.

This header is commonly used by reverse proxies and load balancers to communicate the original client's IP address to backend applications.

Example:

```http
X-Forwarded-For: 203.0.113.25
```

However, the application trusted the supplied header value when identifying the request source for rate limiting.

Added the following header to the login request:

```http
X-Forwarded-For: 1
```

After sending the request, the previous lockout message disappeared.

### 4.2 Changing the Header Value

During subsequent requests, the header value was changed:

```http
X-Forwarded-For: 1
```

```http
X-Forwarded-For: 2
```

```http
X-Forwarded-For: 3
```

The application treated these different values as separate rate-limit identities.

This allowed further login attempts without triggering the same rate-limit restriction.

**Important observation:**

The values `1`, `2`, and `3` are not conventional IPv4 addresses. They worked because this lab's implementation trusted the supplied values without properly validating them as client IP addresses.

In real applications, `X-Forwarded-For` should only be trusted when it is supplied and correctly processed through configured trusted proxies.

## 5. Username Enumeration Using Burp Intruder

Once the rate-limit protection was bypassed, Burp Intruder was used to automate username enumeration.

### 5.1 Preparing the Request

The request was configured with:

```http
POST /login HTTP/2
Host: LAB-HOST
X-Forwarded-For: 1
Content-Type: application/x-www-form-urlencoded
```

Request body:

```http
username=aaaaaaaa&password=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
```

A long password was kept constant throughout the attack.

### 5.2 Configuring Payload Positions

Selected **Pitchfork** as the attack type.

Two payload positions were configured:

**Position 1 — X-Forwarded-For**

```http
X-Forwarded-For: §1§
```

**Position 2 — Username**

```http
username=§aaaaaaaa§&password=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
```

The password was intentionally left outside the payload positions.

### 5.3 Configuring Payloads

**Payload position 1:**

- Payload type: Numbers
- Start: 1
- End: 101
- Step: 1
- Maximum fraction digits: 0

**Payload position 2:**

- Payload type: Simple List
- Source: PortSwigger candidate usernames wordlist
- Number of entries: 101

Pitchfork paired the two payload lists by index.

For example:

| Request | X-Forwarded-For | Username |
|---|---:|---|
| 1 | 1 | Candidate 1 |
| 2 | 2 | Candidate 2 |
| 3 | 3 | Candidate 3 |
| 4 | 4 | Candidate 4 |

This allowed each username to be tested using a different rate-limit identity.

### 5.4 Analyzing the Results

After the attack completed, response-time information was examined.

The following observations were made:

- Most candidate usernames returned responses within approximately 100–500 ms.
- One candidate, `ap`, returned a response in approximately 1085 ms.

This was a significant timing difference compared with the majority of the other requests.

The username `ap` was therefore identified as a suspicious candidate.

Repeated testing is important here because network latency and server load can introduce timing variations. A single unusually slow response should not be treated as sufficient proof of a valid username.

The candidate was subsequently confirmed through successful authentication.

## 6. Password Brute-Force

After identifying the likely valid username, the next step was to discover its password.

The username was fixed:

```http
username=ap
```

The request was modified to include two payload positions.

**Position 1 — X-Forwarded-For**

```http
X-Forwarded-For: §1§
```

**Position 2 — Password**

```http
username=ap&password=§password§
```

### 6.1 Payload Configuration

**Payload position 1:**

- Payload type: Numbers
- Start: 1
- End: 101
- Step: 1

**Payload position 2:**

- Payload type: Simple List
- Source: PortSwigger candidate passwords wordlist

Selected Pitchfork again so that each password attempt was paired with a different header value.

### 6.2 Identifying the Correct Password

After completing the attack, the response results were examined.

Most incorrect password attempts returned:

```http
HTTP/2 200 OK
```

One response returned:

```http
HTTP/2 302 Found
```

The corresponding request contained:

```http
username=ap&password=daniel
```

The `302` response indicated that the application was redirecting after successful authentication.

The credentials were then tested manually:

```text
Username: ap
Password: daniel
```

Successfully logged in and accessed the user's account page.

The lab was solved.

## 7. Attack Flow

The complete attack followed this sequence:

1. Capture a login request using Burp Proxy.
2. Send the request to Repeater and establish baseline response times.
3. Compare valid and invalid username timing.
4. Trigger the IP-based brute-force protection.
5. Identify and manipulate the `X-Forwarded-For` header.
6. Use Burp Intruder with Pitchfork to enumerate candidate usernames.
7. Identify `ap` through its significantly longer response time.
8. Fix the username and brute-force the password using the candidate password list.
9. Identify `daniel` through the successful login redirect.
10. Log in and verify access to the account page.

## 8. Source and Observable Behavior

| Component | Role |
|---|---|
| `username` parameter | Input used to identify an account |
| `password` parameter | Input used during password verification |
| Authentication processing | Produces timing differences between valid and invalid usernames |
| `X-Forwarded-For` header | Used by the vulnerable rate-limiting implementation to identify request sources |
| Response time | Observable side-channel for username enumeration |
| HTTP 302 redirect | Observable indication of successful authentication in this lab |

## 9. Root Cause Analysis

Two separate weaknesses contributed to the successful attack.

**1. Timing-based information disclosure**

The authentication process performed different amounts of work depending on whether the supplied username existed.

This created a measurable response-time difference that exposed account validity.

The application did not sufficiently normalize the authentication processing path to prevent username enumeration.

**2. Trusting an unvalidated forwarding header**

The rate-limiting mechanism relied on client-controlled `X-Forwarded-For` values without establishing that they came from a trusted proxy.

Consequently, changing the header value allowed the attacker to obtain new rate-limit identities and continue automated login attempts.

Together, these weaknesses enabled username enumeration followed by password brute-forcing.

## 10. Impact

An attacker could potentially:

- Identify registered usernames without receiving different error messages.
- Bypass weak IP-based brute-force protection through header manipulation.
- Automate password guessing against identified accounts.
- Gain unauthorized access to user accounts when weak or guessable passwords are used.

The actual impact depends on account sensitivity, password strength, and the effectiveness of additional authentication protections.

## 11. Remediation

**1. Prevent Timing-Based Username Enumeration**

Ensure that authentication failures follow a sufficiently consistent processing path for both existing and non-existing accounts.

Avoid unnecessarily distinguishable processing behavior.

**2. Secure Password Verification**

Use an appropriate password-hashing algorithm with a suitable work factor. Avoid relying on user-controlled input length to determine security-sensitive processing behavior.

**3. Implement Trusted Proxy Validation**

Do not directly trust arbitrary client-supplied `X-Forwarded-For` values.

Only process forwarding information from explicitly configured trusted proxies. Ensure that the reverse proxy removes or overwrites untrusted incoming forwarding headers.

**4. Implement Strong Rate Limiting**

Use server-side rate-limiting controls that cannot be bypassed simply by changing an HTTP header.

Consider progressive delays, account-level protections, and additional abuse detection.

Avoid relying exclusively on account lockouts, as these can introduce denial-of-service risks.

**5. Implement Additional Authentication Protections**

Consider MFA, monitoring of suspicious login behavior, and appropriate password policies.

## 12. Real-World Testing Methodology

During an authorized penetration test or bug bounty engagement, use the following investigation order:

1. Inspect login responses for different error messages, response bodies, status codes, and redirects.
2. Compare valid and invalid authentication attempts where authorized test accounts are available.
3. Investigate response timing when traditional enumeration methods reveal nothing.
4. Repeat measurements to distinguish real processing differences from network noise.
5. Examine rate-limiting behavior and determine whether it relies on client-controlled forwarding headers.
6. Verify whether changing forwarding headers actually changes the application's rate-limit identity.
7. Assess password-guessing protections without causing disruption to legitimate users.
8. Document evidence and demonstrate the security impact using authorized accounts.

**Important:** Timing measurements should be performed carefully. Network latency, concurrent requests, server load, and proxy behavior can produce misleading results.

A timing anomaly alone is not sufficient evidence of username enumeration. Reproducibility and independent verification are essential.

## 13. Key Learning Points

- Username enumeration does not always require different error messages or HTTP status codes.
- Response timing can act as a side-channel that reveals account validity.
- A long password can amplify timing differences in applications whose password-processing behavior depends on input length.
- A constant password across candidate usernames helps isolate the username-dependent timing difference.
- `X-Forwarded-For` is a legitimate proxy-related HTTP header, not inherently a security vulnerability.
- Trusting unvalidated forwarding headers can undermine IP-based rate limiting.
- Burp Intruder's Pitchfork attack is useful when multiple payload positions must change together by index.
- A `302` response can indicate successful authentication, but should be verified through the resulting authenticated session.
- Repeated testing is essential when investigating timing-based vulnerabilities.

**Final Result:**

```text
Valid Username: ap
Valid Password: daniel
Authentication: Successful
Lab Status: Solved
```
