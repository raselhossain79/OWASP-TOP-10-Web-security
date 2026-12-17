# Lab: Insecure Direct Object References (IDOR)

**Platform:** PortSwigger Web Security Academy  
**Category:** Broken Access Control  
**Difficulty:** Apprentice  
**Vulnerability:** Insecure Direct Object References (IDOR)  
**Lab Status:** Solved

---

## 1. Vulnerability Overview

This lab demonstrates an Insecure Direct Object Reference (IDOR) vulnerability caused by missing server-side authorization checks when accessing chat transcripts.

The application stores user chat logs as files on the server and retrieves them through static URLs. Each transcript is identified by a filename containing a numeric identifier.

An authenticated user can access their own transcript through an endpoint similar to:

```http
GET /download-transcript/3.txt HTTP/1.1
```

However, the application does not properly verify whether the requested transcript belongs to the currently authenticated user.

By modifying the filename from `3.txt` to `1.txt`, it was possible to retrieve another user's chat transcript.

The exposed transcript contained a password confirmation conversation. Using the recovered credential, I successfully logged in to Carlos's account and completed the lab.

**Root Cause:** The application relies on a client-controlled object reference without enforcing object-level authorization on the server.

## 2. Initial Application Reconnaissance

After opening the lab, I explored the application's available functionality.

The application exposed three relevant navigation options:

- Home
- My account
- Live chat

I opened the Live chat feature to investigate how chat messages and conversation histories were handled.

### 2.1 Inspecting the Chat Endpoint

I intercepted the request using Caido:

**Request:**

```http
GET /chat HTTP/1.1
Host: <LAB_HOST>
Cookie: session=<SESSION_COOKIE>
```

**Response:**

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
```

While inspecting the HTML response, I found the following relevant elements:

```html
<form id="chatForm"
      action="wss://<LAB_HOST>/chat">

    <textarea id="message-box"
              name="message">
    </textarea>

    <button type="submit">
        Send
    </button>
</form>
```

More importantly, the application included two JavaScript files:

```html
<script src="/resources/js/chat.js"></script>

<script src="/resources/js/viewTranscript.js"></script>

<script>
    viewTranscript('/download-transcript')
</script>
```

### Investigation Insight

The `viewTranscript()` function indicated that the application had a dedicated mechanism for retrieving previous chat conversations.

This provided a useful starting point for investigating how transcript files were accessed.

Rather than immediately guessing filenames, I first used the application's intended functionality to identify the legitimate transcript retrieval endpoint.

## 3. Source & Sink Identification

The vulnerability involved a user-controlled file reference passed to a transcript retrieval endpoint.

### Source: User-Controlled Object Reference

The filename in the request URL:

```http
GET /download-transcript/3.txt
```

The numeric identifier (`3`) identifies the requested transcript file.

### Sink: Transcript Retrieval Endpoint

```text
/download-transcript/{filename}
```

The server processes the requested filename and returns the corresponding chat transcript.

### Security Observation

The server appeared to trust the requested filename without properly checking whether the authenticated user was authorized to access that particular transcript.

This created an opportunity to access other users' chat logs by changing the object reference.

## 4. Identifying the Transcript File

I used the application's View Transcript functionality to retrieve my own chat history.

**Request:**

```http
GET /download-transcript/3.txt HTTP/1.1
Host: <LAB_HOST>
Cookie: session=<SESSION_COOKIE>
```

**Response:**

```http
HTTP/1.1 200 OK
Content-Type: text/plain; charset=utf-8
Content-Disposition: attachment; filename="3.txt"
```

Response body:

```text
CONNECTED: -- Now chatting with Hal Pline --

You: test

