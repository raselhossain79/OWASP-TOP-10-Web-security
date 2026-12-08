# 03 — CORS PoC Hosting, Delivery and Verification Workflow

This file covers the operational steps for building, hosting, and validating a minimal CORS proof of concept (PoC) during an authorized assessment.

The purpose of a PoC is to demonstrate that JavaScript running on a controlled, unrelated origin can read a response that should not be exposed to that origin. A PoC should be minimal, reproducible, and safe. It should not collect unrelated users' information or send sensitive response bodies to a third-party service.

Detailed technique-specific PoC variants belong in the CORS Notes Series, particularly `03-CORS-PoC-Building.md`. Use that file for the full pattern and line-by-line explanation; use this file for the engagement workflow.

## 1. Preconditions before building a PoC

Confirm all of the following:

- [ ] The target endpoint is in scope.
- [ ] The endpoint returns data that is meaningful to protect.
- [ ] The test account belongs to you or is explicitly provided for testing.
- [ ] A controlled attacker origin is available.
- [ ] The server's Origin handling provides a plausible CORS issue.
- [ ] You know whether the request needs credentials.
- [ ] You know whether the request triggers preflight.
- [ ] You have captured the exact legitimate method, path, required headers, and body.
- [ ] The PoC can be tested without accessing unrelated user data.

Do not start with a large exploit script. First prove the smallest request that answers the security question.

## 2. Choose the correct PoC request shape

Use the legitimate application request as the source of truth.

| Captured request shape | PoC approach | Important checks |
|---|---|---|
| Simple read-only GET | `fetch()` or `XMLHttpRequest` | Credentials mode, cookie policy, actual response CORS headers |
| GET with non-safelisted request header | `fetch()` with the required header | Preflight must permit the header and method |
| JSON POST or another non-simple request | Reproduce the captured method, content type, and required headers | Preflight behavior and whether the operation is safe/reversible |
| Request using an authorization header | Reproduce only with an authorized test value | Header permission does not create or bypass authentication |
| Redirecting endpoint | Inspect each redirect and the final response | The final response and redirect chain can change the CORS result |

Do not convert a captured POST into a GET, or invent a method, simply to make the PoC shorter. A CORS read PoC should normally use a read-only endpoint. Avoid state-changing operations unless the program explicitly requires them and the action is controlled and reversible.

## 3. Minimal browser PoC template

The following is a starting template for a **read-only endpoint**. Replace the placeholder URL with the exact authorized endpoint. Keep the response in the page for local inspection; this template does not transmit the response to an external collector.

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>CORS Validation PoC</title>
</head>
<body>
  <h1>CORS Validation PoC</h1>
  <button id="run">Send test request</button>
  <pre id="result">No request sent yet.</pre>

  <script>
    const targetUrl = "https://TARGET.example/api/account";
    const result = document.getElementById("result");

    document.getElementById("run").addEventListener("click", async () => {
      result.textContent = "Requesting...";

      try {
        const response = await fetch(targetUrl, {
          method: "GET",
          credentials: "include"
        });

        const body = await response.text();
        result.textContent =
          "HTTP status: " + response.status + "\n\n" + body;
      } catch (error) {
        result.textContent =
          "The browser did not expose the response to this page.\n" +
          "Check the browser Console and Network panels.\n\n" +
          String(error);
      }
    });
  </script>
</body>
</html>
```

### What this template does

- It runs from the origin where the PoC page is hosted.
- It sends a GET request to the target endpoint when the tester clicks the button.
- `credentials: "include"` asks Fetch to include credentials where browser and cookie policy permit them.
- It reads the response body only if the browser's CORS checks permit JavaScript to access it.
- It displays the status and body locally instead of exfiltrating the data.
- If the browser blocks access, the catch handler gives a place to begin troubleshooting; the precise reason must be confirmed in DevTools.

This is not a universal payload. If the actual request uses a different method, body, or required header, adapt it to the captured legitimate request and assess preflight behavior. Do not add unnecessary headers: they can trigger preflight and change the behavior being tested.

## 4. Host the PoC on a controlled origin

The PoC page must be served from a different origin from the target application. A different path on the same scheme/host/port is not a different origin.

### Option A — Local Python static server

Place the PoC in a directory as `index.html`, then run:

```bash
python3 -m http.server 8000 --bind 127.0.0.1
```

Open:

```text
http://127.0.0.1:8000/
```

This is useful for local development. It is not a public attacker-controlled host, and it may not reproduce every remote-browser or HTTPS scenario. If the target application is HTTPS, consider mixed-content restrictions and use a controlled HTTPS host for a more representative test when required.

Stop the local server with `Ctrl+C` when testing is complete.

### Optional — Add no-store to the local PoC page response

If you want the local PoC document not to be cached, a small custom server can add `Cache-Control: no-store` to the **PoC page response**:

```python
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer


