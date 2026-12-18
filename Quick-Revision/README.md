# Web Security — Quick Revision Sheets

A compact recall companion for the SQL Injection, Cross-Site Scripting (XSS), Cross-Site Request Forgery (CSRF), Cross-Origin Resource Sharing (CORS), Server-Side Request Forgery (SSRF), and Broken Access Control study notes and lab write-ups.

These sheets are **not replacements** for the detailed notes, testing playbooks, or PortSwigger lab reports. Their purpose is to help you rebuild the correct mental model quickly before practical work or an interview.

## Files

| File | Use it when you need to recall |
|---|---|
| [01 — SQL Injection](01-SQLi-Quick-Revision.md) | Injection points, SQLi families, investigation and proof |
| [02 — XSS](02-XSS-Quick-Revision.md) | Sources, sinks, contexts, execution and impact |
| [03 — CSRF](03-CSRF-Quick-Revision.md) | Browser authority, request validation, cookies and PoC verification |
| [04 — CORS](04-CORS-Quick-Revision.md) | SOP, CORS headers, origin trust and browser-readable responses |
| [05 — SSRF](05-SSRF-Quick-Revision.md) | Server-side fetching, direct/blind SSRF, OAST validation and impact |
| [06 — Broken Access Control](06-Broken-Access-Control-Quick-Revision.md) | Authorization boundaries, IDOR/BOLA, privilege escalation, forced browsing and workflow validation |

## How to revise

1. **Recall first:** Read only the headings and try to explain the topic without opening the detailed notes.
2. **Check gaps:** Use the investigation flow and common-mistake sections to identify what you forgot.
3. **Verify:** Open the relevant detailed note or lab report only for the specific concept you could not explain.
4. **Apply:** Pick one representative lab or request and explain how you would investigate it from the beginning.
5. **Interview practice:** Answer the quick questions aloud in your own words. Do not memorize the sample explanations word for word.

## Suggested revision intervals

After completing a topic, revisit it around Day 1, Day 3, Day 7, Day 14, and Day 30. Keep each revision short. If you can explain the core model and investigation flow, move on; revisit detailed payloads only when needed.

## The six questions every topic should answer

1. What is the root cause?
2. Where would I look for it?
3. How would I identify it?
4. How would I validate exploitability?
5. What could make my observation a false positive?
6. What is the realistic impact and how should it be fixed?

## Important principles

- Work only within authorized scope and follow the program rules.
- A tool finding, unusual response, missing header, or successful Repeater request is an observation—not automatically a vulnerability.
- Validate behavior in the context that matters: database behavior for SQLi, browser execution for XSS, browser-originated state changes for CSRF, browser response readability for CORS, server-side request behavior for SSRF, and server-side authorization decisions and verified object/state access for Broken Access Control.
- Use controlled accounts and test data. Minimize data access and avoid destructive actions.
- Treat payloads as examples, not universal solutions. The injection context, framework, browser, server configuration, identity, ownership, role, and application logic matter.
- Use LLM-generated analysis as a hypothesis. Verify it against the request, response, browser behavior, and authorized test environment.
