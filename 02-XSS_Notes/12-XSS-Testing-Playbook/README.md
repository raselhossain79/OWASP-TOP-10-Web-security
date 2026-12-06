# XSS Testing Playbook

A practical field reference for authorized web application and API security assessments.

This playbook is organized around investigation and decision-making rather than memorizing payloads. Use the files in the following order when assessing a new target, then return to the relevant reference as needed.

## Files

| File | Purpose | When to use it |
|---|---|---|
| [00 — XSS Detection Decision Tree](00-XSS-Detection-Decision-Tree.md) | High-level triage and next-step selection | Start here when you identify a potentially interesting input or client-side data flow |
| [01 — XSS Testing Workflow](01-XSS-Testing-Workflow.md) | End-to-end engagement workflow | Follow for scope, input mapping, baseline, reflection, context, verification, and reporting |
| [02 — XSS Payload Library](02-XSS-Payload-Library.md) | Context-based payload reference | Use after identifying the exact output context or DOM sink; do not spray the catalogue blindly |
| [03 — Filter and WAF Investigation](03-Filter-and-WAF-Investigation.md) | Character transformation, filtering, sanitization, and WAF analysis | Use when input is transformed, rejected, or blocked |
| [04 — Automation Tools: Dalfox and XSStrike](04-Automation-Tools-Dalfox-XSStrike.md) | Practical scanner and tool reference | Use after manual mapping; treat tool output as leads that require browser verification |

## Recommended workflow

1. Confirm written authorization, exact scope, test accounts, and automation/OAST restrictions.
2. Start with the [decision tree](00-XSS-Detection-Decision-Tree.md).
3. Follow the [end-to-end workflow](01-XSS-Testing-Workflow.md): capture a baseline and inspect CSP / Trusted Types on the actual rendering document early, before active payload testing.
4. Continue source-to-sink discovery even when CSP is present. Identify the source, transformation, final context, and sink before choosing a test from the [payload library](02-XSS-Payload-Library.md).
5. Use the [filter/WAF guide](03-Filter-and-WAF-Investigation.md) only when evidence shows transformation or blocking; distinguish edge blocking from application-side encoding and sanitization.
6. Use [Dalfox/XSStrike and browser tools](04-Automation-Tools-Dalfox-XSStrike.md) selectively, then manually reproduce each candidate.
7. If enforced CSP blocks a real candidate, assess only policy weaknesses relevant to that injection path; do not start with generic CSP-bypass payloads. Record the smallest safe proof, realistic impact, required user interaction, browser/CSP conditions, and remediation.

## Core investigation model

**Input/source → transformation → output context or DOM sink → browser interpretation → demonstrated impact.**

A marker being reflected, a scanner finding, a CSP violation report, or a callback alone does not establish executable XSS. CSP should be inspected early because it affects browser execution, but it does not replace source/sink discovery. Confirm attacker-controlled script execution in the authorized browser context and report only what the evidence supports.

## Safety and evidence

- Test only assets and workflows explicitly in scope.
- Use harmless markers and minimal proof-of-execution.
- Do not collect credentials, cookies, tokens, private page contents, or other users' data.
- Use OAST only when permitted, with unique harmless canaries.
- Keep authenticated material out of Git; redact secrets from requests, screenshots, and reports.
- Stop automated testing on rate limits, service degradation, or explicit program restrictions.

## CSP reference

The workflow includes early CSP reconnaissance and a later, injection-context-specific execution check. For policy semantics and current browser behavior, consult [MDN CSP guidance](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP) and the [OWASP WSTG CSP test](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/02-Configuration_and_Deployment_Management/12-Content_Security_Policy).
