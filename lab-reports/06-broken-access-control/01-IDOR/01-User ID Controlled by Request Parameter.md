# Lab: User ID Controlled by Request Parameter

**Category:** Broken Access Control — OWASP A01:2021  
**Difficulty:** Apprentice  
**Vulnerability Type:** IDOR (Insecure Direct Object Reference)  
**Impact:** Horizontal Privilege Escalation / Unauthorized Access to Sensitive User Data  
**Platform:** PortSwigger Web Security Academy  
**Lab Status:** Solved

---

## 1. Vulnerability Overview

This lab demonstrates a horizontal privilege escalation vulnerability caused by insufficient server-side authorization checks.

The application provides an account page at:

```http
GET /my-account?id=wiener
```

The `id` parameter determines which user's account information is retrieved and displayed.

After authenticating as `wiener`, I discovered that modifying the `id` parameter to another user's identifier allowed me to access that user's account information without changing my authenticated session.

By changing:

```text
id=wiener
```

to:

```text
id=carlos
```

I successfully accessed Carlos's account page and retrieved his API key.

This vulnerability is an example of **IDOR (Insecure Direct Object Reference)**, resulting in horizontal privilege escalation.

## 2. Initial Investigation

### Step 1: Understand the Application

The lab description indicated that the account page might be vulnerable to horizontal privilege escalation.

The provided credentials were:

```text
Username: wiener
Password: peter
```

I logged in using these credentials and navigated to the **My Account** page.

The application displayed my account information.

### Step 2: Capture the Original Request

I opened Burp Suite, intercepted the account page request, and sent it to Repeater for manual testing.

The original request was:

```http
GET /my-account?id=wiener HTTP/1.1
Host: 0a8c00c103893beb82b8dd1a009400d2.web-security-academy.net
Cookie: session=YOUR_SESSION_COOKIE
```

The important parts were:

```text
Endpoint: /my-account

Parameter: id

Current value: wiener

Authentication: session cookie
```

### Step 3: Identify the Potential Attack Surface

I focused on the `id` parameter because it directly referenced a user account.

The request contained two important pieces of information:

**1. Session Cookie**

```http
Cookie: session=YOUR_SESSION_COOKIE
```

The session cookie maintained the authenticated session for the logged-in user, `wiener`.

**2. User ID Parameter**

```text
?id=wiener
```

This parameter appeared to control which user's account information the application returned.

This raised an important security question:

Does the application verify that the authenticated user is authorized to access the account identified by the `id` parameter?

To investigate this, I needed to modify the user identifier while keeping my authentication session unchanged.

## 3. Vulnerability Discovery

### Step 4: Modify the User ID

I sent the original request to Burp Repeater.

Then I changed only the `id` parameter:

**Original:**

```http
GET /my-account?id=wiener HTTP/1.1
```

**Modified:**

```http
GET /my-account?id=carlos HTTP/1.1
```

I kept the original session cookie unchanged.

The modified request was:

```http
GET /my-account?id=carlos HTTP/1.1
Host: 0a8c00c103893beb82b8dd1a009400d2.web-security-academy.net
Cookie: session=YOUR_SESSION_COOKIE
```

The important testing condition was:

- Authenticated user remained `wiener`.
- Requested account changed to `carlos`.
- Session cookie remained unchanged.

This allowed me to determine whether the application enforced authorization independently of the requested user ID.

### Step 5: Send the Modified Request

I sent the modified request from Burp Repeater.

The server returned:

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
```

However, the status code alone was not sufficient to confirm a vulnerability.

I inspected the response body to identify whose account information had actually been returned.

## 4. Response Analysis

The response contained the following HTML:

```html
<h1>My Account</h1>

<div id=account-content>

    <p>Your username is: carlos</p>

    <div>
        Your API Key is: [CARLOS_API_KEY]
    </div>

</div>
```

The important evidence was:

```html
<p>Your username is: carlos</p>

<div>Your API Key is: [CARLOS_API_KEY]</div>
```

This confirmed that the application returned Carlos's account information even though I was authenticated as `wiener`.

### Why This Confirmed the Vulnerability

The application should have verified whether the authenticated user was authorized to access Carlos's account.

Instead, the modified request returned Carlos's sensitive account information.

The following observations established the vulnerability:

| Test Condition | Observation |
|---|---|
| Authenticated user | wiener |
| Requested user | carlos |
| Session cookie | Unchanged |
| HTTP response | 200 OK |
| Returned username | carlos |
| Sensitive information | Carlos's API key |
| Authorization enforcement | Missing or insufficient |

The most important evidence was the mismatch between the authenticated identity and the identity of the account data returned.

## 5. Source and Sink Identification

Understanding where the user-controlled input enters the application and where it influences application behavior helps identify the underlying issue.

**Source — User-Controlled Input**

```text
GET /my-account?id=carlos
```

The `id` query parameter is controlled by the client.

**Sink — Account Data Retrieval and Response**

The application uses the supplied identifier to retrieve account information and display it in the response.

Conceptually:

```text
User-controlled ID
       |
       v
Account lookup
       |
       v
Retrieve user information
       |
       v
