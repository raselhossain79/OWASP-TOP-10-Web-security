# Path Traversal — Encoding and Filter Bypass Beyond the Academy Labs

## 1. Why This File Exists

File 02 covers the six bypass variants PortSwigger's Academy labs test for. Real targets, and real bug bounty programs, use filter implementations that don't line up exactly with any one of those six — and WAFs/CDNs add another layer of filtering on top of the application's own. This file covers additional encoding and separator tricks that routinely work against filters the lab set doesn't specifically model, plus the general principle each one demonstrates so it can be adapted to a filter you haven't seen before.

## 2. Overlong UTF-8 Encoding

```
GET /image?filename=..%c0%ae%c0%ae/etc/passwd HTTP/1.1
```

### Mechanism

- A single `.` character has the standard UTF-8 encoding `0x2e` (one byte). The UTF-8 specification also technically allows the same code point to be represented using *more bytes than strictly necessary* — a so-called "overlong" encoding. `%c0%ae` is a two-byte overlong encoding of `.`.
- A strict, spec-compliant UTF-8 decoder should reject overlong sequences outright (this is mandated specifically because overlong encodings have historically been used to bypass filters). However, many URL-decoding and path-normalization layers are **not** strict — some will silently decode `%c0%ae` to `.` anyway, for leniency/compatibility reasons.
- If the access-control filter checks for the literal ASCII byte `.` (`0x2e`) and doesn't see it in the raw request (because the bytes present are `%c0%ae`, not `%2e`), the filter passes the request. If the downstream decoder is lenient and converts `%c0%ae%c0%ae` into `..` anyway, the traversal sequence reconstructs after the filter already approved it — the same "filter inspects one representation, execution uses another" pattern as the double-decode variant in file 02.
- This is a legacy technique (it was notably used against early IIS/Unicode-based path checks), but worth knowing because it generalizes: **any character-encoding scheme with multiple valid representations for the same byte or code point is a potential filter bypass**, not just UTF-8.

## 3. Backslash and Mixed Separators (Windows Targets)

```
GET /image?filename=..\..\..\windows\win.ini HTTP/1.1
GET /image?filename=..\/..\/..\/etc/passwd HTTP/1.1
```

### Mechanism

- Windows treats both `/` and `\` as valid path separators; Unix/Linux filesystems treat `\` as an ordinary filename character, not a separator.
- A filter written with only `/`-based traversal in mind (checking for `../` specifically) can be bypassed on a **Windows-hosted** application by using `..\` instead — the filter's substring check for `../` never matches `..\`, but the Windows filesystem API resolves `..\` as "go up one directory" identically to how it resolves `../`.
- The mixed form `..\/` is sometimes effective against filters or frameworks that normalize one separator type but not the other before the check runs, or that check for an exact sequence (`../`) rather than either separator followed by two dots.
- **Testing implication:** always identify or infer the back-end OS (response headers, error messages, timing, or simply "does `..\` behave differently from `../`") and test both separator styles — don't assume a `/`-based filter was written with Windows deployment in mind, or vice versa.

## 4. The `..;/` Path-Parameter Trick (Tomcat / Java Servlet Containers)

```
GET /admin/..;/images/../../../etc/passwd HTTP/1.1
```

### Mechanism

- Older versions of Apache Tomcat (and some other Java servlet containers) support **path parameters** — a semicolon-delimited segment within a URL path component, originally intended for session tracking (`;jsessionid=...`) or other per-segment metadata, per the URI spec.
- A front-end access-control rule or reverse-proxy ACL that pattern-matches the literal path `/admin/` may not recognize `/admin;/` or `/admin/..;/` as "the same" protected path, because the semicolon segment looks like an unrecognized, unmatched component to a naive string-matching rule.
- Tomcat's own URL parsing, however, strips path parameters (everything from `;` to the next `/`) **before** final routing — so `/admin/..;/images/` is treated internally as equivalent to `/admin/../images/`, i.e. a traversal out of `/admin/`.
- This is functionally the same category of bug as the URL-matching discrepancies in the Broken Access Control series (case mismatch, suffix pattern mismatch, trailing slash) — a front-end rule and a back-end router disagreeing about what a URL "means" — just manifesting through servlet-container-specific path-parameter handling instead of case or suffix normalization.

## 5. Unicode Normalization Bypass

### Mechanism

- Some filters compare the raw input string against a blocklist of dangerous characters/sequences, but a later stage of the application performs **Unicode normalization** (e.g. NFKC normalization, common when handling internationalized filenames or usernames) before the string is actually used in a path operation.
- Certain Unicode code points that are visually or semantically similar to `.` or `/` — fullwidth variants, or characters that normalize *to* `.`/`/` under NFKC — can pass a filter that only checks for the ASCII characters, then collapse into the dangerous ASCII equivalent once normalization runs downstream.
- This generalizes the same lesson as overlong UTF-8 encoding: wherever a system performs **any transformation** (decoding, normalization, case-folding) on a string *after* a security check has already run on that string, the pre-transformation and post-transformation views can disagree, and that disagreement is the bypass surface.

## 6. Case-Based Bypass on Case-Insensitive Filesystems

```
GET /image?filename=../../../ETC/PASSWD HTTP/1.1
```

### Mechanism

- A filter implemented as a case-sensitive blocklist (e.g. rejecting input containing the literal lowercase string `etc/passwd` as an extra layer on top of traversal blocking) can be bypassed trivially if the underlying filesystem is case-insensitive (default on Windows and on macOS's default HFS+/APFS configuration, though not on most Linux filesystems).
- This is a narrow, situational bypass — most real filters don't blocklist specific target filenames at all (blocklisting target files instead of validating the resolved directory is itself a weak design) — but it's a quick, free test worth trying whenever a filter's exact matching logic is unknown, especially against Windows- or macOS-hosted targets.

## 7. Generalizing to WAF/Gateway Evasion

Every technique in this file shares one structural property: **the component doing the security check and the component doing the final resolution are looking at different representations of the same input.** This is worth internalizing as a standalone testing heuristic, because it applies far beyond path traversal:

- Any WAF rule that pattern-matches on the *raw* request (before decoding) can potentially be bypassed by any encoding the back-end application will still decode.
- Any filter that runs *once* can potentially be bypassed by a payload that reconstructs itself after that single pass (file 02, Variant 3's principle, generalized).
- Any filter that validates a *prefix or suffix* of a string, rather than the string's fully resolved/normalized form, is checking the wrong thing by construction.

When probing an unfamiliar filter, a practical checklist is: try raw traversal first, then single URL-encoding, then double URL-encoding, then the platform's non-standard separator (`\` on suspected Windows targets, `;` path-parameter tricks on suspected Java/Tomcat targets), then overlong/Unicode variants — roughly in order of how likely each is to be the *specific* gap present, informed by whatever you can infer about the back-end stack.

## 8. Real-World Notes

- Several of these techniques (overlong UTF-8, the Tomcat `;` trick) are specifically associated with historical CVEs rather than being purely theoretical — they're documented, named bypass classes, not novel research, which is exactly why they're worth having memorized rather than rediscovering from scratch on an engagement.
- In bug bounty programs, a traversal finding that's blocked by the *first* technique you try is not a dead end — try at least two or three of the encoding variants in this file before concluding the endpoint is genuinely unexploitable. Many programs' own triagers have seen the basic `../` payload blocked and closed reports as invalid, only for a researcher to resubmit successfully with a double-encoded or separator-swapped variant.
