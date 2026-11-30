# 08 — Automation Tools: XSStrike & Dalfox

> **Version note (checked 1 December 2026):** Dalfox v3.3.0 is the current release line and is the Rust rewrite. The older Go implementation is maintained on the `v2` branch. XSStrike's official usage wiki is older than the current Dalfox documentation, so always check the installed tool's `--help` output before relying on a flag.

## Why This File Exists

XSS has no single automation tool that covers every injection context and application workflow. **Dalfox** and **XSStrike** are useful open-source scanners, but they solve different parts of the problem and neither replaces manual testing.

- **XSStrike** is useful for understanding context-aware reflection testing, payload generation, fuzzing, and basic DOM-XSS checks.
- **Dalfox v3** is the recommended primary XSS scanner for this repository's workflow because it combines parameter discovery, reflected-XSS testing, DOM-XSS AST analysis, stored-XSS mode, blind/OOB options, API-spec input, and reporting features.
- **Caido/Burp** remain essential for exploring the application, replaying real requests, handling authentication, and manually validating findings.

A scanner reports **candidate findings**. A tester must establish whether the browser actually executes attacker-controlled code and what the security impact is.

---

## 1. Before Running Any Scanner

### Confirm Authorization and Scope

Only scan systems covered by an explicit authorization, such as a PortSwigger lab, your own test application, or an in-scope pentest/bug-bounty target. Read the program's automation, rate-limit, and WAF-testing rules first.

Before scanning, know:

1. Which hosts and paths are in scope.
2. Whether authenticated testing is allowed.
3. Whether crawling, POST requests, blind callbacks, and automated scanning are allowed.
4. The permitted request rate and any prohibited actions (for example, account changes or destructive submissions).

### Start with a Real Request

Use Caido or Burp to browse the application normally. Identify an interesting parameter, form, API endpoint, or client-side input. Save a representative request and understand what a normal response looks like.

Do not begin by feeding a large list of unknown URLs into a high-concurrency scanner.

---

## 2. XSStrike

### What It Is

XSStrike is a Python-based XSS detection suite. Its workflow combines fuzzing, reflection/context analysis, a context-aware payload generator, crawling, and a basic DOM-XSS scanner.

Unlike a scanner that only sends a fixed list of payloads, XSStrike attempts to learn how the application reflects or transforms its probe input and then generate payloads for the observed context.

Official project: <https://github.com/s0md3v/XSStrike>

### Installation (Kali / Debian-based Linux)

Use a virtual environment so the tool's dependencies do not modify Kali's system Python:

```bash
git clone https://github.com/s0md3v/XSStrike.git
cd XSStrike
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python xsstrike.py --help
```

If the dependencies do not support the Python version installed on your system, use a compatible Python version in an isolated environment. Do not solve dependency errors by casually installing packages into Kali's system Python with `--break-system-packages`.

### Basic Usage

Test a GET parameter:

```bash
python xsstrike.py -u "https://authorized-lab.example/search?q=test"
```

Test a POST body:

```bash
python xsstrike.py -u "https://authorized-lab.example/search" --data "q=test"
```

Test JSON POST data:

```bash
python xsstrike.py -u "https://authorized-lab.example/api/search" \
  --data '{"q":"test"}' --json
```

Test a path component:

```bash
python xsstrike.py -u "https://authorized-lab.example/search/test" --path
```

### Useful XSStrike Options

