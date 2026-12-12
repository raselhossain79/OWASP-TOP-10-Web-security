# SSRF Field Cheatsheet

A compact reference for authorized SSRF assessments. Use the full playbook for the reasoning and validation process.

## Quick Workflow

1. Confirm scope and rules of engagement.
2. Find a feature that may fetch a remote resource.
3. Capture the normal request.
4. Identify one candidate input.
5. Replace it with a unique approved canary URL.
6. Observe application behavior and OAST interactions.
7. Attribute the interaction.
8. Classify direct or blind behavior.
9. Assess only authorized, narrow impact.
10. Preserve evidence and report accurately.

## Candidate Input Locations

| Location | Examples |
|---|---|
| Query string | URL, image, source, callback, feed |
| JSON / form body | Remote resource fields, webhook destination |
| Multipart form | Import or media URL fields |
| Headers | `Referer`, `User-Agent`, custom tracking headers |
| Multi-step workflows | Preview, PDF, screenshot, webhook validation, asynchronous jobs |

Names are clues, not proof. A browser-side fetch or redirect is not SSRF by itself.

## Evidence Interpretation

| Observation | Meaning |
|---|---|
| No callback | Inconclusive; check timing, workflow, filtering, and test setup. |
| DNS callback | DNS resolution occurred in the tested flow; HTTP is not proven. |
| HTTP callback | HTTP request reached the controlled endpoint; internal access is not proven. |
| Direct fetched content | Stronger evidence of a server-side response path. |
| Approved internal service response | Reachability of that specific service under tested conditions. |

## Useful Investigation Questions

- Which exact input controls the destination?
- Does the backend fetch synchronously or asynchronously?
- Does the application expose the response?
- Is the callback attributable to the application flow?
- Does the fetcher follow redirects?
- Are destination checks applied to the resolved IP?
- Are inbound headers copied to the outbound request?
- What is the least intrusive evidence needed to prove impact?

## URL Structure Reminder

```text
scheme://userinfo@host:port/path?query#fragment
```

- `@` separates user information from the host in URL authority syntax.
- `#` introduces a fragment, which is generally not sent in an HTTP request.
- URL parsers and validation layers may normalize input differently.
- Neither character is a universal SSRF bypass.

## Tools

- **Caido / Burp Suite:** Capture, modify, replay, and compare requests.
- **Burp Collaborator / approved Interactsh:** Observe controlled DNS and HTTP interactions.
- **Browser:** Understand the normal workflow and distinguish client-side behavior.
- **URL encoders/decoders:** Inspect transformations; verify the actual raw request.

## Do Not Overclaim

- DNS callback ≠ HTTP fetch.
- HTTP callback ≠ internal data access.
- Internal service reachability ≠ access to every internal host.
- Metadata endpoint contact ≠ credential exposure.
- SSRF ≠ automatic RCE.
- Shellshock is a specific additional condition, not a generic SSRF outcome.

## Safety Rules

- Test only in scope.
- Use controlled destinations and approved OAST infrastructure.
- Do not run broad internal scans without explicit authorization.
- Do not retrieve credentials or other tenants' data.
- Avoid destructive actions.
- Stop when sufficient evidence is obtained.
- Redact secrets and clean up test artifacts.

## Evidence Checklist

- [ ] Baseline request saved.
- [ ] Exact input location recorded.
- [ ] Modified request saved.
- [ ] Unique canary identifier recorded.
- [ ] DNS/HTTP interaction and timestamp captured.
- [ ] Attribution considered.
- [ ] Impact statement matches evidence.
- [ ] Limitations and cleanup documented.
