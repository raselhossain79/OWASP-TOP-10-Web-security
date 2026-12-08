# 02 — CORS Request, Response and Browser Verification

This file explains how to investigate CORS behavior using Burp Suite or Caido, how to interpret the relevant response headers, and how to confirm the result in a browser.

The key rule is:

> A proxy can show how a server responds to a supplied `Origin`. Only a browser test can demonstrate whether browser JavaScript is allowed to read the cross-origin response under the tested conditions.

## 1. Capture the legitimate request

1. Open the application using a controlled test account.
2. Perform the normal action that retrieves the data of interest.
3. Capture the request in Burp Proxy or Caido.
4. Send a copy to Repeater.
5. Save the unmodified request as the baseline.
6. Record the response status, body, content type, and CORS headers.

Do not remove cookies, authorization headers, CSRF tokens, or application parameters from the baseline until you understand which ones are required. Redact secrets in saved notes and screenshots.

## 2. Test the server's Origin handling

For an initial server-side policy check, add or change only the `Origin` header in the copied request:

```http
Origin: https://attacker.example
```

Use a domain you control or an explicitly authorized test origin. Compare the response with the baseline.

Questions to answer:

- Does the response contain `Access-Control-Allow-Origin`?
- Does the value exactly match the supplied origin?
- Does it return a fixed allowlisted origin instead?
- Does it return `*` or `null`?
- Does it include `Access-Control-Allow-Credentials: true`?
- Does the response body still contain the controlled account's sensitive data?
- Does the `Vary` header account for `Origin` when the policy is dynamic?

Repeat with a second controlled origin only when it helps distinguish a fixed allowlist from broad reflection. Keep each test separate so that the cause of a changed response is clear.

### Important: Repeater does not emulate a browser

Burp Repeater allows you to supply an `Origin` header manually. Browser JavaScript cannot arbitrarily set this forbidden header. Repeater also does not enforce the browser's CORS response-sharing rules or browser cookie policy.

Therefore:

- Repeater can reveal how the server or an intermediary handles different Origin values.
- Repeater can help investigate preflight responses.
- Repeater cannot, by itself, prove that attacker-origin JavaScript can read a victim's response.

Use the result to form a hypothesis, then validate it using a real browser.

## 3. Read the important response headers correctly

| Header | Meaning during testing | Common interpretation error |
|---|---|---|
| `Access-Control-Allow-Origin` | Identifies the origin that may read the response, or `*` for non-credentialed access | Assuming any value shown in Repeater will be accepted by a browser |
| `Access-Control-Allow-Credentials` | The exact value `true` permits credentialed CORS sharing when the other CORS checks pass | Assuming this header sends cookies or proves impact by itself |
| `Access-Control-Allow-Methods` | Lists methods permitted by the preflight response | Treating it as an authorization rule for the API |
| `Access-Control-Allow-Headers` | Lists request headers permitted by preflight | Assuming all custom headers require preflight or that a permitted header grants access |
| `Access-Control-Expose-Headers` | Makes selected response headers readable to JavaScript | Confusing access to a response header with access to the response body |
| `Access-Control-Max-Age` | Indicates how long a successful preflight permission may be cached | Assuming every repeat test will necessarily issue a new OPTIONS request |
| `Vary: Origin` | Tells compliant caches that the response can vary based on Origin | Assuming its presence alone proves the CDN cache key is configured correctly |

### Credentialed and non-credentialed access

For a credentialed cross-origin Fetch request, the browser code typically needs:

```javascript
fetch("https://target.example/api/account", {
    method: "GET",
    credentials: "include"
});
```

For `XMLHttpRequest`, the corresponding setting is:

```javascript
xhr.withCredentials = true;
```

These settings request that credentials be included where browser policy permits. They do not override cookie attributes or browser privacy restrictions.

For a credentialed response to be shared with JavaScript, the target response generally needs:

```http
Access-Control-Allow-Origin: https://attacker.example
Access-Control-Allow-Credentials: true
```

The allowed origin must be a specific origin, not `*`. The browser does not accept `Access-Control-Allow-Origin: *` for a request whose credentials mode is `include`.

Additional conditions still matter:

- The browser must have a relevant session cookie or other applicable credentials.
- Cookie attributes such as `SameSite` and `Secure` must permit the cookie in the tested context.
- Browser third-party-cookie restrictions may prevent the cookie from being sent.
- The endpoint must return data that is actually sensitive to the victim.

### Origin matching

An origin is based on scheme, host, and port. For example, these are different origins:

```text
https://app.example
http://app.example
https://app.example:8443
https://sub.app.example
```

A path is not part of an origin. A robust allowlist compares parsed origins exactly rather than using unsafe substring or suffix checks. Detailed bypass patterns belong in the CORS Notes Series; this Playbook focuses on verifying the behavior observed on a target.

## 4. Understand simple requests and preflight

Not every cross-origin request starts with an OPTIONS request.

### Simple request path

A request that meets the browser's CORS-safelisted method/header/content-type conditions may be sent directly. The browser then checks the response's CORS headers to decide whether the calling JavaScript can read it.

This means a simple request can reach the server even when the browser later blocks the response from JavaScript. This is one reason CORS should not be treated as a general CSRF defence.

### Preflight path

A request that is not CORS-safelisted may trigger an OPTIONS preflight first. The browser asks whether the intended origin, method, and request headers are permitted.

Example shape of a preflight request:

```http
OPTIONS /api/resource HTTP/1.1
Host: target.example
Origin: https://attacker.example
Access-Control-Request-Method: PUT
Access-Control-Request-Headers: content-type, x-client-version
```

The example method and headers are illustrative. In a real test, use the method and headers from the captured legitimate request.

A simplified preflight response may look like:

```http
HTTP/1.1 204 No Content
Access-Control-Allow-Origin: https://attacker.example
Access-Control-Allow-Methods: PUT
Access-Control-Allow-Headers: content-type, x-client-version
Access-Control-Allow-Credentials: true
Vary: Origin
```

Check whether the response permits the requested method and all non-safelisted request headers. The browser can block the actual non-simple request if preflight fails.

Important distinctions:

- A preflight request is an OPTIONS permission check; it is not the actual business operation.
- Browsers do not normally include the cross-origin session credentials in the preflight request itself. The preflight response must nevertheless satisfy the CORS requirements for a later credentialed request.
- `Access-Control-Max-Age` can affect the browser's preflight cache. A cached preflight result can make repeated testing look different.
- Do not infer that an endpoint accepts a method simply because a manually sent OPTIONS request lists it.

## 5. Use curl only for server-response inspection

`curl` is useful for checking what the server returns. It does not enforce browser CORS rules, and a successful `curl` request is not a browser exploit proof.

Example: inspect a response to a controlled Origin value.

```bash
curl -i \
  -H 'Origin: https://attacker.example' \
  'https://target.example/api/account'
```

Example: inspect a preflight response using the actual method and headers observed in the application.

```bash
curl -i -X OPTIONS \
  'https://target.example/api/resource' \
  -H 'Origin: https://attacker.example' \
  -H 'Access-Control-Request-Method: PUT' \
  -H 'Access-Control-Request-Headers: content-type, x-client-version'
```

Replace every hostname, path, method, and header with values from an authorized test. Do not send a state-changing request merely to test CORS if a safe, read-only endpoint is sufficient.

## 6. Validate in a real browser

Use a controlled attacker-origin page and a controlled victim test account.

During validation, check:

1. The attacker page is genuinely cross-origin from the target application.
2. The browser sends the intended request.
3. The required session cookie is or is not attached, and the reason is understood.
4. The target response contains the expected CORS headers.
5. The browser console does not report a CORS failure for the tested response.
6. The attacker page's JavaScript can actually read the response body or the relevant response headers.
7. The returned data belongs to the controlled victim account and is not public information.

Use DevTools:

- **Network:** inspect the OPTIONS request, actual request, request cookies, response headers, response status, and redirects.
- **Console:** inspect browser CORS, mixed-content, cookie, and JavaScript errors.
- **Application/Storage:** inspect the controlled test account's cookies and relevant attributes. Do not copy session values into reports.

A `200 OK` response in Network does not necessarily mean JavaScript received readable data. Conversely, the absence of an OPTIONS request is not automatically a problem; the request may be simple or the preflight may be cached.

