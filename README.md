# OWASP Top 10 & Web Application Security — Complete Reference Notes

A structured, from-scratch reference library covering web application security
vulnerability classes, built for hands-on penetration testing and bug bounty practice
and aligned with real-world engagement methodology — not just lab theory.

This repo follows the OWASP Top 10 (2021) as its backbone, expanded with additional
topics cross-checked against the OWASP Web Security Testing Guide (WSTG) — the full
penetration testing methodology — since the Top 10 alone misses several common
real-world/bug-bounty categories. It also includes a growing library of **solved
PortSwigger Web Security Academy lab write-ups** and **quick-revision recall sheets**
for the topics already covered, on top of the main technique notes.

---

## Why This Repo Exists

Most public SQLi/XSS/SSRF cheatsheets are either too shallow (just a payload list with
no explanation) or too scattered across blog posts to use as a single reference during
active practice. This repo is built to be the opposite: every technique is explained
mechanically (what the payload/command actually does and why it works), organized by
vulnerability type, cross-referenced to PortSwigger Web Security Academy labs, and
backed by actual solved-lab write-ups showing how each technique was investigated and
confirmed in practice — not just described in theory.

---

## What's in This Repo — Three Layers

This repo is built in three distinct layers, each serving a different purpose during
study and practice:

1. **Topic note series (`00-` through `39-`)** — the main reference library. One
   numbered folder per vulnerability class or supporting discipline. Each folder
   follows the same internal structure for consistency:
   - An overview/classification file (start here for that topic)
   - One file per major sub-type/technique
   - A dedicated automation-tool file, where a well-known tool exists for that vuln
     class (e.g. sqlmap for SQL injection, commix for command injection)
   - A filter/WAF bypass file, where relevant
   - A final cheatsheet + lab-mapping file
   - A `README.md` indexing that specific topic's files
   - Several of the larger/high-frequency topics (SQLi, XSS, CSRF, SSRF, CORS) also
     have a nested `*-Testing-Playbook/` subfolder with an engagement-ready decision
     tree and checklist, separate from the main technique explanation files.

