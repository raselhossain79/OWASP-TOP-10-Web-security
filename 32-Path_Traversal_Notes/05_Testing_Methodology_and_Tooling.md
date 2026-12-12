# Path Traversal — Testing Methodology and Tooling

## 1. Identifying Candidate Parameters

Before any payload gets sent, the first job is spotting which parameters are even worth testing. Path traversal candidates are usually recognizable by **naming convention and context**, not by trial-and-error across every parameter on the site:

- Parameter names: `filename`, `file`, `path`, `page`, `doc`, `document`, `template`, `include`, `folder`, `dir`, `image`, `img`, `report`, `export`, `download`, `attachment`, `locale`/`lang` (when it loads a language file by name).
- Features likely to hide a vulnerable parameter: avatar/document download links, "view invoice" or "view report" links, template/theme selection in CMS-style applications, log viewers/exporters, file-manager-style admin features, backup/restore functionality, archive upload-and-extract features.
- API responses and JS bundles are a good source of parameter names you wouldn't otherwise see from the rendered UI — the same JS-bundle-grepping habit from the Broken Access Control series (searching for `admin`, `role`, etc.) applies here with a different keyword list (`file`, `path`, `template`, `..`).

## 2. Manual Testing Workflow in Burp

1. **Baseline the request.** Send the suspected request to Repeater and confirm what a normal, unmodified parameter value returns (so you can recognize a changed response later).
2. **Try the simplest payload first.** `../../../etc/passwd` (or the Windows equivalent) with enough `../` segments to reach root from a reasonably deep guess at the base directory — three to six is usually enough; over-supplying is harmless (file 01, section 2.1).
3. **If blocked, work through file 02's variants in order**, then file 03's encoding/separator variants, adjusting based on whatever error behavior you observe (a generic 403 suggests a WAF/edge rule; an application-level error page with a different message per payload suggests the application's own filter, which tells you more about what it's checking).
4. **Use Burp Intruder for depth/variant sweeping**, not just single manual requests — mark the traversal-depth portion as the payload position and sweep a numeric range of `../` repetitions, or load a full traversal wordlist (see section 4) as the payload set, and diff response length/status across the sweep to spot the one that got through.
5. **Confirm impact, don't stop at the first readable file.** Once `/etc/passwd` (or `win.ini`) confirms the bug, pivot immediately to the higher-value targets in file 04, section 5 (application config files, `.env`, source code) — these are what actually matter for severity.

## 3. Burp Intruder Payload Strategy

A practical **sniper-position payload set** for a single traversal parameter, roughly in the order worth trying:

```
../../../etc/passwd
....//....//....//etc/passwd
..%2fetc/passwd
..%252fetc/passwd
..%c0%ae%c0%ae/etc/passwd
/etc/passwd
/var/www/images/../../../etc/passwd
../../../etc/passwd%00.png
..\..\..\windows\win.ini
..\/..\/..\/etc/passwd
```

Pair this list with Burp's **Grep - Match** feature set to flag responses containing `root:` (a near-universal marker string present in a successfully retrieved `/etc/passwd`) — this turns a manual eyeballing task into an automatic hit/no-hit signal across dozens of payload variants in one Intruder run.

## 4. Automated Tooling

### 4.1 dotdotpwn

[dotdotpwn](https://github.com/wireghoul/dotdotpwn) is a dedicated path traversal fuzzer that generates traversal payloads across operating systems, protocols (HTTP, FTP, TFTP), and encoding variants automatically, rather than requiring you to hand-build the payload list above. It's particularly useful for a quick breadth-first sweep of an unfamiliar target before switching to manual, targeted testing once a working variant is identified.

```bash
perl dotdotpwn.pl -m http -h target.com -o unix -x 80 -k "root:"
```

- `-m http` — test over HTTP.
- `-h target.com` — target host.
- `-o unix` — generate Unix-style payloads (use `windows` for the Windows target set).
- `-k "root:"` — the string to grep for in responses to flag a successful hit, equivalent to the Burp Grep-Match approach above.

### 4.2 ffuf / wfuzz for Depth and Wordlist Fuzzing

```bash
ffuf -u 'https://target.com/image?filename=FUZZ' -w traversal-wordlist.txt -mr "root:"
```

SecLists maintains dedicated traversal payload wordlists (`SecLists/Fuzzing/LFI/` includes a broad traversal/LFI-overlap set) that cover depth variations and several of the encoding tricks from files 02 and 03 in one file — a good default wordlist when you don't yet know which specific filter logic you're up against.

### 4.3 Burp's Built-In Payload Lists

Burp Suite Professional ships several built-in traversal-relevant payload lists under Intruder's payload type options (Fuzzing - path traversal), which cover a similar breadth to the manual list in section 3 without needing an external wordlist file.

## 5. Blind Path Traversal Detection

Not every traversal bug returns the file's content directly to you. Some only confirm success via a side channel:

- **Error-based detection:** a vulnerable parameter returns a different error (or a different HTTP status) for a path that exists vs. one that doesn't, even if the file's content is never shown — e.g. a generic 500 for a nonexistent path vs. a different 500 (or a 200 with an empty body) for a path that exists but can't be rendered as the expected content type. This "existence oracle" lets you confirm a file exists at a given resolved location even without reading it.
- **Timing-based detection:** rare for path traversal specifically (more common in blind SQLi/command injection), but worth considering if an endpoint reads very large files — a successful read of a large file vs. a fast failure on a nonexistent path can show a measurable timing difference.
- **Out-of-band detection:** if the traversal-vulnerable code path also supports fetching from a URL-like source (overlapping into SSRF/RFI territory), triggering a callback to an attacker-controlled listener (Burp Collaborator or similar) confirms the code path executed, even with no visible response difference.

## 6. Bug Bounty Triage and Severity Notes

- **Severity hinges almost entirely on what's actually reachable**, not on the mere existence of the traversal primitive. A report that stops at "`/etc/passwd` is readable" is weak on its own in most programs' eyes — pivot to a concrete, high-value target (a config file with real credentials, a write-traversal path reaching a web-servable directory) before submitting, and state that pivot explicitly in the report.
- **State read vs. write explicitly** (file 04, section 6) — this single distinction is usually the difference between a medium and a critical rating in a triager's eyes, and omitting it invites a lowball initial severity assessment that then has to be argued back up.
- **Many programs have already seen the basic payload tried and blocked** on well-tested endpoints — a report that only tries `../../../etc/passwd` and stops is unlikely to find something that hasn't already been reported; working through files 02 and 03's full variant set before concluding "not vulnerable" (or before submitting a report) meaningfully raises both the hit rate and the credibility of the submission.
- **Duplicate risk is high on this bug class** on popular platforms/CMSs — check for known CVEs against the exact software/version first (a quick search against the product name + "path traversal" or + "CVE") before spending significant time manually hunting for a traversal bug in widely-used, already-audited software.
