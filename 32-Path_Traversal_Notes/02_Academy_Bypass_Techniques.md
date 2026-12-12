# Path Traversal — PortSwigger Academy Bypass Techniques

## 1. Scope of This File

This file covers the six path traversal variants in PortSwigger Web Security Academy's published lab order, all rated Apprentice. Each one represents a **distinct, independently-discoverable filter mistake** — not just six variations of the same idea. The goal here isn't to "solve the lab"; it's to understand the exact sanitization logic each payload defeats, because every one of these six mistakes shows up, in some form, in real production code. Each section ends with a note on where that exact mistake tends to appear outside a lab environment.

All six examples use the same running scenario: an image-serving endpoint that does something equivalent to `open(BASE_DIR + filename)`, where `BASE_DIR` is `/var/www/images/`.

## 2. Variant 1 — No Sanitization at All

```
GET /image?filename=../../../etc/passwd HTTP/1.1
```

### Mechanism

- The server concatenates `filename` directly onto `BASE_DIR` with zero validation.
- `../../../etc/passwd` — three `../` segments walk up from `/var/www/images/` through `/var/www/`, `/var/`, to `/` (root). `etc/passwd` then resolves normally from root.
- `/etc/passwd` is the universal proof-of-concept target on Linux: it's always world-readable and its format is predictable, making it easy to confirm the read succeeded even without prior knowledge of the server's layout.
- **Why this is an access-control failure and not "just" a path bug:** the server never checks that the *resolved* path stayed inside `/var/www/images/`. It trusted user input as the entire suffix of a sensitive file-read operation, with zero boundary check.

### Where this shows up outside the lab

This exact absence of sanitization is still common in smaller internal tools, admin panels bolted on after the fact, and any "quick" file-download feature built without reusing the application's main (and possibly already-hardened) file-access layer. It's also common in legacy PHP applications where `include()`/`require()` or `file_get_contents()` is called directly on a query parameter.

## 3. Variant 2 — Absolute Path Bypass (Traversal Sequences Blocked)

```
GET /image?filename=/etc/passwd HTTP/1.1
```

### Mechanism

- The defense here specifically blocks input *containing the literal substring* `../`. A naive filter checks for that substring and rejects the request if found.
- The bypass supplies an **absolute path** instead — no `../` anywhere in the payload, so the substring filter never triggers.
- Many languages' path-joining functions, when given an absolute path as the second argument, **discard the base directory entirely** and resolve straight from root. This is standard, documented behavior — e.g. Python's `os.path.join('/var/www/images/', '/etc/passwd')` returns `/etc/passwd`, not a combined path (see file 01, section 2.2).
- The filter was never actually checking "does this escape the base directory" — it was only checking for one specific *string pattern* (`../`) that happens to be one way, but not the only way, to escape it.

### Where this shows up outside the lab

Any code that does `safe_join(base, user_input)` using a join function with this absolute-path-discarding behavior, combined with a filter that only blocks `../`, reproduces this exactly. This is a common mistake in Node.js (`path.join`), Python, and Java NIO path APIs, all of which have the same "absolute path wins" join semantics.

## 4. Variant 3 — Non-Recursive Stripping (Traversal Sequences Stripped Once)

```
GET /image?filename=....//....//....//etc/passwd HTTP/1.1
```

### Mechanism

This filter does remove the substring `../` — but only as a **single-pass** string replacement, not a loop that repeats until no more matches are found. Walking through exactly one unit of the payload, `....//`  (four dots, two slashes):

```
Characters:   .   .   .   .   /   /
Index:        1   2   3   4   5   6
```

The filter searches for the substring `../` (dot, dot, slash) and finds one match at index 3–5 (`.`, `.`, `/`). It deletes those three characters. What's left is index 1, 2, and 6: `.`, `.`, `/` — which concatenate back into `../`.

So `....//....//....//etc/passwd`, after exactly one pass of "remove every `../` I can find," becomes `../../../etc/passwd` — the identical payload from Variant 1, reconstructed *by the filter itself*, immediately after the filter already finished running.

### Why one pass isn't enough

The developer correctly identified `../` as the dangerous substring but implemented the fix as something like `input.replace("../", "")` (a single, non-looping replace) instead of looping until the string stabilizes (no more replacements occur), or — the actually correct fix — resolving the full path first and checking the canonical result. Any single, non-recursive substring strip can be defeated this way: pre-double the dangerous sequence so that what's left over *after* stripping is the original payload.

### Where this shows up outside the lab

This is one of the most common "fixed it, but not really" patterns in real code reviews — a regex or `.replace()` call that looks correct in a unit test with a simple `../` input, because nobody tested what happens when the dangerous substring is nested inside itself. It appears in custom sanitization functions across every major language; it's rarely a framework bug, almost always a hand-rolled one.

## 5. Variant 4 — Superfluous URL-Decode (Sequences Blocked, Then Decoded Again)

```
GET /image?filename=..%252f..%252f..%252fetc/passwd HTTP/1.1
```

### Mechanism — building the payload

- The character we ultimately need is `/`.
- URL-encoding it once gives `%2f`.
- URL-encoding the result *again* means encoding the literal `%` character (since `%` itself encodes to `%25`), giving `%252f`.
- So `/` becomes `%2f` (single-encoded) becomes `%252f` (double-encoded).

### Mechanism — where the filter is defeated

The ordering of operations is the entire bug:

