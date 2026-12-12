# SSRF Detection and Validation Workflow

## Goal

Determine whether a specific user-controlled input causes a server-side request, and classify the evidence accurately.

## 1. Capture a Baseline

In Caido or Burp:

1. Trigger the feature normally.
2. Capture the full request and response.
3. Record the method, path, headers, parameters, and body.
4. Note normal response content, status, timing, and visible side effects.
5. Replay the original request only if needed to confirm repeatability.

Keep an untouched copy of the baseline request.

## 2. Prepare a Unique Canary

Use an approved OAST service, such as Burp Collaborator or an authorized Interactsh deployment.

- Generate a unique hostname or identifier for the test.
- Use a separate identifier for each candidate input where practical.
- Do not use a third party's infrastructure without permission.
- Record the creation time and the expected test window.

A unique value makes it easier to correlate a callback with a particular request. It does not, by itself, prove which internal component performed the lookup.

## 3. Change One Input

Replace only the candidate URL-bearing value with the controlled canary URL. Keep the rest of the request unchanged.

Example placeholder:

```http
POST /feature HTTP/1.1
Host: target.example
Content-Type: application/json

{"resourceUrl":"https://unique-test-id.oast.example/check"}
```

The hostname and endpoint above are illustrative placeholders. Use the OAST hostname issued by your approved service.

Send the request once, then observe:

- Application response and timing.
- Whether the application reports success or failure.
- DNS and HTTP interactions in the OAST service.
- Delayed interactions, if the feature is asynchronous.

Do not repeatedly send requests at high volume to force a callback.

## 4. Interpret OAST Evidence

### DNS interaction

A DNS lookup for the unique hostname supports that a system in the tested flow attempted name resolution.

It does not necessarily prove:

- An HTTP connection was established.
- The target application itself performed the lookup rather than an intermediary.
- The remote path was requested.
- Internal services were reached.
- Any response body or sensitive data was returned.

### HTTP interaction

An HTTP callback supports that an HTTP request reached the controlled endpoint.

Inspect the interaction metadata available from the service, such as timestamp, method, requested path, headers, and source information. Treat source attribution carefully: proxies, shared infrastructure, and intermediary services may affect the apparent source.

An HTTP callback does not by itself prove internal access, data exfiltration, or command execution.

### No interaction

A missing callback is inconclusive. Possible explanations include:

- The feature did not perform a fetch.
- The input was rejected or normalized.
- The fetch is delayed or asynchronous.
- DNS or outbound HTTP is restricted.
- The service cached a previous result.
- The callback service or test hostname was unavailable.
- The request path did not trigger the relevant workflow.

Check the normal feature behavior and test timing before deciding what the result means. Do not blindly spray alternate payloads.

## 5. Attribute the Interaction

Consider alternative callback sources:

- Link preview or unfurl services.
- Email or messaging security scanners.
- Antivirus or malware analysis systems.
- CDN, reverse proxy, or caching layers.
- Browser extensions or client-side code.
- External monitoring services.

Use unique identifiers, controlled repetition, timing correlation, and the application's documented workflow to improve attribution. If attribution remains uncertain, report the limitation rather than stating the source as fact.

## 6. Direct vs Blind SSRF

| Type | Typical observation | Validation focus |
|---|---|---|
| Direct SSRF | The application returns content or behavior from the fetched destination. | Confirm that the returned content is from the server-side destination and not client-side retrieval. |
| Blind SSRF | The application does not expose the fetched response, but an external interaction is observed. | Correlate the callback with the tested input and identify what the callback proves. |

A blind callback can establish a server-side request path without exposing the response. It may still be a valid finding, but impact must be described according to the evidence.

## 7. Repeatability

A strong validation record should include:

- One baseline request.
- One minimally modified request.
- A unique canary identifier.
- A matching interaction timestamp.
- The observed DNS or HTTP interaction type.
- Any relevant application response difference.
- A controlled repeat, if safe and necessary.

Avoid excessive repetition. One clean, attributable reproduction is more useful than a large volume of ambiguous requests.

## 8. Validation Record

```text
Feature:
Endpoint and method:
Candidate input:
Baseline behavior:
Test value / OAST identifier:
Modified request:
Application response:
OAST interaction type:
Interaction timestamp:
Attribution assessment:
What this proves:
What this does not prove:
Repeatability:
Next authorized step:
```

## Common Mistakes

- Calling a DNS lookup proof of HTTP retrieval.
- Calling an HTTP callback proof of internal data access.
- Ignoring callback-generating intermediaries.
- Treating a missing callback as proof of safety.
- Changing several headers and parameters in one request.
- Confusing a successful application response with successful SSRF.
- Reporting theoretical escalation as demonstrated impact.
