# SSRF Engagement Checklist and Decision Tree

## Purpose

Use this checklist to organize an authorized SSRF assessment. It helps decide what to test next based on observed behavior; it is not a requirement to run every test against every target.

## 1. Before Testing

- [ ] Confirm the target, application, and relevant subdomains are in scope.
- [ ] Read the rules of engagement for internal network testing, request limits, OAST use, and destructive actions.
- [ ] Identify approved test accounts and controlled resources.
- [ ] Confirm which callback service is permitted (for example, Burp Collaborator or an approved Interactsh instance).
- [ ] Understand whether the application is production and whether even low-volume tests could affect users.
- [ ] Prepare a note for each test: hypothesis, input, expected observation, actual observation, and cleanup.

**Stop** if scope or authorization for the intended test is unclear. Ask the engagement owner before probing internal destinations or cloud metadata.

## 2. Identify a Candidate

Look for functionality that plausibly makes the server retrieve or process a resource:

- Stock, image, avatar, or document URL fields.
- Import-from-URL, PDF generation, screenshot, preview, or link-unfurl features.
- Webhooks, callback URLs, feed readers, integrations, and URL validators.
- File or media processing pipelines that accept remote URLs.
- Backend analytics or logging behavior involving request headers such as `Referer`.
- API fields that accept a URL or hostname.

A URL-looking input is only a candidate. It is not proof of SSRF.

## 3. Capture the Baseline

1. Use the feature normally in the application.
2. Capture the request in Caido or Burp.
3. Record method, path, parameters, headers, body, and relevant response.
4. Note whether the feature is synchronous or asynchronous.
5. Identify which value appears to influence a destination.
6. Replay the unmodified request once if needed to understand normal behavior.

Do not begin by replacing several parameters or headers at once. Keep the baseline available for comparison.

## 4. Decision Tree

```text
Candidate URL/resource input found
             |
             v
Capture normal request and response
             |
             v
Can one input be controlled safely?
       |                     |
      No                    Yes
       |                     |
Document limitation          v
                    Replace only that value
                    with a unique approved
                    canary URL
                              |
                              v
                    Correlated interaction?
                       |             |
                      No            Yes
                       |             |
             Check async timing,     v
             syntax, and feature   Identify type:
             behavior; do not      DNS / HTTP / other
             assume vulnerability       |
                                         v
                               Attribute callback to
                               the tested application flow
                                         |
                                         v
                               Direct response available?
                                  |             |
                                 Yes           No
                                  |             |
                         Validate response     Classify as
                         and destination       potential blind SSRF
                                  |             |
                                  v             v
                         Assess authorized, narrow impact
                                         |
                                         v
                           Preserve evidence and report
```

## 5. Classify the Observation

| Observation | What it supports | What it does not prove |
|---|---|---|
| No callback | No interaction was observed during the test window. | It does not prove the feature is safe; the fetch may be asynchronous, filtered, cached, or unreachable. |
| DNS callback | A system in the tested flow caused a lookup for the unique hostname. | It does not prove an HTTP request or internal data access. |
| HTTP callback | An HTTP request reached the controlled endpoint. | It does not prove internal network access, data exfiltration, or RCE. |
| Response includes controlled destination content | The application returned content obtained through the server-side flow. | It does not automatically establish access to sensitive internal resources. |
| Verified access to an authorized internal test service | The tested flow can reach that service under the tested conditions. | It does not establish access to every internal host or service. |

## 6. Impact Verification Gate

Before any escalation, ask:

- Is internal-service testing explicitly allowed?
- Is the destination provided by the engagement or otherwise approved?
- Can the test be performed with a harmless request?
- Can the same evidence be obtained without retrieving sensitive data?
- Is the test rate low and narrowly targeted?
- Is there a clear stop condition?

Do not run broad private-range scans or enumerate arbitrary internal services unless explicitly authorized and bounded by the engagement.

## 7. Stop Conditions

Stop testing and preserve evidence when:

- The behavior is reproducible and the impact is adequately demonstrated.
- Further testing would require accessing secrets, credentials, customer data, or another tenant's resources.
- The application becomes unstable or an unexpected operational effect occurs.
- The next step is outside the agreed scope.
- A destructive action would be required to prove impact.

## 8. Engagement Notes Template

```text
Finding ID:
Date/time and timezone:
Target / feature:
Scope reference:
Baseline request:
Candidate input:
Test hypothesis:
Modified input:
OAST identifier:
Observed interaction:
Response difference:
Attribution confidence:
Impact demonstrated:
Impact not tested:
Safety constraints:
Cleanup:
Next action:
```

## Key Principle

Prove the server-side request behavior first. Escalate only when the evidence, scope, and safety rules justify it.
