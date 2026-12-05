# CSRF Testing Playbook

A practical field reference for assessing Cross-Site Request Forgery (CSRF) during **authorized** penetration tests and bug bounty engagements.

This directory is the operational companion to the CSRF theory notes and PortSwigger lab write-ups in the parent `11-CSRF_Notes` directory. It is designed to answer a practical question:

> When I find a state-changing endpoint, what should I inspect, test, prove, and document next?

## Directory contents

| File | Purpose | When to open it |
|---|---|---|
| [01 — Engagement Checklist and Decision Tree](01-CSRF-Engagement-Checklist-and-Decision-Tree.md) | Endpoint triage, ordered validation tests, decision tree, and stop conditions | At the start of an assessment or when a new endpoint is found |
| [02 — Browser, Cookie and Header Verification](02-CSRF-Browser-Cookie-and-Header-Verification.md) | Browser request context, cookie rules, SameSite, Origin, Referer, and Referrer Policy | When Repeater results differ from browser results or a browser control may block the request |
| [03 — CSRF PoC Templates](03-CSRF-PoC-Templates.md) | Adaptable HTML and JavaScript patterns for common request shapes and validation behaviors | After identifying a plausible bypass and preparing a controlled PoC |
| [CSRF PoC Hosting, Delivery & Verification Workflow](CSRF%20PoC%20Hosting%2C%20Delivery%20%26%20Verification%20Workflow.md) | Existing hands-on workflow for controlled accounts, hosting, browser testing, evidence, and cleanup | When you are ready to host and verify a PoC |
| [04 — Evidence, Impact and Reporting](04-CSRF-Evidence-Impact-and-Reporting.md) | Evidence checklist, impact analysis, report structure, remediation, and false-positive checks | Before closing testing or submitting a report |

## Recommended workflow

1. **Find and scope** a sensitive state-changing endpoint. Start with [01 — Engagement Checklist and Decision Tree](01-CSRF-Engagement-Checklist-and-Decision-Tree.md).
2. **Capture the legitimate request** and record the method, parameters, cookies, CSRF token, Origin, Referer, and response behavior.
3. **Test one hypothesis at a time** using Burp Repeater or Caido. Do not change several request properties together.
4. **Check browser behavior** in [02 — Browser, Cookie and Header Verification](02-CSRF-Browser-Cookie-and-Header-Verification.md), especially cookie attachment and cross-site request context.
5. **Build a minimal PoC** from [03 — CSRF PoC Templates](03-CSRF-PoC-Templates.md), adapting it to the exact endpoint and request.
6. **Host and verify the PoC** using the existing [Hosting, Delivery & Verification Workflow](CSRF%20PoC%20Hosting%2C%20Delivery%20%26%20Verification%20Workflow.md).
7. **Document evidence and impact** using [04 — Evidence, Impact and Reporting](04-CSRF-Evidence-Impact-and-Reporting.md).
8. Restore controlled accounts and remove hosted test content when appropriate.

## Important testing principles

- Work only within an explicitly authorized scope and follow the program's rules.
- Use accounts, email addresses, and other test data that you control.
- A missing CSRF token is an observation, not by itself proof of an exploitable vulnerability.
- A successful request in Repeater does not prove that a browser-based cross-site attack works.
- Verify the actual state change. Do not rely on `200 OK`, `302 Found`, or another status code alone.
- Do not deliver PoCs to unrelated real users. Use only the program's approved test-victim mechanism, if one exists.
- Prefer reversible actions and restore test-account state after testing.
- Separate the root cause from any exploit chain. For example, if XSS enables a CSRF impact, identify the XSS as the root cause where appropriate.

## Notes about the existing workflow file

The existing hosting workflow is included as a companion document and is preserved as a snapshot of the repository's current version when this bundle was prepared. Its sample form uses `method="GET"` as an example; always replace the method, endpoint, and parameters with those captured from the actual target request. Do not assume an email-change endpoint accepts GET.

## Scope and limitations

This playbook is a testing aid, not a guarantee that every listed technique works in every browser or application. Browser cookie controls, third-party-cookie restrictions, application routing, framework behavior, WAF/CDN controls, and security headers can change the result. Record the browser and version used, and validate the exact behavior observed in the engagement.
