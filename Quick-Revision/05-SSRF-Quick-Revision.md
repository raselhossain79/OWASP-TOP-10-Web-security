# Server-Side Request Forgery (SSRF) — Quick Revision Sheet

> **Purpose:** Rebuild the SSRF mental model and investigation flow quickly. Use the detailed SSRF notes for URL parsing, filter bypasses, cloud metadata concepts, tools, and PortSwigger lab walkthroughs.

## 1. Core mental model

Server-Side Request Forgery (SSRF) occurs when an attacker can influence a server-side component to make a request to an unintended destination.

The central question is:

**Can user-controlled input influence where the backend sends a request, and can that behavior expose an unintended resource or create another security impact?**

The important distinction is that the request originates from the server-side environment, not directly from the victim's browser.

A URL being accepted or stored is not automatically SSRF. You need evidence that a backend component actually attempts to retrieve or connect to the supplied destination.

## 2. Where to look

Look for application features that may retrieve remote resources:

- Stock checks, image fetching, avatar loading, and remote resource previews.
- Import-from-URL, PDF generation, screenshot, and document processing features.
- Webhooks, callback URLs, feed readers, and external integrations.
- Link previews, URL unfurling, and analytics systems.
- API parameters or JSON fields containing URLs or hostnames.
- Request headers such as `Referer` or `User-Agent` when backend components may process them.
- Asynchronous jobs that fetch resources after the initial request.

Do not assume every URL-like input is server-side. A browser-side redirect or image request is not SSRF by itself.

## 3. Investigation flow

1. **Map the feature:** Identify functionality that may cause the application backend to retrieve a remote resource.
2. **Capture the baseline:** Record the normal request, method, endpoint, parameters, headers, body, and response.
3. **Identify the candidate input:** Determine which parameter, body field, or header may influence the destination.
4. **Use a controlled canary:** Replace only the suspected value with a unique URL hosted on an approved OAST service.
5. **Observe the behavior:** Check the application response and OAST interactions, including delayed callbacks for asynchronous workflows.
6. **Classify the result:** Determine whether the behavior is direct SSRF, blind SSRF, inconclusive, or a possible false positive.
7. **Assess impact safely:** If explicitly authorized, investigate whether the backend can reach an approved internal service or cloud metadata destination.
8. **Preserve evidence:** Save the original request, modified request, callback details, response behavior, and limitations.

Test one variable at a time. A clean comparison between baseline and modified requests is more useful than sending many unrelated payloads.

## 4. Main SSRF types and behaviors

| Type / behavior | What you observe | Key validation idea |
|---|---|---|
| Direct SSRF | The application returns content or behavior obtained from the server-side destination | Confirm that the response came through the backend fetch rather than the browser |
| Blind SSRF | The backend makes a request, but the application does not expose the fetched response | Use a controlled OAST endpoint and correlate the interaction with the tested input |
| Internal-service SSRF | The backend may reach a service on localhost or a private network | Test only approved destinations and establish reachability with harmless requests |
| Cloud metadata SSRF | A server-side request may reach a cloud metadata service | Distinguish metadata reachability from actual sensitive data or credential exposure |
| Header-based SSRF | A backend component may use a header value, such as `Referer`, as a request destination | Verify the header-to-backend-request relationship using a controlled receiver |

These behaviors can overlap. For example, a header-controlled input can produce blind SSRF.

## 5. OAST: what the evidence means

Out-of-band Application Security Testing (OAST) helps detect server-side interactions that are not visible in the application's normal response.

| Interaction | What it proves | What it does not prove |
|---|---|---|
| DNS callback | A system involved in the tested flow resolved the unique hostname | It does not prove an HTTP request or response retrieval |
| HTTP callback | An HTTP request reached the controlled endpoint | It does not prove internal data access, data exfiltration, or RCE |
| Direct response from destination | The application exposed content obtained through a server-side request | It does not automatically prove access to sensitive internal resources |

Consider alternative callback sources such as link scanners, preview generators, antivirus systems, proxies, CDNs, and third-party analytics services.

A callback must be correlated with the tested request before attributing it to the suspected application behavior.

## 6. Filter bypass and URL parsing essentials

SSRF defenses may use allowlists, denylists, URL parsing, DNS checks, or redirect restrictions.

Important concepts to remember:

- **URL parsing:** Understand the scheme, user information, hostname, port, path, query, and fragment.
- **User information (`@`):** Separates user information from the host in URL authority syntax. Different parsers may interpret URL structures differently.
- **Fragment (`#`):** Introduces a fragment, which is generally not sent in an HTTP request. It may still affect how application code parses or validates a URL string.
- **Encoding:** Percent encoding and repeated decoding can create differences between the validator and the fetcher.
- **Redirects:** A backend may validate the initial URL but follow a redirect to another destination. Check whether redirect targets are also validated.
- **DNS resolution:** A hostname may resolve to an address that should not be reachable. Validation must account for the actual resolved destination.
- **Allowlist/denylist:** Determine what is checked—scheme, hostname, port, resolved IP, and redirect destination.

