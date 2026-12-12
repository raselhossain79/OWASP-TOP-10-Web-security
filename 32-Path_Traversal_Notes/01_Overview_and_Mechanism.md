# Path Traversal — Overview and Mechanism

## 1. What Path Traversal Actually Is

Path traversal (also called directory traversal) occurs when an application takes user-supplied input and uses it, directly or with insufficient sanitization, to construct a **filesystem path** that is then opened, read, written, deleted, or executed. The vulnerability is not that the application accepts a filename from the user — most file-serving features legitimately need to. The vulnerability is that the application never verifies the *resolved* path stays inside the directory it was supposed to stay inside.

This is the filesystem-level sibling of the IDOR pattern (see the Broken Access Control series, file 02): a database-backed IDOR trusts a client-supplied row ID with no ownership check; path traversal trusts a client-supplied filename/path with no boundary check. The resource type differs; the missing check is the same shape.

```
GET /loadImage?filename=218.png HTTP/1.1
```

In a naive implementation, the handler does roughly:

```python
def load_image(filename):
    return open("/var/www/images/" + filename, "rb").read()
```

The entire vulnerability surface is right there: `filename` is concatenated directly onto a trusted base directory, and whatever the result resolves to is opened with no check that it's still inside `/var/www/images/`.

## 2. How Path Resolution Actually Works

To understand every bypass in this series, you need the underlying resolution rules a filesystem/OS path parser follows — every single bypass technique exploits a gap between what a **filter** checks and what the **resolver** actually does with the string afterward.

### 2.1 Relative traversal (`../`)

Each `../` segment means "go up one directory level from here before continuing." Given a base of `/var/www/images/` and input `../../../etc/passwd`:

```
/var/www/images/       (start)
../                  → /var/www/
../                  → /var/
../                  → /
etc/passwd           → /etc/passwd
```

Three `../` segments are exactly enough to walk from three directories deep back to root, after which `etc/passwd` resolves normally. **The number of `../` needed depends on how deep the base directory is** — supplying more than necessary is harmless (you simply can't go up past root; most resolvers just stay at root and continue), which is why proof-of-concept payloads often pad with extra `../` sequences (`../../../../../../etc/passwd`) to work regardless of the actual base depth.

### 2.2 Absolute paths

A path starting with `/` (Linux/Unix) or a drive letter (`C:\`, Windows) is an **absolute path** — it is a complete reference from the filesystem root, not relative to any base directory. Critically, many languages' path-joining functions discard the base entirely when the second argument is absolute:

```python
>>> import os
>>> os.path.join('/var/www/images/', '/etc/passwd')
'/etc/passwd'
```

This is **documented, intentional behavior** of `os.path.join` (and equivalents in other languages) — it is not a bug in the join function. It becomes a vulnerability only when a developer assumes concatenation always stays "inside" the base directory and therefore skips validating the result.

### 2.3 Canonicalization

Canonicalization is the process of resolving a path to its final, unambiguous form — walking through every `../`, `./`, and symlink until you get the actual absolute location on disk. The only filter approach that is structurally sound is: **canonicalize first, then check whether the canonical result starts with (is inside) the allowed base directory.** Every bypass in files 02 and 03 of this series exists because an application checked the *raw input string* instead of the *canonical resolved path*.

### 2.4 Read traversal vs. write traversal

This distinction matters for impact assessment (expanded in file 04):

- **Read traversal** — the vulnerable parameter controls which file is *read back* to the client (an image, a document, a log export). Impact: information disclosure — source code, configuration files, credentials, `/etc/passwd`.
- **Write traversal** — the vulnerable parameter controls where a file is *written* (an upload filename, an archive-extraction target, a log file path). Impact is categorically more severe: a write-traversal bug can place a file (e.g. a web shell) inside a web-servable directory, turning a path bug directly into remote code execution. Zip Slip (file 04) is the canonical example of write-traversal escalation.

## 3. Why This Is Formally an Access-Control Issue, Not "Just" a Path Bug

The server never asks "should this specific session be allowed to read/write this specific resolved file?" It only ever asks "can I open the string I was given?" That's the same category of failure as every technique in the Broken Access Control series: a trust boundary (here, the filesystem directory boundary) is enforced only by hoping the input never escapes it, rather than by an explicit, server-side check of the final, resolved location.

## 4. CWE and OWASP Classification

- **CWE-22: Improper Limitation of a Pathname to a Restricted Directory ('Path Traversal')** — the formal identifier, worth citing by number in any report or bug bounty submission.
- Mapped under **OWASP A01:2021 – Broken Access Control** in OWASP's official CWE-to-category mapping.
- Related but distinct CWEs worth knowing: **CWE-23** (Relative Path Traversal, a sub-case of CWE-22), **CWE-36** (Absolute Path Traversal), **CWE-73** (External Control of File Name or Path — the broader parent weakness).

## 5. Why Path Traversal Never Fully Disappears

Despite being a well-understood, decades-old bug class, path traversal remains common in real targets for a few structural reasons worth internalizing before the technique files:

- **It reappears every time a new file-handling feature is built.** Export-to-PDF, avatar upload, log download, template loading, plugin/theme loading, static asset serving, backup/restore features — each is a fresh opportunity for a developer to reintroduce the same unchecked concatenation, regardless of how many other parts of the codebase do it correctly.
- **Sanitization is easy to get "almost" right.** Blocking the literal substring `../` feels like a complete fix to many developers; files 02 and 03 of this series exist specifically because that intuition is wrong in a dozen different, independently-discoverable ways.
- **Third-party and legacy code paths.** Libraries for archive extraction, template engines, and older framework versions frequently have known traversal weaknesses (Zip Slip-style libraries, older Spring/Struts versions) that get silently inherited by applications that just call the library without re-validating its output.
- **It is one of the highest-value bugs to find in bug bounty programs** precisely because of the above — it requires no exotic payload crafting, just systematic testing of every parameter that smells like a filename, export path, template name, or asset reference, across every endpoint.

## 6. File Index for This Topic

- `02_Academy_Bypass_Techniques.md` — the six PortSwigger Academy bypass variants, each tied to its real-world equivalent
- `03_Encoding_and_Filter_Bypass_Beyond_Labs.md` — encoding and filter-bypass techniques not covered by the labs
- `04_Platform_Specifics_and_Impact_Escalation.md` — OS/server-specific behavior and escalation to RCE
- `05_Testing_Methodology_and_Tooling.md` — manual and automated testing workflow
- `06_Cheatsheet_and_Lab_Mapping.md` — quick reference + full lab progression
