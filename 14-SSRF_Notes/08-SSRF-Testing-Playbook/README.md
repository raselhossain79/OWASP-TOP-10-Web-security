# SSRF Testing Playbook

A practical, engagement-focused workflow for identifying, validating,
assessing, and reporting Server-Side Request Forgery (SSRF).

This playbook is the operational companion to the SSRF study notes and
PortSwigger lab writeups in this repository. It is designed for
authorized web application and penetration-testing engagements. Its
purpose is not to repeat SSRF theory, but to help answer practical
questions:

-   Where should I look for server-side URL-fetching behavior?
-   How can I determine whether a user-controlled input causes a backend
    request?
-   What does a DNS or HTTP callback actually prove?
-   How should I investigate direct and blind SSRF without making unsafe
    assumptions?
-   How can I assess internal-service or cloud-related impact safely?
-   What evidence is needed for a clear, reproducible report?

> **Authorization and safety:** Perform these checks only within the
> written scope and rules of engagement. Use controlled endpoints and
> approved OAST infrastructure. Do not conduct broad internal scans,
> access other tenants' data, retrieve cloud credentials, exfiltrate
> sensitive information, or perform destructive actions unless
> explicitly authorized.

------------------------------------------------------------------------

## Directory Structure

  -------------------------------------------------------------------------------------------------
  File                                                          Purpose
  ------------------------------------------------------------- -----------------------------------
  `01-SSRF-Engagement-Checklist-and-Decision-Tree.md`           Scope checks, engagement
                                                                preparation, investigation order,
                                                                decision points, and stop
                                                                conditions.

  `02-SSRF-Attack-Surface-and-Input-Discovery.md`               Finding URL-fetching features and
                                                                user-controlled inputs, including
                                                                parameters, request bodies, and
                                                                headers.

  `03-SSRF-Detection-and-Validation-Workflow.md`                Baseline capture, controlled canary
                                                                testing, OAST interpretation,
                                                                attribution, and validation.

  `04-SSRF-Internal-Service-and-Cloud-Impact-Verification.md`   Safe assessment of localhost,
                                                                private services, and cloud
                                                                metadata exposure.

  `05-SSRF-Filter-Bypass-and-Advanced-Testing.md`               Hypothesis-driven testing of URL
                                                                parsers, validation rules,
                                                                redirects, DNS behavior, and
                                                                encoding.

  `06-Blind-SSRF-Investigation-and-Exploitation.md`             Blind SSRF, callback analysis,
                                                                header-based behavior, and
                                                                realistic escalation boundaries.

  `07-SSRF-Evidence-Impact-and-Reporting.md`                    Evidence collection, impact
                                                                assessment, report structure,
                                                                remediation, and cleanup.

  `08-SSRF-Field-Cheatsheet.md`                                 A compact field reference for
                                                                common checks, observations, and
                                                                decision points.
  -------------------------------------------------------------------------------------------------

------------------------------------------------------------------------

## Recommended Testing Workflow

Use the files in this order during an engagement. The order is a guide,
not a requirement to test every technique on every application.

1.  **Confirm scope and safety constraints.** Identify permitted
    targets, test accounts, allowed request volume, internal-testing
    restrictions, and approved callback services.
2.  **Discover candidate features.** Look for application functionality
    that may cause the backend to retrieve a URL or process a
    user-controlled resource.
3.  **Capture a legitimate baseline.** Record the original request,
    response, relevant parameters and headers, and the normal
    application behavior.
4.  **Test one controlled input at a time.** Change only the suspected
    URL-bearing value or header. Use a unique canary URL so that any
    interaction can be correlated with the test.
5.  **Validate the behavior.** Compare the baseline with the modified
    request. Determine whether the application, a backend service, or an
    unrelated intermediary caused the observed interaction.
6.  **Classify the result.** Decide whether the behavior is direct SSRF,
    blind SSRF, an inconclusive callback, or a false positive.
7.  **Assess impact proportionately.** If permitted, perform narrow,
    low-impact checks to establish whether the behavior reaches an
    internal service or a cloud metadata endpoint. Do not assume that
    SSRF automatically provides sensitive data access or code execution.
8.  **Document and clean up.** Preserve the minimum evidence needed to
    reproduce the finding, record limitations, and remove test artifacts
    where possible.

------------------------------------------------------------------------

## Important Validation Principles

