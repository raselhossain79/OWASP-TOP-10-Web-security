# Broken Access Control — Quick Revision Sheet

> **Purpose:** Recall how authorization should restrict access to resources and functions, and how to investigate and validate broken access control. Use the Broken Access Control Notes Series for the full vulnerability classification, PortSwigger lab reports, and detailed testing playbooks.

## 1. Core mental model

Authentication answers **who is making the request?** Authorization answers **what is that identity allowed to access or do?** Broken Access Control occurs when the application fails to enforce the intended authorization policy on the server.

The central question is:

**Can this unauthenticated user or authenticated user access another user’s data, perform a function, or change application state beyond their actual permissions?**

Being logged in does not mean a user is authorized for every endpoint or object. Hiding a link, button, form field, or route in the UI is not access control. The server must verify authorization for every relevant request and operation.

## 2. Access-control models and boundaries

| Model | What should be restricted | Typical test question |
|---|---|---|
| Unauthenticated vs. authenticated | Private resources and actions | Can a request without a valid session access this resource? |
| Horizontal access control | Data or actions belonging to another user at a similar privilege level | Can Account A read or modify Account B’s object? |
| Vertical access control | Functions reserved for a higher-privileged role | Can a standard user invoke an administrator or moderator function? |
| Context-dependent access control | Actions governed by tenant, ownership, workflow state, or other conditions | Can a user act outside the permitted tenant, state, or business context? |

**IDOR / BOLA** is an object-level authorization failure: the application accepts an object reference but does not correctly verify that the requester may access that object. The identifier may be numeric, a username, UUID, filename, or another reference; unpredictability does not replace authorization.

**Function-level access control** is about whether the requester may invoke an operation at all. A hidden or undocumented admin endpoint is not automatically vulnerable, but it must still enforce the correct server-side permission check.

## 3. Misconfiguration patterns to recognize

- **IDOR / BOLA:** Changing an object identifier exposes or modifies another user’s resource because ownership or permission is not checked.
- **Forced browsing:** Directly requesting an unlinked URL, file, or endpoint reaches a resource that should be restricted. `robots.txt`, page source, JavaScript, sitemaps, and observed routes may reveal paths, but path discovery alone is not a vulnerability.
- **Missing function-level authorization:** A standard or unauthenticated user can directly invoke a privileged function even though the UI does not expose it.
- **Vertical privilege escalation:** A lower-privileged user performs an operation reserved for a higher role.
- **HTTP-method-based bypass:** Authorization differs between methods for the same logical operation, or one method is left unprotected. Do not assume every application uses the same method or action name.
- **URL/routing-based bypass:** A front-end or proxy check protects one path while an alternate route or path-override mechanism reaches the same handler. Headers such as `X-Original-URL` or `X-Rewrite-URL` are implementation-dependent clues, not universal bypasses.
- **Referer-based access control:** The server relies on the `Referer` header to decide whether an action is authorized. A client can often supply or alter this header; it is not a trustworthy authorization credential.
- **Parameter tampering / mass assignment:** Client-controlled fields such as a role, owner, or permission value are accepted without proper server-side authorization and validation. A field being hidden from the UI does not make it protected.
- **Multi-step workflow failure:** A sensitive transition is allowed without validating the required prior state or permission. Skipping a UI step is not enough to prove a flaw if the final server-side operation independently enforces the business rules.
- **Inconsistent checks across endpoints:** A read endpoint is protected but update/delete/export or alternate API routes are not; or checks differ between web and API handlers.

These are investigation leads, not automatic proof of a vulnerability.

## 4. Investigation flow

1. **Understand the scope and available identities:** Identify the accounts and roles you are authorized to use. Prefer two controlled accounts, especially for horizontal-access testing. Do not assume you will be given an administrator account.
2. **Map sensitive objects and actions:** Browse the application while capturing traffic in Burp or Caido. Note account, profile, order, invoice, document, export, role, admin, and other state-changing requests that are relevant to the application.
3. **Look for additional routes:** Review observed network traffic, page source, JavaScript, route references, API documentation, sitemaps, and `robots.txt` where in scope. These sources help discover endpoints; they do not establish that access is permitted or forbidden.
4. **Capture a baseline:** Save the normal request and response while authenticated as the account that legitimately owns the object or can perform the action. Record the session context, method, path, parameters, body, and resulting state.
5. **Test the authorization boundary:** Repeat the relevant request while unauthenticated or as a lower-privileged account. For object-level checks, substitute an identifier belonging to a second account you control. Change one variable at a time.
6. **Check alternate representations carefully:** Where the application gives a reason to investigate, compare relevant methods, route variants, parameters, content types, or authorization-related headers. Use actual observed request fields and application behavior; do not assume names such as `action=upgrade` are universal.
7. **Validate the result:** Inspect the response body and, for state-changing actions, verify the resulting state through a fresh request or the controlled account’s UI. A status code or successful Repeater response alone is not proof.
8. **Assess business rules:** For multi-step actions such as checkout, invoices, or approvals, determine whether the server enforces the required state and permissions at the final sensitive transition. A skipped page is only meaningful if it lets the user bypass a real restriction.
9. **Document and clean up:** Preserve the minimum request/response evidence needed, use test data, undo reversible changes, and stop before destructive or out-of-scope actions.

## 5. Practical testing without an administrator account

You do **not** need administrator access to start testing access control.

