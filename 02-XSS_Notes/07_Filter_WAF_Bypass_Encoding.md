# 07 — Filter & WAF Bypass, Encoding Evasion

## Scope of This File vs. File 06

File 06 (CSP) covers bypassing the browser's own execution policy after a payload has reached the page. This file covers the earlier stages: getting input past server-side filtering, HTML sanitization, output encoding inconsistencies, and Web Application Firewall (WAF) inspection.

These are distinct security mechanisms:

- **Input Filtering:** Blocks or modifies specific characters, keywords, tags, or patterns.
- **Output Encoding:** Converts special characters into a representation that prevents them from being interpreted as executable markup or code in the relevant context.
- **HTML Sanitization:** Removes or modifies dangerous HTML elements, attributes, and other constructs while preserving permitted HTML.
- **WAF:** Inspects HTTP traffic and attempts to detect and block malicious requests.
- **CSP:** Restricts which scripts and other resources the browser is allowed to execute or load.

A payload passing through a WAF does not automatically mean XSS is possible. It must still reach an executable browser context.

---

## Step Zero: Character-by-Character Probing (Always Do This First)

Before attempting any bypass, determine exactly what the application does with individual special characters.

Submit each character independently and inspect the response.

| Character | Possible outcomes |
|---|---|
| `<` `>` | Passed through / HTML-entity-encoded / stripped |
| `"` `'` | Passed through / HTML-entity-encoded / backslash-escaped / stripped |
| `/` | Passed through / stripped |
| `(` `)` | Passed through / stripped / encoded |
| Backtick `` ` `` | Passed through / stripped |
| `&` | Passed through / entity-encoded |
| `%` | Passed through / URL-decoded / normalized |
| `\` | Passed through / escaped / stripped |
| NUL (`%00`) | Rejected / stripped / replaced / inconsistent handling |

### What to Inspect

Do not rely on only one representation.

1. **Raw HTTP Response:** Determine what the server actually returned.
2. **View Source:** Inspect the original HTML response.
3. **DOM Inspector:** Check how the browser constructed the DOM.
4. **Browser Behavior:** Determine whether the final result is interpreted as executable code or ordinary data.

For example:

Input:

```html
<script>alert(1)</script>
```

Response:

```html
&lt;script&gt;alert(1)&lt;/script&gt;
```

This may be safe in an ordinary HTML text context. However, the same value could become dangerous if another processing step places it into an unsafe HTML parsing sink.

**Important:** Reflection does not automatically mean XSS. Always identify the final execution context.

---

## Technique 1 — Tag/Attribute Allowlist Bypass via Unexpected Elements

When `<script>` is specifically blocked or removed but other HTML elements are allowed, test alternative elements that support event handlers.

Example:

```html
<svg onload=alert(document.domain)>
```

Breakdown:

- `<svg>` is a legitimate SVG element.
- `onload` is an event-handler attribute.
- The load event can execute the handler without requiring a click.
- This can work when a filter blocks script tags but does not properly restrict event-handler attributes.

Other alternatives:

```html
<img src=x onerror=alert(document.domain)>
```

```html
<video><source onerror=alert(document.domain)>
```

```html
<details open ontoggle=alert(document.domain)>
```

Important details:

- `img src=x onerror=...` relies on a failed image load.
- `details open ontoggle=...` relies on a toggle event. Its timing and behavior should be verified in the target browser.
- `<body onload>` is not a universal replacement because an injected fragment does not necessarily create or control the document's body element.
- Event-handler execution depends on the insertion method, browser parsing, and the element's actual event behavior.

**When to use:** When angle brackets survive, but specific dangerous element names are being blocked.

---

## Technique 2 — Custom/Unknown Tag Names

If a filter removes a specific list of known tag names but does not validate arbitrary element names, test a custom or unknown element.

Example:

```html
<xss onmouseover=alert(document.domain)>hover me</xss>
```

Breakdown:

- `<xss>` is not a standard HTML element.
- Browsers can still represent unknown HTML elements in the DOM.
- Standard event-handler attributes can be processed on such elements.
- Hovering over the element triggers the `onmouseover` event.

This can defeat simplistic denylist filters that block known dangerous element names without addressing event-handler attributes.

Important:

- The custom tag itself has no special execution capability.
- The event handler is what makes the example executable.
- `onmouseover` requires user interaction.
- A real custom element or framework component may have additional behavior, so test the actual rendering context.

**When to use:** When specific known tags are blocked but arbitrary tags and event handlers survive.

---

## Technique 3 — Case Variation, Whitespace and Null Bytes

These are three separate parsing and filtering considerations.

### A. Case Variation

HTML tag names and attribute names are case-insensitive.

Example:

```html
<ScRiPt>alert(document.domain)</sCrIpT>
```

```html
<img src=x OnErRoR=alert(document.domain)>
```

A browser's HTML parser treats the mixed-case names equivalently to their lowercase versions.

However, a case-sensitive filter might only search for:

```text
<script>
onerror
```

Therefore, changing case may evade simplistic string matching.

**Limitation:** Modern filters often normalize case before inspection, so this is not a universal bypass.

### B. Whitespace Variation

HTML syntax allows whitespace between an element name and its attributes.

Example:

```html
<svg	onload=alert(1)>
```

The separation above must contain an actual tab character, not the literal characters `%09`.

Another historical variation is:

```html
<svg/onload=alert(1)>
```

Depending on HTML parsing and the exact browser context, the slash can be interpreted as a self-closing marker followed by an attribute. It should be tested rather than assumed to work universally.

Important distinction:

```html
<img src=x on	error=alert(1)>
```

This is not a reliable `onerror` variation. Whitespace inside the attribute name separates it into different tokens.

Also:

```html
<svg%09onload=alert(1)>
```

Only becomes a tab-separated representation if an earlier decoding step actually converts `%09` into a tab before HTML parsing.

### C. Null Byte (`%00`)

A null byte is represented as:

```text
%00
```

Some older software and parsers handled NUL characters inconsistently.

For example, one component might truncate a string at the null byte while another component processes the full input.

This can create parsing or validation inconsistencies.

However:

- Modern browser HTML parsing does not treat NUL as a reliable tag separator.
- NUL characters may be rejected, stripped, or replaced.
- It is not a generally reliable XSS bypass.

**Practical takeaway:** Investigate null-byte handling only when there is evidence of inconsistent processing between components.

---

## Technique 4 — Double Encoding

Double encoding is useful when different processing layers decode the same input a different number of times.

Consider the original payload:

```html
<svg onload=alert(1)>
```

Single URL encoding:

```text
%3Csvg%20onload%3Dalert(1)%3E
```

Double URL encoding:

```text
%253Csvg%2520onload%253Dalert(1)%253E
```

### How the Technique Works

Imagine the following processing sequence:

1. The attacker sends the double-encoded input.
2. The WAF decodes it once.
3. The WAF sees the still-encoded representation:

```text
%3Csvg%20onload%3Dalert(1)%3E
```

4. The WAF does not identify it as an HTML tag.
5. The application performs another decoding operation.
6. The application receives:

```html
<svg onload=alert(1)>
```

7. If the application inserts this value into an unsafe HTML context, XSS may become possible.

### Critical Distinction

Double encoding alone does not cause XSS.

The vulnerability depends on inconsistent decoding between the security inspection layer and the application.

Also, HTML entity decoding does not automatically turn decoded text into newly parsed HTML markup.

For example:

```html
&lt;script&gt;alert(1)&lt;/script&gt;
```

In ordinary HTML text content, this is displayed as text rather than executed as a script.

**Core concept: Decode-count mismatch and inconsistent interpretation between components.**

---

## Technique 5 — Encoding Inside Already-Established Contexts

This technique is not necessarily a filter bypass. It is useful when the attacker has already reached a JavaScript or HTML attribute context.

### A. JavaScript Unicode Escapes

Example:

```javascript
\u0061lert(document.domain)
```

Breakdown:

```text
\u0061 = a
```

The JavaScript parser recognizes the Unicode escape inside an identifier.

Therefore:

```javascript
\u0061lert(1)
```

is interpreted as:

```javascript
alert(1)
```

This may evade a filter that only searches for the literal string `alert`.

Important: This works in JavaScript code syntax. If the same characters occur inside an ordinary JavaScript string, they are string data rather than a function call.

### B. HTML Character References

Example:

```html
<a href="javascript:&#97;lert(1)">Click</a>
```

Breakdown:

```text
&#97; = a
```

The HTML parser decodes the character reference while processing the attribute value.

The resulting attribute value can contain:

```text
javascript:alert(1)
```

The browser may then process it as a JavaScript URL when the link is activated, subject to browser security restrictions and applicable policies.

### Important Difference

| Encoding | Decoded by |
|---|---|
| `\u0061` | JavaScript parser |
| `&#97;` | HTML parser |
| `%61` | URL decoding process |