1. **The access-control filter inspects the raw, not-yet-decoded query string.** It looks for the literal substring `../`. The string it actually sees is `..%252f...` — no raw `/` character and no `../` substring anywhere. The filter passes the request.
2. **The standard HTTP/framework parameter decode runs *after* the filter, and only decodes once.** A single decode pass turns `%25` into `%`, but leaves the following `2f` as literal characters (since `2f` on its own isn't itself percent-encoded). The parameter value is now `..%2f` — still containing an *encoded* slash, not a literal one yet.
3. **A second decode happens somewhere further down the stack** — either the application framework performs a second decode pass specifically when resolving path segments, or the underlying OS/filesystem layer the request eventually reaches does its own decoding. That second decode turns `%2f` into a literal `/`, finally reconstructing `../`.

The access-control check and the final path resolution are, in effect, looking at **two different strings** — the filter saw the double-encoded form and approved it; by the time the path is actually opened, decoding has happened twice and the traversal sequence has fully reassembled.

### Where this shows up outside the lab

Double-decoding mismatches are extremely common wherever a reverse proxy, WAF, or API gateway decodes a URL once (or not at all) for its own routing/inspection purposes, while the back-end application framework decodes it again for its own parameter parsing. This exact "two layers disagree about how many times to decode" issue is a generic WAF-bypass technique, not specific to path traversal — it works the same way against many other input filters.

## 6. Variant 5 — Validation of Start of Path

```
GET /image?filename=/var/www/images/../../../etc/passwd HTTP/1.1
```

### Mechanism

- Here the entire path is passed as the parameter (not just a filename), and the application validates that the supplied value **starts with** the expected base directory string, `/var/www/images`.
- `/var/www/images/../../../etc/passwd` genuinely does start with `/var/www/images` as a literal string, so the `input.startsWith("/var/www/images")` check passes.
- The validation never re-checks what the path **resolves to** once the traversal sequences that follow are processed. After the prefix, `../../../etc/passwd` still walks up three levels (through `/var/www/`, `/var/`, to `/`) and descends into `etc/passwd` — landing outside the directory whose *name* satisfied the check.

### Why "starts with" checks are structurally unsound

Validating a *prefix* of a string says nothing about where the *fully resolved* path ends up once `../` sequences are applied. The only safe check is to canonicalize the path first (resolve every `../` and symlink) and then verify the **canonical result** — not the raw input — is still inside the allowed directory.

### Where this shows up outside the lab

This is one of the most common real-world mistakes specifically because it looks correct at a glance in code review: `if path.startswith(ALLOWED_DIR)` reads like a safety check, and most developers don't immediately think to ask "but what if the string also contains `../` after the prefix?" It's a frequent finding in applications that accept a full path (rather than just a bare filename) as a parameter — template loaders, plugin systems, and file-browser-style admin features are common offenders.

## 7. Variant 6 — Validation of File Extension with Null Byte Bypass

```
GET /image?filename=../../../etc/passwd%00.png HTTP/1.1
```

### Mechanism

- The application validates that the supplied filename **ends with** an approved image extension (`.png`, `.jpg`, etc.) before opening it, to limit the operation to image files.
- `../../../etc/passwd` is the same directory-escape payload from Variant 1, doing the same job.
- `%00` is the URL-encoded **null byte** (`\x00`), historically used in C-family languages — and the lower-level OS/filesystem APIs many web frameworks ultimately call into — to mark the end of a string.
- `.png` is appended *after* the null byte specifically to satisfy the extension check performed at the **application/scripting layer**: that layer sees the full decoded string `../../../etc/passwd\x00.png`, and a suffix check that only inspects the final characters of the string sees `.png` and passes it.
- When that same string reaches a **lower-level system call** that actually opens the file, many such calls treat the null byte as a hard string terminator and stop reading right there — truncating the path to `../../../etc/passwd` before `.png` is ever considered. The file actually opened is `/etc/passwd`, not a `.png` file.

### Why this is a cross-layer string-termination mismatch

This is conceptually identical to the URL-matching discrepancies covered in the Broken Access Control series (case mismatch, suffix pattern mismatch) — two layers of the same stack disagree about where a string "ends," just manifesting here at the C-string level instead of the HTTP-routing level.

### Modern caveat

Many current language runtimes (modern PHP, Java, etc.) now reject null bytes in strings outright, specifically because of this historical bug class. It remains essential knowledge because legacy systems, certain native extensions, and some lower-level file APIs in older runtimes still exhibit it — and because understanding *why* it worked teaches the general pattern (string-termination mismatch between validation layer and execution layer) that reappears in other bug classes too.

### Where this shows up outside the lab

Rare on current, actively-maintained stacks, but still found in legacy PHP applications running older interpreter versions, in native extensions/bindings that pass strings to C library functions without re-validating for embedded nulls, and in older Java applications running on JVM versions/configurations that don't reject null bytes at the API boundary.

## 8. Real-World Notes

- Every variant above demonstrates the same underlying lesson from different angles: **sanitizing a raw string is not the same as validating a resolved path.** The only universally correct defense is to canonicalize first and compare the canonical result against an allowlist of permitted directories (or, better, an allowlist of permitted *filenames*, with no path construction from user input at all).
- When testing a real target, don't stop at confirming one bypass works — a filter defeated by `../` substitution might have *also* independently implemented a prefix check, meaning you may need to combine two of these techniques in the same payload. File 03 covers combining and extending these further.
