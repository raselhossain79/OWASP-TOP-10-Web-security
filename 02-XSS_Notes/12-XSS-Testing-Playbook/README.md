# XSS Testing Playbook

A practical field reference for authorized web application and API security assessments. This directory is designed to guide an assessment from endpoint discovery through manual source-to-sink analysis, context-aware testing, browser verification, impact assessment, and reporting.

## How to use this playbook

Use the files as an investigation workflow, not as a payload collection to spray across every input. Start with the engagement checklist, identify how untrusted data reaches an output, determine the output context, and select a low-impact proof that demonstrates execution without collecting real user data.

## Files

| File | Purpose |
|---|---|
| `01-XSS-Engagement-Checklist-and-Decision-Tree.md` | Scope, attack-surface inventory, testing sequence, and decisions for reflected, stored, DOM, and blind XSS. |
| `02-Source-Sink-and-Context-Analysis.md` | Identify sources, trace data flow, classify sinks, and reason about HTML, attribute, JavaScript, URL, and DOM contexts. |
| `03-Input-Reflection-and-Filter-Investigation.md` | Track reflection and transformations, investigate encoding/sanitization/WAF behavior, and run controlled differential tests. |
| `04-XSS-Payload-Testing-Reference.md` | Small, context-oriented, non-destructive test examples and payload-selection guidance. |
| `05-XSS-Browser-Verification-and-Exploitation.md` | Verify execution in the real browser, inspect DOM behavior, assess CSP, and build a minimal reproducible PoC. |
| `06-XSS-Tools-and-Automation-Workflow.md` | Practical workflow for DevTools, Burp Suite, Caido, Dalfox, XSStrike, and approved OAST services. |
| `07-XSS-Evidence-Impact-and-Reporting.md` | Evidence, impact reasoning, cleanup, report structure, and false-positive checks. |

## High-level workflow

1. Confirm written authorization, scope, accounts, and testing constraints.
2. Map user-controlled input points and relevant rendering locations.
3. Identify likely sources and sinks; trace the value between them.
4. Determine the exact output context and existing encoding or sanitization.
5. Test one hypothesis at a time with harmless markers and context-appropriate proofs.
6. Verify execution in the browser and confirm the affected user/session context.
7. Assess realistic impact without accessing or exporting real user data.
8. Preserve reproducible evidence, clean up test content, and report the root cause.

## Important testing principles

- A reflected string is not automatically XSS. Confirm that the browser interprets attacker-controlled data as executable markup or script in the relevant context.
- Do not assume that every string-building API is exploitable. Trace attacker-controlled data to the specific sink and understand the context.
- Distinguish HTML source from the live DOM. Browser parsing, client-side frameworks, and JavaScript transformations can change the final output.
- Treat scanner output as a lead, not a confirmed finding. Manually validate every reported issue.
- Use harmless proof-of-execution such as `alert(document.domain)` or a visible DOM marker. Do not steal cookies, tokens, credentials, or private data.
- Respect program rules for stored payloads, blind callbacks, automated scanning, and testing other users.
- Remove stored test payloads and restore any modified test data after verification.

## Suggested study order

Read `01` first, then `02` and `03`. Use `04` as a reference while testing. Read `05` before confirming exploitability, `06` when choosing tools, and `07` before submitting a report.

## Scope note

This playbook is for systems you own or are explicitly authorized to test. Adapt request limits, payload behavior, callback infrastructure, and evidence collection to the engagement rules. If a technique is not permitted, do not use it.