These are not interchangeable.

For example, HTML character references are not generally decoded inside the raw-text contents of a `<script>` element.

**Always identify which parser will process the input.**

---

## Technique 6 — Polyglot Payloads

A polyglot is one payload designed to work across multiple possible parsing contexts.

Possible contexts include:

- HTML body
- HTML attribute
- JavaScript string
- JavaScript URL
- CSS or style context

The objective is to test whether an unknown injection point can be broken out of using one payload.

A typical polyglot may combine:

- Different quote characters.
- JavaScript comments.
- HTML closing tags.
- Mixed-case tag names.
- Event-handler attributes.
- Encoded characters.

### Practical Limitations

- Large payloads are more likely to trigger WAF signatures.
- It may be difficult to understand which part actually worked.
- A payload suitable for one context may be invalid in another.
- Polyglots can produce false negatives when the target uses a different parser or context.

### Recommended Usage

Use a polyglot as an exploratory testing technique when the context is genuinely unknown.

After obtaining an execution result:

1. Identify the exact injection context.
2. Remove unnecessary characters and breakout attempts.
3. Construct a minimal context-specific payload.
4. Verify the result again.
5. Use that minimal payload in the final report.

**Polyglots are useful for triage, not a replacement for context analysis.**

---

## Technique 7 — WAF-Specific Evasion Patterns

