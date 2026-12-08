# Cross-Site Scripting (XSS) — Quick Revision Sheet

> **Purpose:** Recall how untrusted data reaches an executable browser context. Use the detailed XSS notes for context-specific payloads, CSP cases, framework behavior, and lab walkthroughs.

## 1. Core mental model

XSS occurs when untrusted data is interpreted by a victim’s browser as executable content in the security context of a site. The key investigation question is:

**What is the source of the data, what is the sink or interpretation context, and can the data become executable?**

A value appearing in a page is not automatically XSS. Context, browser parsing, transformations, and defenses determine whether execution is possible.

## 2. The source-to-sink model

- **Source:** Where attacker-influenced data enters or is read by the application (URL query, fragment, form input, stored content, message, API response, or browser storage).
- **Flow/transformations:** Decoding, concatenation, templating, sanitization, encoding, framework processing, or DOM manipulation.
- **Sink:** Where the data is interpreted in a potentially dangerous context (for example, an HTML parser, script execution context, event handler, or navigation target).
- **Context:** HTML text, HTML attribute, JavaScript string, URL, CSS, or a DOM API-specific context. The correct defense depends on the context.

For DOM XSS, trace the client-side source to the sink. You do not need to become a JavaScript developer to do this; focus on where data comes from and how the browser interprets it.

## 3. Main XSS types

| Type | Where the data is handled | Key question |
|---|---|---|
| Reflected | In the current server response | Does the response place the supplied value into an executable context? |
| Stored | Saved and later rendered to users | Can stored data execute when another user views the affected page? |
| DOM-based | Client-side JavaScript reads and writes data | Can a source reach a dangerous sink in the browser? |
| Blind XSS | Execution occurs in a context you may not directly see | Can a controlled, authorized callback confirm execution in the intended context? |

These categories can overlap. For example, stored data can later trigger DOM-based execution.

## 4. Investigation flow

1. **Identify entry points:** Inspect URL parameters, fragments, form fields, profile/content fields, messages, and API-fed values.
2. **Trace the data:** Determine whether the value is reflected immediately, stored and rendered later, or processed by client-side code.
3. **Identify the context:** Find the exact HTML/JS/URL/attribute/DOM context. Do not choose a payload before understanding the context.
4. **Locate the sink:** For DOM cases, inspect the relevant source and sink in DevTools/Sources and follow the data flow.
5. **Test safely:** Start with a harmless, controlled proof of execution appropriate to the context and scope.
6. **Inspect defenses:** Check output encoding, sanitization, framework behavior, and Content Security Policy (CSP).
7. **Validate the victim context:** For stored/blind cases, use only approved test accounts and program-provided mechanisms. Do not target unrelated users.
8. **Assess impact and report:** Explain where execution occurs, who can trigger it, whose browser is affected, and what realistic actions are possible.

## 5. CSP: what to remember

Content Security Policy is a browser-enforced defense that restricts resource loading and certain execution behaviors according to policy directives. It can reduce exploitability, but it does not make unsafe data handling safe or remove the underlying XSS root cause.

When investigating CSP:

- Read the actual policy delivered by the response (including relevant report-only policies).
- Identify the directive relevant to the execution path, commonly `script-src` and related directives.
- Distinguish a blocked execution attempt from a value that never reached an executable context.
- Check whether the policy meaningfully restricts the tested execution path; do not assume every CSP blocks every XSS vector.
- Report the underlying injection flaw separately from a CSP weakness where appropriate.

## 6. Common mistakes and false positives

- Treating reflection as execution. A value safely encoded as text is not XSS.
- Testing only one payload without identifying the parsing context.
- Assuming HTML encoding is interchangeable with JavaScript-string or URL-context encoding.
- Ignoring client-side transformations and framework behavior.
- Treating CSP as the root-cause fix. Context-aware output encoding and safe DOM APIs are still required.
- Claiming session theft automatically. `HttpOnly`, cookie scope, browser controls, and application behavior affect what an attacker can access.
- Treating a console error or blocked payload as proof that execution occurred.
- Using a blind callback without confirming that it came from the intended test execution.

## 7. Impact and remediation

Potential impact includes actions performed as the victim, access to data available to the victim’s page, UI manipulation, or theft of accessible application data. Actual impact depends on the execution context, victim privileges, cookie protections, CSP, and application controls.

**Primary remediation:** Apply context-appropriate output encoding, use safe DOM APIs (prefer text insertion over HTML interpretation when rich HTML is not required), sanitize permitted HTML with a maintained allowlist-based sanitizer, and avoid dangerous sinks where possible. Use CSP as defense in depth, not as a substitute for fixing the injection.

## 8. Interview explanation

> “For XSS, I identify the input source, trace how the value is transformed, and find the output context or DOM sink. I then determine whether the browser interprets the value as executable content, rather than treating reflection alone as proof. I validate safely in the relevant user context, inspect encoding, sanitization and CSP, and assess who can trigger the issue and whose browser is affected. The core fixes are context-aware output encoding and safe DOM handling, with CSP as defense in depth.”

## 9. Quick self-check

1. What is the difference between a source and a sink?
2. Why does reflection alone not prove XSS?
3. How do reflected, stored, and DOM-based XSS differ?
4. Why must you identify the output context before choosing a payload?
5. What does CSP do, and why is it not the root-cause fix?
6. Why should you not automatically claim session-cookie theft?

**Recall target:** Explain source → transformations → sink → browser interpretation → impact. Payload memorization comes after understanding this flow.