## 7. Troubleshoot cookie and browser differences

If the server appears to allow the origin but the browser cannot read the data, investigate in this order:

1. **Credentials mode:** Does the PoC use `credentials: "include"` or `withCredentials = true` when a session is required?
2. **Cookie policy:** Do `SameSite`, `Secure`, domain, and path attributes permit the cookie in this context?
3. **Browser privacy controls:** Are third-party cookies or cross-site tracking protections blocking the cookie?
4. **CORS headers:** Does the actual response—not merely the preflight response—contain the required ACAO and, when needed, ACAC values?
5. **Preflight:** Was preflight required, and did it permit the exact method and request headers?
6. **Redirects:** Does a redirect change the final origin, remove headers, or lead to a response with a different CORS policy?
7. **Mixed content / scheme:** Is an HTTPS page trying to load active content from an HTTP origin? Is the browser upgrading or blocking the request?
8. **Application behavior:** Is the endpoint returning an application error, login page, or different response because the request is not equivalent to the normal application request?

Record the exact browser/version and the observed error. Do not assume all browsers behave identically.

## 8. Focused WAF, CDN, reverse-proxy and cache investigation

Intermediaries can affect the response seen by the browser. Keep this investigation evidence-led and within scope.

### WAF or edge block

Possible signs include a challenge page, a block page, a vendor request identifier, an unusual status code, or a response body that differs from the application's normal response. These signs are clues, not proof of which component generated the response.

When a request is blocked:

- Compare the blocked response with the saved baseline.
- Check whether only OPTIONS is blocked or whether the actual request is also affected.
- Record status, body, relevant headers, timestamp, and any request/trace identifier.
- Repeat only a small number of controlled tests to establish whether the behavior is consistent.
- Do not label a WAF block as CORS protection. A WAF decision and the browser's CORS decision are different controls.
- Do not attempt to evade a WAF or access an unapproved backend. Follow the program's rules and report the testing limitation where relevant.

### CDN or reverse-proxy response changes

A CDN, gateway, or reverse proxy may add, remove, cache, or rewrite response headers. To investigate safely:

- Compare responses for the same endpoint under the same authentication state while varying only the controlled Origin value.
- Inspect headers such as `Via`, `Age`, `Cache-Control`, `Vary`, and vendor-specific cache-status or request-ID headers when present.
- Check whether the OPTIONS and actual responses appear to follow different policies.
- Treat vendor-specific headers as clues only; they do not conclusively identify the component that made a decision.
- Compare with an origin response only when direct-origin testing is explicitly authorized and the origin hostname is known. Do not probe hidden infrastructure or bypass an edge control without authorization.

### Caching and `Vary: Origin`

If an application dynamically returns a different `Access-Control-Allow-Origin` value depending on the request's Origin, shared caches must distinguish those variants correctly. `Vary: Origin` is an important signal for HTTP caches, but its presence alone does not prove that every CDN cache key is configured correctly.

A controlled cache investigation should ask:

- Does the response change when only `Origin` changes?
- Is the response marked cacheable? Inspect `Cache-Control`, `Age`, and available cache-status headers.
- Does the cache appear to reuse a response across different Origin values?
- Does the reused response create an actual cross-origin readability issue, or only a failed CORS check?
- Is the response user-specific or authenticated, and are cache directives appropriate for that data?

Do not assume that a missing `Vary: Origin` is automatically exploitable. Demonstrate the relevant cache behavior and impact before reporting it. Do not purge or poison shared caches unless the testing program explicitly permits it.

## 9. Record the browser validation result

Use this concise record:

```text
Browser and version:
Attacker page origin:
Target endpoint and method:
Victim account: controlled test account / unauthenticated
Credentials mode:
Cookie attached by browser? Evidence:
Preflight required? Result:
Actual request sent? Result:
ACAO on actual response:
ACAC on actual response:
JavaScript could read response? Yes / No
Data category returned:
Console or Network errors:
WAF/CDN/cache observations:
Conclusion:
```

Continue to [03 — PoC Hosting, Delivery and Verification Workflow](03-CORS-PoC-Hosting-Delivery-and-Verification-Workflow.md) when a real browser test is justified.
