# Broken Brute-Force Protection, IP Block

**Platform:** PortSwigger Web Security Academy  
**Difficulty:** Practitioner  
**Category:** Authentication — password-based authentication / brute-force protection  
**Status:** Solved  
**Lab:** [Broken brute-force protection, IP block](https://portswigger.net/web-security/authentication/password-based/lab-broken-bruteforce-protection-ip-block)

## 1. Vulnerability Overview

The application attempts to prevent password brute-forcing by temporarily blocking an IP address after repeated failed login attempts. However, the failed-attempt counter is reset whenever a valid user successfully logs in.

An attacker who has access to another valid account can alternate successful logins to that account with password guesses against the target account. Each successful login resets the relevant IP-based failure counter, allowing the attacker to continue guessing without reaching the intended threshold.

The core issue is a **logic flaw in how the application manages its IP-based failed-login counter**. A successful login to one account should not erase protection state in a way that permits unlimited guesses against a different account from the same source.

## 2. Lab Information and Known Credentials

| Item | Value |
|---|---|
| Working account | `wiener` |
| Working-account password | `peter` |
| Target account | `carlos` |
| Candidate list | [PortSwigger candidate passwords](https://portswigger.net/web-security/authentication/auth-lab-passwords) |
| Login endpoint | `POST /login` |

The script in this folder is configured with these lab values. Review its comments before adapting it to any other authorized assessment.

## 3. Request and Protection Behavior

The login form submits two parameters to `POST /login`:

```http
POST /login HTTP/1.1
Host: <LAB_HOST>
Content-Type: application/x-www-form-urlencoded
Cookie: session=<SESSION_COOKIE>

username=carlos&password=<CANDIDATE_PASSWORD>
```

Initial incorrect attempts against `carlos` returned an HTML login page with:

```text
Incorrect password
```

After repeated consecutive failures, the response body changed to a temporary-block message similar to:

```text
You have made too many incorrect login attempts. Please try again in 1 minute(s).
```

The HTTP status remained `200 OK` for these failed-login responses, so the response body was more informative than the status code alone when identifying the lockout state.

**Important threshold note:** the current official lab guidance describes a temporary IP block after **3 incorrect logins in a row**. During manual testing, the observed lockout point appeared inconsistent because attempts and the one-minute lockout period were not always starting from a clean state. Do not assume that every run begins with a fresh counter. Allow an active block to expire, then repeat a small controlled test.

## 4. Identifying the Logic Flaw

The key test was to determine whether a successful login to the known working account reset the failed-login counter used when attempting to authenticate as `carlos`.

The useful sequence is:

1. Successfully authenticate as `wiener` using `peter`.
2. Submit one candidate password for `carlos`.
3. Successfully authenticate as `wiener` again.
4. Submit the next candidate password for `carlos`.
5. Repeat the alternating sequence.

The successful `wiener` login resets the failure counter before the next target-account guess. This is why the working-account login must be interleaved with the target guesses rather than used only after an IP block has already occurred.

A successful `wiener` login **after** a one-minute lockout expires does not, by itself, prove that the login caused the reset: the lockout timer may already have cleared the block. The counter-reset behavior must be tested before the threshold is reached.

## 5. Exploitation Workflow

### Step 1 — Capture the login request

Capture a normal `POST /login` request in Burp Suite or Caido. Confirm that the credentials are submitted as the `username` and `password` parameters.

### Step 2 — Validate the reset behavior

Start from a clean, unblocked state. Alternate a successful `wiener:peter` login with one failed `carlos` password attempt. Confirm that the target guess continues to receive the normal incorrect-password response instead of the temporary-block message.

### Step 3 — Generate aligned payload files

Use [`01.1-generate_payloads.sh`](./01.1-generate_payloads.sh) to create three files beside the script:

- `usernames.txt` — username payload set.
- `passwords.txt` — password payload set.
- `combined_preview.txt` — human-readable alignment check.

Example:

```bash
chmod +x 01.1-generate_payloads.sh
./01.1-generate_payloads.sh pass.txt
```

The candidate file must contain one candidate password per line. The generator inserts the working account before every target-account candidate.

For two candidate passwords, the preview should look like this:

```text
wiener:peter
carlos:<candidate-1>
wiener:peter
carlos:<candidate-2>
```

The script only generates payload files. It does not send requests, check whether the working-account login succeeded, or determine whether the target application uses the same reset logic.

### Step 4 — Configure Burp Intruder

1. Send the captured login request to Intruder.
2. Set the attack type to **Pitchfork**.
3. Mark the `username` and `password` parameters as the two payload positions.
4. Load `usernames.txt` as Payload set 1.
5. Load `passwords.txt` as Payload set 2.
6. Set the Resource Pool's **Maximum concurrent requests** to `1`.
7. Check the payload alignment in `combined_preview.txt` before starting the attack.

Pitchfork is appropriate because each username line must be paired with the password on the same line. Sequential execution is essential: concurrent requests could arrive out of order and allow multiple target guesses before the successful working-account login resets the counter.

### Step 5 — Identify the valid target password

A successful login for either account can return `302 Found`, so filtering by status code alone also shows successful `wiener` logins.

In Caido, the following HTTPQL query combines the response status with the username in the raw request:

```text
resp.code.eq:302 AND req.raw.cont:"username=carlos"
```

This narrows the results to `302` responses whose request contains `username=carlos`. Confirm the request body and response `Location` header before treating a result as the target account's successful login.

The successful target-account response observed during this run was:

```http
HTTP/1.1 302 Found
Location: /my-account?id=carlos
```

The corresponding request body contained:

```text
username=carlos&password=777777
```

Therefore, the identified password was `777777`.

### Step 6 — Confirm account access

Log in as `carlos` with the identified password and open `/my-account`. The lab displayed its solved state.

## 6. Payload Generator

The complete generator is maintained as a separate file so it can be run directly:

- [`01.1-generate_payloads.sh`](./01.1-generate_payloads.sh)

The lab-specific values are grouped near the top of the script:

```bash
WORKING_USERNAME='wiener'
WORKING_PASSWORD='peter'
TARGET_USERNAME='carlos'
```

Comments in the script mark the values and assumptions that must be reviewed for an authorized real-world engagement. In particular, the interleaving pattern is valid only if testing confirms that the successful working-account login resets the same failure counter that applies to the target account.

## 7. Impact

If the application uses this flawed counter-reset behavior, an attacker with access to a valid account may be able to continue password guessing against another account while repeatedly resetting the IP-based failure counter.

If a weak or commonly used password is present in the candidate set, this can lead to unauthorized account access and account takeover. The issue does not guarantee that every password can be guessed: other controls, password strength, MFA, monitoring, and independent rate limits may still prevent exploitation.

## 8. Remediation

- Track failed authentication attempts using appropriate account-level and source-level signals. Do not let a successful login to one account indiscriminately clear protections for attempts against another account.
- Apply layered throttling, such as per-account and per-source rate limits, with carefully designed progressive delays.
- Use MFA or risk-based authentication to reduce the impact of password guessing.
- Monitor repeated authentication attempts across multiple accounts and detect suspicious patterns.
- Avoid relying only on hard account lockouts, because attackers may abuse them to deny service to legitimate users.
- Test authentication state transitions so that a successful login cannot unintentionally reset protections in a way that weakens another account's security.

## 9. Key Learning Points

- A rate limit can be present and still be bypassable because of flawed application logic.
- Test what resets a counter, not only what increments it.
- A successful login to one account may have security side effects on other accounts when the counter is tracked too broadly.
- For ordered authentication workflows, request sequencing matters. In Burp Intruder, use Pitchfork for aligned payload lists and set concurrency to `1`.
- A `302` response alone does not identify which account authenticated. Correlate the response with the username in the original request and verify the redirect destination.
- Confirm the suspected counter-reset behavior before automating a large candidate list.

## 10. References

- [PortSwigger — Broken brute-force protection, IP block](https://portswigger.net/web-security/authentication/password-based/lab-broken-bruteforce-protection-ip-block)
- [PortSwigger — Candidate passwords](https://portswigger.net/web-security/authentication/auth-lab-passwords)
- [Caido — HTTPQL reference](https://www.caido.io/httpql/)