Hal Pline: Why'd you ask?
```

### Findings

The response revealed several important details:

1. Chat transcripts were accessible through a dedicated HTTP endpoint.
2. Transcript files used numeric filenames.
3. The server returned the requested file directly.
4. The transcript retrieval mechanism exposed a potentially predictable object reference.

The filename `3.txt` became the baseline for further authorization testing.

## 5. Testing for IDOR

After identifying the transcript retrieval mechanism, I tested whether changing the filename would allow access to another user's conversation.

### Step 1: Capture the Original Request

I sent the original transcript request to Caido Repeater:

```http
GET /download-transcript/3.txt HTTP/1.1
Host: <LAB_HOST>
Cookie: session=<SESSION_COOKIE>
```

### Step 2: Modify the Object Reference

I changed the requested filename from `3.txt` to `1.txt`.

Modified request:

```http
GET /download-transcript/1.txt HTTP/1.1
Host: <LAB_HOST>
Cookie: session=<SESSION_COOKIE>
```

The session remained unchanged. Only the filename was modified.

### Step 3: Analyze the Response

The server returned:

```http
HTTP/1.1 200 OK
Content-Type: text/plain; charset=utf-8
Content-Disposition: attachment; filename="1.txt"
```

Unlike the original transcript, this response contained a longer conversation.

**Retrieved transcript (sensitive credential redacted):**

```text
CONNECTED: -- Now chatting with Hal Pline --

You: Hi Hal, I think I've forgotten my password and need confirmation that I've got the right one

Hal Pline: Sure, no problem, you seem like a nice guy. Just tell me your password and I'll confirm whether it's correct or not.

You: Wow you're so nice, thanks. I've heard from other people that you can be a right ****

Hal Pline: Takes one to know one

You: Ok so my password is [REDACTED]. Is that right?

Hal Pline: Yes it is!

You: Ok thanks, bye!

Hal Pline: Do one!
```

### Step 4: Identify the Information Disclosure

The retrieved transcript contained a conversation in which a user shared their password and received confirmation that it was correct.

This demonstrated that I could access a transcript other than the one initially retrieved through the application's normal interface.

The exposed credential could potentially be used to access the corresponding user's account.

**Important finding:** The server returned another user's sensitive chat history without enforcing proper ownership or authorization checks.

## 6. Exploitation: Account Takeover

After identifying the exposed credential, I used it to test whether it could provide access to the target account.

### Step 1: Extract the Credential

I extracted the password from the retrieved conversation.

The actual password is intentionally redacted from this public writeup.

### Step 2: Attempt Authentication

I navigated to the login page and used the recovered credential to authenticate as Carlos.

### Step 3: Verify Access

Authentication succeeded, and I gained access to Carlos's account.

The lab displayed the success notification:

```text
Congratulations, you solved the lab!
```

**Final Result:** Successful account access using a credential disclosed through an unauthorized chat transcript.

## 7. Attack Flow

The complete exploitation chain was:

```text
Open Live Chat
      |
      v
Inspect /chat Endpoint
      |
      v
Discover viewTranscript()
      |
      v
Identify /download-transcript/{filename}
      |
      v
Retrieve Own Transcript (3.txt)
      |
      v
Modify Filename (1.txt)
      |
      v
Access Another User's Transcript
      |
      v
Discover Exposed Password
      |
      v
Authenticate as Carlos
      |
      v
Account Access Confirmed
      |
      v
