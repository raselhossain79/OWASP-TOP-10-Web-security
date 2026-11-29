# Reflected XSS Protected by CSP, with CSP Bypass

**Difficulty:** Expert  
**Vulnerability:** Reflected XSS + CSP Injection  
**Platform:** PortSwigger Web Security Academy  
**Status:** Solved

---

## 1. Vulnerability Overview

This lab contains a reflected XSS vulnerability protected by a Content Security Policy (CSP). Although the application reflects user input into the HTML response, the initial CSP prevents inline JavaScript from executing.

The vulnerability can be exploited by controlling two separate parameters:

- `search` — injects a JavaScript payload into the HTML response.
- `token` — injects an additional CSP directive into the CSP header.

By injecting a new `script-src-elem` directive containing `'unsafe-inline'`, the original restriction on inline script elements can be overridden, allowing the injected JavaScript to execute.

The vulnerability is not simply reflected XSS. The underlying weakness that enables the bypass is improper handling of attacker-controlled input within the CSP header.

---

## 2. Initial Investigation

### Step 1 — Identify the reflection point

The initial request was:

```http
GET /?search=test123 HTTP/1.1
```

The response body contained:

```html
<h1>0 search results for 'test123'</h1>
```

**Observation:**

The value of the `search` parameter was reflected inside the HTML response.

This indicated a potential reflected XSS vulnerability, but reflection alone was not sufficient to confirm HTML injection or JavaScript execution.

### Step 2 — Confirm HTML injection

I tested the following input:

```html
<img src=x>
```

The response contained:

```html
<h1>0 search results for '<img src="x">'</h1>
```

Using the Chrome DevTools Elements tab, I verified that the browser parsed the injected markup as an actual HTML element.

**Observation:**

- The input was interpreted as HTML rather than escaped text.
- HTML injection was confirmed.
- JavaScript execution was not yet confirmed.

---

## 3. CSP Analysis

### Step 1 — Inspect the response headers

The original response contained:

```http
Content-Security-Policy: default-src 'self'; object-src 'none'; script-src 'self'; style-src 'self'; report-uri /csp-report?token=
```

### Step 2 — Understand the policy

| Directive | Function |
|---|---|
| `default-src 'self'` | Restricts resources to the same origin when a more specific directive is not present. |
| `object-src 'none'` | Blocks object-based content. |
| `script-src 'self'` | Allows scripts from the same origin while restricting inline script execution. |
| `style-src 'self'` | Restricts stylesheets to the same origin. |
| `report-uri` | Specifies a reporting endpoint for CSP violations. |

The `script-src 'self'` directive restricted JavaScript execution. Although same-origin scripts were permitted, arbitrary inline JavaScript was not.

Therefore, the initial HTML injection could not directly execute JavaScript under the original policy.

---

## 4. Verify CSP Enforcement

### Step 1 — Test an inline event handler

I tested:

```html
<img src=x onerror=alert(1)>
```

The HTML was reflected into the response, but the JavaScript did not execute.

### Step 2 — Examine the browser console

Chrome DevTools displayed a CSP violation indicating that an event handler was blocked under `script-src 'self'`.

The message referenced `script-src-attr`, which is the CSP directive category governing inline event handlers.

**Observation:**

- HTML injection was successful.
- The browser parsed the injected element.
- The inline event handler was blocked by CSP.
- JavaScript execution was prevented by the policy.

This confirmed that CSP enforcement was active.

---

## 5. Identify the CSP Injection Point

### Step 1 — Re-examine the CSP header

The most interesting part of the original header was:

```http
report-uri /csp-report?token=
```

The reporting endpoint included a query parameter named `token`.

The lab allowed this parameter to influence the CSP header, creating an opportunity to inject an additional CSP directive.

### Step 2 — Understand the root cause

CSP is delivered as a response header and is parsed as a sequence of directives separated by semicolons.

If attacker-controlled input is inserted into a CSP header without proper validation, an attacker may be able to introduce additional directives or modify the intended policy structure.

In this lab, the `token` parameter was reflected into the `report-uri` portion of the CSP header.

The semicolon was significant because it separated CSP directives.

The injected value could therefore break out of the existing `report-uri` directive and introduce a new CSP directive.

---

## 6. CSP Injection and Bypass

### Step 1 — Inject a new directive

The following value was supplied through the `token` parameter:

```text
;script-src-elem 'unsafe-inline'
```