| Option | What it does | Practical meaning |
|---|---|---|
| `-u` / `--url` | Specifies the target URL | Start with one known endpoint. |
| `--data` | Supplies POST request data | Test a form body rather than only a query string. |
| `--json` | Treats POST data as JSON | Useful for JSON request bodies. |
| `--path` | Tests URL path components | Use when the reflected input is in a path segment. |
| `--crawl` | Crawls from the supplied page and tests discovered pages/forms | Convenient for shallow discovery; not a replacement for a dedicated crawler. |
| `-l` / `--level` | Sets crawling depth | It is crawl depth, **not** payload aggressiveness. |
| `--seeds` | Loads URLs as crawl seeds | Supply a prepared URL list. |
| `--params` | Enables parameter discovery | It does not mean “restrict testing to only visible parameters.” |
| `--fuzzer` | Runs filter/WAF-oriented fuzzing | Useful for studying character handling; can be slow and issue many requests. |
| `--skip-dom` | Skips XSStrike's DOM scan | Use only when DOM checks are not needed or will be investigated separately. |
| `--headers` | Adds custom HTTP headers | Supply the required session cookie or authorization header. It can open an editor; escaped newline-separated headers are also supported. |
| `-t` / `--threads` | Sets concurrent request count | More threads mean more load and a higher chance of rate limiting. |
| `-d` / `--delay` | Adds a delay between requests | Use a conservative delay when permitted. |
| `--blind` | Enables blind-XSS payload injection while crawling | It is a switch, **not a callback-URL argument**. Configure the callback payload in `core/config.py`. |
| `-e` / `--encode` | Applies a supported payload encoding | The documented example is Base64; this is not a universal context bypass. |
| `-f` / `--file` | Loads a payload list | In this mode XSStrike tests supplied payloads rather than running its normal context-analysis workflow. |

The upstream Usage wiki documents the exact behavior of these options. Because that wiki has not been updated as frequently as Dalfox's v3 CLI reference, verify your local help output before using a command.

### What XSStrike Is Good At

- Finding straightforward reflected-XSS candidates in GET and POST parameters.
- Analyzing common HTML and attribute reflection contexts.
- Generating payload variants based on its reflection/context analysis.
- Exploring simple URL-source DOM-XSS cases.
- Quickly fuzzing an input to observe how characters and filters behave.

### What Still Needs Manual Testing

- Stored XSS that is submitted in one place and displayed later to another user or role.
- Complex multi-step workflows and authenticated UI paths.
- DOM XSS involving less obvious sources such as `postMessage`, storage, custom events, or complicated JavaScript data flows.
- CSP bypass reasoning, sanitizer internals, and mutation XSS (mXSS).
- Confirming that a reflected value is executable in the actual browser context rather than merely present in the response.

---

## 3. Dalfox v3

### What It Is

Dalfox v3 is an actively developed, Rust-based XSS scanner. It is a complete rewrite of the previous Go implementation. The old Go codebase remains on the `v2` branch and receives separate maintenance/security backports.

Dalfox v3 supports URL, file, pipe, raw HTTP, HAR, OpenAPI, and Postman inputs. Its feature set includes parameter analysis/mining, reflected-XSS checks, DOM-XSS AST analysis, stored-XSS mode, blind/OOB callbacks, custom payloads, WAF fingerprinting, and structured output.

Official project: <https://github.com/hahwul/dalfox>

Official documentation: <https://dalfox.hahwul.com/>

### Installation on Kali

Kali packages Dalfox, but its packaged version may lag behind the newest upstream release:

```bash
sudo apt update
sudo apt install dalfox
dalfox --version
```

If the Kali package is older than the current v3 release, install a current official release binary from the project's GitHub Releases page, or build/install from the official Rust package:

```bash
cargo install dalfox
```

The current Cargo installation requires Rust 1.93 or newer. Official release binaries are also available. Avoid downloading Dalfox from unofficial websites; use the project's repository or official installation guide.

**Important version distinction:**

```bash
go install github.com/hahwul/dalfox/v2@latest
```

This installs the legacy **Go v2** line. It does not install the current Rust-based v3 line. Use it only when you intentionally need v2 compatibility.

### Basic Usage

Scan one URL:

```bash
dalfox scan "https://authorized-lab.example/search?q=test"
```

Scan URLs from a file:

```bash
dalfox scan urls.txt
```

Read URLs from standard input:

```bash
cat urls.txt | dalfox scan
```

Dalfox v3 auto-detects common input types. The explicit `scan` subcommand is the clearest form for learning and scripting.

### Testing POST or Authenticated Requests

POST body:

```bash
dalfox scan "https://authorized-lab.example/search" \
  -X POST -d "q=test"
```

Custom headers (for example, an authorized test session):

```bash
dalfox scan "https://authorized-lab.example/search?q=test" \
  -H "Cookie: session=YOUR_TEST_SESSION"
```

