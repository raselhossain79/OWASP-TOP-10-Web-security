# XSS Detection Decision Tree

> Use this as the quick field guide when an input, page, API response, or client-side data flow may lead to cross-site scripting. It is a decision aid, not a payload checklist. Follow the detailed steps in `01-XSS-Testing-Workflow.md` and consult the other references only when needed.

## 1. Confirm scope before testing

```text
Is the asset and feature explicitly in scope?
  NO  -> Do not test. Confirm scope or stop.
  YES -> Continue.

Are authenticated testing, stored input, automation, and OAST permitted?
  NO / UNKNOWN -> Use only the permitted manual checks; clarify restrictions before proceeding.
  YES          -> Record allowed accounts, roles, rate limits, and callback rules.
```

Use test accounts and harmless data. Do not interact with real users or collect secrets to prove XSS.

## 2. Find and map input points

Check one input at a time:

- Query parameters and URL path segments.
- GET/POST form fields and JSON/XML request values.
- Multipart fields, filenames, and metadata where uploads are in scope.
- Cookies and request headers that the application may later display.
- Stored fields such as comments, profile values, tickets, and messages.
- Browser-side sources such as `location.search`, `location.hash`, `postMessage`, and web storage.

Capture a normal request and response first. Confirm the session is valid and the response is the expected application page rather than a login, cache, generic error, or WAF challenge.

## 3. Submit a unique harmless marker

Use a unique non-executable marker for each input, for example:

```text
xss-probe-<unique-id>
```

Search for it in:

1. Raw response body and relevant response headers.
2. View Source and the live DOM.
3. Other pages, roles, and workflows where stored data may be rendered.
4. Client-side code paths that read browser-controlled sources.

```text
Can the marker be found?
  NO  -> Do not conclude there is no XSS yet.
         Check stored render locations, API-to-UI flows, client-side sources,
         alternate roles/pages, and whether the tested input is actually used.
  YES -> Reflection/storage is established, not XSS. Identify the final context.
```

## 4. Identify the source, transformation, context, and sink

Answer these questions before selecting a payload:

- **Source:** Which attacker-controlled value is being tested?
- **Transformation:** Is it decoded, encoded, escaped, normalized, filtered, or sanitized?
- **Context:** HTML text, quoted/unquoted attribute, JavaScript string/expression, URL, CSS, raw-text element, or another context?
- **Sink / insertion mechanism:** Is it parsed as HTML, assigned as text, used as a URL, or passed into a framework/template?
- **Execution location:** Does the value reach a server-rendered response, a stored page, or a client-side DOM sink?

```text
Does the browser interpret the value in an executable HTML/JS context?
  NO  -> Reflection or DOM presence only. Investigate other contexts/flows;
         do not report XSS on reflection alone.
  YES -> Continue with a minimal context-matched proof.
```

Remember that `innerHTML`, `insertAdjacentHTML`, `document.write`, `textContent`, URL assignment, and framework templating have different behavior. A value present in the DOM is not automatically executable.

## 5. Select the investigation branch

### A. Reflected XSS

```text
Does the request value appear in the immediate response?
  YES -> Identify exact response context and output encoding.
         Probe relevant characters individually, select one matching test,
         then verify execution in a browser.
  NO  -> Check redirects, alternate response paths, templates, and DOM handling.
```

### B. Stored XSS

```text
Can the input be saved and displayed later?
  YES -> Submit a unique harmless marker.
         Find every relevant render location and authorized viewing role.
         Inspect encoding/sanitization at each output location.
         Verify with a harmless PoC in the intended browser context.
  NO  -> Do not label it stored XSS; continue with another branch.
```

A successful save is not proof. The vulnerable behavior must occur when the saved value is later rendered.

### C. DOM-based XSS

```text
Does browser-controlled data reach client-side code?
  YES -> Trace the source to the final sink using DevTools / DOM Invader.
         Record the transformation and the exact sink.
         Verify whether the sink parses or safely treats the value as text.
  NO  -> Check other sources, event timing, route changes, and loaded scripts.
```

