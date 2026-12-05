# 07 — XSS Evidence, Impact, and Reporting

## 1. Purpose

A strong XSS finding explains the root cause, the exact execution context, who is affected, what the attacker can realistically do, and how the issue can be reproduced safely. This file provides a reporting workflow and evidence checklist.

## 2. Confirmation checklist

Before reporting, confirm:

- [ ] The issue is in scope and testing was authorized.
- [ ] The input is attacker-controlled or can be influenced by the described threat actor.
- [ ] The input reaches a specific unsafe output context or DOM sink.
- [ ] A harmless proof demonstrates script execution in the actual browser.
- [ ] The behavior is reproducible using documented steps.
- [ ] The affected page, origin, account, and user role are identified.
- [ ] Stored content has been removed or restored after testing.
- [ ] Any OAST observation is accurately distinguished from confirmed script execution.
- [ ] Impact claims are supported by demonstrated behavior or clearly stated assumptions.

## 3. Evidence to preserve

Capture only the evidence needed to reproduce and understand the finding.

| Evidence | Why it matters |
|---|---|
| Original request | Shows the legitimate workflow and input point |
| Modified request | Shows the controlled value and reproduction path |
| Raw response | Helps establish server-side reflection or storage response |
| Live DOM screenshot | Shows the final rendered node/context |
| Browser proof | Demonstrates execution in the affected page |
| Source-to-sink trace | Explains the root cause for DOM XSS |
| CSP / response headers | Documents relevant browser-side controls |
| Stored view evidence | Shows persistence and affected viewer role |
| Cleanup evidence | Confirms test content was removed |

Redact session cookies, authorization headers, CSRF tokens, private user details, and unrelated sensitive information before sharing evidence.

## 4. Impact assessment

Do not assign severity based only on the label “XSS.” Consider:

- **Execution origin:** Which origin executes the script?
- **Victim interaction:** Does the victim need to visit a link, open a page, or perform another action?
- **Persistence:** Is the payload stored or only reflected?
- **Affected audience:** Self-only, another ordinary user, support staff, or administrator?
- **Authentication:** Must the victim be logged in?
- **Privileges:** Does the page expose privileged actions or sensitive workflows?
- **Data access:** What can the page legitimately access under the browser's same-origin rules?
- **Controls:** Does CSP restrict the demonstrated behavior? Is it enforced or Report-Only?
- **Reachability:** Can an attacker realistically cause the affected user to load the page?

### Avoid unsupported claims

- Do not claim account takeover merely because JavaScript execution is possible.
- Do not claim session theft when cookies are `HttpOnly` or when no authorized demonstration supports that claim.
- Do not assume an XSS in one origin can read another origin's DOM or data.
- Do not claim administrator impact unless an administrator view or equivalent impact is demonstrated or the workflow clearly supports it.
- Do not inflate impact based on theoretical capabilities that the tested context does not have.

## 5. Finding classification

| Type | Evidence to describe |
|---|---|
| Reflected XSS | Request value is reflected into an unsafe context and executes in the response page |
| Stored XSS | Value persists and executes when an affected user views the stored content |
| DOM-based XSS | Client-side source reaches an unsafe DOM or execution sink |
| Blind XSS | Asynchronous processing is identified; explain whether execution or only a callback was confirmed |
| Self-XSS | Requires the victim to paste or execute code themselves; usually not equivalent to attacker-triggerable XSS |

## 6. Suggested report structure

### Title

Use a clear title naming the affected feature and XSS type.

### Summary

One or two sentences explaining the affected endpoint/component and the demonstrated result.

### Affected asset

- Host / URL:
- Endpoint / parameter:
- User role required:
- Affected page or component:

### Root cause

Explain where input enters, how it is transformed, and where it reaches the unsafe context or sink. For DOM XSS, name the source and sink.

### Steps to reproduce

1. Log in with the approved test account, if required.
2. Navigate to the affected feature.
3. Submit or load the controlled value.
4. Open the affected view.
5. Observe the harmless proof in the browser.

### Proof of concept

Provide the smallest reproducible input or request. Do not include code that steals data or performs destructive actions.

### Impact

State who can trigger the issue, who is affected, and what was actually demonstrated. Separate confirmed impact from plausible but unverified consequences.

### Evidence

Attach redacted request/response excerpts, browser screenshots, and the source-to-sink trace where relevant.

### Remediation

Recommend the fix that addresses the actual root cause:

- Context-aware output encoding.
- Safe DOM APIs such as `textContent` for plain text.
- Avoidance of dynamic code evaluation and string-built scripts.
- Strict URL scheme/destination validation.
- Maintained allowlist-based HTML sanitization for rich text.
- CSP and Trusted Types as defense-in-depth.

## 7. Severity notes

Severity depends on reachability, affected users, privileges, persistence, required interaction, and demonstrated impact. Follow the bug bounty program's policy and severity rubric. A stored XSS in a privileged workflow may have materially different impact from a reflected issue that only affects the tester's own session. Do not assume a fixed severity based on the XSS subtype alone.

## 8. Cleanup and disclosure hygiene

- Remove stored test content.
- Restore modified test account data.
- Stop or disable callback endpoints after the permitted test window.
- Delete temporary files containing sensitive request data.
- Redact cookies, tokens, and personal information from screenshots and logs.
- Report only the minimum evidence required for triage.
- Follow the program's disclosure and communication rules.

## 9. Final report quality check

```text
[ ] Root cause is clear
[ ] Exact input and output context are identified
[ ] Source and sink are identified for DOM XSS
[ ] Browser execution is demonstrated
[ ] Reproduction steps work from a clean starting state
[ ] Affected user role and interaction requirements are documented
[ ] Impact claims match the evidence
[ ] Sensitive values are redacted
[ ] Stored content and test data are cleaned up
[ ] Remediation addresses the actual root cause
[ ] Program-specific rules and severity rubric were followed
```
