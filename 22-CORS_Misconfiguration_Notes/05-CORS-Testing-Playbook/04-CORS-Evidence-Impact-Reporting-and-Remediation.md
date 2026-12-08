# 04 — CORS Evidence, Impact, Reporting and Remediation

This file helps turn a CORS observation into a defensible security finding. The central question is not whether a header looks permissive; it is whether an attacker-controlled origin can read information that should remain restricted, under realistic and demonstrated conditions.

## 1. Evidence required before reporting

Collect the smallest evidence set that proves the behavior without exposing unnecessary data.

### Endpoint and context

- [ ] Target hostname and endpoint path.
- [ ] HTTP method and relevant request headers.
- [ ] Whether the endpoint requires authentication.
- [ ] Whether the test used a controlled account.
- [ ] Browser name and exact version.
- [ ] Controlled attacker-origin URL.

### Server response

- [ ] Baseline response from the normal application flow.
- [ ] Response to the controlled unrelated Origin value.
- [ ] Relevant ACAO and ACAC values from the actual response.
- [ ] Relevant preflight request/response, if preflight was required.
- [ ] Relevant cache or intermediary observations, if they affect the finding.
- [ ] Response body category and a minimal harmless example, with personal data redacted.

### Browser proof

- [ ] The PoC was loaded from a different origin.
- [ ] The intended request was sent.
- [ ] Credential behavior was confirmed, if authentication was required.
- [ ] The browser permitted the PoC JavaScript to read the response.
- [ ] The returned information was not public and belonged to the controlled test account.
- [ ] Browser Console and Network evidence were saved with secrets redacted.

A server-side response that reflects `Origin` is useful evidence of a policy weakness, but it is not the complete browser-based proof for a data-disclosure finding.

## 2. Assess impact carefully

Use these questions to describe impact accurately:

1. **What data is exposed?** Is it public, low-sensitivity, personal, financial, administrative, or otherwise confidential?
2. **Whose data is exposed?** Only the attacker's own data, any authenticated user's data, or data available without authentication?
3. **What must the victim do?** Must the victim be logged in, visit an attacker-controlled page, or take another action?
4. **Are credentials actually sent?** Did the tested browser attach the required session cookie or credentials?
5. **Can attacker JavaScript read the response?** Was the body or relevant header available to the PoC, rather than merely visible in DevTools Network?
6. **Is the behavior reproducible?** Does it work under the documented browser, account, and cookie conditions?
7. **Are there practical limits?** Consider browser privacy controls, third-party-cookie restrictions, network requirements, and program-specific assumptions.

Do not overstate an impact. For example, if only a test user's own public profile is readable, do not describe it as account takeover or broad user-data theft.

## 3. Common false positives and low-impact observations

| Observation | Why it is not enough by itself |
|---|---|
| ACAO reflects a supplied Origin in Repeater | Repeater does not enforce browser CORS rules; browser readability and data sensitivity remain unproven |
| ACAC is `true` | The browser still needs an accepted specific origin, credentials mode, usable credentials, and a meaningful response |
| ACAO is `*` | Wildcard access to public non-credentialed data is often intentional; browsers do not allow `*` for credentialed response sharing |
| Endpoint returns public data | Cross-origin reading of already-public information may have no security impact |
| Preflight response is permissive | The actual request and response must still be checked; preflight permission is not authentication or authorization |
| Request appears in Network with `200 OK` | The browser may still prevent the calling JavaScript from reading the response |
| Cookie was not attached | The tested scenario did not demonstrate authenticated data exposure; investigate cookie and browser policy before concluding |
| `Vary: Origin` is absent | This can be a cache configuration concern, but exploitability requires demonstrated cache behavior and impact |
| WAF blocks a request | A WAF response is not proof that CORS is correctly configured or incorrectly configured |
| A hypothetical subdomain or HTTP origin is trusted | The attacker must realistically control or reach that origin in the demonstrated scenario |

## 4. Suggested report structure

Use the following structure and adapt it to the bug bounty or assessment template.