Commercial WAFs such as Cloudflare, AWS WAF, Akamai and Imperva inspect incoming traffic using different detection and normalization mechanisms.

Detection is not limited to simple regular expressions. Modern systems may also use request parsing, normalization, signatures, reputation signals, and other inspection mechanisms.

No single evasion technique works against every WAF.

### A. Whitespace and Separator Variation

Examples:

```html
<svg	onload=alert(1)>
```

```html
<svg/onload=alert(1)>
```

The objective is to test whether a WAF expects one specific syntactic representation while the browser accepts another.

### B. String Construction

If a filter blocks the literal word `alert`, a JavaScript expression may construct the property name dynamically.

Example:

```javascript
window['al'+'ert'](1)
```

The JavaScript engine evaluates:

```javascript
'al' + 'ert'
```

as:

```text
alert
```

This illustrates why keyword-only filtering is insufficient.

It is not guaranteed to bypass semantic or normalized inspection.

### C. Encoding and Parser Mismatches

Consider:

```text
Client
  ↓
CDN
  ↓
WAF
  ↓
Reverse Proxy
  ↓
Application
  ↓
Framework
```

Different components may interpret the same input differently.

Potential differences include:

- URL decoding.
- Unicode normalization.
- Character encoding.
- Content-Type parsing.
- Multipart parsing.
- Duplicate parameter handling.
- HTML entity handling.

If the WAF inspects one representation but the application ultimately processes another, the mismatch can create a security gap.

### Important Practical Note

Do not assume an encoding variation bypasses a WAF without testing it directly against the in-scope target.

Always compare the WAF's interpretation with the application's actual processing behavior.

---

## Technique 8 — Canonicalization and Normalization

This concept is closely related to double encoding but deserves separate attention.

Canonicalization means converting different representations of data into a consistent form.

For example:

```text
<  →  %3C
%3C  →  %253C
```

Different processing layers may perform normalization or decoding at different stages.

Potential issues include:

- Multiple URL decoding operations.
- Unicode normalization differences.
- Inconsistent case handling.
- Different character encodings.
- Different interpretations of special characters.

### Why It Matters

Suppose:

```text
WAF → Application → Framework
```

The WAF normalizes input one way, while the application performs additional transformations.

