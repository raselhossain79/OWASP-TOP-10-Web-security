# SSRF Attack Surface and Input Discovery

## Goal

Find application features where user-controlled data may cause a server-side component to retrieve a URL, connect to a host, or process a remote resource.

Do not assume that every URL field is vulnerable. Treat each candidate as a hypothesis to validate.

## 1. Start With Application Behavior

Browse the application using normal workflows and note features that:

- Fetch or display remote images.
- Check stock or availability from another service.
- Import a document, feed, or resource from a URL.
- Generate a PDF, screenshot, preview, or thumbnail.
- Validate a webhook or callback destination.
- Unfurl links or generate link previews.
- Retrieve remote avatars, logos, or profile images.
- Process media or documents from remote locations.
- Integrate with external services.

For each feature, ask: does the browser fetch the resource, or does the application backend fetch it?

## 2. Inspect Request Locations

Review the complete request in Caido or Burp. Candidate inputs can appear in several places.

### Query parameters

Examples of parameter names worth inspecting:

```text
url=
uri=
link=
image=
src=
source=
redirect=
callback=
webhook=
feed=
endpoint=
```

Names are clues only. A parameter called `redirect` may control a browser redirect rather than a backend fetch.

### Request body

Inspect JSON, form-encoded, and multipart bodies for URL-like values, nested objects, and arrays. Do not limit inspection to fields named `url`; application-specific names may be used.

### Headers

Some backend workflows may process values from headers. Pay attention to:

- `Referer`
- `User-Agent`
- Application-specific forwarding or callback headers

A header becomes an SSRF candidate only when a server-side component uses it to select or construct a destination. Ordinary logging of a header is not sufficient evidence.

### Multi-step workflows

Some fetches occur only after:

- Saving a configuration.
- Submitting a webhook.
- Publishing content.
- Opening a generated preview.
- Triggering an asynchronous job.
- Loading a page that invokes analytics or reporting services.

Record the complete sequence. The request that triggers the fetch may not be the request that displays the result.

## 3. Build an Attack-Surface Inventory

Use a simple table while browsing:

| Feature | Request / endpoint | Candidate input | Expected backend behavior | Evidence / status |
|---|---|---|---|---|
| Image preview | `POST /...` | `imageUrl` | Retrieve remote image | Not tested |
| Webhook setup | `POST /...` | `callbackUrl` | Validate or call endpoint | Not tested |
| Product page analytics | `GET /...` | `Referer` | Possible analytics fetch | Hypothesis only |

Replace placeholders with actual in-scope details. Avoid putting secrets or personal data in shared notes.

## 4. Prioritize Candidates

Prioritize inputs where the product behavior strongly suggests server-side retrieval:

1. Explicit import-from-URL or remote-resource features.
2. Webhook validation or callback testing.
3. Image, PDF, screenshot, and preview generation.
4. Backend integrations and feed readers.
5. Header-driven analytics or logging behavior.

This is a practical prioritization, not a guarantee of vulnerability.

## 5. Distinguish Similar Behaviors

| Behavior | Likely mechanism | SSRF conclusion |
|---|---|---|
| Browser navigates to a supplied URL | Client-side redirect or navigation | Not SSRF by itself |
| Browser loads an image directly from a URL | Client-side fetch | Not SSRF by itself |
| Server retrieves a URL and returns its content | Server-side fetch | Potential direct SSRF |
| Server retrieves a URL but gives no content to the user | Server-side fetch may be blind | Potential blind SSRF |
| Server stores a URL without fetching it | Data storage only | No SSRF demonstrated |
| Security scanner or preview bot requests a link | Intermediary behavior | Attribution must be established |

## 6. Practical Discovery Workflow

1. Use the feature normally and capture the request.
2. Identify one candidate value that could determine a destination.
3. Check whether the value is actually sent to the server.
4. Note whether the feature responds immediately or triggers background work.
5. Create a unique, approved canary hostname for the test.
6. Change only the candidate value and observe the application and OAST service.
7. Follow `03-SSRF-Detection-and-Validation-Workflow.md` to validate and attribute any interaction.

## Common Mistakes

- Testing only parameters literally named `url`.
- Assuming a browser-side request is server-side.
- Changing several inputs at once and losing attribution.
- Ignoring asynchronous processing and delayed callbacks.
- Treating a URL being accepted or stored as proof of a fetch.
- Assuming every `Referer` or `User-Agent` value is forwarded to an internal service.
- Forgetting that link scanners, preview bots, proxies, and security products can generate callbacks.

## Output of This Stage

For each candidate, record:

- Feature and endpoint.
- Method and candidate input location.
- Normal application behavior.
- Why server-side retrieval is plausible.
- Whether the fetch is synchronous or asynchronous.
- The next validation test and its safety constraints.