You can also use `--cookies` for cookies, `--cookie-from-raw` to import cookies from a raw HTTP request, and repeat `-H` for multiple headers. Treat session values as secrets and never put real user credentials into public notes or shell history.

### Useful Dalfox v3 Options

| Option | What it does | Practical meaning |
|---|---|---|
| `scan` | Runs the scanner | Main command for URL/file/pipe and other supported inputs. |
| `-X` / `--method` | Sets the HTTP method | Use for POST/PUT/PATCH endpoints when authorized. |
| `-d` / `--data` | Supplies the request body | Provide form or JSON body content as appropriate. |
| `-H` / `--headers` | Adds an HTTP header; repeatable | Set authorization, content type, or other required headers. |
| `--cookies` | Adds cookies | Test an authenticated session. |
| `--cookie-from-raw` | Reads cookies from a raw request file | Useful when replaying a request captured in Burp/Caido. |
| `-p` / `--param` | Selects a parameter/location for analysis | Narrow testing to a known input point. |
| `--mining-dict-word` | Supplies a parameter-name wordlist | Helps discover likely hidden parameter names. |
| `--skip-mining-dict` | Disables dictionary parameter mining | Reduces discovery requests. |
| `--skip-mining-dom` | Disables mining parameter names from form/DOM/script references | It does **not** disable DOM-XSS AST analysis. |
| `--skip-ast-analysis` | Disables DOM-XSS AST source-to-sink analysis | This is the option that skips Dalfox's AST DOM-XSS checks. |
| `--analyze-external-js` | Fetches same-origin JavaScript bundles for AST analysis | Can expose client-side source/sink flows in linked scripts. |
| `--sxss` / `--sxss-url` | Enables stored-XSS mode and specifies a retrieval URL | Helps test where submitted data later appears; the tester must identify the relevant display page/workflow. |
| `-b` / `--blind` | Supplies a blind-XSS callback URL | Uses a callback endpoint that you control. |
| `--blind-oob` | Enables OAST through Interactsh | Useful when an execution or network interaction is not visible in the immediate response. |
| `--custom-payload` | Adds a custom payload file | Useful after manual context/filter analysis. |
| `--only-custom-payload` | Uses only your custom payloads | Prevents the built-in payload set from being added. |
| `--waf-bypass` | Controls WAF-specific payload mutations/encoders | Current v3 default is `auto`; this changes payload representation, not the application's security design. |
| `--force-waf` | Forces a named WAF profile | Use only when the WAF identity is known and testing is authorized. |
| `--waf-evasion` | Adds adaptive request pacing/jitter and cooldown after clusters of blocks | It is a traffic-management option, not the primary payload-mutation switch. |
| `--rate-limit` | Caps total outbound requests per second | Helps respect an agreed request budget. |
| `--delay` | Adds delay between requests per worker | Slows individual workers. |
| `--workers` | Sets concurrency | Start low on production systems. |
| `-o` / `--output` | Writes scan results to a file | Keep evidence for manual review. |
| `-f` / `--format` | Selects output format | Supports plain, JSON, JSONL, Markdown, SARIF, and TOML. |
| `--include-request` / `--include-response` | Includes HTTP evidence in output | Helps reproduce a candidate finding. |

### Important Dalfox v3 DOM-XSS Distinction

Do not confuse **DOM parameter mining** with **DOM-XSS analysis**:

- `--skip-mining-dom` stops Dalfox from mining parameter names from form attributes and JavaScript references.
- `--skip-ast-analysis` disables its AST-based DOM-XSS source-to-sink analysis.
- `--analyze-external-js` asks Dalfox to fetch same-origin JavaScript bundles and analyze them too.

Dalfox v3 uses static JavaScript AST analysis for DOM-XSS detection; do not describe the current v3 process as a headless-browser `--mining-dom` scan. The old flag descriptions in v2-era material should not be copied into v3 notes.

### WAF Options: Understand the Difference

Dalfox v3 has two options that are easy to mix up:

- `--waf-bypass=auto`: applies WAF-specific payload mutations and additional encoders based on the detected WAF. `off` disables payload changes while still reporting detection. `--force-waf` selects a known WAF profile.
- `--waf-evasion`: adds randomized request timing/jitter and cooldown when blocks occur. Pairing it with `--rate-limit` controls request volume more explicitly.

