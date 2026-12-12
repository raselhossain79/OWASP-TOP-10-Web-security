# Broken Access Control — Cheatsheet and PortSwigger Lab Mapping

## 1. Quick-Reference Payload / Technique Cheatsheet

### IDOR
| Technique | Example | Notes file |
|---|---|---|
| Sequential ID substitution | `id=1057` → `id=1058` | 02 |
| GUID reuse (harvested, not guessed) | `documents/<leaked-uuid>` | 02 |
| Static file enumeration | `/download-transcript/1.txt` … `N.txt` | 02 |
| Redirect data leakage | Read body of a `302` before following it | 02 |
| Blind/action IDOR | `POST .../4471/mark-read` as wrong user | 02 |

### Privilege Escalation
| Technique | Example | Notes file |
|---|---|---|
| Cookie role tampering | `Cookie: role=user` → `role=admin` | 03 |
| Hidden field / mass assignment | `{"email":"x","roleid":1}` on a self-update endpoint | 03 |
| Unprotected admin route | `GET /admin` with no role check | 03 |
| Unpredictable admin URL leaked via JS | `var isAdmin=false; ... '/admin-9f8a3e21'` in page source | 03 |

### Missing Function-Level Access Control
| Technique | Example | Notes file |
|---|---|---|
| URL-override header | `X-Original-URL: /admin/deleteUser` + request to `/` | 04 |
| HTTP method substitution | `GET` instead of blocked `POST` | 04 |
| Case mismatch | `/ADMIN/DELETEUSER` | 04 |
| Suffix pattern mismatch (Spring) | `/admin/deleteUser.anything` | 04 |
| Trailing slash mismatch | `/admin/deleteUser/` | 04 |

### Forced Browsing / Process / Referer
| Technique | Example | Notes file |
|---|---|---|
| robots.txt / sitemap leak | `GET /robots.txt` | 05 |
| Directory brute-force | ffuf/gobuster against a wordlist | 05 |
| Skip-ahead in multi-step process | `POST .../confirm` directly, skipping steps 1–2 | 05 |
| Referer forgery | `Referer: https://target/admin` on an unrelated session | 05 |

> **Path traversal technique cheatsheet is in the companion `Path_Traversal_Notes` series** — see that series' own cheatsheet file.

## 2. PortSwigger Web Security Academy — Access Control Labs (Verified Correct Order)

This is the **exact sequence as published on the Academy's Access Control topic page** (`portswigger.net/web-security/access-control`), Apprentice through Practitioner. There is no Expert-rated lab in this specific topic.

| # | Difficulty | Lab Name | Primary Technique | Notes File |
|---|---|---|---|---|
| 1 | APPRENTICE | Unprotected admin functionality | No check on `/admin`, found via direct navigation | 03 / 05 |
| 2 | APPRENTICE | Unprotected admin functionality with unpredictable URL | URL leaked via JS source disclosure | 03 / 05 |
| 3 | APPRENTICE | User role controlled by request parameter | `role=` cookie/parameter tampering | 03 |
| 4 | APPRENTICE | User role can be modified in user profile | Mass assignment of `roleid` via self-update endpoint | 03 |
| 5 | APPRENTICE | User ID controlled by request parameter | Basic sequential-ID IDOR | 02 |
| 6 | APPRENTICE | User ID controlled by request parameter, with unpredictable user IDs | GUID-based IDOR, ID leaked elsewhere in the app | 02 |
| 7 | APPRENTICE | User ID controlled by request parameter with data leakage in redirect | Reading the body of a `302` before it redirects | 02 |
| 8 | APPRENTICE | User ID controlled by request parameter with password disclosure | IDOR exposing a password-reset/disclosure path, chained to vertical escalation | 02 / 03 |
| 9 | APPRENTICE | Insecure direct object references | Static file enumeration (`N.txt` transcripts) | 02 |
| 10 | PRACTITIONER | URL-based access control can be circumvented | `X-Original-URL` header bypass of front-end path matching | 04 |
| 11 | PRACTITIONER | Method-based access control can be circumvented | HTTP verb substitution (`GET` for blocked `POST`) | 04 |
| 12 | PRACTITIONER | Multi-step process with no access control on one step | Skipping directly to the action-performing final step | 05 |
| 13 | PRACTITIONER | Referer-based access control | Forged `Referer` header | 05 |

## 3. Burp Suite Workflow Checklist for This Category

- [ ] Capture two low-privilege sessions (e.g. `wiener` / `carlos`) and, if available, one admin session.
- [ ] Run Autorize passively while browsing the full application as the highest-privilege account (file 6).
- [ ] For every endpoint accepting an ID, sweep with Intruder and diff responses across both low-privilege sessions (file 2).
- [ ] For every state-changing endpoint, retest with each non-default HTTP method (file 4).
- [ ] Fetch `/robots.txt` and `/sitemap.xml`, and grep all JS bundles for `admin`, `role`, `isAdmin`, `permission` (file 5).
- [ ] For any multi-step workflow, capture and replay only the final, action-performing request directly (file 5).
- [ ] Build an AuthMatrix grid for any application with 3+ distinct roles before final reporting (file 6).
- [ ] For any file-serving parameter, see the companion `Path_Traversal_Notes` series and run all six Academy bypass variants plus the beyond-lab encoding techniques.
