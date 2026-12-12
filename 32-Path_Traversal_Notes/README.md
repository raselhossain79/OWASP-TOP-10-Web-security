# Path Traversal — OWASP A01:2021 / CWE-22 Note Series

A complete, GitHub-ready reference series on Path Traversal vulnerabilities, built to the same depth and structure as the other series in this repository: every technique is broken down mechanically (what's being changed and exactly why that change defeats the control in place), framed against real-world engagement and bug-bounty practice rather than lab theory alone, and mapped to PortSwigger Web Security Academy's Path Traversal labs in their **correct, verified order.**

## Relationship to the Broken Access Control Series

Path traversal is formally tracked under **CWE-22: Improper Limitation of a Pathname to a Restricted Directory**, and OWASP's own CWE mapping places CWE-22 under **A01:2021 – Broken Access Control**. Conceptually, path traversal is the filesystem-level version of the IDOR pattern covered in the Broken Access Control series' file 02 — instead of a database row ID, the "direct object reference" is a file path, and the missing check is the same: nobody verified the requester is actually allowed to read the *resolved* resource.

It's still a standalone series here, for two reasons:

1. **PortSwigger Academy treats it as its own topic**, with its own dedicated lab track, separate from Access Control.
2. **The technique set is genuinely different.** Access control bypass techniques (IDOR, role tampering, function-level checks) are about authorization logic. Path traversal bypass techniques are about input sanitization, encoding, and filesystem/OS path-resolution semantics — a different mental model entirely, even though the end goal (reach a resource you shouldn't) is the same.

See `10-Broken_Access_Control_Notes/` for the IDOR, privilege escalation, and function-level access control series this complements.

## File Index

| File | Contents |
|---|---|
| [`01_Overview_and_Mechanism.md`](./01_Overview_and_Mechanism.md) | What path traversal is, how path resolution actually works, vulnerable code patterns, read vs. write traversal, CWE-22, and why this bug class never fully disappears |
| [`02_Academy_Bypass_Techniques.md`](./02_Academy_Bypass_Techniques.md) | All six PortSwigger Academy bypass variants broken down piece by piece — simple traversal, absolute path bypass, non-recursive strip, double URL-decode, start-of-path validation, and null byte extension bypass — each tied to where the exact same filter mistake shows up outside the lab |
| [`03_Encoding_and_Filter_Bypass_Beyond_Labs.md`](./03_Encoding_and_Filter_Bypass_Beyond_Labs.md) | Bypass techniques the Academy labs don't cover: overlong UTF-8 encoding, mixed/backslash separators, the `..;/` path-parameter trick, Unicode normalization bypass, and WAF/filter evasion generalizations |
| [`04_Platform_Specifics_and_Impact_Escalation.md`](./04_Platform_Specifics_and_Impact_Escalation.md) | OS-level target differences (Linux vs. Windows), web/app-server-specific traversal quirks (Nginx alias misconfig, IIS 8.3 short names, Tomcat), write-traversal escalation to RCE (Zip Slip, upload-path traversal), and credential/config disclosure chains |
| [`05_Testing_Methodology_and_Tooling.md`](./05_Testing_Methodology_and_Tooling.md) | Manual Burp workflow, Intruder payload strategy, dotdotpwn and ffuf/wfuzz usage, blind path traversal detection, and bug bounty severity/triage notes |
| [`06_Cheatsheet_and_Lab_Mapping.md`](./06_Cheatsheet_and_Lab_Mapping.md) | Consolidated payload cheatsheet, a filter-bypass decision tree, and the full PortSwigger Path Traversal lab table (6 labs, verified order) |

## How This Series Is Built

- **Full English only** — no Bangla/Banglish anywhere in this series.
- **Every example is broken down mechanically** — what specifically is being changed in the request, and exactly why that change defeats the control in place. No "just try this" payloads.
- **Not lab-solving-focused.** The six Academy labs are covered in full (file 02), but each bypass is explicitly tied to the real-world filter mistake it represents, and the series goes well beyond the lab set — encoding tricks, platform-specific quirks, impact escalation to RCE, and testing methodology that a lab environment doesn't require.
- **Real-world framing throughout** — how each issue shows up in production systems, bug bounty programs, and professional engagements, not only how it appears in a lab.
- **Lab mappings follow the Academy's own published order**, confirmed directly against the current Path Traversal topic page.

## Practice Platform

All techniques in this series are designed for hands-on practice on [PortSwigger Web Security Academy](https://portswigger.net/web-security), using Burp Suite as the testing proxy.