A character or encoding trick is not automatically a bypass. Verify the actual destination reached by the backend using a controlled test.

## 7. Blind SSRF and escalation boundaries

Blind SSRF does not mean that the response is available to the attacker. The investigation therefore focuses on:

- Whether DNS or HTTP callbacks occur.
- Whether the callback is attributable to the tested workflow.
- Whether the backend processes request headers.
- Whether an approved internal service can be reached.
- Whether a separate, relevant vulnerability exists in a reachable component.

**Important:** SSRF does not automatically mean command execution.

For example, Shellshock exploitation requires a specific vulnerable environment and a suitable path for attacker-controlled header data to reach the vulnerable component. It is a conditional exploit chain, not a general property of blind SSRF.

Do not claim RCE unless execution is safely and explicitly demonstrated within scope.

## 8. Tools and their roles

- **Caido / Burp Suite:** Capture, modify, replay, and compare application requests.
- **Burp Collaborator:** Observe controlled DNS and HTTP interactions during blind SSRF testing.
- **Interactsh:** An alternative OAST service when approved by the engagement.
- **Browser DevTools:** Understand the normal application workflow and distinguish client-side fetching from backend behavior.
- **URL encoders / decoders:** Investigate parsing and normalization differences. Always inspect the raw outgoing request.
- **SSRFmap / Gopherus:** Specialized tools covered in the detailed tool notes. Use them only when the target behavior and engagement scope justify them.

Automation does not replace manual validation or impact assessment.

## 9. Common mistakes and false positives

- Treating a URL parameter as proof of SSRF without confirming a backend request.
- Confusing browser-side fetching with server-side fetching.
- Treating a DNS callback as proof of HTTP retrieval.
- Treating an HTTP callback as proof of internal data access.
- Ignoring asynchronous processing and delayed callbacks.
- Attributing a callback to the application without considering scanners, proxies, or third-party services.
- Assuming `Referer` or `User-Agent` is always forwarded to an internal destination.
- Assuming SSRF automatically provides access to every private network host.
- Treating metadata endpoint reachability as proof of credential exposure or cloud compromise.
- Treating Shellshock or another RCE chain as a normal consequence of SSRF.
- Running broad internal scans without explicit authorization.
- Claiming impact that was not demonstrated by the evidence.

## 10. Impact and remediation

Potential impact depends on the backend's network position, reachable services, response visibility, application permissions, and any additional vulnerabilities.

Possible impact includes:

- Access to services that are not publicly exposed.
- Exposure of information returned by internal services.
- Access to cloud metadata, depending on environment and protections.
- Further impact through a separate vulnerability in a reachable service.

Do not claim credential exposure, account compromise, data exfiltration, or RCE unless the evidence demonstrates it.

**Primary remediation:** Avoid arbitrary URL fetching where possible. Use strict destination allowlists, validate schemes and parsed hostnames, check resolved IP addresses against prohibited ranges, revalidate redirect destinations, protect against DNS resolution changes, and enforce outbound network restrictions. Use a dedicated fetch service with limited permissions, timeouts, and response-size limits. Avoid forwarding sensitive inbound headers to remote destinations.

## 11. Interview explanation

> “I start by identifying features that may cause the backend to retrieve a URL, then capture the normal request and isolate the input that controls the destination. I test it with a unique controlled OAST URL and analyze DNS or HTTP callbacks to determine whether a server-side request occurred. I classify the behavior as direct or blind SSRF and consider alternative callback sources. If authorized, I assess internal-service or cloud metadata impact using narrow, harmless checks. I report only what the evidence proves. The main defenses are strict destination validation, resolved-IP checks, redirect validation, and outbound network restrictions.”

## 12. Quick self-check

1. What makes SSRF different from a browser-side request?
2. Why is a URL parameter alone not proof of SSRF?
3. What does a DNS callback prove, and what does it not prove?
4. How does direct SSRF differ from blind SSRF?
5. Why should you test one input at a time?
6. What roles do `@` and `#` play in URL parsing?
7. Why should redirect destinations and resolved IP addresses be validated?
8. Why does metadata endpoint access not automatically prove credential exposure?
9. Why does blind SSRF not automatically mean RCE?
10. What evidence should be preserved in a real engagement?

**Recall target:** Explain user-controlled input → backend request → destination behavior → evidence → realistic impact → remediation. Payload memorization comes after understanding this flow.
