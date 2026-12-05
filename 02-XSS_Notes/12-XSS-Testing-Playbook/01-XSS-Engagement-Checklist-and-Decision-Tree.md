# 01 — XSS Engagement Checklist and Decision Tree

## 1. Purpose

This file is the starting point for an authorized XSS assessment. It turns the broad question “is this input vulnerable?” into a repeatable investigation: identify input, locate output, trace transformations, classify context, test safely, and verify in a browser.

## 2. Before testing

- [ ] Confirm the target is in scope and that XSS testing is permitted.
- [ ] Read program restrictions for stored payloads, blind XSS, automated tools, rate limits, and testing other users.
- [ ] Identify approved test accounts and their roles.
- [ ] Use a dedicated test value and record the baseline state.
- [ ] Confirm how to remove stored test content and restore modified data.
- [ ] Identify whether third-party pages, subdomains, APIs, or embedded components are in scope.

## 3. Build an input inventory

Browse the application while recording user-controlled inputs and where they are submitted.

| Input area | Examples | What to record |
|---|---|---|
| URL | Query parameters, path segments, fragments | Exact URL, parameter name, navigation path |
| Forms | Search, profile, comments, contact forms | Method, field names, request body, response |
| Headers | User-Agent, Referer, custom headers | Whether the value is reflected or stored |
| JSON/API | JSON properties, GraphQL variables | Endpoint, content type, property path |
| Client-side state | `location.search`, `location.hash`, storage, `postMessage` | Source, event/handler, subsequent rendering |
| Uploaded/imported data | Filenames, metadata, CSV or document fields | Where the value is later displayed |

Do not assume a parameter is relevant only because it appears in a request. Track where its value is used.

## 4. Map the application behavior

For each interesting input, record:

1. **Entry point:** Where can the tester control the value?
2. **Transport:** Which request or client-side mechanism carries it?
3. **Transformation:** Is it decoded, normalized, validated, encoded, or sanitized?
4. **Storage:** Is it saved and displayed later, or processed immediately?
5. **Output location:** Which page, component, API response, or DOM node receives it?
6. **Execution context:** HTML text, attribute, URL, JavaScript, CSS, or DOM API?
7. **User context:** Does the output appear to the same user, another user, or an administrator?

## 5. Decision tree

```text
Can you control an input value?
  NO  -> Expand the attack-surface inventory; inspect client-side sources and API flows.
  YES -> Continue.

Can you locate where the value is rendered or consumed?
  NO  -> Trace server responses, stored views, DOM updates, and client-side event handlers.
  YES -> Determine the exact output context.

Does the value appear only as inert text after correct context-aware encoding?
  YES -> No XSS demonstrated at this output; check other output locations and transformations.
  NO  -> Continue with a harmless context-specific test.

Does the browser interpret attacker-controlled data as executable markup or script?
  NO  -> Investigate sanitization, parsing, timing, and whether the tested path reaches the sink.
  YES -> Record execution evidence and determine the affected page/user context.

Is the value reflected in the immediate response?
  YES -> Investigate reflected XSS.
  NO  -> Does it persist and appear in a later view?
          YES -> Investigate stored XSS.
          NO  -> Is client-side code reading a source and writing to a sink?
                  YES -> Investigate DOM-based XSS.
                  NO  -> Consider blind/asynchronous processing only where permitted.

Can execution be reproduced with a minimal, harmless proof?
  NO  -> Do not claim confirmed XSS; retain as an observation or continue investigation.
  YES -> Assess impact, preserve evidence, clean up, and report.
```

## 6. Classify the XSS type

### Reflected XSS

The controlled value is included in a response associated with the same request and is interpreted by the browser in an unsafe context. Check the raw response and the final rendered DOM.

### Stored XSS

The value is saved and later rendered, potentially to another user or a higher-privileged user. Verify the full storage-to-render path using only approved test accounts. Confirm persistence and remove the test record afterward.

### DOM-based XSS

Client-side code reads a source, transforms the value, and passes it to a dangerous sink. Identify both ends of the data flow. A value appearing in the URL or DOM is not enough; the browser must reach an executable sink in an unsafe context.

### Blind XSS

The input is processed asynchronously or rendered in a location the tester cannot directly observe, such as an internal review interface. Use an approved callback service only when program rules permit it. A callback can indicate processing, but distinguish callback receipt from confirmed script execution and avoid collecting sensitive page data.

## 7. Prioritization

Prioritize inputs that:

- Are rendered in authenticated or privileged workflows.
- Are stored and later viewed by other users or administrators.
- Reach HTML/DOM sinks without context-appropriate protection.
- Are reused across multiple pages or components.
- Are processed by internal dashboards, support tools, or moderation interfaces.

Do not prioritize solely by the number of reflected parameters. Context and who sees the output matter more.

## 8. Investigation notes template

```text
Target / asset:
Authorization / scope reference:
Test account / role:
Input point:
Request / parameter:
Source:
Transformation(s):
Sink / output location:
Output context:
XSS category:
Browser and version:
Harmless proof used:
Execution result:
Affected user context:
Evidence references:
Cleanup completed:
Open questions / limitations:
```

## 9. Common mistakes

- Treating reflection as proof of execution.
- Testing only the immediate response and missing a later stored rendering location.
- Ignoring client-side code because the server response looks safe.
- Treating `innerHTML`, `textContent`, and other DOM APIs as interchangeable.
- Running large automated payload lists before understanding the context.
- Failing to verify a scanner finding manually.
- Leaving stored payloads or modified test data behind.
