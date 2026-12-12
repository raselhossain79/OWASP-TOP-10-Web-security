# SSRF Filter Bypass and Advanced Testing

## Purpose

Use this workflow when a candidate SSRF input is restricted by validation, allowlists, denylists, URL parsing, redirects, or network controls. The objective is to understand the defense and test a specific hypothesis—not to spray payloads.

Only test bypass behavior within authorized scope and against controlled destinations unless internal testing is explicitly permitted.

## 1. Identify Where Validation Happens

Observe how the application handles:

- A normal, known-good URL.
- A malformed URL.
- A URL with an unexpected scheme.
- A hostname that is not on the apparent allowlist.
- A controlled URL that redirects.

Record whether rejection occurs in the browser, application response, backend fetcher, or an upstream service. Error messages can provide clues, but they are not definitive proof of the validation layer.

## 2. Build a Validation Hypothesis

Examples:

- “The application appears to allow only a specific hostname.”
- “The input is parsed differently by the validator and the HTTP client.”
- “The backend follows redirects after validating the initial URL.”
- “The application resolves a hostname before connecting.”
- “The input is normalized or decoded before validation.”

Test one hypothesis at a time. Keep a known-good control URL and a unique callback destination available.

## 3. URL Parsing Concepts

A URL is structured data. Components such as scheme, authority, user information, host, port, path, query, and fragment have different meanings.

For example:

```text
https://user@example.test:8443/path?item=1#section
```

- `https` is the scheme.
- `user` is user information.
- `example.test` is the host.
- `8443` is the port.
- `/path` is the path.
- `item=1` is the query.
- `section` is the fragment.

### User information (`@`)

In URL authority syntax, user information can appear before the host and is separated from it by `@`. This can matter when a validator and the HTTP client interpret the same string differently.

Do not assume that adding `@` bypasses a filter. Inspect the parsed destination and verify where the actual request goes using a controlled endpoint.

### Fragment (`#`)

A fragment identifies a client-side portion of a resource and is generally not sent as part of an HTTP request to the server. It can nevertheless affect how a URL string is split or validated by application code.

A fragment is not a magic bypass character. Test whether the application validates the full string, strips the fragment, or passes a normalized URL to the fetcher.

## 4. Encoding and Canonicalization

Applications and tools may decode, normalize, or re-encode input at different stages.

Consider:

- Percent encoding.
- Double encoding.
- Case normalization.
- Dot-segment handling.
- Unicode or alternate hostname representations.
- Encoded delimiters.

A tool may display a normalized character rather than preserve the original encoded representation. This does not necessarily mean the server received the same bytes you entered.

For each test:

1. Record the exact value entered into the tool.
2. Inspect the raw outgoing request.
3. Inspect any application-side error or reflection.
4. Compare the observed destination through your controlled endpoint.
5. Avoid assuming that a UI display is the wire representation.

## 5. Redirect Handling

A system may validate the initial URL and then follow a redirect to a different destination. Determine whether redirects are followed and whether each redirect target is revalidated.

Safe approach:

- Use a redirect endpoint you control.
- Point it only to another controlled destination.
- Observe whether the backend follows the redirect.
- Record the initial URL and final callback.
- Do not redirect to internal or sensitive destinations unless explicitly authorized.

## 6. DNS Resolution and Rebinding Considerations

A validator may check a hostname and a separate HTTP client may resolve it later. Differences in resolution timing or caching can create validation weaknesses.

When relevant and authorized, investigate:

- Whether the application resolves the hostname during validation.
- Whether the fetcher resolves it again at connection time.
- Whether redirects cause a new resolution.
- Whether IP address restrictions are applied to the resolved address.

DNS behavior can be affected by caching, resolver policy, and infrastructure. Do not claim a DNS-rebinding vulnerability without evidence of a meaningful validation-to-connection gap.

## 7. Allowlists and Denylists

### Allowlist questions

- Is the exact hostname checked?
- Are subdomains accepted?
- Is the port constrained?
- Are schemes constrained?
- Are redirects revalidated?
- Is the resolved IP address checked?

### Denylist questions

- Are only a few literal host strings blocked?
- Are alternate representations normalized before checking?
- Are IPv4 and IPv6 handled consistently?
- Are loopback and private destinations checked after DNS resolution?
- Can redirects change the final destination?

Do not assume the presence of a denylist or allowlist from one error message. Build evidence from controlled comparisons.

## 8. Advanced Testing Matrix

| Hypothesis | Controlled test | Evidence to collect |
|---|---|---|
| Scheme restriction | Compare an allowed scheme with a controlled alternative only if permitted. | Acceptance/rejection and actual callback behavior. |
| Hostname allowlist | Compare a known-good host with a controlled non-allowlisted host. | Validation result and actual destination. |
| Parser confusion | Use a carefully selected URL structure with a controlled host. | Raw input and observed destination. |
| Redirect validation gap | Redirect between two controlled hosts. | Whether the second host receives a callback. |
| DNS resolution gap | Use an approved test setup designed to demonstrate resolution differences. | Resolution timing and destination evidence. |
| Encoding mismatch | Compare raw wire values and normalized behavior. | Exact bytes sent and resulting behavior. |

## Common Mistakes

- Trying a large payload list without a hypothesis.
- Treating `@` or `#` as universal bypasses.
- Forgetting that fragments are not normally sent in HTTP requests.
- Assuming URL parsers in the application and fetcher behave identically.
- Trusting a proxy UI instead of checking the raw request.
- Testing redirects to internal hosts without authorization.
- Confusing hostname validation with resolved-IP validation.
- Claiming DNS rebinding without demonstrating a validation/connection mismatch.

## Key Principle

A bypass is demonstrated only when the controlled test proves that the backend reaches a destination that the relevant defense was intended to prevent.
