# 03 — Filter, Encoding & WAF Investigation

> This file is a practical investigation guide, not a universal WAF-bypass payload dump. Use only within an authorized scope and follow program rate limits.

## 1. Separate the security layers

| Layer | What it does | What a tester should check |
|---|---|---|
| Input validation/filter | Rejects or transforms incoming values | Which characters, structures, or formats are accepted? |
| Output encoding | Represents data safely for a specific output context | Is untrusted data emitted as data, not markup/code? |
| HTML sanitizer | Allows selected HTML while removing unsafe constructs | Is sanitization appropriate, maintained, and applied at the final output? |
| WAF / API gateway | Inspects HTTP traffic and may block/challenge it | Did the request reach the origin? Was it normalized consistently? |
| CSP / Trusted Types | Browser-side defense-in-depth | Does browser policy prevent the tested execution path? |

A WAF block is not proof that the application is secure. A WAF bypass is not proof that the application is vulnerable. Confirm the application's final output and browser behavior.

## 2. Step zero — character-by-character probing

Use a unique marker and test one character at a time. Include only characters relevant to the identified context.

| Character | What to observe |
|---|---|
| `<` and `>` | Passed, entity-encoded, stripped, or rejected? |
| `"` and `'` | Passed, encoded, escaped, or removed? |
| `/` | Passed or removed? Does closing-tag behavior differ? |
| `(` and `)` | Passed or blocked? Are function-call patterns affected? |
| Backtick | Relevant to template-literal contexts |
| `&` | Does entity decoding/encoding occur? |
| `%` | How many URL-decoding passes occur? |
| Backslash | Is it escaped, stripped, or preserved? |
| NUL (`%00`) | Rejected, stripped, or replaced? Do not assume it is a usable separator |

For each probe, record:

1. Exact request value.
2. HTTP status and response headers.
3. Raw response value.
4. Browser DOM value.
5. Whether the character is preserved, transformed, rejected, or absent.

Do not put a real tab or newline in your notes as the two-character string `\\t`/`%09` without explaining the difference. A literal percent-encoded sequence is only decoded if a processing layer actually decodes it.

## 3. Identify which layer blocked or transformed the request

### Common signs of WAF / edge blocking

- WAF-branded block page or challenge.
- Distinctive response headers or request identifiers.
- A consistent block response before application-specific content appears.
- Rate-limit response such as HTTP 429.

These are clues, not proof. Application code can also return 403/400, and WAFs do not always identify themselves.

### Common signs of application validation

- Application-specific validation message.
- Same application layout and request-specific error handling.
- A parameter is accepted in one format but rejected by application logic in another.

Again, confirm by comparing normal and test requests. Do not infer the responsible layer from status code alone.

## 4. Bypass families — when they are relevant

### A. Case variation

Example:

```html
<ScRiPt>alert(1)</sCrIpT>
```

Use when a case-sensitive denylist is suspected. HTML tag and attribute names are case-insensitive to the browser, but a modern filter may normalize case before checking.

### B. Alternate elements and event attributes

Examples:

```html
<svg onload=alert(1)>
<img src=x onerror=alert(1)>
<details open ontoggle=alert(1)>x</details>
```

Use only when the application permits HTML parsing and does not comprehensively remove unsafe event-handler attributes. Event timing differs; not every event fires automatically in every insertion context.

### C. Custom/unknown tag names

Example:

```html
<xss-test onmouseover=alert(1)>hover</xss-test>
```

Tests a denylist that blocks known tag names but permits arbitrary elements and event attributes. The custom tag is not what executes; the event handler is.

### D. Whitespace and separators

Examples:

```html
<svg	onload=alert(1)>
<svg/onload=alert(1)>
```

The first example contains a real tab between the element and attribute. The second tests slash handling in the HTML tokenizer. Neither is guaranteed to evade a parser-aware filter. Whitespace inside an attribute name (for example, `on error`) breaks the attribute name; it is not a valid spelling of `onerror`.

### E. Context-specific encoding

Examples:

```javascript
\u0061lert(1)
```

```html
javascript:&#97;lert(1)
```

These belong to different parsers. JavaScript Unicode escapes are interpreted by the JavaScript parser in code/identifier contexts. HTML character references are decoded by the HTML parser in applicable HTML attribute/text contexts. Neither is a universal encoding trick.

### F. URL decoding and double encoding

Single URL encoding:

```text
%3Csvg%20onload%3Dalert(1)%3E
```

Double URL encoding:

```text
%253Csvg%2520onload%253Dalert(1)%253E
```

These are diagnostic representations, not automatically executable payloads. They matter only if the request passes through different numbers of decoding operations and the final value reaches an unsafe HTML parsing context.

