# Path Traversal — Platform Specifics and Impact Escalation

## 1. Why This File Exists

Files 02 and 03 cover *getting past the filter*. This file covers two things that determine how much a successful traversal is actually worth on a real engagement or bug bounty target: **what you can reach once you've escaped the base directory** (platform-specific targets and server quirks), and **how a read-only bug can escalate into something much more severe** (write traversal to RCE).

## 2. OS-Level Target Differences

### 2.1 Linux / Unix Targets

| File | Why it's useful |
|---|---|
| `/etc/passwd` | Universal PoC — always world-readable, predictable format, confirms the read worked without needing prior knowledge of the box |
| `/etc/shadow` | Contains password hashes — normally root-only readable, so successfully reading it proves the web process is running with elevated privileges (a separate, more severe finding) |
| `/proc/self/environ` | Discloses the web server process's environment variables — can leak database credentials, API keys, or internal hostnames passed via env vars |
| `/proc/self/cmdline` | Discloses the exact command line the server process was started with, sometimes including config file paths worth targeting next |
| Application config files (`.env`, `config.php`, `settings.py`, `wp-config.php`) | The highest-value real-world target — these routinely contain database credentials, secret keys, and third-party API tokens directly |
| Web server config (`/etc/nginx/nginx.conf`, `/etc/apache2/apache2.conf`) | Discloses internal routing, other vhosts, and sometimes internal-only endpoints not otherwise discoverable |

### 2.2 Windows Targets

| File | Why it's useful |
|---|---|
| `C:\Windows\win.ini` | The Windows equivalent of `/etc/passwd` as a PoC target — always present, predictable, harmless to read |
| `C:\Windows\System32\drivers\etc\hosts` | Can disclose internal hostname mappings |
| `boot.ini` (legacy, pre-Vista) | Older PoC target, rarely present on modern Windows Server versions |
| IIS `web.config` | Can contain connection strings and `<appSettings>` secrets, directly equivalent in value to `.env`/`wp-config.php` on Linux stacks |