### A callback is evidence, not the whole impact

-   **DNS interaction:** Shows that a system involved in the tested flow
    caused a DNS lookup for the unique hostname. It does not, by itself,
    prove that an HTTP request was made or that an internal resource was
    accessed.
-   **HTTP interaction:** Provides stronger evidence that an HTTP
    request reached the controlled endpoint. It still does not
    automatically prove internal network access, sensitive data
    disclosure, or remote code execution.
-   **Direct response or verified effect:** A response containing data
    from the intended server-side destination, or a safely verified
    application effect, can provide stronger evidence. Record exactly
    what was observed.

Consider alternative sources of callbacks, such as preview generators,
link scanners, antivirus systems, proxies, CDNs, and security crawlers.
Correlate the interaction with a unique test value and the timing of the
request before attributing it to the suspected feature.

### SSRF does not automatically mean RCE

SSRF establishes that a server-side component can be influenced to make
a request. Further impact depends on the reachable service, its
behavior, the data returned, and any additional vulnerability or unsafe
integration. Shellshock is a specific, conditional exploit chain---not a
general property of blind SSRF.

### Cloud metadata access needs careful interpretation

Reaching a metadata endpoint does not automatically prove that
credentials were exposed or that a cloud account was compromised.
Establish only what the authorized test safely demonstrates. Do not
retrieve, retain, or use credentials or secrets unless the engagement
explicitly authorizes a controlled proof.

### Prefer narrow tests over broad scanning

Private address ranges and internal ports may be relevant during
authorized testing, but they should not be indiscriminately scanned. Use
information supplied by the application or engagement, keep checks
narrowly scoped, and follow the rules of engagement.

------------------------------------------------------------------------

## Tools and Evidence

Use the tools already available in the engagement environment; no single
tool is mandatory.

-   **Caido or Burp Suite:** Capture and modify application requests,
    compare baseline and test behavior, and preserve raw
    request/response evidence.
-   **Burp Collaborator or an approved OAST service such as
    Interactsh:** Correlate DNS and HTTP interactions using unique test
    identifiers.
-   **Browser and application UI:** Confirm normal user workflows and
    verify visible application-side effects where relevant.
-   **Supporting utilities:** Use URL encoders, decoders, and
    request-generation tools to investigate a specific hypothesis. Be
    aware that tools may normalize or canonicalize input differently.

For each validated test, record:

-   Target host and in-scope feature.
-   HTTP method, endpoint, and the exact parameter or header tested.
-   Baseline request and relevant response behavior.
-   Modified input, with sensitive values redacted.
-   Timestamp and unique canary identifier.
-   OAST interaction type and available interaction details.
-   What the evidence proves---and what it does not prove.
-   Any impact verification performed, its authorization basis, and
    cleanup status.

------------------------------------------------------------------------

## Reporting Standard

A useful SSRF report should make the server-side request behavior
understandable and reproducible. Include:

1.  **Summary:** The affected feature and the SSRF behavior.
2.  **Affected input:** The endpoint, method, parameter, or header that
    controls the destination.
3.  **Reproduction:** A minimal baseline and modified request, with
    secrets and unrelated data redacted.
4.  **Evidence:** Relevant response differences and/or OAST interaction
    details.
5.  **Impact:** Demonstrated access or effect, clearly separated from
    theoretical possibilities.
6.  **Limitations:** Any internal destinations, data, or escalation
    paths that were not tested.
7.  **Remediation:** Recommendations appropriate to the root cause.
8.  **Cleanup:** Confirmation that test artifacts were removed where
    applicable.

Do not describe DNS-only evidence as confirmed internal data access. Do
not claim credential exposure, account compromise, or RCE unless the
evidence actually demonstrates it.

------------------------------------------------------------------------

## How to Use This Playbook

Start with `01-SSRF-Engagement-Checklist-and-Decision-Tree.md` when
beginning an assessment. Use the discovery and validation files to
investigate candidate inputs, then follow the relevant impact or
blind-SSRF workflow only when the observed behavior justifies it. Finish
with the evidence and reporting file.

The field cheatsheet is intended for quick reference after the full
workflow is understood. The separate SSRF theory notes remain the place
for deeper explanations of SSRF types, payload mechanics, tools, and
PortSwigger lab lessons.

**Core principle:** Prove the server-side request first, establish its
source and destination behavior, then report only the impact supported
by evidence.
