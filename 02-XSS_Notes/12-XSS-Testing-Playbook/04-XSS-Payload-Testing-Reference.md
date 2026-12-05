# 04 — XSS Payload Testing Reference

## 1. Purpose and safety

This is a small reference for choosing a harmless test based on the observed output context. It is not a list to spray blindly into every parameter.

Use these examples only against systems you own or are explicitly authorized to assess. Prefer a visible, non-destructive proof such as `alert(document.domain)` or a DOM marker. Do not collect cookies, session tokens, credentials, private page content, or other users' data.

## 2. Start with a marker, not an execution payload

First submit a unique inert marker:

```text
XSS_MARKER_7f31
```

Locate it in the raw response and live DOM. Identify the exact context before choosing a test.

## 3. Minimal context-oriented examples

The examples below are illustrative. They may not work in every context, and a failed example does not prove the output is safe.

### A. HTML text context

Observed output:

```html
<div>USER_VALUE</div>
```

Initial context probe:

```text
<em>XSS_MARKER</em>
```

If the browser renders the marker as an element rather than text, HTML parsing is occurring. Only then consider a minimal event-based proof in an approved test environment, for example:

```html
<img src=x onerror=alert(document.domain)>
```

### B. Quoted HTML attribute context

Observed output:

```html
<input value="USER_VALUE">
```

First determine whether the value remains safely inside the quoted attribute and whether quotes are encoded. Do not assume an attribute is safe solely because it is quoted. The attribute name matters: a normal text attribute differs from an event-handler or URL-bearing attribute.

Use a harmless delimiter marker to test whether the browser's DOM structure changes, then verify the final attribute and node in DevTools.

### C. JavaScript string context

Observed output:

```html
<script>
  const value = 'USER_VALUE';
</script>
```

Inspect the exact quote style and escaping behavior. A string value safely serialized as JSON is different from raw concatenation into executable JavaScript. Use a controlled marker and inspect the script source and runtime value before attempting any execution proof.

### D. URL-bearing attribute context

Observed output:

```html
<a href="USER_VALUE">Open</a>
```

Check both HTML attribute encoding and URL scheme validation. A value can be properly quoted and still be an unsafe URL. Verify the final parsed property in DevTools and whether the application restricts schemes and destinations.

### E. DOM-based source-to-sink test

Illustrative vulnerable flow:

```javascript
const value = new URLSearchParams(location.search).get('q');
output.innerHTML = value;
```

Start with a plain marker in `q`, set a breakpoint near the sink, and inspect the value immediately before assignment. Use the minimum harmless proof needed to confirm whether the browser parses attacker-controlled markup.

### F. Stored XSS test

Use a dedicated test account and a reversible content field. Submit a unique marker, navigate away, reload, and inspect every relevant display location. Use a harmless execution proof only where explicitly permitted. Remove the stored test content after testing.

### G. Blind XSS test

Only use a callback endpoint approved by the engagement or lab. Use a unique identifier to correlate the submission. Prefer a callback that proves a controlled test page was processed; do not build a payload that reads or exports page contents, cookies, local storage, or tokens. Confirm with the program whether testing internal users or administrative workflows is permitted.

## 4. Reflection and execution are separate findings

| Observation | What it proves |
|---|---|
| Marker appears in response | Input is reflected in that response |
| Marker appears in live DOM | Client-side or parser-created DOM contains the value |
| Markup appears as an element | Browser parsed the value as markup |
| Harmless script proof executes | Script execution is demonstrated in that context |
| Stored value executes for another approved test account | Stored cross-user execution is demonstrated |
| Approved OAST callback occurs | A controlled external interaction occurred; determine whether it proves execution or only resource processing |

## 5. Context-first payload selection

Use this order:

1. Identify the exact context.
2. Determine whether the value is encoded, sanitized, or parsed.
3. Test a minimal context transition with an inert marker.
4. Select a proof that is appropriate to that context.
5. Verify execution in the actual browser and page.
6. Preserve the minimum evidence required.

Do not copy a payload that worked in an HTML text node into a JavaScript string, attribute, URL, CSS, or DOM context without re-analysis.

## 6. Why payloads fail

A test can fail because:

- The input is encoded correctly for the context.
- The sanitizer removes the relevant markup or attribute.
- The payload does not match the parser context.
- A framework or browser transformation changes the value.
- The code path does not execute in the tested workflow.
- CSP or Trusted Types blocks the execution path.
- The scanner or proxy changed the request.
- The stored value is rendered only to a different role or later workflow.

Record the observed reason where possible. Do not jump from “payload blocked” to “WAF bypass required.”

## 7. Payload notes template

```text
Input / parameter:
Output context:
Source:
Sink:
Marker used:
Test representation:
Observed transformation:
Proof used:
Browser result:
CSP / browser control:
Conclusion:
```