2. **`lab-reports/`** — detailed, solved PortSwigger Web Security Academy lab
   write-ups for the topics covered so far. See [Lab Reports](#lab-reports) below.

3. **`Quick-Revision/`** — compact recall sheets for the topics covered so far, meant
   for fast mental-model refresh before practical work or an interview, not as a
   replacement for the detailed notes. See [Quick Revision](#quick-revision) below.

---

## ⭐ Learning Sequence — Read This Before Picking a Topic

This is the order to actually go through the repo, not just an alphabetical folder
list. The order is based on: (1) what you need to understand first for later topics to
make sense, and (2) real-world/bug-bounty frequency — common, learnable-early topics
come before rare, advanced ones. The folder numbers below match the actual directory
prefixes in this repo.

**Legend for the Focus column:**
- 🔴 **High** — spend real time here; high frequency in real engagements/bug bounty,
  or foundational for later topics
- 🟡 **Medium** — important, but can move faster once the pattern clicks
- ⚪ **Low** — useful to know exists, don't over-invest early; revisit later if a target
  specifically calls for it

| # | Topic | Folder | Status | Focus | Why |
|---|---|---|---|---|---|
| 00 | **Practice Methodology (prerequisite)** | `00-Practice_Methodology_Notes/` | ✅ Complete | 🔴 High | How to actually practice — writeup template, practice roadmap, before touching any vuln-specific folder |
| 00 | **Web Fundamentals (prerequisite)** | `00-Web_Fundamentals_Notes/` | ✅ Complete | 🔴 High | The prerequisite folder — read this entire folder before starting any vulnerability-specific note series |
| 01 | SQL Injection | `01-SQLi_Notes/` | ✅ Complete | 🔴 High | Most-documented injection class, builds core "find→confirm→exploit" methodology used everywhere else |
| 02 | Cross-Site Scripting | `02-XSS_Notes/` | ✅ Complete | 🔴 High | Extremely common in real targets; foundation for several later chains (CSRF token theft, session hijacking) |
| 03 | Server-Side Template Injection | `03-SSTI_Notes/` | ⬜ Planned | 🟡 Medium | Direct RCE potential, but rarer to find than SQLi/XSS |
| 04 | XML External Entity Injection | `04-XXE_Notes/` | ⬜ Planned | 🟡 Medium | High impact when found, but increasingly rare due to modern library hardening |
| 05 | LDAP Injection | `05-LDAP_Injection_Notes/` | ⬜ Planned | ⚪ Low | Rare in bug bounty; mainly relevant for internal/enterprise app engagements |
| 06 | OS Command Injection | `06-Command_Injection_Notes/` | ⬜ Planned | 🔴 High | Direct RCE, common in apps that shell out to system commands |
| 07 | NoSQL Injection | `07-NoSQL_Injection_Notes/` | ⬜ Planned | 🟡 Medium | Important specifically when the stack is MongoDB/Node.js-based |
| 08 | XPath Injection | `08-XPath_Injection_Notes/` | ⬜ Planned | ⚪ Low | Niche — only relevant against XML-backed query systems |
| 09 | CRLF / HTTP Header Injection | `09-CRLF_Injection_Notes/` | ⬜ Planned | 🟡 Medium | Often a stepping stone into cache poisoning/header-based chains |
| 10 | Broken Access Control | `10-Broken_Access_Control_Notes/` | ✅ Complete | 🔴 High | **One of the most common bug bounty finding categories** — IDOR, privilege escalation, function-level checks |
| 11 | Cross-Site Request Forgery | `11-CSRF_Notes/` | ✅ Complete | 🟡 Medium | Less common than pre-2020 due to SameSite defaults, but still found and chains well with XSS |
| 12 | Identification & Auth Failures | `12-Auth_Failures_Notes/` | ✅ Complete | 🔴 High | Brute force, session flaws, MFA bypass — consistently found in real assessments |
| 13 | Cryptographic Failures | `13-Cryptographic_Failures_Notes/` | ⬜ Planned | 🟡 Medium | JWT misconfiguration specifically is increasingly common and high-value |
| 14 | Server-Side Request Forgery | `14-SSRF_Notes/` | ✅ Complete | 🔴 High | High payout, very common on cloud-hosted modern apps (metadata endpoint abuse) |
| 15 | Host Header Injection / Reset Poisoning | `15-Host_Header_Injection_Notes/` | ⬜ Planned | 🟡 Medium | Specific but high-impact chain (account takeover via reset link) |
| 16 | HTTP Request Smuggling | `16-HTTP_Request_Smuggling_Notes/` | ⬜ Planned | 🟡 Medium | High payout when found, but requires the auth/HTTP fundamentals to be solid first |
| 17 | Web Cache Poisoning | `17-Web_Cache_Poisoning_Notes/` | ⬜ Planned | 🟡 Medium | Pairs naturally with #16; same underlying "unkeyed input" mindset |
| 18 | HTTP Parameter Pollution | `18-HTTP_Parameter_Pollution_Notes/` | ⬜ Planned | ⚪ Low | Useful technique, rarely a standalone critical finding |
| 19 | File Upload Vulnerabilities | `19-File_Upload_Vulnerabilities_Notes/` | ⬜ Planned | 🔴 High | Common, direct path to RCE, high real-world frequency |
| 20 | LFI / RFI | `20-LFI_RFI_Notes/` | ⬜ Planned | 🟡 Medium | Less common than file upload alone, but a strong RCE chain partner; pairs with #32 |
| 21 | Insecure Deserialization | `21-Insecure_Deserialization_Notes/` | ⬜ Planned | ⚪ Low | Rare to find, but very high payout (RCE) when it exists — know the concept, don't over-drill |
| 22 | CORS Misconfiguration | `22-CORS_Misconfiguration_Notes/` | ✅ Complete | 🟡 Medium | Common finding, moderate severity unless chained with something else |
| 23 | Clickjacking | `23-Clickjacking_Notes/` | ⬜ Planned | ⚪ Low | Easy to test, but low standalone severity in most programs now |
| 24 | Open Redirect | `24-Open_Redirect_Notes/` | ⬜ Planned | 🟡 Medium | Low severity alone, but a frequent and valuable chain ingredient (OAuth, phishing) |
| 25 | Client-Side JS Vulnerabilities | `25-Client_Side_JS_Vulnerabilities_Notes/` | ⬜ Planned | 🟡 Medium | Prototype Pollution/postMessage/DOM clobbering issues are increasingly common on modern JS-heavy apps |
| 26 | Race Conditions | `26-Race_Conditions_Notes/` | ⬜ Planned | 🔴 High | High payout, currently trending heavily in bug bounty, fintech/e-commerce especially |
| 27 | Mass Assignment | `27-Mass_Assignment_Notes/` | ⬜ Planned | 🟡 Medium | Common on API-backed apps specifically |
| 28 | Insecure Design | `28-Insecure_Design_Notes/` | ⬜ Planned | ⚪ Low | Conceptual/methodology category — useful mindset, not a checklist item |
| 29 | Security Misconfiguration | `29-Security_Misconfiguration_Notes/` | ⬜ Planned | 🟡 Medium | Quick recon-based wins (exposed configs, default creds) — good for fast, easy bounties |
| 30 | Vulnerable & Outdated Components | `30-Vulnerable_Components_Notes/` | ⬜ Planned | 🟡 Medium | Easy wins via CVE matching, low technical depth required |
| 31 | Software/Data Integrity Failures | `31-Integrity_Failures_Notes/` | ⬜ Planned | ⚪ Low | Mostly supply-chain/CI-CD focused — rare in typical bug bounty scope |
| 32 | Path Traversal | `32-Path_Traversal_Notes/` | ⬜ Planned | 🔴 High | Filesystem-level IDOR; feeds directly into #20 (LFI/RFI) and real-world RCE chains (Zip Slip, upload-path traversal) |
| 33 | Security Logging & Monitoring Failures | `33-Logging_Monitoring_Failures_Notes/` | ⬜ Planned | ⚪ Low | Not directly exploitable — mainly relevant for formal pentest report completeness |
| 34 | Subdomain Takeover & Recon Methodology | `34-Subdomain_Takeover_Recon_Notes/` | ⬜ Planned | 🔴 High | Recon quality determines everything else you'll find — and takeovers are an easy, high-value win on their own |
| 35 | **Real-World Exploitation & Chaining (capstone)** | `35-Real_World_Chaining_Notes/` | ⬜ Planned | 🔴 High | Built last — this is what turns "I solved labs" into "I can hunt live targets" |
| 36 | WordPress Penetration Testing | `36-wordpress-pentest-notes/` | ⬜ Planned | 🟡 Medium | CMS-specific deep dive — recon, plugin/theme vulns, upload-to-RCE paths, wpscan/nuclei workflow |
| 37 | TLS Security Assessment | `37-TLS-Security-Assessment/` | ⬜ Planned | 🟡 Medium | Protocol/cipher/certificate assessment — supporting discipline, not a standalone injection class |
| 38 | DNS Rebinding | `38-DNS_Rebinding_Notes/` | ⬜ Planned | ⚪ Low | Niche SSRF-adjacent technique — know the mechanism and detection, don't over-invest |
| 39 | Recon & Attack Framework (capstone methodology) | `39-Recon-Attack-Framework/` | ⬜ Planned | 🔴 High | A full scope-to-report engagement framework tying every topic above into one structured process |
| — | API Security | `API_Security_Notes/` | ⬜ Planned | — | Planned as a separate effort later — GraphQL, BOLA, API-specific rate limiting, etc. Not part of this sequence yet |

---

## How To Read the Focus Column in Practice

- **Don't skip a 🔴 to get to a later topic faster** — these are either extremely
  common in real bug bounty/pentest work, or load-bearing for understanding something
  later.
- **🟡 topics are worth full notes but don't need the same repetition/drilling** — read
  once thoroughly, do a handful of labs, move on. You'll come back to these naturally
  when a real target calls for the specific technique.
- **⚪ topics are "know it exists, recognize the pattern" level** — the notes exist for
  completeness (so the reference is there when you need it), but don't block progress
  on mastering these early. Several of these (LDAP, XPath, Insecure Deserialization)
  are genuinely rare to encounter; spending equal time here as on SQLi/Access Control
  would be a poor use of limited study time.

---

## Lab Reports

`lab-reports/` holds **detailed, solved PortSwigger Web Security Academy lab
write-ups**, organized by topic, for every vulnerability class covered so far in this
repo. These are a separate layer from the technique notes above — the note series in
each numbered folder explains *the mechanism*; `lab-reports/` documents *the actual
investigation and solve*, lab by lab, in a consistent report format.


### Report Format

Every lab write-up follows the same structure, so any report can be skimmed for the
one section that's actually needed without rereading the whole thing:

| Section | Contents |
|---|---|
| **Lab Info** | Lab name, PortSwigger URL, difficulty, and the OWASP/note-series file it maps back to |
| **Objective** | What the lab is actually asking you to achieve (in your own words, not just the lab's stated goal) |
| **Initial Recon / Observation** | What you noticed first — response differences, error messages, reflected input, interesting headers — before forming a hypothesis |
| **Investigation Steps** | The actual step-by-step process: requests sent, what changed between them, what each result ruled in or out. This is the core of the report — it shows *how* the finding was reached, not just the final payload |
| **Root Cause** | The specific mechanism that made the lab vulnerable, tied back to the relevant technique file in the main note series |
| **Exploitation / Proof of Concept** | The final working payload/request, with the exact response or side effect that confirms success (flag, data exfiltrated, action performed) |
| **Result** | Confirmation the lab was solved (e.g. "lab marked as solved" / specific data retrieved) |
| **Key Takeaways** | What generalizes beyond this specific lab — the pattern to recognize on a real target, not just this exact payload |

This format is intentionally closer to a real client/bug-bounty report than a casual
walkthrough — the goal is to practice *writing up* a finding the way it would need to
be documented professionally, not just to record that a lab was solved.

---

## Quick Revision

`Quick-Revision/` holds **compact recall sheets** — one per topic — for rebuilding the
correct mental model fast, before practical work or an interview. They are **not**
replacements for the detailed notes, testing playbooks, or lab reports; they exist
purely for fast recall once a topic has already been studied properly once.


### How to Revise

1. **Recall first** — read only the headings and try to explain the topic without
   opening the detailed notes.
2. **Check gaps** — use the investigation flow and common-mistake sections to identify
   what you forgot.
3. **Verify** — open the relevant detailed note or lab report only for the specific
   concept you could not explain.
4. **Apply** — pick one representative lab or request and explain how you would
   investigate it from the beginning.
5. **Interview practice** — answer the quick questions aloud in your own words. Do not
   memorize the sample explanations word for word.

**Suggested revision intervals:** Day 1, Day 3, Day 7, Day 14, and Day 30 after first
completing a topic. Keep each revision short — if you can explain the core model and
investigation flow, move on; revisit detailed payloads only when needed.

### The Six Questions Every Topic Should Answer

1. What is the root cause?
2. Where would I look for it?
3. How would I identify it?
4. How would I validate exploitability?
5. What could make my observation a false positive?
6. What is the realistic impact and how should it be fixed?

### Important Principles (apply across every topic, not just the five above)

- Work only within authorized scope and follow the program rules.
- A tool finding, unusual response, missing header, or successful Repeater request is
  an observation — not automatically a vulnerability.
- Validate behavior in the context that matters: database behavior for SQLi, browser
  execution for XSS, browser-originated state changes for CSRF, browser response
  readability for CORS, server-side request behavior for SSRF, and so on per topic.
- Use controlled accounts and test data. Minimize data access and avoid destructive
  actions.
- Treat payloads as examples, not universal solutions. The injection context,
  framework, browser, server configuration, and application logic matter.
- Use LLM-generated analysis as a hypothesis. Verify it against the request, response,
  browser behavior, and authorized test environment.

---

## Repository Structure

```
.
├── README.md
├── LICENSE
├── 00-Practice_Methodology_Notes/
├── 00-Web_Fundamentals_Notes/
├── 01-SQLi_Notes/
├── 02-XSS_Notes/
├── 03-SSTI_Notes/
├── 04-XXE_Notes/
├── 05-LDAP_Injection_Notes/
├── 06-Command_Injection_Notes/
├── 07-NoSQL_Injection_Notes/
├── 08-XPath_Injection_Notes/
├── 09-CRLF_Injection_Notes/
├── 10-Broken_Access_Control_Notes/
├── 11-CSRF_Notes/
├── 12-Auth_Failures_Notes/
├── 13-Cryptographic_Failures_Notes/
├── 14-SSRF_Notes/
├── 15-Host_Header_Injection_Notes/
├── 16-HTTP_Request_Smuggling_Notes/
├── 17-Web_Cache_Poisoning_Notes/
├── 18-HTTP_Parameter_Pollution_Notes/
├── 19-File_Upload_Vulnerabilities_Notes/
├── 20-LFI_RFI_Notes/
├── 21-Insecure_Deserialization_Notes/
├── 22-CORS_Misconfiguration_Notes/
├── 23-Clickjacking_Notes/
├── 24-Open_Redirect_Notes/
├── 25-Client_Side_JS_Vulnerabilities_Notes/
├── 26-Race_Conditions_Notes/
├── 27-Mass_Assignment_Notes/
├── 28-Insecure_Design_Notes/
├── 29-Security_Misconfiguration_Notes/
├── 30-Vulnerable_Components_Notes/
├── 31-Integrity_Failures_Notes/
├── 32-Path_Traversal_Notes/
├── 33-Logging_Monitoring_Failures_Notes/
├── 34-Subdomain_Takeover_Recon_Notes/
├── 35-Real_World_Chaining_Notes/
├── 36-wordpress-pentest-notes/
├── 37-TLS-Security-Assessment/
├── 38-DNS_Rebinding_Notes/
├── 39-Recon-Attack-Framework/
├── Quick-Revision/
└── lab-reports/
```

---

## How To Use This Repo

**If you're reviewing for study/revision:**
1. Start with `00-Web_Fundamentals_Notes/` if it's been a while — even a quick skim
   refreshes the header/cookie/SOP vocabulary used everywhere else.
2. Pick a topic folder, open that folder's own `README.md` first.
3. Use the final cheatsheet file in each folder as quick reference during active lab
   practice; use the detailed files when you need to understand *why* something works.
4. Once a topic has a `Quick-Revision/` sheet, use it for spaced-repetition recall —
   don't reread the full note series every time.
5. For PortSwigger practice specifically, check `lab-reports/` for that topic first —
   compare your own investigation process against the recorded one before or after
   attempting the lab yourself.

**If you're someone else browsing this repo:**
Start with `00-Web_Fundamentals_Notes/` regardless of your background — every later
folder assumes that vocabulary. These notes go deep on mechanism (what each
payload/command does, not just that it works) because that's the standard this repo is
held to throughout — every file explains the "why," not just the "what." `lab-reports/`
is the best place to see that standard applied to an actual solved problem end to end.

---

## Conventions Used Throughout This Repo

- Every command or payload is broken down piece by piece (flags, parameters, syntax
  explained) — nothing is presented as a "just run this" black box.
- Scope for this repo was cross-checked against the OWASP Web Security Testing Guide
  (WSTG) — the full penetration testing methodology — not just the OWASP Top 10 risk
  list, since the Top 10 alone misses several common real-world/bug-bounty categories
  (file upload, request smuggling, race conditions, CORS, recon methodology, etc).
- Each topic's exploitation techniques are mapped to PortSwigger Web Security Academy
  labs wherever a matching lab exists, in the correct difficulty progression sequence
  as they appear on the Academy — not grouped arbitrarily by theme.
- Every topic folder includes real-world engagement notes — common mistakes, what shows
  up in actual client environments vs. clean lab environments, and report-writing
  considerations — not just theoretical exploitation steps.
- Where an established automation tool exists for a vulnerability class (sqlmap, commix,
  ysoserial, etc.), that tool gets its own dedicated file at the same depth as the
  manual techniques — understand the manual mechanism first, then the tool.
- Where a vulnerability class commonly faces WAF/filter-based defenses in the real
  world, a dedicated bypass file or section is included rather than assumed unnecessary.
- `lab-reports/` write-ups and `Quick-Revision/` sheets follow the topic coverage of
  the main note series, not the other way around — a topic's detailed notes are always
  written first; the lab report and revision sheet for that topic follow once labs for
  it have actually been solved.

---

## Disclaimer

These notes are for authorized security testing and educational purposes only — use
only against systems you own or have explicit written permission to test (PortSwigger
Web Security Academy labs, your own lab environments, or authorized client engagements
within defined scope).

---
## License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