```markdown
# Title

## Summary
Describe the endpoint, the CORS trust issue, and the demonstrated data exposure in a few sentences.

## Affected Endpoint
- URL:
- Method:
- Authentication requirement:

## Preconditions
Describe the victim session and any browser/user interaction required.

## Steps to Reproduce
1. Log in with the controlled test account.
2. Open the PoC hosted on the controlled attacker origin.
3. Trigger the PoC request.
4. Observe that the browser allows the PoC JavaScript to read the response.
5. Verify the controlled account data returned by the endpoint.

## Evidence
Include redacted request/response headers, browser version, and a screenshot or short recording of the PoC result.

## Impact
Describe exactly what data an attacker-controlled origin can read and under which conditions.

## Root Cause
Explain the incorrect origin trust or credential-sharing policy.

## Remediation
Recommend a strict origin allowlist and the minimum required CORS permissions.
```

### Writing the title

Prefer a title that identifies the affected endpoint and demonstrated weakness. Avoid claims such as “full account takeover” unless that outcome has actually been proven.

### Evidence hygiene

- Redact session cookies, bearer tokens, CSRF tokens, email addresses, and unrelated personal data.
- Use a controlled account and a harmless marker where possible.
- Include the exact browser/version and the attacker origin used.
- Keep raw requests in a private evidence location if the program permits them; do not publish credentials in a repository.

## 5. Severity considerations

Severity depends on the sensitivity and breadth of data exposed, the authentication and victim-interaction requirements, how reliably the behavior works in supported browsers, and the program's policy.

A CORS configuration issue that exposes highly sensitive authenticated data can be significant. A permissive policy on a public, non-sensitive resource may be informational or not reportable. Do not assign severity from the presence of a particular header alone; explain the demonstrated impact and follow the program's rating guidance.

## 6. Remediation guidance

### Use a strict origin allowlist

- Compare the requesting origin against an explicit list of approved origins.
- Parse and compare the complete origin: scheme, hostname, and port where relevant.
- Avoid unsafe substring, prefix, or suffix matching.
- Do not reflect arbitrary Origin values into ACAO.
- Do not trust `null` unless there is a well-understood and necessary use case.
- Do not trust an insecure HTTP origin when the application handles sensitive data.

### Restrict credentials and permissions

- Set `Access-Control-Allow-Credentials: true` only where credentialed cross-origin access is necessary.
- Return one specific approved origin for credentialed access; do not combine credentials with wildcard ACAO.
- Allow only the methods and request headers the application actually needs.
- Expose only the response headers that the application requires JavaScript to read.
- Avoid broad origin trust across subdomains unless every included subdomain is controlled and equally trusted.

### Configure caches correctly

- When the CORS response varies by Origin, ensure the HTTP response communicates that variation, commonly with `Vary: Origin`.
- Configure CDN/shared-cache keys consistently with the intended variation.
- Do not cache user-specific authenticated responses in a way that can serve one user's content to another user.
- Use appropriate cache directives for sensitive or personalized responses.
- Retest the effective response through the real edge/CDN path after remediation.

### Keep CORS separate from access control

- Enforce authentication and authorization on the server for every protected resource.
- Do not treat CORS as a substitute for authorization or CSRF protections.
- Ensure APIs do not disclose sensitive data merely because a request includes a particular Origin header.
- Do not rely on browser CORS enforcement to protect data from non-browser clients.

## 7. Retest after remediation

Repeat the original test with the same controlled accounts, browser, endpoint, and request shape.

- [ ] Unapproved origins no longer receive a usable ACAO permission.
- [ ] Approved origins continue to work as intended.
- [ ] Credentialed access is limited to the required approved origins.
- [ ] Unnecessary methods and request headers are no longer permitted.
- [ ] Sensitive responses are not incorrectly reused by shared caches.
- [ ] The browser PoC can no longer read the protected response from an unapproved origin.
- [ ] Normal application functionality still works.

Record any difference between the application response and the response delivered through the CDN or reverse proxy. Remediation is not complete until the effective browser-facing behavior has been retested.

## 8. Final assessment record

```text
Finding title:
Affected endpoint:
Root cause:
Attacker-controlled origin:
Authentication required:
Victim interaction required:
Browser/version:
Sensitive data demonstrated:
Was the response readable by JavaScript? Yes / No
WAF/CDN/cache involvement:
Evidence saved:
Impact statement:
Severity rationale:
Remediation recommendation:
Retest result:
Cleanup completed:
```