Path separators differ (`\` vs `/`, see file 03 section 3), and drive letters (`C:\`) are the Windows equivalent of a leading `/` for absolute-path bypasses.

## 3. Web / Application Server Specific Quirks

### 3.1 Nginx `alias` Misconfiguration

```nginx
location /static {
    alias /var/www/static/;
}
```

```
GET /static../etc/passwd HTTP/1.1
```

#### Mechanism

This is a distinct, Nginx-specific bug class, not an application-level filter bypass: when a `location` block uses `alias` **without a trailing slash matching the location prefix**, Nginx's path concatenation can be tricked by a request path that doesn't contain the location prefix exactly as a directory segment. Requesting `/static../etc/passwd` causes Nginx to concatenate the alias target with the remainder of the path in a way that escapes the intended `/var/www/static/` directory — entirely at the web-server configuration layer, before any application code runs at all. This means it affects **every** path served under that misconfigured `location` block, regardless of how carefully the application behind it validates its own inputs.

### 3.2 IIS 8.3 Short Filename Disclosure and Traversal

Windows filesystems (under default IIS/NTFS configurations) maintain a legacy "8.3" short filename alias for files with long names, for backward compatibility with old DOS-era software. Requesting a path using the short-name form (`PROGRA~1` for `Program Files`) can sometimes bypass filters that only recognize the long-form filename, and short-name enumeration itself (via `~` character probing) has historically been used to discover the existence of files/directories a filter was trying to hide the names of.

### 3.3 Tomcat and Java Servlet Containers

Covered in file 03, section 4 (the `..;/` path-parameter trick) — worth cross-referencing here as a server-specific quirk rather than purely an encoding trick, since it's fundamentally about how Tomcat's own path-parameter stripping happens at a different stage than a front-end rule expects.

## 4. Write Traversal: From Information Disclosure to RCE

Everything above assumes a **read** operation. When the vulnerable parameter instead controls **where a file is written**, the severity profile changes entirely — this is the single biggest impact multiplier in this bug class.

### 4.1 Zip Slip (Archive Extraction Traversal)

```
# Inside a malicious ZIP archive's file listing:
../../../../var/www/html/shell.php
```

#### Mechanism

- Many archive-extraction libraries (across multiple languages — this is a well-known cross-ecosystem bug class, not tied to one framework) extract each entry in a ZIP/TAR archive to a path built by joining the **extraction target directory** with the **entry's filename as stored inside the archive**.
- A ZIP file format allows entry names to contain arbitrary characters, including `../` sequences — the archive format itself places no restriction here, because entry names are just strings.
- If the extraction code does the equivalent of `open(extract_dir + entry.name, "wb")` without validating that the resolved path stays inside `extract_dir`, an attacker-crafted archive with an entry named `../../../../var/www/html/shell.php` writes that entry's *content* — fully attacker-controlled — directly into the web root, outside the intended extraction directory.
- **Why this is the clearest read-to-RCE escalation path:** the attacker isn't just reading a file they shouldn't; they're placing an arbitrary file, with arbitrary content, at an arbitrary location limited only by the extraction process's own filesystem permissions. If that location is inside a directory the web server executes code from, the next request to that planted file executes the attacker's code.
- This specific pattern has its own name ("Zip Slip") precisely because it was found, in 2018, to affect a large number of popular libraries across Java, JavaScript, Python, Go, and Ruby simultaneously — worth knowing as a named vulnerability class when writing up a finding, not just describing it as "path traversal in an upload feature."

### 4.2 Upload-Filename Traversal

```
POST /api/avatar-upload HTTP/1.1
Content-Disposition: form-data; name="file"; filename="../../../../var/www/html/shell.php"
```

#### Mechanism

- A file-upload endpoint that uses the **client-supplied filename** (taken straight from the `Content-Disposition` header of the multipart body) to decide where to save the uploaded file, without sanitizing it, is directly exploitable the same way as Zip Slip — except here the "archive" is just the single HTTP request, and the attacker controls both the path (`filename`) and the content (the file body) in one request.
- This is a frequent real-world finding specifically in avatar/profile-picture upload features, document-management systems, and any "attach a file" feature that doesn't generate its own server-side filename (a UUID, a hash of the content) and instead preserves the client's filename as-is for the storage path.

### 4.3 Log/Export Path Traversal

A parameter controlling where a generated report, export, or log file is *written* (rather than read back) is the same write-traversal pattern applied to a feature that superficially looks like a read feature. Always test export/report filename parameters for write-traversal, not just the more obvious upload and extraction cases.

## 5. Credential and Config Disclosure Chains

Read traversal's most common *practical* impact in bug bounty programs isn't reading `/etc/passwd` (that's just the proof) — it's reaching application configuration files that disclose:

- Database connection strings (`.env`, `config.php`, `application.yml`) → potential full database access if the DB is also reachable from the tester's position (chains into further findings).
- Cloud provider credentials accidentally stored in a config file rather than fetched from an instance-metadata service or secrets manager.
- Hardcoded API keys for third-party services, sometimes reusable for further lateral findings (e.g. a leaked email-provider API key letting an attacker send email "from" the target domain).
- Source code itself, via traversal into the application's own deployment directory — disclosing business logic, other vulnerabilities, or hardcoded secrets inside the code (not just a separate config file).

## 6. Relationship to the LFI/RFI Series

This series stops at the **file path traversal boundary-escape** level — reading or writing a file outside the intended directory. Once a read-traversal bug is used to include and *execute* server-side code (PHP wrapper tricks, log poisoning to achieve code execution via a traversal-reachable log file, `php://filter` chains, remote file inclusion), that depth of exploitation belongs to this repository's dedicated **LFI/RFI series** — see that series for the include/wrapper/execution layer. Treat path traversal as the access-control-level bug that *enables* some LFI techniques, and LFI/RFI as the separate series covering what happens once inclusion/execution is reachable.

## 7. Real-World Notes

- When reporting a path traversal finding, always state explicitly whether it's **read** or **write** traversal, and if write, whether the writable location is web-servable — this single distinction is usually the difference between a medium and a critical severity rating.
- Platform/server-specific quirks (Nginx `alias`, IIS short names, Tomcat path parameters) are worth testing for even when the application layer's own filtering looks solid, because they operate at a layer the application developer may not control or even be aware of.
- Zip Slip-style findings are routinely high-value bug bounty submissions specifically because they affect a *library*, meaning the same report (or a close variant) may be reportable against every application using that library's default, unpatched extraction behavior.