class PoCHandler(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


if __name__ == "__main__":
    server = ThreadingHTTPServer(("127.0.0.1", 8000), PoCHandler)
    print("Serving PoC at http://127.0.0.1:8000/")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping PoC server...")
    finally:
        server.server_close()
```

Save this as `server.py` beside `index.html`, then run:

```bash
python3 server.py
```

Verify the local page response, if needed:

```bash
curl -I http://127.0.0.1:8000/
```

**Header ownership matters:** the `Cache-Control` header above belongs to the local PoC hosting server and controls caching of the PoC page. It does not change the CORS headers returned by the target API. CORS permission is evaluated using the target response's CORS headers.

### Option B — Approved hosted exploit server

Use the program's approved hosting method or the PortSwigger Academy Exploit Server for Academy labs. Confirm that the delivered page is genuinely cross-origin from the target.

Exploit Server features such as storing a custom response, configuring response headers, or receiving a `/log` request are platform-specific. A basic `python -m http.server` does not implement those features. If a task depends on a stored redirect, dynamic response, or logging endpoint, use the platform that provides that behavior or implement the required server-side functionality in a controlled environment.

## 5. Run the test with a controlled victim session

1. Log in to the target using the controlled victim test account in the browser that will visit the PoC.
2. Confirm the account can access the target endpoint normally.
3. Open the PoC from the controlled attacker origin in the same browser profile.
4. Click the test button or execute the minimal PoC action.
5. Inspect the PoC page result, browser Network panel, and Console.
6. Confirm whether the browser attached the expected session cookie. Record only whether it was attached and the relevant cookie attributes; do not put the cookie value in the report.
7. Confirm whether JavaScript could read the response body.
8. Verify that any returned data is from the controlled account and is genuinely non-public.

If the browser did not attach the cookie, do not immediately conclude that CORS is secure or vulnerable. Investigate `SameSite`, `Secure`, third-party-cookie restrictions, browser privacy settings, and the request's credentials mode. Report the exact tested conditions.

## 6. Verify the result, not just the status code

A useful proof establishes all relevant points:

- The PoC origin is different from the target origin.
- The browser sends the intended request.
- The victim's relevant credentials are included, if the impact depends on authentication.
- The target response has the CORS headers needed for the browser to share it.
- The PoC JavaScript can read the response, not merely cause a request to appear in Network.
- The response contains data that should not be available to the attacker origin.

A Network entry with `200 OK` is not enough. If JavaScript receives a CORS error or cannot access the response body, the read-based impact has not been demonstrated.

## 7. Handle failures methodically

| Observation | Checks to perform |
|---|---|
| Request is not sent | Check JavaScript errors, URL, DNS/network reachability, and whether preflight is failing |
| OPTIONS is sent but actual request is not | Inspect ACAO, ACAM, ACAH, and the requested method/headers |
| Actual request is sent but response is unreadable | Inspect ACAO and ACAC on the actual response; check credentials mode and redirects |
| Request has no session cookie | Inspect cookie attributes, browser privacy restrictions, and credentials mode |
| Response is a login page or application error | Confirm the account session and reproduce the legitimate request accurately |
| Browser blocks mixed content | Host the PoC over HTTPS or use an approved environment that matches the target context |
| Browser upgrades an HTTP navigation | Record the browser/version and inspect the actual final URL and request chain |
| Repeater works but browser fails | Treat this as a server-policy observation only until the browser behavior is explained |
| Response differs between runs | Check application state, preflight cache, HTTP cache, CDN behavior, and whether the request changed |

Do not keep changing several variables at once. Return to the saved baseline and change one condition per test.

## 8. Safe evidence and cleanup

For evidence:

- Prefer a screenshot of the PoC displaying a harmless controlled test value.
- Capture the relevant Network request and response headers with cookies and tokens redacted.
- Record browser and version, attacker origin, target endpoint, and test-account context.
- If a callback is necessary, use a unique non-sensitive canary or marker rather than sending full personal records.
- Do not use public webhooks or services that retain sensitive response data unless explicitly approved.

After testing:

- Stop local servers.
- Remove temporary PoC files from hosted environments when appropriate.
- Remove test callbacks or log entries where possible.
- Restore controlled account data if a test changed it.
- Keep only the minimum evidence required by the program.

Continue to [04 — Evidence, Impact, Reporting and Remediation](04-CORS-Evidence-Impact-Reporting-and-Remediation.md).
