# 02 — Source, Sink, and Context Analysis

## 1. Purpose

The central task in DOM and modern client-side XSS testing is tracing attacker-controlled data from a **source** to a **sink**. Keep the JavaScript knowledge focused on understanding that data flow; full application development knowledge is not required for initial vulnerability analysis.

## 2. Source: where the data comes from

A source is a location from which client-side code can obtain data that may be influenced by a user or an external party.

Common sources include:

| Source | Example | Investigation question |
|---|---|---|
| Query string | `location.search` | Does code read a parameter and render it? |
| Fragment | `location.hash` | Does a hash-change handler process it? |
| Full URL | `location.href` | Is the URL parsed or copied into the page? |
| Referrer | `document.referrer` | Is the referring URL displayed or inserted into HTML? |
| Web storage | `localStorage`, `sessionStorage` | Can an attacker influence the stored value? |
| Messaging | `message` event / `postMessage` | Is `event.origin` validated and is `event.data` trusted? |
| Server data | API response, profile field | Can a user control the stored value that the client later renders? |

A source is not automatically a vulnerability. The value must reach an unsafe sink in an exploitable context.

## 3. Sink: where the data is used

A sink is an operation that uses the value in a way that may cause the browser to interpret it as markup, script, or another active resource.

### Higher-risk DOM sinks to investigate

| Sink | Why it matters | Safer direction |
|---|---|---|
| `element.innerHTML` | Parses a string as HTML | `textContent` for plain text; safe DOM construction for markup |
| `element.outerHTML` | Replaces an element using parsed HTML | Avoid untrusted string assignment |
| `document.write()` | Writes parsed markup into the document | DOM APIs and text nodes |
| `insertAdjacentHTML()` | Parses a string as HTML | `insertAdjacentText()` or safe DOM construction |
| `iframe.srcdoc` | Parses supplied content as a document | Avoid untrusted HTML; isolate with carefully designed sandboxing where appropriate |
| `eval()` / `Function()` | Treats a string as JavaScript | Avoid dynamic code evaluation |
| Timer string arguments | Can evaluate string code in some APIs | Pass a function callback, not a string |
| Script URL assignment | May load or execute active content depending on scheme and context | Validate allowed URLs and schemes; avoid attacker-controlled script URLs |

The presence of a sink in code is not sufficient by itself. Determine whether the specific attacker-controlled value reaches it and whether any intervening controls make the use safe.

### Usually safer text-oriented APIs

- `textContent` inserts text rather than parsing it as HTML.
- `innerText` works with rendered text semantics rather than parsing supplied HTML.
- `createTextNode()` creates a text node.
- `setAttribute()` is not universally safe: safety depends on the attribute. Setting `onclick`, `srcdoc`, or a dangerous URL attribute with untrusted data can still be unsafe.

## 4. Trace the data flow

Use this sequence:

1. Find the source reference in client-side code or runtime behavior.
2. Identify the value that source returns.
3. Follow assignments, function arguments, concatenation, decoding, and transformations.
4. Identify the final DOM or execution sink.
5. Determine whether a sanitizer or context-aware encoder is applied before the sink.
6. Verify the behavior in the browser with a harmless marker.

Illustrative vulnerable flow:

```javascript
const value = new URLSearchParams(location.search).get('q');
result.innerHTML = value;
```

The source is the query parameter `q`. The sink is `innerHTML`. The value is passed to an HTML parser without a safe text-oriented operation.

Illustrative safer flow for plain text:

```javascript
const value = new URLSearchParams(location.search).get('q');
result.textContent = value;
```

Here the browser treats the value as text, not markup. Still inspect other rendering paths; one safe sink does not prove every use is safe.

## 5. Output context analysis

The same characters behave differently in different contexts. Identify the exact context before selecting a test.

### A. HTML text context

Example:

```html
<div>USER_VALUE</div>
```

Determine whether special characters are encoded as text or parsed as markup. A harmless marker can establish reflection; then use a minimal context-appropriate proof only if authorized.

### B. HTML attribute context

Example:

```html
<input value="USER_VALUE">
```

Check whether quotes and special characters are encoded and whether the attribute is quoted. Also identify the attribute type. A normal text attribute differs from event-handler attributes and URL-bearing attributes.

### C. JavaScript string context

Example:

```html
<script>
  const searchTerm = 'USER_VALUE';
</script>
```

HTML escaping alone may not be sufficient for JavaScript string contexts. Determine the quoting style, escaping rules, and whether the value is inserted into executable code or serialized data. Prefer safe serialization and avoid constructing scripts from untrusted strings.

### D. URL context

Example:

```html
<a href="USER_VALUE">Open</a>
```

Check both HTML attribute encoding and URL scheme validation. Escaping quotes does not make a dangerous URL scheme safe. Allowlist expected schemes and destinations where possible.

### E. CSS context

Example:

```html
<div style="USER_VALUE"></div>
```

CSS parsing has its own syntax and risks. Avoid placing untrusted input into CSS source. Prefer fixed class names or validated property values.

### F. DOM context

A value may not appear in the original HTML response at all. It can be created after page load by JavaScript. Inspect the live DOM, event handlers, and runtime call flow rather than relying only on View Source.

## 6. Important distinctions

### View Source vs live DOM

- **View Source / raw response:** helps identify server-rendered content.
- **Elements panel:** shows the browser's current DOM after parsing and JavaScript changes.
- **Network response:** shows the data returned by the server or API.

A value can be absent from the raw response but appear in the live DOM because client-side code inserted it.

### HTML encoding vs sanitization

- **Encoding** converts characters so they are treated as data in a specific output context.
- **Sanitization** parses or filters content according to an allowlist or policy.

Neither should be assumed effective without identifying the context and how the result is later used.

### Source is not sink

`location.search` is a source. `innerHTML` is a sink. A vulnerability requires a dangerous data flow between them, not merely the presence of either API.

## 7. Practical browser investigation

- Search loaded source files for source names such as `location.search`, `location.hash`, `document.referrer`, `localStorage`, and `postMessage`.
- Search for sink names such as `innerHTML`, `outerHTML`, `document.write`, `insertAdjacentHTML`, `srcdoc`, `eval`, and `Function`.
- Set breakpoints near the assignment or sink and inspect the value immediately before use.
- Use DOM breakpoints when an element is unexpectedly modified.
- Compare the raw response, API response, and live DOM.
- Record the exact source, transformation, sink, and context in the finding notes.

## 8. Source-to-sink worksheet

```text
Page / component:
Source API or input:
Attacker-controlled value:
How the value is controlled:
Transformations / decoding:
Intermediate variables / functions:
Final sink:
Output context:
Encoding / sanitizer:
Browser observation:
Harmless execution proof:
Conclusion:
```

## 9. Remediation principles

- Prefer text-oriented DOM APIs for untrusted text.
- Use context-aware output encoding for server-rendered templates.
- Avoid dynamic code evaluation and string-built scripts.
- Validate URL schemes and destinations separately from HTML escaping.
- Use a maintained HTML sanitizer with a strict allowlist when rich HTML is a required feature.
- Treat values from storage, APIs, postMessage, and other same-origin components as untrusted unless their integrity is established.
- Use CSP and Trusted Types as defense-in-depth controls, not as substitutes for safe data handling.