Prioritize source-to-sink reasoning. The source may be `location.search`, `location.hash`, `postMessage`, or storage; the sink determines whether the data becomes executable.

### D. Blind XSS

```text
Is the input later processed in an interface you cannot directly observe?
  YES -> First confirm OAST/callback testing is authorized.
         Use a unique harmless canary; do not send secrets or page contents.
         Correlate callback identifier, time, and callback type.
  NO  -> Use normal reflected/stored/DOM investigation.
```

A callback alone does not prove JavaScript execution: images, links, and other resources can also trigger HTTP requests. Correlate evidence that distinguishes a script execution event from a simple resource fetch.

## 6. Investigate transformations and blocking

Probe important characters independently and compare:

- Original request.
- Raw server response.
- Live browser DOM.
- Browser console and execution behavior.

```text
Was the request blocked or changed?
  WAF / CDN / edge block suspected -> Compare normal and modified requests;
                                     record status, headers, and block page.
  Application validation suspected -> Identify validation response and server behavior.
  Output encoding / sanitization   -> Determine the exact transformation and whether
                                     the final context remains safe.
  No visible transformation        -> Continue context-matched testing; absence of
                                     transformation is not proof of execution.
```

A `403`, `406`, CAPTCHA, or connection reset does not prove XSS exists or does not exist. Do not spend the assessment on random bypass attempts. Use `03-Filter-and-WAF-Investigation.md` when filtering evidence exists.

## 7. Choose a payload only after context identification

Use `02-XSS-Payload-Library.md` as a reference, not as a list to spray across every parameter.

- HTML text → a minimal element/event candidate appropriate to the parser context.
- Quoted/unquoted attribute → test the actual quote and delimiter behavior.
- JavaScript string/expression → match the quote, escape, and syntax context.
- URL attribute → verify scheme handling and URL validation.
- DOM flow → test the identified source-to-sink path in the browser.
- Stored field → verify the exact later render location.
- Blind flow → use only an authorized harmless callback canary.

Use the smallest non-destructive proof that demonstrates execution. Avoid credential collection, cookie exfiltration, persistence beyond the authorized test, or actions on other users.

## 8. Verify with the browser

A scanner result or a reflected marker is only a lead. Confirm:

- The exact request and account/role reproduce the behavior.
- The browser parses the value in the identified context.
- JavaScript/event execution actually occurs, not merely text reflection or a console syntax error.
- Any required click, hover, focus, load, or navigation is documented.
- CSP, Trusted Types, sandboxing, and browser behavior are considered.
- The result reproduces in a clean authorized test session.

If scanner and browser results disagree, prioritize manual investigation and document the difference. Use the automation reference for conservative scanning and triage.

## 9. Report or close the candidate

```text
Was executable behavior reproduced and is the impact meaningful?
  YES -> Preserve minimal evidence, identify source/context/sink, state prerequisites,
         classify reflected/stored/DOM/blind, explain realistic impact, and report.
  NO  -> Record as reflection/filtering/non-executable candidate or inconclusive;
         do not claim XSS without execution evidence.
```

For each confirmed finding, record:

- Asset, endpoint, method, parameter/source, and authentication/role requirements.
- Reflected, stored, DOM, or blind classification.
- Exact output context or DOM sink and relevant transformation.
- Minimal reproducible request and harmless proof.
- Browser/version, interaction, CSP, and other execution conditions.
- Evidence and realistic impact, with secrets redacted.
- Recommended context-aware output encoding, safe DOM API, or maintained sanitizer.

## 10. Quick reference: which file next?

| Current question | Reference |
|---|---|
| Where do I start and what should I test next? | This decision tree |
| How do I run the assessment end-to-end? | `01-XSS-Testing-Workflow.md` |
| Which test fits this exact context? | `02-XSS-Payload-Library.md` |
| Why is input being changed or blocked? | `03-Filter-and-WAF-Investigation.md` |
| How do I use scanners carefully and interpret results? | `04-Automation-Tools-Dalfox-XSStrike.md` |

## Core principle

**Source → Transformation → Context / Sink → Browser interpretation → Demonstrated impact.**

Choose the next test from evidence. Payload selection comes after context identification, not before it.