Neither option guarantees that a payload will pass a WAF. A WAF block is not proof that the application is safe, and a payload passing the WAF is not proof of XSS. Do not attempt to circumvent a bug-bounty program's anti-automation or WAF restrictions.

### Stored and Blind XSS Notes

Dalfox v3 includes explicit stored-XSS mode (`--sxss`) with a retrieval URL (`--sxss-url`). This helps automate the submit-then-check pattern, but the tool cannot infer every application-specific workflow, role, moderation queue, or later display location. You must understand where submitted data is stored and where it is rendered.

Blind XSS uses an external callback/OAST service. A callback proves that some context caused an interaction with the callback endpoint; it does not automatically prove script execution or account compromise. Inspect the callback evidence and reproduce the result safely where possible.

### API Specification Input

Dalfox v3 can accept OpenAPI/Swagger and Postman collection input. This is useful for API testing because it can turn a defined set of API operations into scan inputs. It does not understand every authentication flow, business rule, or role relationship in the specification.

Example form (replace with an authorized specification and base URL):

```bash
dalfox scan api-spec.json -i openapi --base-url "https://authorized-lab.example"
```

---

## 4. XSStrike vs. Dalfox v3

| Area | XSStrike | Dalfox v3 |
|---|---|---|
| Implementation | Python | Rust rewrite; Go v2 is legacy |
| Main strength | Context-aware reflection testing and fuzzing | Broad XSS scanning workflow, parameter discovery, reporting, and integrations |
| Reflected XSS | Yes | Yes |
| DOM XSS | Basic DOM module | AST-based source-to-sink analysis; can analyze same-origin external JS bundles |
| Stored XSS | Usually needs manual workflow | Explicit `--sxss` mode with retrieval URL, still needs workflow knowledge |
| Blind XSS | `--blind` while crawling; callback configured in `core/config.py` | `-b` callback URL or `--blind-oob` |
| WAF support | Detection/evasion features and filter fuzzing | WAF fingerprinting, payload mutation, and separate pacing/cooldown controls |
| API specs | Not a core feature | OpenAPI/Swagger and Postman inputs |
| Best role in this workflow | Learn payload/context behavior; occasional second opinion | Primary automated XSS scanner |

Do not choose a scanner based only on the number of payloads it sends. Compare how it handles your actual input point, authentication, response context, and browser verification.

---

## 5. Practical Workflow with Caido/Burp

### Step 1 — Map the Application Manually

Browse the authorized application and identify features and requests: search, profile, comments, support forms, redirects, API parameters, and other user-controlled inputs.

### Step 2 — Capture a Representative Request

Use Caido or Burp to capture the exact request. Check the method, parameter location, Content-Type, cookies, authorization headers, and normal response.

### Step 3 — Establish a Baseline

Send a harmless unique marker and check whether it is reflected, stored, transformed, or used by client-side JavaScript. Identify the likely context before running broad payload tests.

### Step 4 — Run Dalfox Against a Selected Input

Start with one known URL or a small file of in-scope URLs. Use a low worker count and an agreed request rate. If authentication is required, supply the test session correctly and confirm that the session remains valid.

### Step 5 — Use XSStrike as a Second View

For a straightforward reflected parameter, XSStrike can provide another context-analysis/payload-generation result. Do not run both tools at maximum concurrency against the same production endpoint.

### Step 6 — Investigate DOM and Stored Flows Manually

Use browser DevTools or Burp DOM Invader to trace source-to-sink behavior. For stored XSS, understand where the value is submitted, stored, moderated, and later displayed, including whether another role views it.

### Step 7 — Verify in a Real Browser

A reflected string is not necessarily executable. Confirm the browser's final DOM/context and demonstrate execution in a harmless, controlled way. Check CSP and other browser restrictions separately.

### Step 8 — Save Evidence and Report

Save the exact request/response, scanner version, relevant output, browser evidence, and the smallest reproducible PoC. State which parts were automated and which were manually verified.

---

## 6. What Automation Can and Cannot Do

### Automation Is Good At