The final value processed by the application may be different from the value inspected by the WAF.

This is particularly important in applications using multiple middleware layers, reverse proxies, and backend services.

**Remember:** The goal is to identify interpretation differences, not to blindly apply more encoding.

---

## Technique 9 — HTML Sanitizer Bypass and Mutation XSS (mXSS)

Input filtering and HTML sanitization are not the same thing.

A rich-text editor or CMS may intentionally allow HTML while using a sanitizer to remove dangerous elements and attributes.

For example:

```html
<svg onload=alert(1)>
```

A sanitizer may remove the event handler or reject the element.

However, security problems can occur if:

- HTML is modified after sanitization.
- Sanitized content is inserted into a different context.
- Different parsers interpret the same markup differently.
- A framework or library changes the markup before the browser processes it.

### Mutation XSS (mXSS)

mXSS is a class of vulnerabilities involving differences between HTML parsing, sanitization, serialization, and subsequent parsing.

A piece of markup may be considered safe during one processing stage but become dangerous after the browser or another component transforms and reparses it.

This is an advanced topic. Understand the concept before spending time on individual mXSS payloads.

---

## Technique 10 — Content-Type and Request Parser Differences

Applications may process different request formats using different parsers.

Common Content-Types:

```http
Content-Type: application/x-www-form-urlencoded
```

```http
Content-Type: application/json
```

```http
Content-Type: multipart/form-data
```

The WAF and the application may not interpret these formats identically.

During authorized testing, investigate:

- Whether the same parameter is accepted through different request formats.
- Whether JSON and form data use different validation paths.
- Whether duplicate parameters are handled consistently.
- Whether the WAF and backend agree about which parameter value is authoritative.
- Whether content decoding differs between the proxy and application.

### Important

Changing Content-Type alone does not create XSS.

The ultimate requirement remains an unsafe output context in which attacker-controlled data becomes executable.

---

## Practical Bypass Workflow

Use the following workflow when investigating an unfamiliar XSS filter.

### Step 1 — Find Reflection

Submit a unique marker:

```text
xss-test-73921
```

Determine where it appears in the response or DOM.

### Step 2 — Identify the Context

Determine whether the value appears in:

- HTML body
- HTML attribute
- JavaScript string
- JavaScript code
- URL attribute
- DOM-based sink

### Step 3 — Perform Character Probing

Test important characters individually:

```text
< > " ' / ( ) ` & % \
```

Record what happens to each one.

### Step 4 — Identify the Filtering Mechanism

Determine whether the application:

- Strips specific tags.
- Blocks specific attributes.
- Encodes special characters.
- Uses a keyword denylist.
- Uses an HTML sanitizer.
- Blocks the request through a WAF.
- Applies multiple decoding operations.

### Step 5 — Select the Relevant Technique

| Observed behavior | Relevant investigation |
|---|---|
| Specific tags removed | Alternate tags / custom tags |
| Case-sensitive matching | Case variation |
| Encoding transformations | Decoding and normalization |
| Keyword blocking | JavaScript Unicode escapes / string construction |
| WAF 403 responses | WAF-layer investigation |
| Sanitizer modifies HTML | Sanitizer behavior / parser differences |
| Different request formats behave differently | Content-Type and parser differences |

### Step 6 — Verify Browser Interpretation

Do not stop at the HTTP response.

Inspect the final DOM and verify whether the browser interprets the result as executable markup or JavaScript.

### Step 7 — Construct a Minimal PoC

Once the exact context and filtering behavior are understood, create the smallest payload that proves execution.

### Step 8 — Document the Result

Record:

- Original input.
- Filtered or transformed output.
- Final injection context.
- Technique used.
- Browser execution result.
- Relevant WAF behavior.
- Actual security impact.

---

## Real-World Engagement Notes

### 1. Application Filter vs. WAF

A WAF block page does not prove that the application itself is secure.

For example:

```text
Request
   ↓
WAF
   ↓
