# 01 — CORS Engagement Checklist and Decision Tree

A practical starting point for assessing CORS behavior during an authorized penetration test or bug bounty engagement.

The objective is not to send every known `Origin` variation to every endpoint. The objective is to identify endpoints where cross-origin reading could expose meaningful data, test the relevant trust rules, and stop when the evidence shows that further testing is not justified.

## 1. Confirm scope and testing conditions

Before sending test requests, record:

- The exact application, hostname, API hostnames, and paths that are in scope.
- Whether testing is permitted on authenticated endpoints and with multiple controlled accounts.
- The approved test accounts and the data each account is allowed to access.
- Whether the program provides a test-victim or exploit-delivery mechanism. Do not assume that it does.
- The browser and version that will be used for final validation.
- Any restrictions on automation, rate, data access, or external callback services.

Use only an origin you control for attacker-origin tests. A local origin such as `http://127.0.0.1:8000` can be useful during development, but it is not equivalent to an externally hosted attacker origin in every browser or network environment.

## 2. Identify candidate endpoints

Prioritize endpoints that return information associated with the currently authenticated user or account. Examples include:

- Account profile or settings data.
- Personal details, contact information, or account identifiers.
- Orders, invoices, subscriptions, or transaction history.
- API responses containing private records or application-specific secrets.
- Internal application data that the current user is authorized to view but an unrelated website should not be able to read through the victim's browser.

Do not prioritize a route merely because it is an API endpoint. Public assets, public catalogues, and unauthenticated public data may have no meaningful confidentiality impact.

### Find endpoints from normal application use

1. Log in to a controlled test account.
2. Browse the application normally and inspect the browser's Network panel.
3. Identify XHR/fetch requests and API calls that return data relevant to the current user.
4. Repeat important actions where appropriate, such as opening account settings or viewing an order.
5. Record the exact endpoint and legitimate request. Do not reconstruct a request from memory when it can be captured directly.

For each candidate endpoint, record:

| Field | What to capture |
|---|---|
| Endpoint | Full scheme, host, path, and relevant query parameters |
| Method | The method used by the legitimate application |
| Authentication | Whether the request depends on the controlled account's session |
| Request headers | `Content-Type`, custom headers, authorization mechanism, and other relevant headers |
| Request body | Only the fields needed to reproduce the legitimate request; redact secrets |
| Response | Status, content type, data category, and whether it is user-specific |
| Existing CORS policy | ACAO, ACAC, ACAM, ACAH, exposed headers, and `Vary` values |

## 3. Establish a baseline before changing anything

Capture a legitimate request and response first.

Checklist:

- [ ] The request succeeds through the normal application flow.
- [ ] The response belongs to the controlled test account.
- [ ] The response body has been inspected for sensitivity and personal data.
- [ ] The request method and required headers are recorded.
- [ ] The authentication mechanism is understood at a high level.
- [ ] Existing CORS response headers are recorded exactly.
- [ ] The baseline is saved in Burp or Caido with secrets redacted from notes.

A baseline prevents a common testing error: attributing an existing authentication failure, missing parameter, or application error to CORS.

## 4. Apply a focused Origin test matrix

Use the matrix as a set of hypotheses, not as a mandatory payload list. Start with the smallest useful test and expand only when the response or application architecture gives you a reason.

| Test case | What it helps investigate | When it is relevant |
|---|---|---|
| No `Origin` header | Baseline server behavior outside a browser CORS context | Always capture as part of the baseline where practical |
| Controlled unrelated origin | Whether an untrusted origin is accepted or reflected | Main initial CORS policy check |
| A second controlled origin | Whether the server handles different origins consistently | When the first origin is reflected or dynamically allowed |
| `Origin: null` | Whether the application trusts the serialized `null` origin | When null-origin trust is plausible from the response or architecture |
| Controlled sibling/subdomain origin | Whether trust is broader than intended across subdomains | When the application has related subdomains and the program scope permits testing |
| HTTP version of a controlled origin | Whether an insecure scheme is trusted | When the response suggests scheme-insensitive or overly broad trust |

The `Origin` value contains a scheme, host, and optional port; it does not contain a path. Browser JavaScript cannot freely set this forbidden request header, but a proxy tool can alter it for server-side policy investigation. That proxy test alone does not prove browser exploitability.

Do not claim that a real attacker can use a subdomain or an HTTP origin unless the origin is actually available to the attacker in the tested scenario. A hypothetical origin is not proof of control.

## 5. Inspect the response as a set of related controls

Review these headers together:

| Header | Questions to ask |
|---|---|
| `Access-Control-Allow-Origin` | Is it absent, `*`, `null`, or a specific origin? Does it exactly match a supplied origin? Is it dynamically reflected? |
| `Access-Control-Allow-Credentials` | Is its value `true`? Is credentialed access actually required and accepted by the browser? |
| `Access-Control-Allow-Methods` | Does it permit the method used by the actual cross-origin request? |
| `Access-Control-Allow-Headers` | Does it permit the non-safelisted request headers the actual request needs? |
| `Access-Control-Expose-Headers` | Are any non-safelisted response headers intentionally readable by JavaScript? |
| `Access-Control-Max-Age` | Is the preflight permission cached, and could that affect repeat testing? |
| `Vary` | Does it include `Origin` when the response's CORS policy changes based on the request origin? |

Important interpretation points:

- `Access-Control-Allow-Origin: *` allows public, non-credentialed cross-origin reading. It does not allow browser JavaScript to read a credentialed response when the request uses `credentials: "include"`.
- A credentialed cross-origin response requires an allowed specific origin and `Access-Control-Allow-Credentials: true`.
- `Access-Control-Allow-Credentials` does not itself attach cookies. The request's credentials mode and browser cookie policy also matter.
- A server reflecting an arbitrary origin is suspicious, but impact still depends on the response data and whether a browser accepts the response.
- `Access-Control-Allow-Methods` is a preflight permission; it does not authenticate or authorize the caller.

## 6. Decision tree

```text
Start: candidate endpoint identified
                |
                v
Does the endpoint return sensitive or user-specific data?
        |                               |
       No                              Yes
        |                               |
Record why impact is low/none          Capture legitimate baseline
and deprioritize                       |
                                        v
                         Send a controlled unrelated Origin
                                        |
                                        v
                         Does the response grant that origin?
                              |                    |
                             No                   Yes / unclear
                              |                    |
                 Check only relevant         Inspect ACAO + ACAC,
                 trust cases; otherwise     response data, and Vary
                 stop this candidate              |
                                                   v
                                 Is credentialed browser access needed?
                                      |                    |
                                     No                   Yes
                                      |                    |
                           Check whether public       Confirm exact origin
                           data is actually sensitive and ACAC true
                                      |                    |
                                      +---------+----------+
                                                |
                                                v
                                   Validate in a real browser
                                                |
                                                v
                              Can attacker-origin JavaScript read
                              the sensitive response with the
                              intended victim session?
                                      |                    |
                                     No                   Yes
                                      |                    |
                          Investigate the specific      Preserve minimal
                          browser/server blocker;       evidence and assess
                          do not report yet             impact/reportability
```

## 7. Preflight triage

A preflight test is relevant when the captured cross-origin request is non-simple, for example because it uses a non-safelisted method, a non-safelisted request header, or a content type that triggers preflight.

Inspect whether the browser would send an `OPTIONS` request containing:

- `Origin`
- `Access-Control-Request-Method`
- `Access-Control-Request-Headers`, when applicable

Then inspect whether the response permits the origin, method, and required headers. Do not invent a method or header that the application never uses just to generate an OPTIONS request. Use the legitimate request as the reference.

A failed preflight can prevent the browser from sending the actual non-simple request. A simple request can be sent even when the response will later be blocked from JavaScript. This distinction matters when separating CORS behavior from CSRF risk.

## 8. Stop conditions and common mistakes

Stop or deprioritize the candidate when:

- The response is public and contains no sensitive or privileged information.
- The browser consistently refuses to expose the response and no relevant trust condition has been found.
- The only evidence is a manually changed `Origin` in Repeater.
- The request does not carry the victim's required session in the tested browser context.
- The response body is not readable or does not contain data beyond what an unauthenticated user can already access.
- The test would require accessing another person's data or exceeding program scope.

Avoid these mistakes:

- Treating origin reflection as automatic proof of impact.
- Assuming that `Access-Control-Allow-Credentials: true` means cookies were sent.
- Treating a `200 OK` response as proof that JavaScript read the response.
- Treating CORS as a general request-blocking or CSRF-prevention mechanism.
- Testing every possible origin pattern without a reason.
- Reporting a hypothetical attacker-controlled subdomain or HTTP origin that has not been demonstrated.

## 9. Minimum handoff notes

Before moving to browser verification or PoC work, write down:

```text
Endpoint:
Method:
Authentication state:
Response data category:
Baseline status/content type:
Baseline CORS headers:
Test Origin:
Modified CORS headers:
Preflight required? Why/why not?
Current hypothesis:
Next validation step:
```

Continue with [02 — Request, Response and Browser Verification](02-CORS-Request-Response-and-Browser-Verification.md).