- **For horizontal access:** Use two ordinary accounts that you control. Capture Account A’s request, then test whether Account A can access an object owned by Account B. Verify with the second account or a fresh request.
- **For unauthenticated access:** Capture a request to a resource that requires login, remove the session in a controlled test, and check whether the server still returns protected content or performs the action.
- **For vertical access:** Use functionality and endpoints you can legitimately discover from the application’s normal traffic, source, route references, or documentation. Replay the relevant request as your lower-privileged account and check whether the server performs the privileged operation. You do not need to know the administrator’s password; you need evidence of the expected permission boundary and the lower-privileged request’s outcome.
- **When the privileged endpoint is unknown:** Build an endpoint inventory from observed application behavior and in-scope discovery sources. Do not invent parameter names, action values, or routes and treat guesses as findings.
- **When you cannot verify expected behavior:** Record the observation as an unconfirmed lead. Do not claim privilege escalation without demonstrating that the action or data should be restricted.

## 6. Common mistakes and false positives

- Treating a hidden button, hidden form field, unlinked admin route, or `robots.txt` entry as the vulnerability. These may only reveal an endpoint.
- Assuming that a `200 OK` response means access was granted. The response may be a login page, generic shell, error page, or client-side fallback.
- Treating `401`, `403`, `404`, or a redirect as definitive proof of correct authorization. Applications handle denied requests differently; inspect the actual response and resulting state.
- Testing only the UI and never replaying the underlying request directly.
- Testing only one account. Without a second controlled identity, an object-ownership test may be impossible to validate properly.
- Guessing IDs belonging to real users instead of using controlled test accounts and objects.
- Assuming every application uses `id`, `username`, `roleid`, `action=upgrade`, or the same HTTP method. Derive test inputs from observed requests and application behavior.
- Changing several variables at once, then being unable to identify which change affected the result.
- Assuming a spoofed `Referer` or a path-override header will work everywhere. These checks depend on application, framework, proxy, and routing behavior.
- Treating a role field accepted in a request as privilege escalation without confirming that the server persisted the role or granted privileged capabilities.
- Treating a skipped workflow page as a business-logic flaw when the final operation still validates payment, ownership, approval, or required state.
- Performing a destructive action merely to prove access when a harmless read-only or reversible test can establish the issue.
- Reporting a scanner result or unusual response without confirming the identity, authorization boundary, and security impact.

## 7. Burp/Caido and browser verification reminders

- Use the browser’s Network panel and Burp/Caido history to identify the real request behind each sensitive action.
- Send the captured request to Repeater/Replay and change one authorization-relevant element at a time: session, object identifier, method, parameter, body field, or applicable header.
- Keep separate request copies for the legitimate owner, the other controlled account, and the unauthenticated case. This makes comparisons easier.
- Repeater/Replay can show how the server responds to a crafted request, but it does not tell you whether the UI merely hid a feature or whether a state change actually persisted. Verify the outcome independently.
- For JSON requests, inspect the complete body and test only fields supported by observed application behavior. Do not assume an arbitrary added property is processed.
- When investigating method or URL-routing inconsistencies, compare the exact route and operation. A path-override header is meaningful only if the relevant infrastructure honors it.
- Automation can help discover endpoints and compare responses, but authorization depends on identity, ownership, role, tenant, and business context. Manual verification with controlled accounts is essential.

## 8. Impact and remediation

A meaningful Broken Access Control issue may expose another user’s private data, permit unauthorized modification or deletion, reveal restricted files, or allow a lower-privileged or unauthenticated user to perform privileged business operations. Severity depends on the sensitivity of the data, the privilege boundary crossed, the action’s reversibility, the number of affected users, and the real business consequences.

**Primary remediation:** Enforce authorization on the server for every request, object, and sensitive operation. Deny by default; verify object ownership and tenant boundaries; use explicit permission checks for privileged functions; validate role and ownership changes against server-side policy; and enforce workflow transitions at the point where the sensitive action occurs. Do not rely on hidden UI elements, obscure URLs, client-supplied role fields, or `Referer` values. Apply consistent checks across HTTP methods, alternate routes, web handlers, and APIs, and add authorization regression tests for each role/resource/action combination.

## 9. Interview explanation

> “I treat Broken Access Control as a server-side authorization failure. I first map the application’s sensitive objects, functions, and the identities available to me, then capture legitimate requests through the browser and Burp or Caido. I test the relevant boundary by replaying requests without a session, as a lower-privileged user, or with an object owned by another controlled account. I also check for inconsistent authorization across methods, routes, parameters, and workflow steps when the application gives me a reason to do so. I do not rely on hidden links or status codes: I verify whether protected data was returned or whether the unauthorized state change actually persisted. Finally, I assess the real impact and recommend consistent server-side authorization checks, ownership validation, deny-by-default behavior, and regression tests.”

## 10. Quick self-check

1. What is the difference between authentication and authorization?
2. How does horizontal access control differ from vertical access control?
3. What makes an IDOR/BOLA issue an object-level authorization failure?
4. Why is discovering an unlinked admin endpoint not automatically a vulnerability?
5. How can you test horizontal access control with two ordinary accounts?
6. How can you investigate vertical access control without having an administrator account?
7. Why should `Referer`, hidden fields, and client-supplied role values not be trusted for authorization?
8. Why should you compare methods and routes only in the context of an observed application operation?
9. When does skipping a step in a multi-step workflow become a real security issue?
10. What evidence proves that an unauthorized read or state-changing action actually succeeded?

**Recall target:** Identity and permission boundary → object/function discovery → controlled request comparison → server-side authorization validation → verified data access or state change → realistic impact and remediation.