HTML entity decoding in ordinary text does not automatically reparse the resulting `<` character as a new tag. A second decode/reparse step or unsafe sink must be established.

### G. Polyglots

Polyglots combine quote, comment, tag, and context-breaking syntax to test multiple possible contexts. They are often noisy and difficult to interpret. Prefer context identification and a minimal payload. Use a polyglot only as a controlled exploratory check when the context is genuinely unknown and the program permits it.

### H. Sanitizer / parser mismatch (mXSS)

Mutation XSS can arise when sanitization, serialization, browser parsing, or later DOM mutation interpret markup differently. It is not solved by memorizing a generic bypass string. Identify the sanitizer, how it is called, whether content is modified after sanitization, and how the browser reparses the result.

## 5. WAF-specific testing discipline

1. Confirm whether the target is behind an edge WAF/API gateway using passive evidence first.
2. Establish a baseline request with harmless input.
3. Run a small, low-rate, context-appropriate test.
4. Compare allowed and blocked responses.
5. Respect `Retry-After`, 429 responses, program rules, and explicit request caps.
6. Stop if the program prohibits bypass testing or if the target begins degrading.
7. Reproduce any candidate only in a way allowed by the rules of engagement.

Do not treat IP rotation, high-volume retries, or aggressive rate-limit evasion as normal testing. They may violate program policy and do not improve proof of the underlying XSS flaw.

## 6. Understand Dalfox WAF options

Dalfox v3 distinguishes payload mutation from request pacing:

| Option | Meaning |
|---|---|
| `--waf-bypass=auto` | Apply supported bypass mutations/encoders based on detected WAF. This is the documented default in the current CLI reference |
| `--waf-bypass=off` | Detect/report WAF but do not mutate payloads for bypass |
| `--force-waf <name>` | Override the detected WAF fingerprint with a known name; do this only when you have evidence |
| `--waf-evasion` | Adaptive request pacing/jitter and cooldown behavior around blocked-response clusters; it is not itself a payload-encoding bypass |
| `--rate-limit <n>` | Cap total outgoing requests per second |
| `--skip-waf-probe` | Skip active WAF probing; passive fingerprinting can still occur |

Example for an authorized lab with a conservative rate:

```bash
dalfox scan 'https://LAB-HOST/search?q=test' \
  --waf-bypass=auto \
  --waf-evasion \
  --rate-limit 2 \
  --workers 2
```

Do not force a vendor name just because a response looks familiar. A wrong fingerprint can cause misleading behavior. Check `dalfox scan --help` because flags can change between versions.

## 7. Interpret outcomes correctly

| Outcome | What it tells you | What to do next |
|---|---|---|
| 403 / WAF block page | The request was blocked somewhere | Identify whether edge or app; do not claim the app is secure |
| 400 validation error | Request may be rejected by application or gateway | Inspect error source and accepted input format |
| 429 | Rate limit reached | Stop or slow down according to program policy |
| Reflected marker, no execution | Reflection exists, XSS not established | Inspect output context and browser DOM |
| Encoded text in response | Encoding may be functioning | Check exact context and whether another decode/reparse occurs |
| Scanner reports no XSS | No finding was confirmed in that scan | Verify scope, authentication, parameter coverage, and manual sources/sinks |
| Scanner reports XSS | Candidate finding | Reproduce manually in a browser before reporting |

## 8. Reporting a filter/WAF-related XSS

Record the two layers separately:

- **Edge/WAF observation:** what request was blocked/allowed and what evidence identifies the edge response.
- **Application behavior:** what input reached the app, how it was transformed, where it was reflected, and what the browser executed.

A good report states the exact filter gap and the minimal PoC. Do not simply write “WAF bypassed” unless the WAF layer was actually identified and the test was permitted.

## 9. Defensive takeaway

The primary fix is application-side:

- Context-aware output encoding.
- Safe DOM APIs such as `textContent` for plain text.
- Avoid unsafe HTML sinks unless necessary.
- Use a maintained sanitizer if user-supplied HTML is a real product requirement.
- Apply consistent decoding/normalization before validation.
- Avoid modifying sanitized markup in ways that reintroduce unsafe content.
- Use CSP and WAF as additional defense-in-depth, not as the primary XSS fix.

## References

- [OWASP XSS Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)
- [OWASP Input Validation Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Input_Validation_Cheat_Sheet.html)
- [PortSwigger XSS Contexts](https://portswigger.net/web-security/cross-site-scripting/contexts)
- [Dalfox CLI Reference — WAF](https://github.com/hahwul/dalfox/blob/main/docs/content/reference/cli.md)
