# 04 — XSS Automation: Dalfox & XSStrike (Practical Command Reference)

> This file targets the user's tested Dalfox v3.3.0 CLI. Always confirm local flags with `dalfox scan --help` and `python3 xsstrike.py -h`; upstream options can change.

## 1. What automation is for

Use scanners to increase coverage and reduce repetitive work—not to replace context analysis or browser verification.

| Tool | Best role | Important limitation |
|---|---|---|
| Dalfox | Primary XSS scanner; parameter discovery, reflected testing, stored mode, DOM AST analysis, OAST, reports | Cannot understand every business workflow or prove all real-world impact |
| XSStrike | Context-aware reflected-XSS testing, custom payload generation, focused fuzzing | Older Python project; confirm current option behavior; complex stored/DOM flows still need manual work |
| Burp DOM Invader | Browser-side source/sink investigation | Not a general replacement for server-side scanning |
| Caido / Burp Proxy | Capture, modify, replay, compare requests and responses | The tester still chooses useful input points and interprets the result |

## 2. Dalfox v3.3.0

Dalfox v3 is a Rust rewrite. The old Go implementation is the v2 branch. Do not use the old `go install .../v2@latest` command as an installation instruction for v3.

### 2.1 Check the installed version and help

```bash
dalfox --version
dalfox scan --help
```

The user's observed version: `Dalfox v3.3.0`.

