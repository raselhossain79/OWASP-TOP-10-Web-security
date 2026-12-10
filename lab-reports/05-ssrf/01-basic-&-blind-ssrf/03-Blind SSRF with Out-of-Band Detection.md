# Lab: Blind SSRF with Out-of-Band Detection

**Platform:** PortSwigger Web Security Academy  
**Difficulty:** Practitioner  
**Vulnerability:** Blind Server-Side Request Forgery (SSRF)  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates a Blind Server-Side Request Forgery (SSRF) vulnerability caused by an analytics feature.

The application uses analytics software that fetches the URL specified in the `Referer` HTTP header whenever a product page is loaded.

The vulnerability occurs because the application processes a user-controlled URL and makes a server-side HTTP request to that URL without properly restricting the destination.

An attacker can manipulate the `Referer` header to make the server send requests to an attacker-controlled external server.

Since the response from the server-side request is not displayed in the application's HTTP response, this vulnerability is classified as **Blind SSRF**.

## 2. Source & Sink Identification

### Source — User-Controlled Input

The source of the vulnerability is the `Referer` HTTP request header.

Example:

```http
Referer: https://example.com/category
```

Although browsers normally populate this header automatically, it can be manually modified using tools such as Burp Suite.

### Sink — Server-Side URL Fetching

The sink is the analytics functionality that fetches the URL provided in the `Referer` header.

The application's behavior can be represented conceptually as:

```python
referer = request.headers.get("Referer")

analytics.fetch(referer)
```

This is illustrative pseudocode, not the application's actual source code.

The dangerous behavior is passing an untrusted URL to a server-side URL-fetching function without appropriate validation.

## 3. Vulnerable Code Analysis

The analytics functionality needs to process information about the referring page.

However, instead of simply recording the Referer value, this implementation actively fetches the supplied URL.

The security issue is that the application trusts a client-controlled HTTP header as a URL-fetching destination.

An attacker can therefore replace the legitimate referring URL with a URL pointing to an attacker-controlled server or potentially an internal resource.

## 4. Investigation & Testing

### Step 1 — Identify the Product Page Request

First, I opened a product page and inspected the HTTP traffic in Burp Suite.

The following request was identified:

```http
GET /product?productId=2 HTTP/1.1
Host: target-lab.web-security-academy.net
Referer: https://target-lab.web-security-academy.net/
```

**Observation:**

The request contained a `Referer` header.

The lab description also indicated that the analytics software fetches the URL specified in this header.

This suggested that the header could be a potential SSRF injection point.

### Step 2 — Generate a Burp Collaborator Payload

I opened the Collaborator tab in Burp Suite and generated a unique Collaborator domain.

Example:

```text
https://YOUR-COLLABORATOR-ID.oastify.com
```

The lab specifically required using Burp Collaborator's default public server.

### Step 3 — Modify the Referer Header

I sent the product page request to Burp Repeater.

The original header was:

```http
Referer: https://target-lab.web-security-academy.net/
```

I replaced it with my Collaborator URL:

```http
Referer: http://YOUR-COLLABORATOR-ID.oastify.com/
```

The remaining request parameters and headers were kept unchanged.

### Step 4 — Trigger the Server-Side Request

I sent the modified request using Burp Repeater.

The target application processed the product page request, triggering the analytics functionality.

The analytics software then attempted to fetch the URL supplied in the modified Referer header.

### Step 5 — Verify the Interaction

I returned to the Collaborator tab and clicked **Poll now**.

Burp Collaborator received three interactions:

**Two DNS interactions:**

```text
DNS lookup of type A
DNS lookup of type A
```

These interactions indicated that the Collaborator hostname was being resolved to an IPv4 address.

**One HTTP interaction:**

```text
The Collaborator server received an HTTP request.
```

This was the most important evidence.

It confirmed that an HTTP request had reached the attacker-controlled Collaborator server.

## 5. Proof of Concept (PoC)

The final test request was:

```http
GET /product?productId=2 HTTP/1.1
Host: target-lab.web-security-academy.net
Referer: http://YOUR-COLLABORATOR-ID.oastify.com/
```

**Observed evidence:**

- 2 DNS A-record lookups.
- 1 HTTP request received by Burp Collaborator.
- The HTTP interaction originated from a different source IP than the observed DNS interactions.

The HTTP callback confirmed that the target-side functionality made an outbound HTTP request to the supplied URL.

## 6. Payload Breakdown

```http
Referer: http://YOUR-COLLABORATOR-ID.oastify.com/
```

| Component | Explanation |
|---|---|
| `Referer` | The HTTP header containing the user-controlled URL. |
| `http://` | Specifies the HTTP protocol. |
| `YOUR-COLLABORATOR-ID` | Unique Collaborator subdomain used to identify interactions. |
| `oastify.com` | Burp Collaborator's public domain. |

The modified Referer value caused the analytics functionality to request the Collaborator URL from the server side.

## 7. Attack Flow

1. Identify a request containing a potentially user-controlled URL in an HTTP header.
2. Identify the server-side functionality that processes that URL.
3. Generate a unique Burp Collaborator payload.
4. Replace the original Referer value with the Collaborator URL.
5. Send the modified request to the application.
6. Poll Collaborator for DNS and HTTP interactions.
7. Analyze the received interaction to confirm server-side URL fetching.

## 8. Impact

Blind SSRF can potentially allow an attacker to make a vulnerable server send requests to resources that are not directly accessible from the attacker's machine.

Depending on the application's network permissions and the accessible services, possible impacts include:

- Accessing internal applications and private APIs.
- Interacting with internal administrative interfaces.
- Attempting to access cloud metadata endpoints.
- Discovering internal services through out-of-band interaction or timing-based techniques.
- Triggering unintended operations through vulnerable internal endpoints.
- Exposing sensitive information when an additional data-exfiltration channel exists.

**Important:** This lab only demonstrated an outbound HTTP request to Burp Collaborator. Internal resource access and sensitive information disclosure were not tested or demonstrated.

## 9. Remediation

### 1. Avoid Fetching User-Controlled URLs

Do not automatically fetch URLs supplied through HTTP headers such as `Referer`.

If analytics only needs to track the referring page, store the header value instead of requesting the supplied URL.

### 2. Implement Strict URL Validation

If server-side URL fetching is genuinely required:

- Allow only explicitly supported protocols, such as HTTP and HTTPS.
- Use a strict hostname allowlist.
- Reject localhost, private, link-local, and reserved IP ranges.
- Validate resolved IP addresses before connecting.
- Revalidate redirects and prevent requests to prohibited destinations.

### 3. Restrict Outbound Network Access

Use network-level controls to prevent application servers from making unnecessary connections to internal services or sensitive infrastructure.

### 4. Protect Cloud Metadata Services

Apply the cloud provider's recommended metadata protections and ensure application workloads cannot access metadata resources unnecessarily.

### 5. Apply Safe Request Handling

Use appropriate connection timeouts, request limits, redirect restrictions, and monitoring for unexpected outbound requests.

## 10. Key Learning Points

- Blind SSRF does not necessarily return the fetched resource's response to the attacker.
- HTTP headers can be user-controlled input and should be included in security testing.
- The `Referer` header can become an SSRF injection point when backend functionality fetches its supplied URL.
- Burp Collaborator helps identify out-of-band DNS and HTTP interactions.
- DNS resolution alone does not prove that an HTTP request was completed.
- An observed HTTP callback provides strong evidence of server-side URL fetching.
- The actual impact of SSRF depends on the target's network access, application behavior, and available response or side channels.

**Lab Status: Successfully Solved**