The resulting CSP structure was conceptually:

```http
Content-Security-Policy: default-src 'self'; object-src 'none'; script-src 'self'; style-src 'self'; report-uri /csp-report?token=;script-src-elem 'unsafe-inline'
```

### Step 2 — Understand the injected directive

The injected directive was:

```http
script-src-elem 'unsafe-inline'
```

- `script-src-elem` controls JavaScript execution and loading through HTML script elements.
- `'unsafe-inline'` allows inline script elements to execute.

`script-src-elem` is more specific than `script-src` for script elements. When this directive is present, it takes precedence over the general `script-src` directive for that type of script.

As a result, the injected policy permitted inline script elements even though the original `script-src 'self'` policy restricted them.

---

## 7. Proof of Concept (PoC)

### Search parameter

```html
<script>alert(1)</script>
```

### CSP injection parameter

```text
;script-src-elem 'unsafe-inline'
```

### Combined request

```text
/?search=<script>alert(1)</script>&token=;script-src-elem 'unsafe-inline'
```

### Result

The browser executed the injected JavaScript and displayed the alert.

The lab was successfully solved.

---

## 8. Payload Breakdown

| Component | Purpose |
|---|---|
| `search=` | Controls the reflected HTML input. |
| `<script>` | Creates a script element in the HTML response. |
| `alert(1)` | Demonstrates JavaScript execution. |
| `token=` | Controls the value reflected into the CSP header. |
| `;` | Separates CSP directives. |
| `script-src-elem` | Targets script elements specifically. |
| `'unsafe-inline'` | Permits inline script elements to execute. |

---

## 9. Attack Flow

1. Identify the reflected `search` parameter.
2. Confirm that input is parsed as HTML.
3. Test JavaScript execution.
4. Observe that CSP blocks inline execution.
5. Examine the CSP header.
6. Identify the attacker-controlled `token` parameter in the `report-uri` portion.
7. Inject an additional CSP directive.
8. Combine the CSP injection with the reflected script element.
9. Verify JavaScript execution.

---

## 10. Impact

Improper CSP header construction can weaken or completely undermine the intended protection provided by CSP.

In this lab, the attacker was able to modify the policy and enable inline script execution, bypassing the restriction that initially prevented the reflected XSS from executing.

Depending on the application and the context in which the vulnerability is exploited, successful XSS may allow unauthorized actions within the victim's browser context, exposure of accessible page data, or manipulation of application content.

---

## 11. Remediation

- Never construct CSP headers by concatenating untrusted user input.
- Use a server-side fixed CSP policy.
- Properly validate any dynamic values that must be included in security headers.
- Avoid `'unsafe-inline'` in CSP whenever possible.
- Use nonce-based or hash-based CSP policies where appropriate.
- Use contextual output encoding to prevent XSS.
- Prefer safe DOM APIs instead of unsafe HTML injection methods.
- Treat CSP as a defense-in-depth mechanism rather than the primary XSS prevention method.

---

## 12. Additional CSP Bypass Approaches

CSP bypasses are not limited to header injection. Other weaknesses or misconfigurations may include:

- **Unsafe trusted script sources:** A policy may trust a source that contains unsafe script-loading behavior.
- **JSONP endpoints:** A trusted origin may expose endpoints that return executable JavaScript.
- **Script gadgets:** Trusted scripts may unintentionally interpret attacker-controlled data in dangerous ways.
- **Overly broad allowlists:** Allowing too many script origins can weaken the policy.
- **Unsafe inline allowances:** `'unsafe-inline'` may permit inline scripts or handlers depending on the policy and context.
- **Policy injection:** Attacker-controlled input may alter CSP directives or the policy structure itself.
- **Nonce/hash misuse:** Incorrect nonce handling or overly permissive hash configurations can weaken script restrictions.

These approaches require different conditions and are not universally exploitable.

---

## 13. Key Learning Points

- Reflection does not automatically mean JavaScript execution.
- HTML injection and XSS are separate stages.
- CSP can prevent JavaScript execution even when HTML injection is possible.
- CSP headers themselves can be vulnerable to injection.
- The semicolon is a CSP directive separator.
- `script-src-elem` controls script elements and is more specific than `script-src`.
- Multiple parameters may be required to exploit a vulnerability.
- CSP is a defense-in-depth mechanism, not a substitute for secure input handling and output encoding.
- Always investigate the response body, response headers, and the interaction between different parameters.

