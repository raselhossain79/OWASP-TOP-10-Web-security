# CORS Testing Playbook

A practical field reference for assessing **Cross-Origin Resource Sharing (CORS)** behavior during authorized penetration tests and bug bounty engagements.

This directory is the operational companion to the CORS theory notes and PortSwigger Web Security Academy lab write-ups in the parent CORS notes directory. It is designed to answer a practical question:

> When I identify an endpoint that may expose data cross-origin, what should I inspect, test, prove, and document next?

The playbook focuses on a repeatable workflow. It does not reproduce the full theory, attack-pattern catalogue, or line-by-line payload collection already covered by the standalone CORS Notes Series.

## Directory contents

| File | Purpose | When to open it |
|---|---|---|
| [01 — Engagement Checklist and Decision Tree](01-CORS-Engagement-Checklist-and-Decision-Tree.md) | Scope, endpoint triage, ordered checks, decision tree, and stop conditions | At the start of an assessment or when a candidate endpoint is found |
| [02 — Request, Response and Browser Verification](02-CORS-Request-Response-and-Browser-Verification.md) | Header analysis, Burp/curl checks, preflight, cookies, browser validation, and concise WAF/CDN/cache troubleshooting | When investigating a response or when Repeater and browser results differ |
| [03 — PoC Hosting, Delivery and Verification Workflow](03-CORS-PoC-Hosting-Delivery-and-Verification-Workflow.md) | Adapting a PoC, hosting it, testing with a controlled browser/account, and collecting safe evidence | After a plausible misconfiguration has been identified |
| [04 — Evidence, Impact, Reporting and Remediation](04-CORS-Evidence-Impact-Reporting-and-Remediation.md) | Evidence, impact assessment, false positives, report structure, remediation, and retesting | Before closing testing or submitting a report |

## Recommended workflow

1. **Confirm scope and identify a candidate endpoint.** Use [01](01-CORS-Engagement-Checklist-and-Decision-Tree.md) to prioritize authenticated endpoints and responses that may contain user-specific or otherwise sensitive data.
2. **Capture a legitimate baseline request.** Record the method, URL, relevant request headers, authentication state, response status, response body type, and existing CORS headers.
3. **Test one hypothesis at a time.** Change the `Origin` value or one other relevant request property per test. Avoid changing several variables together.
4. **Interpret the server response.** Use [02](02-CORS-Request-Response-and-Browser-Verification.md) to distinguish server-side origin handling from browser-enforced CORS behavior. Include preflight checks only when the captured request requires them.
5. **Validate in a real browser.** A response that looks permissive in Burp Repeater or `curl` is not proof that attacker-origin JavaScript can read it.
6. **Build a minimal PoC.** Use [03](03-CORS-PoC-Hosting-Delivery-and-Verification-Workflow.md), adapting the PoC to the exact endpoint and request shape. Use only controlled accounts and test data.
7. **Confirm impact and preserve evidence.** Use [04](04-CORS-Evidence-Impact-Reporting-and-Remediation.md) to decide whether the behavior is reportable and to document it accurately.
8. **Clean up.** Remove temporary PoC content, stop local servers, and restore controlled test-account state where applicable.

## Important testing principles

- Work only within an explicitly authorized scope and follow the program's rules.
- Use an attacker-controlled origin and test accounts/data that you control. Do not test against unrelated users.
- CORS is a browser-enforced response-sharing mechanism. It is not an authentication or authorization control.
- A cross-origin request being sent does **not** mean the response can be read by the calling JavaScript.
- A missing or reflected `Access-Control-Allow-Origin` value is an observation, not by itself proof of an exploitable vulnerability.
- `Access-Control-Allow-Credentials: true` is not sufficient by itself. Confirm that the browser accepts the origin and that the response contains data worth protecting.
- `Access-Control-Allow-Origin: *` cannot be used by a browser to expose a credentialed response when the request's credentials mode is `include`.
- A successful request in Burp Repeater or `curl` does not prove that browser-based cross-origin reading works. Those tools do not enforce browser CORS rules.
- Simple cross-origin requests may reach the server even when the browser later prevents JavaScript from reading the response. Do not treat CORS as a general CSRF defence.
- Record the browser and version used. Cookie policy, third-party-cookie restrictions, mixed-content rules, browser upgrades, and application behavior can affect the result.
- Do not send collected response data to a public webhook or third-party service. Prefer displaying controlled test data locally; use a non-sensitive marker if an external callback is explicitly needed and authorized.
- Report the demonstrated security impact, not just a header configuration that looks unusual.

## Using an LLM as an analysis assistant

An LLM can speed up repetitive analysis, but it should support—not replace—your understanding and verification. Useful tasks include:

- Summarizing a redacted request/response pair and identifying the CORS headers that need attention.
- Comparing baseline and modified responses and proposing a small set of next tests.
- Explaining a browser Console or Network error in the context of the captured request.
- Reviewing a PoC for whether it matches the real request shape.
- Drafting a report from evidence that you have already verified.

Before sharing data with an LLM, remove session cookies, bearer tokens, API keys, CSRF tokens, personal information, and data belonging to other users. Treat the model's interpretation as a hypothesis: verify every important claim against the raw traffic and a real browser. A generated payload or report is not evidence until you have tested it.

## Relationship to the CORS Notes Series

Use the Notes Series for the full explanation of the vulnerability mechanics and technique-specific payloads. Use this Playbook to decide **what to test next and how to validate it**.

| Need | Primary reference |
|---|---|
| Same-Origin Policy, CORS request flow, and classification | `01-CORS-Overview-and-Classification.md` |
| Detailed exploitation patterns | `02-CORS-Exploitation-Techniques.md` |
| PoC variants and line-by-line explanations | `03-CORS-PoC-Building.md` |
| Header quick reference and Academy lab mapping | `04-CORS-Cheatsheet-and-Lab-Mapping.md` |
| Engagement workflow and evidence | This Testing Playbook |

The filenames above follow the Notes Series structure supplied for this repository. Adjust relative links if the Notes Series is stored in a different directory.

## Scope and limitations

This is a testing aid, not a guarantee that every listed behavior is present or exploitable. A result depends on the endpoint, authentication state, browser, cookie policy, request type, application implementation, and any proxy/WAF/CDN layers in front of the application. Test only the cases relevant to the observed behavior; do not run every variation mechanically.

The WAF/CDN and caching guidance is intentionally a focused troubleshooting aid, not a separate bypass catalogue. The priority is to understand whether the observed response is produced or modified by the application or an intermediary, and whether a real browser can read sensitive data.

## External references

- PortSwigger Web Security Academy — [Cross-origin resource sharing (CORS)](https://portswigger.net/web-security/cors)
- MDN Web Docs — [Cross-Origin Resource Sharing (CORS)](https://developer.mozilla.org/en-US/docs/Web/HTTP/CORS)
- WHATWG Fetch Standard — [CORS protocol](https://fetch.spec.whatwg.org/#http-cors-protocol)
