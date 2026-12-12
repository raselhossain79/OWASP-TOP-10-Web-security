# SSRF Internal-Service and Cloud-Impact Verification

## Purpose

This file covers impact assessment after server-side fetching has been validated. Internal service reachability and cloud metadata exposure are separate questions and must be tested only when the engagement explicitly permits them.

## 1. Establish the Boundary First

Before attempting an internal destination:

- Confirm that internal network testing is in scope.
- Check whether the engagement names approved internal hosts, ranges, or services.
- Confirm allowed request volume and whether port checks are permitted.
- Use harmless requests and avoid state-changing actions.
- Do not access another tenant's data, secrets, or credentials.
- Stop if the application or service behaves unexpectedly.

If the rules do not explicitly permit internal probing, limit the report to the SSRF behavior already demonstrated and ask the engagement owner before proceeding.

## 2. Understand the Possible Destinations

Common destination classes include:

- The application host itself (`localhost` or loopback).
- Private network services reachable from the application environment.
- Internal administration interfaces.
- Service-to-service APIs.
- Cloud metadata services.

These are categories for understanding exposure, not a list of targets to scan indiscriminately.

## 3. Localhost and Internal Services

A validated SSRF may allow the backend to request a service that is not directly reachable from the public internet.

A safe assessment process is:

1. Prefer a destination explicitly supplied by the engagement or application documentation.
2. Use a harmless request to establish reachability.
3. Observe whether the response differs from the external canary response.
4. Identify the service only to the extent necessary and permitted.
5. Do not attempt administrative actions, authentication bypass, or data extraction unless explicitly authorized.
6. Preserve the minimum response evidence needed to support the claim.

If a private address or port is not supplied, do not infer permission to enumerate the entire private address space. Ask for an approved test target or a bounded test plan.

## 4. Interpreting Internal Reachability

| Observation | Reasonable conclusion |
|---|---|
| Connection error or timeout | The request did not produce a usable response; the cause may be filtering, routing, service state, or application behavior. |
| A recognizable service response | The SSRF path appears able to reach that service under the tested conditions. |
| An authentication page | The service is reachable; authentication may still prevent access to protected functionality. |
| Sensitive response data | Potential data exposure; handle minimally, redact, and follow the engagement's evidence rules. |
| A state-changing result | Potentially serious, but do not perform such actions unless explicitly authorized and safely reversible. |

Do not infer that one reachable service means all internal services are reachable.

## 5. Cloud Metadata: Separate Reachability From Credential Exposure

Cloud environments may expose instance or workload metadata through provider-specific mechanisms. The exact endpoint, protocol, and protections differ by platform and configuration.

For assessment purposes, distinguish these claims:

1. **Metadata-related request behavior:** The SSRF path can make a request toward a metadata destination.
2. **Metadata response access:** The application returns a metadata response.
3. **Sensitive metadata exposure:** The response includes sensitive values.
4. **Credential exposure or account impact:** A credential or privilege-bearing value is exposed and its permissions are established.

Each step is a stronger claim than the previous one. Do not jump from a metadata endpoint being reachable to claiming cloud-account compromise.

### Safe handling

- Use only provider-approved, engagement-authorized test procedures.
- Do not retrieve or use credentials or tokens unless the engagement explicitly authorizes a controlled proof.
- Do not call cloud APIs with discovered credentials.
- Do not retain secrets in screenshots, reports, or shared notes.
- Redact sensitive values immediately.
- If metadata access can be proven without retrieving secrets, prefer that lower-impact proof.

Refer to the repository's cloud metadata study note for provider-specific theory. This playbook intentionally does not duplicate provider endpoint and payload details.

## 6. Evidence Requirements

Record:

- The exact tested destination category (redact where necessary).
- Why the destination was authorized.
- The request that triggered the server-side fetch.
- The response status and a minimal, sanitized response excerpt.
- Whether the result was a connection, service banner/page, or data response.
- Any authentication boundary encountered.
- What was deliberately not accessed.
- Cleanup and secret-handling actions.

## 7. Stop Conditions

Stop when:

- The minimum evidence needed to prove reachability has been obtained.
- The next step would expose credentials, tokens, personal data, or another tenant's information.
- A service appears sensitive or operationally critical.
- Further testing would require a destructive action.
- The destination or technique is outside the written scope.

## Key Reporting Distinction

Use precise language:

- “The SSRF behavior caused a request to a controlled endpoint” when only that is proven.
- “The SSRF behavior reached an approved internal service” when service reachability is demonstrated.
- “The application returned metadata content” only when a response was actually observed.
- “Credentials were exposed” only when the evidence demonstrates that fact and the handling was explicitly authorized.

Do not inflate the impact beyond the evidence.