Lab Solved
```

## 8. Vulnerable Code Analysis

The lab does not expose the actual server-side implementation, so the following is a conceptual illustration of the underlying authorization failure, not the application's verified source code.

### Vulnerable Implementation (Conceptual)

```javascript
app.get('/download-transcript/:filename', (req, res) => {

    const filename = req.params.filename;

    const filepath = `/chat-logs/${filename}`;

    res.sendFile(filepath);
});
```

The problem is that the application retrieves the requested file without verifying whether it belongs to the authenticated user.

An authenticated session alone does not establish authorization to access every user's transcript.

### Secure Implementation (Conceptual)

```javascript
app.get('/download-transcript/:filename', async (req, res) => {

    const filename = req.params.filename;

    const transcript = await findTranscript(filename);

    if (!transcript) {
        return res.sendStatus(404);
    }

    if (transcript.ownerId !== req.user.id) {
        return res.sendStatus(403);
    }

    return res.sendFile(transcript.filePath);
});
```

The secure implementation checks the transcript's ownership before returning its contents.

In production, file path validation and safe file handling must also be implemented to prevent path traversal and other file-access vulnerabilities.

## 9. Real-World Testing Methodology

This lab demonstrates a useful testing pattern for applications that expose downloadable files, messages, documents, or conversation histories.

### 9.1 Identify Object References

Look for endpoints involving:

- Chat transcripts
- User documents
- Invoice downloads
- Private messages
- Uploaded files
- Support tickets
- Exported reports

Examples:

```text
/download/123.pdf
/files/456
/messages/789
/chat-history/12.txt
```

These are investigation targets, not automatic evidence of vulnerabilities.

### 9.2 Establish a Baseline

First, access an object that legitimately belongs to your test account.

Record:

- Request URL
- HTTP method
- Authentication context
- Object identifier
- Response status
- Response body

### 9.3 Manipulate the Object Reference

Change only the object identifier while keeping the authenticated session unchanged.

For example:

```http
GET /download/123.pdf
```

Change to:

```http
GET /download/124.pdf
```

Check whether the application returns an object that belongs to another user.

### 9.4 Verify Authorization Boundaries

A successful response does not automatically prove IDOR.

Inspect the returned content and establish whether the object actually belongs to another user.

Where possible, use two controlled test accounts:

- Account A: Access its own object.
- Account B: Create a separate object.
- Account A: Attempt to access Account B's object.

This provides stronger evidence of a broken authorization boundary.

### 9.5 Evaluate Impact

Determine what the exposed object contains.

For example:

- Personal information
- Private messages
- Authentication credentials
- Financial information
- Internal business documents

Then determine whether the exposed information creates further security consequences.

Only perform credential-based account access testing where explicitly authorized and within the engagement scope.

## 10. Impact

Depending on the sensitivity of exposed chat transcripts, this vulnerability could result in:

**Sensitive Information Disclosure:** Unauthorized users may access private conversations and personal information.

**Credential Exposure:** Users may accidentally share passwords, API keys, recovery codes, or other authentication secrets in conversations.

**Account Takeover:** Exposed credentials may allow an attacker to authenticate as another user, provided those credentials remain valid and other authentication controls do not prevent access.

**Privacy Violation:** Private communications between users and support personnel may become accessible to unauthorized parties.

**Business Impact:** Internal discussions, customer information, and confidential business communications could be exposed.

In this lab, the impact was verified by recovering a password from another user's transcript and successfully accessing Carlos's account.

## 11. Remediation

### 11.1 Enforce Server-Side Object-Level Authorization

Every request for a transcript must verify that the authenticated user is authorized to access the requested resource.

Never rely solely on a filename or object identifier supplied by the client.

### 11.2 Validate Object Ownership

Associate every transcript with its actual owner.

Before returning a file, verify:

```text
Requested transcript owner == Authenticated user
```

### 11.3 Avoid Exposing Predictable File References

Use opaque identifiers where appropriate.

However, UUIDs or random filenames are not substitutes for authorization checks.

An unguessable URL must never be treated as the only access-control mechanism.

### 11.4 Protect Sensitive Data

Avoid storing passwords, authentication secrets, and recovery credentials in chat transcripts.

Sensitive information should be protected through appropriate data-handling and retention controls.

### 11.5 Implement Proper File Access Controls

Store files outside publicly accessible directories and retrieve them through an application-controlled authorization layer.

Ensure that user-controlled filenames cannot escape the intended storage directory.

## 12. Key Learning Points

1. IDOR vulnerabilities occur when an application fails to enforce authorization for individual objects.
2. Static file URLs can expose sensitive data when ownership checks are missing.
3. Predictable filenames make object enumeration easier, but predictability alone is not the vulnerability.
4. A successful HTTP 200 response must be followed by content and ownership verification.
5. The same authenticated session can sometimes access resources belonging to other users when authorization is improperly implemented.
6. Sensitive information disclosure can become a more serious vulnerability when exposed data enables further attacks.
7. A single IDOR can lead to account takeover when exposed objects contain valid credentials.

---

## Final Takeaway

This lab demonstrates how a seemingly simple transcript download feature can introduce a serious access-control vulnerability.

The important part of the investigation was not simply changing `3.txt` to `1.txt`. It was identifying the transcript retrieval mechanism, establishing a legitimate baseline, testing the object reference while retaining the same session, inspecting the returned content, and verifying the resulting security impact.

**The key lesson: Authentication identifies the user, but authorization determines which resources that user is allowed to access.**
