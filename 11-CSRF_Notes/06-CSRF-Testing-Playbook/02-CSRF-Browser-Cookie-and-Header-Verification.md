# 02 — CSRF Browser, Cookie and Header Verification

## 1. Purpose

Use this reference when an endpoint appears vulnerable in Burp Repeater or Caido but browser-based behavior is unclear. CSRF depends on the browser's request context: which cookies are attached, which headers are generated, how navigation occurs, and whether the application accepts the request.

## 2. Origin versus site

### Origin

An origin is the combination of:

- Scheme (for example, `https`).
- Hostname (for example, `app.example.com`).
- Port (explicit or default for the scheme).

These are different origins:

```text
https://app.example.com
https://admin.example.com
http://app.example.com
https://app.example.com:8443
```

The Same-Origin Policy (SOP) controls how documents and scripts from different origins interact and what responses scripts may read.

### Site

For SameSite cookie decisions, the browser uses a site concept based on the scheme and registrable domain (the effective top-level domain plus one label, often called eTLD+1). Subdomains can therefore be cross-origin but same-site.

Example:

```text
https://shop.example.com
https://blog.example.com
```

These are different origins but are generally same-site when the scheme is the same.

**Do not use “same-origin” and “same-site” interchangeably.** This distinction matters for sibling-subdomain testing and SameSite cookies.

## 3. Cookie attributes to record

Inspect the `Set-Cookie` response header, especially when the session is issued or refreshed.

| Attribute | What it controls | CSRF relevance |
|---|---|---|
| `SameSite=Strict` | Restricts cookie sending in cross-site contexts | Strongly limits ordinary cross-site requests, but does not replace CSRF tokens or correct authorization design |
| `SameSite=Lax` | Allows cookies in same-site contexts and generally in cross-site top-level safe navigations | Cross-site POSTs and subresource requests generally do not receive the cookie |
| `SameSite=None; Secure` | Allows cross-site cookie use when browser policy permits it | Makes cross-site authenticated requests possible; other protections remain important |
| SameSite omitted | Browser applies its default behavior | Do not assume identical behavior across browsers; some browsers apply a Lax-like default and may have compatibility exceptions |
| `Secure` | Sends the cookie over secure channels (HTTPS) | Does not itself prevent CSRF |
| `HttpOnly` | Prevents ordinary JavaScript access to the cookie value | Does not prevent the browser from attaching the cookie to eligible requests |
| `Domain` | Controls which hosts may receive the cookie | A parent-domain cookie may be sent to matching subdomains; inspect sibling-domain exposure |
| `Path` | Restricts the request paths for which the cookie is sent | Can affect whether a particular endpoint receives the cookie |

### General request-context guide

The table is a starting point, not a substitute for testing the target browser and cookie configuration.

| Cross-site request context | `SameSite=Lax` | `SameSite=Strict` |
|---|---|---|
| Top-level safe navigation (for example, GET) | Generally eligible | Generally not sent on the cross-site navigation |
| Cross-site form POST | Generally not sent | Not sent |
| Image, iframe, or other subresource request | Generally not sent | Not sent |
| Same-site request | Eligible, subject to other cookie rules | Eligible, subject to other cookie rules |

Important qualifications:

- “Eligible” does not guarantee the cookie will be sent. The cookie's host, path, Secure setting, expiration, browser privacy settings, and third-party-cookie controls also matter.
- Lax behavior is intended for top-level safe navigations. An image request is a subresource request, not a top-level navigation.
- Some browsers have compatibility behavior for cookies where SameSite was omitted, including a short-lived exception for certain recently set cookies. Do not assume this applies to an explicitly configured `SameSite=Lax` cookie or to every browser.
- Redirect chains and navigation initiators can affect context. Verify the actual request in the browser.

## 4. Cookie scope and sibling subdomains

A cookie without a `Domain` attribute is normally host-only. A cookie with a parent `Domain` attribute may be sent to matching subdomains.

Example:

```http
Set-Cookie: session=VALUE; Domain=example.com; Path=/; Secure; HttpOnly; SameSite=Strict
```

This cookie may be sent to eligible requests for `example.com` and its matching subdomains. It does not mean JavaScript on every subdomain can read an `HttpOnly` cookie; sending scope and script readability are separate questions.

When investigating sibling-domain issues:

1. Record the session cookie's Domain and Path.
2. Identify only in-scope sibling subdomains.
3. Check whether a sibling has an XSS, open redirect, or other relevant request primitive.
4. Determine whether the primitive can initiate a request to the target endpoint in a same-site context.
5. Verify whether the target host receives its session cookie.

Do not claim a sibling-domain bypass merely because another subdomain exists. Demonstrate the relevant primitive and cookie behavior.

## 5. Origin header

The `Origin` header identifies the origin associated with a request. It contains the scheme, host, and port, but not a path or query string.

Example:

```http
Origin: https://attacker.example
```

Important testing points:

- Browser-generated Origin values are controlled by the browser. Ordinary page JavaScript cannot freely set an arbitrary Origin header.
- Origin is commonly present on cross-origin POST requests, but its presence depends on request type and browser behavior. Do not assume every GET or navigation includes it.
- A server should compare the parsed origin against an explicit allowlist, not use loose substring matching.
- Test Origin validation separately from Referer validation. One header being absent does not mean the other is absent.

## 6. Referer header

The `Referer` header contains information about the source URL of a request. The spelling `Referer` is the established HTTP header name; `Referrer-Policy` is the correctly spelled policy name.

Example:

```http
Referer: https://attacker.example/page.html?campaign=demo
```

The browser decides what information to include according to the active Referrer Policy. A path or query string may be omitted for cross-origin requests under some policies.

### Common Referrer Policy values

| Policy | Typical effect |
|---|---|
| `no-referrer` | Sends no Referer header |
| `origin` | Sends only the source origin |
| `same-origin` | Sends Referer for same-origin requests, not cross-origin requests |
| `strict-origin` | Sends only the origin, but suppresses it on a downgrade from HTTPS to HTTP |
| `strict-origin-when-cross-origin` | Sends the full URL for same-origin requests, only the origin for cross-origin requests, and suppresses it on HTTPS-to-HTTP downgrade |
| `unsafe-url` | Sends the full source URL, including path and query, for requests including cross-origin requests; fragment and user information are not sent |

Actual behavior should be verified in the browser under test. Browser defaults and privacy behavior can evolve.

### Set a policy in HTML

```html
<head>
    <meta name="referrer" content="no-referrer">
</head>
```

Or, for a controlled test of full-URL Referer behavior:

```html
<head>
    <meta name="referrer" content="unsafe-url">
</head>
```

### Set a policy with an HTTP response header

```http
Referrer-Policy: no-referrer
```

Or:

```http
Referrer-Policy: unsafe-url
```

The meta element belongs inside the HTML document's `<head>`. `Referrer-Policy` as an HTTP response header is configured in the server response; for the PortSwigger Exploit Server, this is configured in its response-header/Head field.

### Important distinction

- `no-referrer` suppresses the Referer header. It does **not** automatically remove the Origin header.
- `unsafe-url` controls how much source URL information the browser sends. It does **not** change the source page's actual hostname or make the attacker origin trusted.
- `history.pushState()` can change the current page URL within the same origin without reloading. It cannot change the page's origin. A later request may use the updated URL as its Referer, subject to policy.
- A backend that searches for the trusted hostname anywhere in the Referer string can be fooled by a hostname placed in the attacker's path or query. Correct validation must parse the URL and compare its origin/hostname.

**Privacy warning:** `unsafe-url` can disclose path and query data to cross-origin destinations. Use it only in a controlled PoC when necessary. It is not a recommended general production policy.

## 7. Browser verification workflow

Use a separate browser origin and an authenticated test profile.

1. Log in to the target application in Browser Profile A using a controlled account.
2. Keep the session active.
3. Open the PoC hosted on a genuinely separate origin in the same profile.
4. Open DevTools → Network before triggering the PoC.
5. Inspect the request URL, method, request body, Origin, Referer, and cookie behavior shown by DevTools.
6. Confirm whether the server accepted the action.
7. Refresh the target account page and verify the actual state change.
8. Record the browser name/version and relevant privacy settings.

Use Burp or Caido to inspect the request as well, but remember that an intercepted request may be modified by the proxy and is not necessarily a perfect record of the browser's original behavior.

## 8. Troubleshooting matrix

| Observation | What to investigate next |
|---|---|
| Cookie is absent | SameSite, third-party-cookie blocking, host/domain/path match, Secure, expiration, browser profile, navigation type |
| Cookie is present but request is rejected | CSRF token, Origin/Referer validation, content type, required parameters, authorization, WAF/CDN behavior |
| Referer contains only the origin | Active Referrer Policy and whether the request is cross-origin |
| Referer is absent | `no-referrer`, browser policy, request context, or privacy controls; inspect Origin separately |
| Repeater succeeds but browser fails | Cookie eligibility, browser-generated headers, top-level vs subresource request, CORS/preflight constraints, redirects |
| Browser request is sent but state does not change | Required confirmation, token freshness, endpoint semantics, validation, account permissions, server-side errors |
| Behavior differs between browsers | Record exact versions and settings; do not generalize from one browser |

## 9. What to record in the report

- Browser and version.
- PoC origin and target origin (redact sensitive identifiers where appropriate).
- Session cookie attributes, without disclosing live session values.
- Request method, Content-Type, and parameters.
- Origin and Referer behavior.
- Whether the request was a top-level navigation or subresource request.
- Whether the authenticated session was attached.
- Actual before-and-after state.
