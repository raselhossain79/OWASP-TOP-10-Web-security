# 06 — XSS Tools and Automation Workflow

## 1. Purpose

Tools help discover candidate inputs and speed up repetitive testing. They do not replace context analysis or browser verification. Use automation after mapping the endpoint and understanding the request shape.

## 2. Browser DevTools — primary for DOM investigation

Use DevTools when the value is read or rendered by client-side code.

Workflow:

1. Open the affected page and DevTools.
2. Search loaded scripts for likely sources such as `location.search`, `location.hash`, `document.referrer`, storage APIs, and `message` handlers.
3. Search for likely sinks such as `innerHTML`, `outerHTML`, `document.write`, `insertAdjacentHTML`, `srcdoc`, `eval`, and `Function`.
4. Set a breakpoint near the suspected assignment.
5. Submit a unique marker through the source.
6. Inspect the value immediately before the sink.
7. Inspect the resulting DOM and confirm whether it is text or parsed markup.

For DOM XSS, the key evidence is the source-to-sink flow, not simply the presence of a suspicious API name.

## 3. Burp Suite workflow

Use Burp to capture and reproduce HTTP requests.

- **Proxy:** capture the normal application workflow.
- **HTTP history:** identify parameters, endpoints, and response locations.
- **Repeater:** change one input at a time and inspect response behavior.
- **Decoder:** understand URL, HTML, and other representations; do not assume a decoded value is what the browser receives.
- **Comparer:** compare baseline and modified responses.
- **Engagement tools / scanner features:** use only where available and permitted by the engagement.

Record the original request before modifying it. Keep a known-good baseline so you can tell whether a change in behavior comes from the test value or another request difference.

## 4. Caido workflow

Use Caido for interception, request replay, organization, and repeatable manual testing where it fits the engagement workflow.

- Capture the normal request.
- Save or note the baseline request.
- Replay with one controlled change at a time.
- Compare responses and identify reflected values.
- Keep request labels tied to the input point and hypothesis.
- Verify suspected client-side behavior in the browser rather than relying on a replay response alone.

Tool preference is a workflow choice; the required reasoning is the same regardless of proxy.

## 5. Dalfox workflow

Dalfox can help identify candidate reflected XSS behavior in URLs and parameters.

Use it after:

1. Confirming the target is in scope.
2. Identifying candidate URLs and parameters manually.
3. Understanding authentication, request method, and any required headers.
4. Setting safe rate limits and excluding sensitive or destructive paths.

Triage every result:

- Reproduce the request manually.
- Locate the reflection.
- Determine output context.
- Check encoding and transformations.
- Verify execution in the actual browser.

A scanner result is not a confirmed XSS finding by itself.

## 6. XSStrike workflow

XSStrike can assist with parameter discovery, context analysis, and candidate payload generation.

Use it as an aid to a hypothesis, not as an oracle. Review the generated request and payload, confirm it matches the real application workflow, and manually validate any claimed execution.

Do not run multiple automated tools concurrently against the same target unless the program explicitly permits it. Avoid high-volume testing and stop if service stability is affected.

## 7. OAST / blind interaction services

An approved out-of-band interaction service can help determine whether a back-end or internal review workflow processes a supplied value.

- Use only the service approved by the engagement.
- Generate unique identifiers for each test point.
- Record the exact input and callback correlation.
- Separate DNS/HTTP resource interaction from JavaScript execution.
- Do not include sensitive data in callback URLs or request bodies.
- Do not use a callback to exfiltrate cookies, tokens, document content, or private user data.

A callback alone may not prove XSS. It may show that a URL was fetched or a resource was processed. Establish the exact behavior before classifying the finding.

## 8. Manual-first automation sequence

```text
Manual endpoint discovery
        |
        v
Capture baseline request
        |
        v
Map parameters and output locations
        |
        v
Identify likely context / source / sink
        |
        v
Run limited scanner or helper tool (if allowed)
        |
        v
Triage each result manually
        |
        v
Verify in browser
        |
        v
Document reproducible evidence
```

## 9. Tool result tracking template

```text
Tool and version:
Target / endpoint:
Scope confirmation:
Input point:
Request method and content type:
Authentication context:
Tool finding / output:
Manual reproduction:
Output context:
Browser execution result:
False-positive checks:
Rate limit / impact observations:
Final classification:
```

## 10. Common automation mistakes

- Scanning without confirming scope or rate limits.
- Ignoring authenticated request requirements.
- Treating a reflected marker as execution.
- Treating a generated payload as proof without browser validation.
- Missing stored or DOM-based rendering because the scanner focuses on immediate responses.
- Failing to preserve the exact request that produced the result.
