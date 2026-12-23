# Broken Brute-Force Protection, IP Block

PortSwigger Web Security Academy — Practitioner lab reference.

This folder contains the lab write-up and a small Bash utility that generates aligned username/password payload files for the lab's alternating-login workflow.

## Files

| File | Purpose |
|---|---|
| [`lab-writeup.md`](./lab-writeup.md) | Full lab notes: vulnerability, observations, reasoning, exploitation, filtering, impact, and remediation. |
| [`generate_payloads.sh`](./generate_payloads.sh) | Generates the two Pitchfork payload lists and a preview. |

## Quick usage

Place your candidate password list in an accessible location. Run:

```bash
chmod +x generate_payloads.sh
./generate_payloads.sh pass.txt
```

You can also pass an absolute path:

```bash
./generate_payloads.sh /path/to/candidate-passwords.txt
```

The script creates these files **in the same directory as `generate_payloads.sh`**:

- `usernames.txt`
- `passwords.txt`
- `combined_preview.txt`

Review `combined_preview.txt` before using the payloads. It should show this repeating pattern:

```text
wiener:peter
carlos:<candidate-1>
wiener:peter
carlos:<candidate-2>
...
```

There are two generated rows per non-empty candidate password. The separate username and password files have matching line counts and are intended for Burp Intruder's **Pitchfork** attack type.

## Burp Intruder setup

1. Mark the `username` and `password` parameters in the `POST /login` request.
2. Select **Pitchfork**.
3. Load `usernames.txt` as payload set 1 and `passwords.txt` as payload set 2.
4. Set the Resource Pool's maximum concurrent requests to `1` so the alternating request order is preserved.
5. Check the result with the request username, not only the response status.

## Caido filter used in this lab

```text
resp.code.eq:302 AND req.raw.cont:"username=carlos"
```

This combines a `302` response condition with a request-content condition for the target username. Verify the raw request and redirect destination before concluding that the target account authenticated successfully.

## Lab-specific behavior

The intended sequence is one successful login to the known working account followed by one candidate-password attempt against the target account. In this lab, `wiener:peter` is the working account and `carlos` is the target. The successful working-account login resets the relevant failed-login counter. The lab's official guidance notes a temporary block after three consecutive incorrect logins.

Do not assume this behavior exists in another application. Verify it with a small, controlled test before generating or running a larger payload set.

## Adapting for an authorized real-world engagement

The script contains visible comments around the three lab-specific variables:

```bash
WORKING_USERNAME='wiener'
WORKING_PASSWORD='peter'
TARGET_USERNAME='carlos'
```

For an approved engagement, change these only to credentials and accounts explicitly provided for testing and included in scope. Also review the interleaving assumption: the script always inserts one working-account login before every target guess. If the application uses a different reset mechanism, this generated sequence is not suitable without modification and re-validation.

The script is a **payload-file generator only**. It does not connect to a host, submit credentials, bypass a control, or verify whether a login succeeded. Use low-volume, pre-approved test data; coordinate account-lockout testing with the system owner; and stop if testing causes unexpected account lockouts or service impact. Do not run it against accounts or systems without explicit authorization.

## References

- [PortSwigger lab: Broken brute-force protection, IP block](https://portswigger.net/web-security/authentication/password-based/lab-broken-bruteforce-protection-ip-block)
- [PortSwigger candidate password list](https://portswigger.net/web-security/authentication/auth-lab-passwords)
- [Caido HTTPQL reference](https://www.caido.io/httpql/)
