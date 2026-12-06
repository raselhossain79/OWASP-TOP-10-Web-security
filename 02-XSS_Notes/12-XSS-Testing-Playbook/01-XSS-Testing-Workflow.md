# 01 — XSS Testing Workflow (End-to-End)

> A practical workflow for authorized web application and API security testing. The goal is not to fire every payload; it is to identify attacker-controlled data, understand its final execution context, and prove impact with the smallest safe PoC.

## 0. Scope and safety first

Before testing, confirm:

- The exact domains, subdomains, applications, API hosts, and environments in scope.
- Whether authenticated testing, stored input, blind callbacks, automated scanning, and rate-limited fuzzing are permitted.
- Whether there are restrictions on automated tools, request volume, file uploads, account creation, or third-party callback services.
- Which test accounts and roles may be used.

Use a lab or an explicitly authorized target. Do not test real users, collect credentials, read private records, or perform destructive actions to prove XSS.

## 1. Map the application before testing payloads

Browse the application normally and build a small map of its functionality. Look for user-controlled data entering through:

| Input location | Examples | Notes |
|---|---|---|
| Query parameters | `?q=test`, `?return=/home` | Common reflected and DOM sources |
| URL path | `/search/test`, `/profile/name` | Check routing and path-to-template behavior |
| Form bodies | Search, comments, profile fields | GET and POST are both relevant |
| JSON bodies | `{"name":"test"}` | APIs may later render values in a web UI |
| Multipart forms | Upload filename, title, description | Check both file content and filename where allowed |
| HTTP headers | `Referer`, `User-Agent`, custom headers | Often reflected in logs or administrative views |
| Cookies | Preferences, tracking values | Test only if the application uses them in output |
| Browser-only sources | `location.search`, `location.hash`, `postMessage`, storage | These may never reach the server |
| Stored fields | Comments, names, tickets, messages | Find where the value is displayed later and to whom |

Do not assume that every input is reflected in the same response. Follow the data to every page, role, and workflow where it may reappear.

## 2. Capture and understand the request

Use Caido or Burp Proxy to capture the request. Keep an unmodified copy so that every test is reproducible.

Record:

- HTTP method and path.
- Query parameters and request body format.
- Content-Type.
- Authentication cookie or bearer token (store securely; never commit it to Git).
- Response status, Content-Type, redirects, and relevant security headers.
- Whether the request is behind a WAF, API gateway, or CDN.

Replay the original request first. Confirm that the session is authenticated and the response is the expected page—not a login page, generic error, cache page, or WAF challenge.

### 2.1 Inspect CSP and browser execution controls before active payload testing

Treat this as an early reconnaissance step, not as a reason to skip XSS source/sink investigation. CSP is enforced by the browser against the document; it can block some script execution paths, but it does not normally stop the application from reflecting, storing, or passing attacker-controlled data to a DOM sink.

Inspect the response for the **actual document where the tested value is rendered**. For stored XSS, inspect the page and role that later displays the stored value; the policy on the submission endpoint may not be the policy that governs the rendering page.

Record:

- `Content-Security-Policy`: enforced policy.
- `Content-Security-Policy-Report-Only`: violation reporting without enforcement by that policy.
- Whether both are present. If so, the enforced policy still blocks disallowed behavior while Report-Only generates reports.
- Any `<meta http-equiv="Content-Security-Policy" content="...">` policy in the document. Note that meta-delivered CSP has directive limitations and HTTP headers are preferred.
- Whether policies are consistently delivered across the relevant route, response, authenticated view, and render location.

For script-related behavior, review `script-src`, `script-src-elem`, `script-src-attr`, and `default-src` fallback behavior. Record nonce/hash sources, `strict-dynamic`, `unsafe-inline`, `unsafe-eval`, wildcard or scheme sources, and broad trusted hosts. For DOM-based sinks, also inspect Trusted Types controls such as `require-trusted-types-for 'script'` and any declared `trusted-types` policies; do not treat Trusted Types as interchangeable with CSP.

Use Burp/Caido response inspection and browser DevTools Network/Console. Check the final document response after redirects, not just the first request. If multiple enforced CSP policies are present, treat them as cumulative; one policy does not loosen another. A policy observed on one page must not be assumed to apply identically to every page.

Record the result in a small policy note:

| Item | Observation |
|---|---|
| Rendering URL / role | Exact page where the value is rendered |
| Enforced CSP | Full header value, or not observed on this response |
| Report-Only CSP | Full value, or absent |
| Meta CSP | Present / absent, with value if present |
| Effective script directives | Relevant directives and fallbacks |
| Trusted Types | Enforced / not observed / unclear |
| Browser evidence | Console violation, blocked request, or no observed block |

**How this changes the test order:**

1. Inspect CSP early so you know which browser execution restrictions are in force.
2. Continue mapping inputs and tracing source → transformation → context/sink even when CSP is present. CSP does not prove that injection is absent.
3. Once a real candidate reaches an executable context, use a minimal context-matched proof and observe the browser.
4. If the enforced CSP blocks it, identify the exact directive and assess only plausible weaknesses relevant to that injection path. Do not spray generic CSP-bypass payloads before establishing a real injection point.
5. Claim executable XSS only when attacker-controlled JavaScript is demonstrated in the relevant browser context. A reflection, HTML injection, CSP bypass suggestion, or Report-Only violation alone is not that proof.

## 3. Establish reflection with a harmless marker

Start with a unique non-executable marker:

```text
xss-probe-73921
```

Submit it in one parameter at a time. Search for it in:

1. Raw HTTP response body.
2. Response headers, if relevant.
3. Browser View Source.
4. Live DOM Inspector.
5. Other pages where stored data may reappear.

Use a new marker for each input point. A marker appearing in the response proves reflection only—not XSS.

## 4. Identify the exact context

Before choosing a payload, determine where the value is inserted.

| Context | Example output | Main question |
|---|---|---|
| HTML text | `<div>USER</div>` | Is markup parsed, or is the value encoded as text? |
| Quoted attribute | `<input value="USER">` | Can the quote be escaped, or is it encoded? |
| Unquoted attribute | `<input value=USER>` | Does whitespace or another delimiter create a new attribute? |
| JavaScript single-quoted string | `let x = 'USER';` | Can the string boundary be escaped safely in this lab? |
| JavaScript double-quoted string | `let x = "USER";` | Same question for a double-quoted string |
| Template literal | ``let x = `USER`;`` | Is `${...}` interpreted as an expression? |
| JavaScript expression | `doSomething(USER)` | Is the input already in code rather than a string? |
| URL attribute | `<a href="USER">` | Is the value URL-validated and what schemes are allowed? |
| DOM sink | `element.innerHTML = value` | Which source reaches the sink, and what parsing occurs? |

Also identify the insertion mechanism. `innerHTML`, `insertAdjacentHTML`, `document.write`, `textContent`, and framework templating do not behave identically. A script element inserted through `innerHTML`, for example, does not necessarily execute like a script parsed in the original document.

## 5. Probe transformations (File 03)

Test important characters independently rather than sending a large payload immediately:

```text
<  >  "  '  /  (  )  `  &  %  \
```

For each character, record whether it is:

- Passed through unchanged.
- HTML-entity encoded.
- URL-decoded or re-encoded.
- Backslash-escaped.
- Removed.
- Rejected with a validation error.
- Blocked at the edge by a WAF.

Compare the request, raw response, browser DOM, browser Console, and browser behavior. Do not infer the responsible layer from one response alone. In particular, distinguish server-side validation/WAF filtering from a browser-side CSP violation: a CSP block may occur after the document has loaded and does not mean the server removed or rejected the input.

## 6. Select a context-specific PoC (File 02)

Choose only a payload family that matches the context you found:

- HTML text context → harmless element/event-handler candidate.
- Quoted attribute → quote-breakout candidate.
- JavaScript string → matching quote-breakout or template-literal candidate.
- URL attribute → permitted URL-scheme validation test.
- DOM-based flow → test the source and sink relationship in the browser.
- Stored field → submit a unique marker, then inspect every relevant render location.
- Blind XSS → use a harmless callback canary only when OAST is authorized.

Do not run an entire payload catalogue against every parameter. That creates noise and may trigger rate limits without improving understanding.

## 7. Verify in a real browser

A scanner result is a candidate. Verify it by reproducing the exact request and then observing the browser.

Confirm:

- The browser parsed the input in the expected context.
- The intended event or JavaScript actually executed.
- The result is not merely reflected text, a syntax error, or a scanner-only signal.
- The enforced CSP for this exact rendering document is known, and Report-Only is not mistaken for enforcement.
- The browser Console/Network panel shows whether CSP, Trusted Types, sandboxing, or another browser control blocked the candidate.
- If CSP blocks the first candidate, the specific directive and any context-relevant weakness are identified before further bypass testing.
- Attacker-controlled JavaScript actually executes in the relevant browser context; a reflection, DOM insertion, policy warning, or scanner signal alone is insufficient.
- The same result can be reproduced using a clean authorized test session.

For event-handler payloads, note whether interaction is required (click, hover, focus) or whether the event can occur automatically. Browser behavior and insertion method can affect event timing.

### CSP-aware verification decision

```text
Did the actual rendering document have an enforced CSP?
  NO / Report-Only only
    -> Test the context-matched candidate normally; still check other browser controls.
  YES
    -> Test the minimal candidate and inspect the browser's CSP violation details.
       Was execution blocked?
         NO  -> Confirm actual execution and record the policy conditions.
         YES -> Identify the blocking directive and check whether a realistic,
                authorized weakness is relevant to this exact source/sink.
                Bypass demonstrated in browser? -> Confirm execution and document it.
                No bypass demonstrated?         -> Do not claim executable XSS.
