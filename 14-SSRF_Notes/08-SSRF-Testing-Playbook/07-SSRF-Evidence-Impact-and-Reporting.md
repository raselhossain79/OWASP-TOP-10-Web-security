# SSRF Evidence, Impact, and Reporting

## Purpose

Turn a validated SSRF behavior into a clear, reproducible, evidence-based finding. Separate the root cause from any additional vulnerability or exploit chain.

## 1. Minimum Evidence Set

Capture the smallest set of artifacts that allows another tester to understand and reproduce the behavior:

- Target and affected feature.
- HTTP method and endpoint.
- Exact parameter, JSON field, or header controlling the behavior.
- Baseline request and relevant response.
- Modified request with a unique controlled test value.
- OAST interaction details, if used.
- Response content or observable effect, if available.
- Timestamp and repeatability notes.
- Scope and safety limitations.

Redact session cookies, authorization headers, API keys, personal data, and unrelated customer information.

## 2. Describe the Root Cause

Explain the data flow in plain language:

1. The user controls a destination or value used to construct one.
2. The application accepts that value.
3. A server-side component makes a request based on it.
4. The application does not sufficiently constrain the destination or otherwise prevent the unsafe request.

Be precise about what was observed. If the exact internal implementation is unknown, describe the behavior rather than inventing code-level details.

## 3. Impact Assessment

Use the highest impact level that the evidence actually supports.

| Evidence | Defensible impact statement |
|---|---|
| DNS callback only | A system in the tested flow performed DNS resolution for the supplied hostname. |
| HTTP callback to controlled endpoint | The tested flow caused an outbound HTTP request to the controlled endpoint. |
| Response from a controlled external URL | The application exposed content retrieved through a server-side request. |
| Reachability of an approved internal service | The SSRF path reached the specifically tested internal service. |
| Sensitive data in response | Potential sensitive data exposure, subject to careful redaction and authorization. |
| Verified execution through a separate vulnerable component | Potential chained impact, but describe the additional vulnerability and evidence separately. |

Do not claim that all internal hosts are reachable because one was reached. Do not claim cloud compromise because a metadata endpoint was contacted. Do not claim RCE because a callback occurred.

## 4. Reproduction Steps

A concise report should let the owner reproduce the issue without guessing:

1. Authenticate with the approved test account, if required.
2. Navigate to the affected feature.
3. Capture the baseline request.
4. Identify the destination-controlling input.
5. Replace it with the approved controlled test URL.
6. Send the request or trigger the workflow.
7. Observe the specified response difference or OAST interaction.

Include a minimal raw request. Redact secrets and remove unrelated headers where possible, but retain the headers required for reproduction.

## 5. Report Template

```markdown
# Server-Side Request Forgery in [Feature]

## Summary
[Describe the affected feature and the server-side request behavior.]

## Affected Asset
- Host:
- Endpoint:
- Method:
- Input location:

## Vulnerability Overview
[Explain why user-controlled input causes a server-side request.]

## Reproduction Steps
1. [Step]
2. [Step]
3. [Step]

## Proof of Concept
[Include the minimum sanitized request and response or OAST evidence.]

## Evidence and Validation
[State whether DNS, HTTP, direct response, or internal-service reachability was observed.]

## Impact
[Describe only the impact demonstrated by the evidence.]

## Limitations
[State what was not tested or could not be established.]

## Remediation
[Recommend destination validation, network restrictions, and safe fetcher behavior.]

## Cleanup
[Describe removal of test artifacts, if applicable.]
```

## 6. Remediation Guidance

Recommendations should match the root cause. Common defensive controls include:

- Avoid fetching arbitrary user-supplied URLs when a safer design is possible.
- Use strict allowlists of destinations where practical.
- Validate the parsed scheme, hostname, and port.
- Resolve hostnames and validate the resulting IP addresses against prohibited ranges.
- Account for IPv4, IPv6, redirects, and alternate representations.
- Revalidate every redirect destination or disable redirects when unnecessary.
- Protect against DNS resolution changes between validation and connection.
- Apply outbound network controls so application services cannot reach unnecessary internal destinations.
- Use a dedicated fetch service with limited network permissions.
- Set connection, response-size, and time limits.
- Avoid forwarding sensitive inbound headers to remote destinations.
- Log outbound fetch decisions without storing secrets.

Input validation alone is not a substitute for network-layer egress restrictions.

## 7. Severity Considerations

Severity depends on context, not merely the presence of a URL parameter. Consider:

- Who can trigger the behavior?
- Is authentication required?
- Can the destination be controlled?
- Can the response be read?
- Are internal services reachable?
- Is sensitive data exposed?
- Are there meaningful network restrictions?
- Is impact reproducible and within scope?

Use the organization's severity framework. Explain assumptions and avoid assigning maximum severity based on hypothetical chains.

## 8. Cleanup

- Remove test webhooks, imports, or remote-resource references.
- Disable temporary controlled resources if no longer needed.
- Remove test content created during validation.
- Redact or securely handle sensitive evidence.
- Record any cleanup that could not be completed.

## Final Review

Before submitting, verify:

- [ ] The root cause is clear.
- [ ] The request is reproducible.
- [ ] The evidence supports every impact statement.
- [ ] DNS and HTTP evidence are not conflated.
- [ ] Internal access, credential exposure, and RCE are not overstated.
- [ ] Secrets and personal data are redacted.
- [ ] Scope and limitations are documented.
- [ ] Remediation addresses both application validation and network egress.
