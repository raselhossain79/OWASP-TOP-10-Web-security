# Cross-Site Request Forgery (CSRF) — Quick Revision Sheet

> **Purpose:** Recall when a browser can be induced to perform an authenticated state change, and how to prove it. Use the CSRF notes and lab reports for token patterns, request examples, and browser-specific details.

## 1. Core mental model

CSRF occurs when an attacker can cause a victim’s browser to send an unwanted request to an application where the victim is authenticated, and the application accepts that request as the victim’s action.

The central question is:

**Can a cross-site attacker cause a meaningful state change using the victim’s browser authority without the application reliably distinguishing the request from an intentional one?**

CSRF is commonly a “blind” request-forgery issue: the attacker may cause an action without being able to read the response. Response readability is not required for a state change.

## 2. Where to look

Prioritize authenticated, state-changing operations:

- Change email, password, profile details, or account settings.
- Add/remove payment details, addresses, users, or permissions.
- Create, update, or delete application objects.
- Administrative or workflow actions with meaningful side effects.

First confirm that the endpoint really changes server-side state. A read-only endpoint is not a conventional CSRF finding merely because it accepts cookies.

## 3. Investigation flow

1. **Find a state-changing action:** Use a controlled account and identify the relevant UI action.
2. **Capture the legitimate request:** Record method, URL, parameters/body, content type, cookies, token fields, Origin/Referer, and response.
3. **Replay the baseline:** Confirm the request performs the expected change in the controlled account.
4. **Test defenses one at a time:** Remove or modify the CSRF token; inspect Origin/Referer validation; understand cookie SameSite behavior; test the relevant request shape.
5. **Understand browser constraints:** Determine whether the browser sends the required cookies in the cross-site context and whether the request can be constructed by an attacker-controlled page.
6. **Build a minimal PoC:** Reproduce the actual method, endpoint, parameter names, and body format. Do not assume GET or form-compatible encoding.
7. **Validate in a real browser:** Use a controlled authenticated victim session and verify the actual state change—not just a response code.
8. **Restore state and document:** Revert test changes where possible and record prerequisites, evidence, and limitations.

## 4. Defenses to understand

| Defense | What to verify | Important caution |
|---|---|---|
| CSRF token | Presence, validation, binding to session/request, unpredictability, and rejection when missing/invalid | A token field existing in a request does not prove it is correctly validated |
| SameSite cookies | Whether the required authentication cookie is sent in the tested cross-site context | Behavior depends on cookie attributes, request type, browser, and context |
| Origin validation | Whether the server validates the request's origin against an expected trusted origin | Check parsing and exact comparison; do not infer protection from a missing header alone |
| Referer validation | Whether the server validates the Referer safely and consistently | Referrer Policy or privacy controls can affect whether it is sent |
| Custom headers / content type | Whether the request requires a header that an ordinary cross-site form cannot set | CORS preflight and server-side validation must be considered; do not treat a header name alone as proof |
| Re-authentication / interaction | Whether sensitive actions require a fresh security step | Confirm the control applies to the action being tested |

## 5. Browser and request-shape essentials

- Browsers may automatically attach eligible cookies to requests; SameSite rules affect when this happens.
- HTML forms can submit certain cross-site requests without permission to read the response.
- Cross-origin `fetch()` or XHR behavior may involve CORS and preflight rules, but CSRF does not generally require the attacker to read the response.
- A request accepted in Burp Repeater does not prove a browser can send it cross-site with the victim’s cookies.
- Modern browser defaults and third-party-cookie restrictions can change results. Record the browser and version used.

## 6. Common mistakes and false positives

- “No CSRF token” is not, by itself, proof of exploitable CSRF.
- A successful Repeater request does not prove cross-site browser exploitability.
- A `200 OK` or redirect does not prove the state change happened.
- Assuming every endpoint accepts GET or form encoding.
- Ignoring SameSite or assuming cookies will always be attached cross-site.
- Changing the token, method, body, and headers simultaneously, making the result hard to interpret.
- Confusing CSRF with CORS: CSRF concerns causing an action; CORS concerns whether browser JavaScript may read a cross-origin response.
- When XSS is used to perform an action, distinguish the XSS root cause from the resulting action; same-origin script execution changes the threat model.

## 7. Impact and remediation

Impact depends on which action can be performed, the victim’s privileges, and the browser/application conditions. Demonstrate a meaningful state change with a controlled account and avoid destructive or irreversible actions.

**Primary remediation:** Use a properly generated and validated CSRF token where appropriate; apply suitable SameSite cookie settings; validate Origin/Referer as defense in depth; require appropriate re-authentication or user interaction for sensitive actions; and ensure state-changing actions are not exposed through unsafe methods. No single control should be assumed effective without checking the application’s actual behavior.

## 8. Interview explanation

> “I first identify an authenticated state-changing endpoint and capture the legitimate request. I then evaluate token validation, cookie SameSite behavior, Origin/Referer checks, and whether the request can be generated cross-site. A successful Repeater replay is only a starting point; I build a minimal PoC and test it in a real browser with a controlled authenticated session. I confirm the actual state change and assess its impact. The fix typically combines validated CSRF tokens, appropriate cookie settings, and origin validation for sensitive actions.”

## 9. Quick self-check

1. Why is a state-changing endpoint the starting point for CSRF testing?
2. Why does a missing token not automatically mean CSRF?
3. What can Repeater prove, and what can it not prove?
4. How do SameSite cookies affect cross-site requests?
5. Why can an attacker trigger a request without reading its response?
6. How is CSRF different from CORS?

**Recall target:** Explain victim browser authority → cross-site request → server acceptance → actual state change, including the browser conditions that make it possible.