```

Do not make CSP bypass a separate payload hunt. It is a targeted validation step tied to an already identified injection path. A CSP misconfiguration without a viable injection point is not, by itself, proof of XSS.

## 8. Investigate stored and blind XSS separately

### Stored XSS

1. Submit a unique marker through the suspected storage function.
2. Identify every page that displays the saved field.
3. Check the same account and, where authorized, a second test role/account.
4. Determine whether the value is encoded, sanitized, or parsed as HTML at each output location.
5. Verify execution only with a harmless PoC.

A scanner cannot always infer where a stored value is later rendered. Application knowledge is often essential.

### Blind XSS

1. Confirm that the program permits external callbacks.
2. Use a dedicated, unique callback identifier for each input point.
3. Send a harmless canary that makes a callback but does not include cookies, tokens, form values, or page contents.
4. Record the callback time, source, and identifier.
5. Do not assume a callback proves script execution: an image or link fetch can also produce an HTTP request. Correlate the callback type and evidence.

## 9. Use automation intelligently

Recommended order:

1. Map the app and identify interesting parameters manually.
2. Run Dalfox against selected URLs or captured requests with a conservative rate.
3. Review each result and reproduce it manually.
4. Use DOM Invader / browser DevTools for complex DOM source-to-sink investigation.
5. Use XSStrike as a second context-aware scanner or for focused fuzzing—not as a replacement for verification.
6. Re-test important candidates with a clean session and preserve request/response evidence.

Before an authenticated scan, confirm that the scanner is actually logged in. A session expiry can make a scan appear clean because every request has silently become a login-page request.

## 10. Triage and report

For each candidate, record:

- Asset, endpoint, HTTP method, and input name.
- Authentication and role required.
- Stored / reflected / DOM / blind classification.
- Exact source and final output context or DOM sink.
- What transformations or filters were observed.
- Minimal reproducible request and harmless PoC.
- Browser and conditions required for execution, including the exact rendering page and user role.
- Enforced CSP / Report-Only status, relevant directives, any blocking evidence, and whether execution was actually demonstrated.
- Realistic impact and prerequisites.
- Screenshots and raw request/response with secrets redacted.
- Recommended fix: context-aware output encoding, safe DOM APIs, or maintained HTML sanitization where rich HTML is required.

Do not claim account takeover, cookie theft, or credential theft merely because `alert(1)` works. State only the impact you safely demonstrated or can justify from the verified application behavior.

## Quick decision path

```text
Confirm scope and capture a normal response
    ↓
Inspect CSP / Trusted Types on the actual rendering document
    ↓
Map inputs and browser-side sources
    ↓
Send a unique marker
    ↓
Does it reach a response or DOM node?
    ├─ No → Check other pages, storage, client-side sources, and request formats
    └─ Yes
         ↓
Identify exact context / sink
         ↓
Probe character transformations
         ↓
Choose one matching payload family
         ↓
Check transformations / validation / WAF behavior
         ↓
Test candidate against the effective CSP
         ↓
If blocked, assess only a context-relevant CSP weakness
         ↓
Verify actual execution in a real browser
         ↓
Document minimal PoC + realistic impact
```

## Core principle

**Source → Transformation → Context / Sink → Browser interpretation → Impact.**

Payload selection comes after context identification—not before it.


## CSP testing references

- MDN, [Content Security Policy (CSP)](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP).
- OWASP Web Security Testing Guide, [Content Security Policy testing](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/02-Configuration_and_Deployment_Management/12-Content_Security_Policy).