- Testing many known URLs and parameters consistently.
- Repeating character/payload variations.
- Finding common reflected-XSS candidates.
- Discovering likely parameter names.
- Performing some DOM-XSS static analysis.
- Checking a known stored-XSS retrieval page in supported workflows.
- Sending blind callbacks at scale when explicitly allowed.
- Producing structured output for later review.

### Manual Testing Is Still Required For

- Discovering meaningful input points through application understanding.
- Complex authentication, multi-step forms, and role-dependent workflows.
- Business logic and authorization flaws.
- Stored data that appears in a different page, session, or role.
- Complex DOM source-to-sink flows and custom JavaScript behavior.
- CSP bypass reasoning, sanitizer behavior, and mXSS research.
- Distinguishing harmless reflection from executable XSS.
- Confirming security impact and preparing a defensible report.

### False Positives and False Negatives

A tool may flag a string that is safely encoded or appears only as inert text. Conversely, a tool may miss a stored field, a DOM source, an authenticated workflow, or a payload blocked before reaching the vulnerable code.

Therefore:

- A scanner result is a lead, not a final finding.
- No finding is not proof that the application has no XSS.
- A WAF response, login redirect, expired session, or rate limit can make a scan incomplete.
- Reproduce findings manually before reporting.

---

## 7. Common Mistakes

- Running scanners against targets without checking scope and automation rules.
- Testing only unauthenticated pages and assuming logged-in functionality is safe.
- Using a stale Dalfox v2 command/flag list with Dalfox v3.
- Confusing `--skip-mining-dom` with `--skip-ast-analysis`.
- Confusing `--waf-bypass` payload mutation with `--waf-evasion` request pacing.
- Assuming XSStrike's `--blind` takes a callback URL argument.
- Assuming `--level` controls payload aggressiveness in XSStrike.
- Raising workers/threads too high and triggering rate limits or affecting availability.
- Treating scanner output as report-ready evidence.
- Forgetting to verify the finding in a browser and check the final execution context.

---

## 8. Report-Writing Notes

If a scanner first identifies a candidate, record the tool and version for transparency. The report evidence should still contain:

1. The exact affected endpoint and input point.
2. The authenticated/unauthenticated state used for testing.
3. The original request and relevant response.
4. The observed reflection, storage, or DOM source-to-sink path.
5. A minimal, manually reproduced proof of execution.
6. The actual impact and its prerequisites (for example, user interaction, a stored record, or a specific role).
7. Any relevant browser restriction such as CSP, without overstating the result.

Do not claim account takeover, cookie theft, or data exfiltration merely because a scanner reported XSS. Demonstrate the specific impact safely with test accounts and within the engagement rules.

---

## Key Learning Points

1. Dalfox v3 is the primary scanner to learn for this workflow; XSStrike is a useful second tool for context-aware reflection testing and fuzzing.
2. Dalfox v3 is Rust-based; `go install .../v2@latest` installs the legacy Go v2 line.
3. Keep Dalfox v3's DOM parameter mining separate from AST DOM-XSS analysis.
4. `--waf-bypass` changes payload representations; `--waf-evasion` manages request pacing/cooldown.
5. Dalfox v3 supports stored-XSS and API-spec workflows, but application-specific logic still needs the tester.
6. Use Caido/Burp to map and capture real requests, scanners to broaden coverage, and manual browser testing to validate.
7. A scanner's “no finding” result never proves that XSS is absent.

**Final Takeaway:** Use automation to increase coverage and reduce repetitive work. Use manual analysis to choose the right input points, understand the context, verify execution, and prove impact.

---

## References

- [Dalfox GitHub Repository](https://github.com/hahwul/dalfox)
- [Dalfox Installation Guide](https://dalfox.hahwul.com/getting-started/installation/)
- [Dalfox CLI Reference](https://dalfox.hahwul.com/reference/cli/)
- [Dalfox Releases](https://github.com/hahwul/dalfox/releases)
- [XSStrike GitHub Repository](https://github.com/s0md3v/XSStrike)
- [XSStrike Usage Wiki](https://github.com/s0md3v/XSStrike/wiki/Usage)

---

**Next:** `09_Exploitation_Impact.md`