Use the official release/package instructions for installation and updates: [Dalfox GitHub](https://github.com/hahwul/dalfox).

### 2.2 Single GET URL — conservative first scan

```bash
dalfox scan 'https://LAB-HOST/search?q=test' \
  --workers 2 \
  --rate-limit 2 \
  -f json \
  -o dalfox-get.json
```

- `scan`: run the scanner.
- URL: target and parameter to test.
- `--workers 2`: low per-target concurrency.
- `--rate-limit 2`: cap global request rate at two requests/second.
- `-f json`: JSON output format.
- `-o`: save output.

### 2.3 Multiple URLs from a file

Create `urls.txt` with one authorized URL per line:

```text
https://LAB-HOST/search?q=test
https://LAB-HOST/catalog?term=demo
```

Run:

```bash
dalfox scan -i file urls.txt --workers 2 --rate-limit 2 -o dalfox-batch.json -f json
```

### 2.4 Pipe URLs from another tool

```bash
cat urls.txt | dalfox scan --input-type pipe --workers 2 --rate-limit 2
```

Only feed URLs that are in scope. Deduplicate and filter your input list first.

### 2.5 OpenAPI / Swagger and Postman collections (Dalfox v3.3.0)

Dalfox v3.3.0 supports OpenAPI 3.x / Swagger 2.0 specifications and Postman Collection v2.1 as scan inputs. This is useful for API testing because it can turn a documented API surface into scanner input; it does not replace authorization-aware manual testing.

```bash
# OpenAPI 3.x / Swagger 2.0 (JSON or YAML)
dalfox scan -i openapi ./openapi.yaml --base-url 'https://LAB-HOST' --workers 2 --rate-limit 2

# Postman Collection v2.1
dalfox scan -i postman ./collection.json --base-url 'https://LAB-HOST' --workers 2 --rate-limit 2
```

Review the spec/collection first and remove out-of-scope hosts, destructive operations, and endpoints that the program does not permit you to test.

### 2.5 POST form body

```bash
dalfox scan 'https://LAB-HOST/search' \
  -X POST \
  -d 'q=test&category=all' \
  -H 'Content-Type: application/x-www-form-urlencoded' \
  --workers 2 --rate-limit 2
```

- `-X POST`: request method.
- `-d`: request body.
- `-H`: additional HTTP header. Repeat `-H` for more headers.

### 2.7 JSON request body

```bash
dalfox scan 'https://LAB-HOST/api/search' \
  -X POST \
  -d '{"q":"test"}' \
  -H 'Content-Type: application/json' \
  -p 'q:json' \
  --workers 2 --rate-limit 2
```

`-p/--param` can identify a parameter and location, for example `q:json`, `q:body`, `q:query`, `q:header`, or `q:cookie` (check the current CLI reference for supported locations).

### 2.8 Authenticated request

For a raw request captured from Caido/Burp, save it locally as `request.txt` and scan it as raw HTTP:

```bash
dalfox scan -i raw-http request.txt --workers 2 --rate-limit 2
```

Alternatively, pass a test-session cookie without committing it to Git:

```bash
dalfox scan 'https://LAB-HOST/profile?name=test' \
  --cookies 'session=REDACTED_TEST_SESSION' \
  --workers 2 --rate-limit 2
```

Prefer a raw request or a local environment variable/secret store for credentials. Do not put live tokens in shell history, screenshots, reports, or repository files. Check whether the session remains authenticated throughout the scan; an expired session can lead to a misleading zero-finding result.

### 2.9 Custom injection marker

When a request has a custom injection point, use a marker such as `FUZZ`:

```bash
dalfox scan 'https://LAB-HOST/search?q=FUZZ&page=1' --inject-marker FUZZ
```

A marker can also be used in a supported header/body location. Check the CLI docs before adapting the example.

### 2.10 DOM-XSS / AST analysis

Dalfox v3 uses AST-based JavaScript analysis for DOM-XSS. It is not the old headless-browser `--mining-dom` description.

```bash
dalfox scan 'https://LAB-HOST/' --analyze-external-js --workers 2 --rate-limit 2
```

- AST analysis is enabled by default unless skipped.
- `--analyze-external-js` also fetches eligible same-origin JS bundles for AST analysis; this can increase requests and should be used selectively.
- `--skip-mining-dom` disables DOM-based parameter-name mining from page markup/scripts. It does **not** disable AST DOM-XSS analysis.
- `--skip-ast-analysis` disables the DOM source-to-sink AST analysis.

### 2.11 Stored XSS mode (SXSS)

Stored XSS needs a submission location and a page where the stored value is later rendered. Example structure:

```bash
dalfox scan 'https://LAB-HOST/comment/new' \
  -X POST \
  -d 'comment=TEST-MARKER' \
  -H 'Content-Type: application/x-www-form-urlencoded' \
  --sxss \
  --sxss-url 'https://LAB-HOST/post/123' \
  --workers 1 --rate-limit 1
```

Replace the sample URLs/body with the exact authorized submission and retrieval workflow. Dalfox cannot infer every application-specific multi-step workflow. If authentication, CSRF token acquisition, or role changes are required, prepare the request/session appropriately and validate manually.

### 2.12 Blind / OAST XSS

With an approved callback endpoint you control:

```bash
dalfox scan 'https://LAB-HOST/contact?message=test' \
  -b 'https://YOUR-OAST-HOST/xss-canary' \
  --blind-oob-wait 20 \
  --workers 1 --rate-limit 1
```

Or use the documented Interactsh integration where permitted:

```bash
dalfox scan 'https://LAB-HOST/contact?message=test' --blind-oob --blind-oob-wait 20 --workers 1 --rate-limit 1
```

Only use callback services permitted by the program. Use unique identifiers and harmless canaries. Do not send cookies, credentials, tokens, or page contents to the callback.

### 2.13 WAF options

```bash
dalfox scan 'https://LAB-HOST/search?q=test' \
  --waf-bypass=auto \
  --waf-evasion \
  --rate-limit 2 \
  --workers 2
```

- `--waf-bypass=auto`: WAF-aware payload mutation/encoding for supported detected WAFs; documented default is `auto`.
- `--waf-bypass=off`: detect/report the WAF without changing payloads for bypass.
- `--force-waf cloudflare`: override the detected fingerprint only when you have evidence of that WAF.
- `--waf-evasion`: adaptive request jitter and cooldown around blocked responses; it is request pacing, not payload mutation.
- `--rate-limit 2`: limits outgoing request rate.

Do not use high concurrency or attempt to defeat a program's explicit rate limit. Stop on 429 or clear service degradation.

### 2.14 Custom payload file

Create `custom-xss.txt`, one context-appropriate harmless payload per line:

```text
<img src=x onerror=alert(1)>
<svg onload=alert(1)>
```

Run:

```bash
dalfox scan 'https://LAB-HOST/search?q=test' --custom-payload custom-xss.txt --only-custom-payload
```

`--custom-payload` adds payloads to the built-in set by default. `--only-custom-payload` uses only the custom file. Keep payloads context-specific; do not use a generic file blindly against all parameters.

### 2.15 Useful output and triage flags

```bash
dalfox scan 'https://LAB-HOST/search?q=test' \
  -f markdown -o dalfox-report.md \
  --include-request --include-response
```

Other useful options:

| Option | Purpose |
|---|---|
| `-f plain/json/jsonl/markdown/sarif/toml` | Output format |
| `-o file` | Save output |
| `--include-request` | Include request in output |
| `--include-response` | Include response body in output |
| `--dry-run` | Discover and plan without sending payloads |
| `--only-discovery` | Discovery only, no XSS payloads |
| `--max-payloads-per-param N` | Cap base payloads per parameter |
| `--follow-redirects` | Follow 3xx responses |
| `--skip-ast-analysis` | Disable AST DOM-XSS analysis |
| `--skip-mining-dom` | Disable DOM-derived parameter mining only |

Request/response output may contain secrets. Redact before sharing or committing.

### 2.16 Read Dalfox findings carefully

Dalfox can report different kinds of evidence, such as:

- Verified reflected-XSS candidates.
- Reflected input that is not yet proven executable.
- AST source-to-sink flows that need review.
- Informational issues.

A line like `found reflected 1 params` means an input was reflected; it does not mean XSS was proven. A final `0 XSS` means no XSS finding was confirmed in that run—not that the whole application is secure. Check authentication, scope, coverage, stored render paths, DOM sources, and manual behavior.

---

## 3. XSStrike

XSStrike is a Python-based XSS suite with context analysis, payload generation, crawling, fuzzing, and DOM checks. It remains useful as a second opinion, but do not assume its wiki flags or behavior are identical across revisions.

### 3.1 Install in a virtual environment

```bash
git clone https://github.com/s0md3v/XSStrike.git
cd XSStrike
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python xsstrike.py -h
```

Using a virtual environment avoids modifying Kali's externally managed system Python. The upstream README may document `--break-system-packages`; prefer a venv for a clean local setup.

### 3.2 Basic GET test

```bash
python3 xsstrike.py -u 'https://LAB-HOST/search?q=test'
```

### 3.3 POST form data

```bash
python3 xsstrike.py -u 'https://LAB-HOST/search' --data 'q=test'
```

### 3.4 JSON body

```bash
python3 xsstrike.py -u 'https://LAB-HOST/api/search' \
  --data '{"q":"test"}' --json
```

### 3.5 Crawl with a limited depth

```bash
python3 xsstrike.py -u 'https://LAB-HOST/' --crawl -l 2
```

`-l/--level` is crawling depth, not payload aggression. Keep depth and threads conservative on production targets.

### 3.6 Fuzzer mode

```bash
python3 xsstrike.py -u 'https://LAB-HOST/search?q=test' --fuzzer
```

This mode is intended to probe filters/WAF behavior and may be slow. Use only where permitted; do not treat it as an instruction to evade a program's rate limit.

### 3.7 Auth headers

```bash
python3 xsstrike.py -u 'https://LAB-HOST/profile?name=test' \
  --headers 'Cookie: session=REDACTED_TEST_SESSION\nAuthorization: Bearer REDACTED'
```

The exact header-input behavior can open an editor depending on the current version. Check `-h` and the upstream usage wiki. Never commit real session tokens.

### 3.8 Blind XSS

XSStrike's documented `--blind` is a switch used with crawling. The blind payload is configured in `core/config.py`; it does not accept a callback URL as a direct argument in the documented usage.

```bash
python3 xsstrike.py -u 'https://LAB-HOST/contact' --crawl --blind
```

Configure only a harmless, program-approved callback canary. Confirm the local version's behavior before using it.

### 3.9 Useful flags

| Flag | Purpose |
|---|---|
| `-u/--url` | Target URL |
| `--data` | POST body |
| `--json` | Treat POST data as JSON |
| `--crawl` | Crawl from target page |
| `-l/--level` | Crawl depth |
| `-t/--threads` | Number of threads |
| `--fuzzer` | Filter/WAF-oriented fuzzing mode |
| `--skip-dom` | Skip its DOM checking module |
| `--headers` | Supply HTTP headers |
| `--blind` | Blind XSS mode while crawling; configure callback payload in `core/config.py` |
| `--path` | Test URL path components |
| `--seeds` | Load crawl seed URLs |
| `-f/--file` | Try a supplied payload list (does not perform normal context analysis in this mode) |
| `-e/--encode` | Apply supported payload encoding; verify current choices with local help |
| `-d/--delay` | Delay between requests |

---

## 4. Manual tools that complete the workflow

| Tool | Use |
|---|---|
| Caido / Burp Proxy | Capture and replay requests; inspect raw response |
| Repeater | Modify one parameter at a time and compare behavior |
| Burp DOM Invader | Identify DOM sources and sinks in the live browser |
| Browser DevTools | Inspect DOM, event handlers, console, and network activity |
| OAST / Collaborator | Confirm approved blind callbacks without collecting sensitive data |

## 5. Recommended practical order

1. Use Caido/Burp to map the feature and capture the request.
2. Test with a unique marker and identify the output context.
3. Run Dalfox against the selected endpoint with low concurrency and a rate limit.
4. Inspect the scanner output and manually reproduce any candidate.
5. For complex client-side flows, use DOM Invader and source-to-sink reasoning.
6. Use XSStrike only when a second scanner opinion or its focused fuzzer is useful.
7. Preserve a minimal request/response/browser PoC and redact secrets.

## Official references

- [Dalfox README](https://github.com/hahwul/dalfox)
- [Dalfox CLI reference](https://github.com/hahwul/dalfox/blob/main/docs/content/reference/cli.md)
- [Dalfox v3.3.0 release notes](https://github.com/hahwul/dalfox/releases)
- [XSStrike README](https://github.com/s0md3v/XSStrike)
- [XSStrike Usage Wiki](https://github.com/s0md3v/XSStrike/wiki/Usage)
- [PortSwigger DOM Invader documentation](https://portswigger.net/burp/documentation/desktop/tools/dom-invader)
