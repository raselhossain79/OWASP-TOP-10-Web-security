# Real Engagement: CSRF PoC Hosting, Delivery & Verification Workflow

## 1. Prepare Two Controlled Accounts

During an authorized security assessment, use two accounts under your control.

- **Account A (Victim/Test Account):** The account that will be used to test the CSRF attack.
- **Account B (Attacker-Controlled Account):** The account used to provide controlled test data, such as an email address for the email-change functionality.

The purpose of using two accounts is to safely demonstrate whether an attacker can trigger an unauthorized state change in another authenticated account.

Never use another real user's account without explicit authorization.

---

## 2. Identify the Vulnerable Request

Log in using Account A and identify sensitive functionality.

Example:

```http
POST /my-account/change-email HTTP/1.1
```

Intercept the request using Caido or Burp Suite and investigate:

- Endpoint and HTTP method.
- Request parameters and CSRF token.
- Token validation behavior.
- Alternative HTTP methods.
- Authentication cookie requirements.
- SameSite cookie configuration.

Use Repeater to test modified requests and investigate server-side behavior.

---

## 3. Build the CSRF PoC

Use Caido's CSRF PoC Generator or manually create an HTML proof of concept.

Example:

```html
<!DOCTYPE html>
<html>
<body>

<form action="https://target.example/my-account/change-email"
      method="GET">

    <input type="hidden"
           name="email"
           value="attacker-controlled@email.com">

</form>

<script>
    document.forms[0].submit();
</script>

</body>
</html>
```

Modify the target endpoint, HTTP method, and parameters according to the identified vulnerability.

---

## 4. Host the PoC

### Option A: Local HTTP Server

Create a directory and HTML file on Kali Linux:

```bash
mkdir csrf-poc
cd csrf-poc
nano index.html
```

Paste the PoC HTML and save the file.

Start a local HTTP server:

```bash
python3 -m http.server 8000 --bind 127.0.0.1
```

Open the following URL in your browser:

```text
http://127.0.0.1:8000/
```

This method is suitable for testing the PoC in your own browser.

### Option B: Public Hosting

For remote reviewers or authorized external testing, use a hosting service under your control.

Examples:

- GitHub Pages
- Cloudflare Pages
- Your own web server or domain

After deployment, you will receive a publicly accessible URL.

Example:

```text
https://example-pages.dev/csrf-poc/
```

The PoC should be served from an origin separate from the target application.

---

## 5. Deliver the PoC to the Test Browser

This is the most important part of browser-based CSRF verification.

1. Open Browser Profile A and log in to the target application using Account A.
2. Keep Account A's authenticated session active.
3. Open the hosted PoC URL in the same browser profile.
4. Allow the PoC to submit automatically.
5. Inspect the outgoing request using Browser DevTools Network.

The request is now initiated from the browser context where Account A is authenticated.

**Important:** A successful request in Repeater is not sufficient to establish real-world CSRF exploitability. Browser session behavior, cookie restrictions, and cross-site request handling must also be verified.

---

## 6. Verify the Attack

Open Browser DevTools → Network and inspect the generated request.

Check the following:

- Was the correct target endpoint requested?
- Was the expected HTTP method used?
- Was the request sent without a CSRF token?
- Was Account A's session cookie included, subject to browser cookie policies?
- Did the server accept the request?

Next, refresh Account A's account page and compare the before-and-after account state.

If the application requires email confirmation, check whether the confirmation message arrives in Account B's controlled inbox.

This provides evidence that the attack works through an actual browser session rather than only through a manually constructed request.

---

## 7. Capture Evidence

Collect the following evidence for the final vulnerability report:

1. Original authenticated request.
2. Modified request demonstrating the CSRF weakness.
3. CSRF PoC HTML.
4. Hosted PoC URL, if permitted by the program.
5. Browser Network request and response evidence.
6. Account A's before-and-after state.
7. Relevant cookie and SameSite observations.

After testing, restore Account A's original state whenever possible.

---

## 8. Important Real-World Rules

- Only test within the authorized program scope.
- Use accounts and email addresses that you control.
- Never deliver a PoC to unrelated real users.
- Avoid irreversible account changes or account lockout.
- Follow the program's rules for hosting and sharing PoCs.
- Remove or disable publicly hosted test PoCs after testing when appropriate.

---

## 9. Final Workflow

```text
Identify Sensitive Functionality
            |
            v
Intercept Original Request
            |
            v
Investigate CSRF Validation
            |
            v
Build HTML PoC
            |
            v
Host PoC
            |
            v
Open PoC in Authenticated Account A
            |
            v
Inspect Browser Network Traffic
            |
            v
Verify State Change
            |
            v
Capture Evidence
            |
            v
Restore Test Account State
            |
            v
Submit Vulnerability Report
```

## Key Learning

Repeater helps confirm server-side behavior, but browser-based PoC testing demonstrates whether an attacker-controlled external page can actually trigger an authenticated action in a real browser context.
