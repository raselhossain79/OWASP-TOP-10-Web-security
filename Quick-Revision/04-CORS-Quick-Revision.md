# Cross-Origin Resource Sharing (CORS) — Quick Revision Sheet

> **Purpose:** Recall how browser response-reading permission works and how to validate a CORS misconfiguration. Use the CORS Notes Series for the full classification, exploitation variants, and complete PoC breakdowns.

## 1. Core mental model

The Same-Origin Policy (SOP) restricts how a script from one origin can access resources from another origin. CORS is a browser-enforced mechanism through which a server can grant a requesting origin permission to read a cross-origin response.

The central question is:

**Can JavaScript running on an attacker-controlled origin read sensitive data from the target in a victim’s browser context?**

CORS is primarily about cross-origin **response access**, not a general mechanism that prevents all cross-origin requests.

## 2. Headers and who controls them

| Header | Set by | Meaning |
|---|---|---|
| `Origin` | Browser (normally) | Identifies the requesting origin: scheme, host, and port |
| `Access-Control-Allow-Origin` (ACAO) | Server/edge response | Origin allowed to read the response, or `*` for eligible non-credentialed access |
| `Access-Control-Allow-Credentials` (ACAC) | Server/edge response | Whether credentialed CORS access is permitted; valid value is `true` |
| `Access-Control-Allow-Methods` | Server/edge response | Methods allowed for a preflighted request |
| `Access-Control-Allow-Headers` | Server/edge response | Request headers allowed for a preflighted request |
| `Access-Control-Expose-Headers` | Server/edge response | Which additional response headers browser JavaScript may read |
| `Access-Control-Max-Age` | Server/edge response | How long the browser may cache preflight permission |
| `Vary: Origin` | Server/edge response | Signals that the response may vary according to the Origin request header; relevant to shared caching |

The browser enforces CORS. A response header by itself does not prove the browser allowed a particular script to read the response.

## 3. Investigation flow

1. **Find a meaningful endpoint:** Prefer authenticated or user-specific responses that may contain sensitive information.
2. **Capture a baseline:** Record the normal request, response, authentication context, and existing CORS headers.
3. **Vary Origin carefully:** Test relevant cases such as an unrelated controlled origin, `null`, a trusted subdomain, or an insecure HTTP origin only when applicable.
4. **Inspect the response:** Compare ACAO, ACAC, preflight headers, status, body, and any edge/cache behavior.
5. **Evaluate credentials:** Determine whether the browser can include the victim’s credentials and whether the response permits credentialed access.
6. **Understand preflight:** Check whether the request is simple or requires OPTIONS preflight, and whether the preflight is accepted.
7. **Validate in a real browser:** Use a controlled attacker origin and a controlled authenticated victim session.
8. **Prove response readability:** Confirm attacker-origin JavaScript can actually read the sensitive response body. Do not stop at reflected headers.
9. **Assess impact and report:** Record prerequisites, browser behavior, sensitive data exposed, and remediation.

## 4. Misconfiguration patterns to recognize

- **Arbitrary origin reflection:** The server reflects untrusted Origin values without safe allowlist validation.
- **Credentials with untrusted origin:** An attacker-controlled origin is trusted while credentialed access is enabled and sensitive data is returned.
- **Null-origin trust:** The server trusts the literal `null` origin without a sound reason.
- **Unsafe subdomain trust:** A broad or weak check trusts attacker-controllable or compromised subdomains.
- **Insecure protocol trust:** An HTTP origin is trusted where an attacker may be able to control or observe that origin.
- **Unsafe suffix/prefix/regex checks:** Validation accepts lookalike or attacker-controlled domains due to incorrect string matching.
- **Caching mistakes:** Origin-dependent responses are shared incorrectly because cache variation is not handled safely.

These patterns are leads for investigation, not automatic proof of impact.

## 5. Simple requests, preflight and credentials

- A **simple cross-origin request** may be sent by the browser even when the response will later be blocked from JavaScript. This is why CORS is not a general CSRF defense.
- A **non-simple request** may trigger an OPTIONS preflight. If preflight fails, the browser does not send the actual preflighted request.
- `Access-Control-Allow-Credentials: true` does not make a response readable by itself. The origin and the browser’s credential rules must also permit access.
- `Access-Control-Allow-Origin: *` cannot be used for credentialed CORS response access. Browsers reject the wildcard-plus-credentials combination.
- For credentialed browser tests, the client must request credentials (for example, `fetch` with `credentials: "include"` or XHR with `withCredentials = true`), and the browser must be able to send the relevant credentials.

## 6. Common mistakes and false positives

- Treating ACAO reflection in Repeater as proof of an exploitable vulnerability.
- Forgetting that Repeater does not enforce browser CORS rules.
- Assuming CORS must block the request. Often the request is sent but JavaScript cannot read its response.
- Assuming ACAC alone is sufficient; verify the origin, credentials, sensitive response, and actual browser readability together.
- Treating `Access-Control-Allow-Origin: *` as a credentialed data leak.
- Assuming a public, non-sensitive response creates meaningful impact.
- Ignoring preflight: the actual request may never be sent if OPTIONS validation fails.
- Treating missing `Vary: Origin` as proof of CORS by itself; test actual cache behavior.
- Confusing CORS with authentication/authorization. CORS does not replace server-side access control.

## 7. WAF, CDN and caching: compact investigation reminders

If results differ between tools or requests:

- Compare the baseline and modified request/response, including status, body, headers, and any proxy/CDN request identifiers.
- Check whether OPTIONS or the actual request is blocked or modified at an edge layer.
- Do not assume an edge-generated block page is the application’s CORS response.
- Check whether ACAO is added, removed, or changed by a proxy/CDN.
- Where responses vary by Origin, inspect `Vary: Origin` and test whether a shared cache reuses the wrong variant.
- Treat WAF/CDN behavior as an investigation clue; a block or missing header is not, by itself, proof of secure CORS configuration.

## 8. Impact and remediation

A meaningful CORS issue may let attacker-controlled JavaScript read sensitive information available to a victim’s authenticated session. Impact depends on the data exposed, victim privileges, browser credential behavior, and whether an attacker can control an origin that the target trusts.

**Primary remediation:** Use a strict allowlist of exact trusted origins; validate scheme, host, and port safely; avoid trusting arbitrary origins, `null`, or broad subdomain patterns; enable credentials only where required; return only necessary CORS permissions; maintain correct cache variation; and enforce authentication/authorization on the server independently of CORS.

## 9. Interview explanation

> “I first identify endpoints that return sensitive or user-specific data and capture their baseline responses. I test how the server handles relevant Origin values, then evaluate ACAO, credentials, and preflight behavior. Repeater results are only preliminary because it does not enforce browser CORS. I validate with a controlled attacker origin and authenticated browser session, and confirm that attacker JavaScript can read the sensitive response. I then assess impact and recommend an exact origin allowlist, safe credential handling, and correct cache behavior.”

## 10. Quick self-check

1. What does SOP restrict, and what does CORS allow?
2. Why is Origin reflection in Repeater insufficient proof?
3. Why can a simple request be sent even when JavaScript cannot read its response?
4. Why does wildcard ACAO not work with credentialed CORS access?
5. What combination must be validated for a meaningful credentialed CORS issue?
6. Why is `Vary: Origin` relevant when a CDN caches responses?

**Recall target:** Explain server response permission → browser enforcement → credential availability → attacker JavaScript response readability → actual impact.