403 Forbidden
```

The application may never have received the request.

When testing, distinguish:

- Request blocked by WAF.
- Request accepted by WAF but rejected by application.
- Request accepted and modified by application.
- Request reaches an unsafe output context.

### 2. WAF Bypass Is Not Automatically an XSS Vulnerability

Successfully bypassing a WAF signature is not sufficient evidence of XSS.

You must demonstrate that attacker-controlled input reaches an executable browser context.

### 3. Denylists Are Not Reliable XSS Defenses

Blocking a few known tags or keywords cannot adequately secure arbitrary HTML or JavaScript contexts.

Appropriate context-aware output encoding and safe HTML sanitization are much stronger defenses.

### 4. Multiple Processing Layers Matter

Modern applications frequently use:

```text
CDN → WAF → Reverse Proxy → Backend → Framework
```

Investigating how these layers decode and normalize input can reveal inconsistencies that are invisible when testing only one component.

### 5. WAF Should Not Be the Primary XSS Defense

Even when a WAF blocks common XSS payloads, the application must still handle untrusted input safely.

A WAF is an additional security layer, not a replacement for secure application development.

---

## Common Mistakes

- Copy-pasting famous bypass payloads without identifying the actual filtering behavior.
- Assuming that reflected input automatically means XSS.
- Confusing HTML entity decoding with HTML reparsing.
- Assuming URL encoding automatically bypasses a filter.
- Treating Null Byte as a universal parsing trick.
- Inserting whitespace inside an attribute name and expecting the original attribute to remain valid.
- Confusing WAF blocking with application-level sanitization.
- Using a polyglot as the final report PoC when a minimal payload would be clearer.
- Spending too much time on WAF bypass before identifying the injection context.
- Assuming that every payload that passes the server will execute despite CSP or other browser restrictions.

---

## Report-Writing Notes

A good XSS report should identify the filtering mechanism and demonstrate the actual security impact.

Include:

1. Vulnerable endpoint and input parameter.
2. Original payload.
3. Characters or strings filtered, stripped, or modified.
4. Observed filtering behavior.
5. Exact bypass technique used.
6. Final browser interpretation.
7. Proof of JavaScript execution.
8. Security impact.

If a WAF is involved, distinguish the two layers.

Example report description:

"The WAF blocked the initial test payload. A different input representation passed the WAF inspection and reached the application. The application subsequently placed the input into an unsafe HTML context, resulting in JavaScript execution."

Only use this description when those behaviors have actually been verified.

### Recommended Remediation

- Apply context-aware output encoding.
- Avoid unsafe DOM APIs such as `innerHTML` when inserting untrusted data.
- Use `textContent` when inserting plain text.
- Use a maintained HTML sanitizer when user-supplied HTML must be supported.
- Avoid modifying sanitized HTML in ways that reintroduce unsafe markup.
- Normalize input consistently before security validation.
- Ensure WAF and application processing agree on request interpretation.
- Use CSP as an additional defense, not the primary fix.
- Keep sanitization libraries and security rules updated.

---

## Key Learning Points

1. Identify the injection context before selecting a bypass.
2. Character-by-character probing reveals how filters transform input.
3. Browser parsing rules can differ from simplistic server-side string matching.
4. Alternate tags and custom elements can expose incomplete denylists.
5. JavaScript Unicode escapes and HTML character references belong to different parsing contexts.
6. Double encoding is primarily useful for investigating decoding inconsistencies.
7. Polyglots are exploratory tools, not ideal final PoCs.
8. WAF bypass and application-level XSS are separate findings that must be investigated independently.
9. Sanitizer and parser differences can lead to advanced vulnerabilities such as mXSS.
10. The final browser interpretation matters more than how the original request looked.

**Final Takeaway:**

Don't search for a bypass payload first. Understand the transformation, identify the context, determine which parser handles the input, and then construct the appropriate bypass.

---

## References

- [PortSwigger — XSS Contexts](https://portswigger.net/web-security/cross-site-scripting/contexts)
- [PortSwigger — XSS Cheat Sheet](https://portswigger.net/web-security/cross-site-scripting/cheat-sheet)
- [OWASP — Cross Site Scripting Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)
- [OWASP — Input Validation Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Input_Validation_Cheat_Sheet.html)
- [DOMPurify — HTML Sanitization Library](https://github.com/cure53/DOMPurify)

---

**Next:** `08_XSStrike_and_Dalfox.md`