Return account details
```

The security problem is that the application does not adequately verify whether the authenticated user is allowed to access the selected account.

*Note: The exact backend implementation was not available in this lab. This describes the behavior observed from the HTTP request and response, not verified source code.*

## 6. Vulnerable Code Analysis

A vulnerable implementation could conceptually look like this:

```javascript
app.get('/my-account', (req, res) => {

    const userId = req.query.id;

    const user = database.getUser(userId);

    res.render('my-account', {
        username: user.username,
        apiKey: user.apiKey
    });

});
```

The application retrieves the account using the client-supplied identifier without checking whether the authenticated user has permission to access that account.

As a result, an attacker can change the requested user ID and access another user's information.

### The Missing Authorization Check

A secure implementation should verify ownership or the appropriate access permission before returning account information.

Conceptually:

```javascript
app.get('/my-account', authenticate, (req, res) => {

    const userId = req.query.id;

    if (userId !== req.user.id) {
        return res.sendStatus(403);
    }

    const user = database.getUser(userId);

    res.render('my-account', {
        username: user.username,
        apiKey: user.apiKey
    });

});
```

In a real application, access should be enforced through a centralized server-side authorization mechanism rather than relying only on a simple identifier comparison.

For applications with legitimate administrative or delegated access, the authorization logic should also account for those permissions.

## 7. Proof of Concept (PoC)

**Authentication:**

```text
Username: wiener
Password: peter
```

**Step 1 — Access the authenticated user's account:**

```http
GET /my-account?id=wiener HTTP/1.1
Cookie: session=YOUR_SESSION_COOKIE
```

**Step 2 — Modify the user identifier:**

```http
GET /my-account?id=carlos HTTP/1.1
Cookie: session=YOUR_SESSION_COOKIE
```

**Step 3 — Observe the response:**

```http
HTTP/1.1 200 OK
```

```html
<p>Your username is: carlos</p>
<div>Your API Key is: [CARLOS_API_KEY]</div>
```

**Result:** Carlos's API key was accessible using the authenticated session of `wiener`.

The API key was submitted through the lab's solution mechanism, and the lab was successfully solved.

## 8. Payload Breakdown

There was no complex payload or encoding required to exploit this vulnerability.

The attack relied on modifying a single user-controlled parameter.

| Component | Purpose |
|---|---|
| `/my-account` | Account information endpoint |
| `id=wiener` | Original account identifier |
| `id=carlos` | Modified account identifier |
| Session cookie | Maintains the authenticated session |
| Unchanged session | Demonstrates that authentication remained as `wiener` |

The key testing technique was changing the requested object identifier without changing the authenticated identity.

## 9. Attack Flow

```text
Authenticate as wiener
        |
        v
Open My Account page
        |
        v
Capture GET /my-account?id=wiener
        |
        v
Send request to Burp Repeater
        |
        v
Identify user-controlled ID parameter
        |
        v
Change id=wiener to id=carlos
        |
        v
Keep session cookie unchanged
        |
        v
Send modified request
        |
        v
Receive HTTP 200 response
        |
        v
Inspect returned account information
        |
        v
Carlos's API key exposed
        |
        v
Submit API key
        |
        v
LAB SOLVED
```

## 10. Impact

Successful exploitation of this vulnerability can allow an authenticated user to access sensitive information belonging to other users.

Potential real-world impacts include:

- Unauthorized exposure of personal account information.
- Disclosure of API keys, tokens, or other sensitive credentials.
- Access to private user records.
- Potential account compromise if exposed credentials provide additional access.
- Privacy violations and possible regulatory consequences.

**Impact depends on the sensitivity of the exposed information and what additional privileges the stolen credentials provide.**

In this lab, the demonstrated impact was unauthorized disclosure of another user's API key.

## 11. Remediation

### 1. Enforce Server-Side Authorization

Always verify whether the authenticated user has permission to access the requested resource.

Never trust a client-supplied user ID as proof of authorization.

### 2. Derive Account Identity from the Authenticated Session

For ordinary self-service account pages, retrieve the current user's identity from the authenticated session rather than relying on a client-controlled account identifier.

For example:

```javascript
const userId = req.user.id;
```

### 3. Apply Object-Level Access Control

Check authorization every time a user requests an individual resource.

This should cover account pages, API endpoints, profile information, documents, and other user-owned objects.

### 4. Use Deny-by-Default Authorization

Requests should be denied unless the application explicitly establishes that the authenticated user has permission to access the requested resource.

### 5. Test with Multiple Accounts

During security testing, use two controlled accounts to verify whether one account can access resources belonging to the other without authorization.

## 12. Key Learning Points

- IDOR can occur when an application uses client-controlled identifiers without proper authorization checks.
- Horizontal privilege escalation involves accessing another user's resources at the same privilege level.
- Authentication and authorization are two different security concepts.
- An authenticated session does not automatically authorize access to every user's data.
- A `200 OK` response does not independently prove a vulnerability; the returned content must be inspected.
- Changing only the object identifier while keeping the session unchanged is an effective manual IDOR testing technique.
- Authorization must be enforced server-side for every protected resource.

## 13. Real-World Engagement Testing Checklist

When testing account-related endpoints during an authorized penetration test or bug bounty engagement:

- [ ] Identify user-controlled identifiers in query parameters, URL paths, headers, and request bodies.
- [ ] Capture a baseline request using your own account.
- [ ] Identify the authenticated identity from the session.
- [ ] Use a second account that you control.
- [ ] Change one object identifier at a time.
- [ ] Keep the original authentication context unchanged.
- [ ] Compare the response with the baseline response.
- [ ] Check for unauthorized access to sensitive information.
- [ ] Test both read and write operations where permitted.
- [ ] Verify whether authorization is enforced consistently across related endpoints.
- [ ] Record reproducible requests, responses, and evidence.
- [ ] Avoid collecting unnecessary personal or sensitive data.

---

**Final Takeaway**

The central lesson from this lab is that the server must not assume a user is authorized to access an object simply because the client supplies its identifier.

A user-controlled ID is only a resource reference. It is never an authorization mechanism.
