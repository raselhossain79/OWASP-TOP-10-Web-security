# 03 — Input Reflection and Filter Investigation

## 1. Purpose

This file explains how to investigate what happens to a controlled input before it reaches the browser. The goal is not to collect many filter-bypass strings. The goal is to learn whether the application reflects, transforms, encodes, sanitizes, stores, or blocks the value—and whether that behavior is safe for the final output context.

## 2. Establish a baseline

For each candidate input:

1. Send a normal, unique marker such as `XSS_TEST_2026_01`.
2. Capture the full request and response.
3. Search the response body for the marker.
4. Check whether it appears in a later page or API response.
5. Inspect the live DOM after JavaScript runs.
6. Record whether the value appears once or in multiple locations.

Use a unique marker to distinguish your test from application content and avoid relying on a generic word that may occur elsewhere.

## 3. Reflection map

Record every location where the marker appears.

| Location | What to inspect |
|---|---|
| HTML text node | Is the marker text or parsed markup? |
| HTML attribute | Is it inside quotes? Which attribute? |
| Script block | Is it embedded in a JavaScript string or data structure? |
| URL attribute | Is the URL scheme controlled or restricted? |
| JSON response | Is the response later inserted into the DOM? |
| DOM after load | Which script created or changed the node? |
| Stored view | Does the value reappear after navigating or logging in again? |
| Internal/privileged view | Does an approved second account or reviewer view render it? |

A value safely encoded in one location may be unsafe in another. Map all relevant sinks.

## 4. Identify transformations

Use controlled input variations and compare the output. Change one characteristic at a time.

Examples of characteristics to observe:

- `<` and `>`
- Single and double quotes
- Ampersand (`&`)
- Forward slash (`/`)
- Parentheses and equals sign
- Whitespace and line breaks
- Unicode characters
- Percent-encoded input
- HTML entities

For each variation, record whether the application:

- Rejects the request.
- Removes the character.
- Replaces it with another value.
- HTML-encodes it.
- URL-decodes it once or more than once.
- Normalizes Unicode or whitespace.
- Stores the original value but transforms it when rendering.
- Produces different behavior between server response and live DOM.

Do not assume a transformation is a security control. Verify whether it is correct for the actual output context.

## 5. Controlled differential testing

Use a small experiment matrix:

| Test | Change | Question |
|---|---|---|
| Baseline | Plain unique marker | Where does the value appear? |
| Delimiter test | Add one quote or angle bracket | Is the context escaped or breakable? |
| Encoding test | Send encoded equivalent | Is decoding performed before or after validation? |
| Case/whitespace test | Change case or spacing | Is filtering lexical or parser-based? |
| Repetition test | Duplicate a delimiter or marker | Does normalization alter structure? |
| Persistence test | Submit then revisit | Is the value stored and rendered later? |
| Client-side test | Change query/hash/storage value | Does a client-side source reach a sink? |

Keep a record of the exact request, response, and browser result for each test. Avoid sending large payload lists before you understand the context.

## 6. WAF and server-side filtering investigation

A blocked request does not automatically mean the input is safe. It means a control rejected that request shape.

A disciplined approach:

1. Establish a baseline request that the application accepts.
2. Add one harmless test characteristic at a time.
3. Identify whether the response comes from the application, reverse proxy, CDN, or WAF where possible.
4. Compare status, response headers, body, timing, and any request identifiers.
5. Determine whether the block is based on a character, pattern, encoding, content type, endpoint, or request rate.
6. Check whether the same value is handled differently in another legitimate rendering path.
7. Stop if testing exceeds program rules, rate limits, or causes service instability.

Do not treat a generic WAF block page as proof that a vulnerability is absent. Equally, do not treat a filter response as permission to aggressively evade controls. Stay within authorization and use minimal differential tests.

## 7. Encoding and decoding considerations

Common representations include:

- URL percent encoding.
- HTML entity encoding.
- JavaScript string escaping.
- JSON serialization.
- Unicode normalization.

These mechanisms are not interchangeable. Encoding must match the output context and should occur as late as practical, at the point where data is rendered. Decoding untrusted data repeatedly can reintroduce characters that earlier checks did not see.

Record the order of operations where possible:

```text
Input -> URL decoding -> validation -> storage -> template encoding -> browser parsing
```

For DOM-based behavior:

```text
URL/storage/message -> client-side transformation -> DOM sink -> browser parsing
```

## 8. Sanitizer investigation

If the application allows rich text, identify the sanitizer and its policy where possible.

Check:

- Whether it uses an allowlist or a denylist.
- Whether event-handler attributes are removed.
- Whether dangerous URL schemes are rejected.
- Whether SVG, MathML, iframe, style, and other complex markup are allowed.
- Whether sanitization happens before or after later transformations.
- Whether the sanitized value is subsequently inserted into a different context.

Do not claim a sanitizer bypass based only on unusual output. Confirm that the browser executes the resulting content in the actual application context.

## 9. Reporting filter behavior accurately

Describe what was observed rather than guessing the implementation.

Good:

> The application returned HTTP 403 when the test value contained a quote. A separate parameter rendered the same value into a DOM HTML sink. Browser verification confirmed script execution on that page.

Avoid unsupported claims such as:

> The WAF is bypassed because it uses a regex.

Unless the implementation is known, describe it as observed filtering behavior or a suspected validation weakness.

## 10. Investigation worksheet

```text
Input point:
Baseline marker:
Reflection locations:
Output context(s):
Characters tested:
Transformations observed:
WAF / proxy response indicators:
Stored or reflected:
Client-side processing:
Sanitizer / encoder evidence:
Browser execution result:
Next hypothesis:
```
