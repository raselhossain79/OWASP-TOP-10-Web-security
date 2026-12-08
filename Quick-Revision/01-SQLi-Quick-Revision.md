# SQL Injection — Quick Revision Sheet

> **Purpose:** Rebuild the SQLi mental model and investigation flow quickly. Use the detailed SQLi notes and lab reports for DBMS-specific syntax and payloads.

## 1. Core mental model

SQL Injection occurs when untrusted input changes the structure or meaning of a SQL query instead of being handled strictly as data. The central question is:

**Can this input influence the SQL statement that the application executes?**

Parameterized queries separate query structure from values. Escaping alone is easier to get wrong and should not replace parameterized queries.

## 2. Where to look

- Query parameters, search/filter/sort fields, identifiers and pagination inputs.
- Form fields, JSON bodies, GraphQL variables, headers, and cookies when they reach database queries.
- Login, lookup, report, export, and administrative functions.
- Different application features that may use different query paths.
- Inputs stored now but used in a later query (possible second-order SQLi).

Do not assume every reflected or accepted input reaches a database query.

## 3. Investigation flow

1. **Map the request:** Record the endpoint, method, parameter location, authentication context, baseline response, and expected application behavior.
2. **Establish a baseline:** Repeat the normal request and note response body, status, length, timing, and relevant application behavior.
3. **Change one variable:** Use controlled syntax changes and compare against the baseline. Avoid changing multiple parameters at once.
4. **Look for evidence:** Database errors, consistent response differences, conditional behavior, timing differences, or controlled out-of-band interaction.
5. **Identify the behavior family:** In-band error/UNION, inferential boolean/time-based, out-of-band, or second-order.
6. **Determine context and DBMS carefully:** Error wording and behavior may suggest a DBMS, but verify before relying on DBMS-specific syntax.
7. **Prove the minimum necessary impact:** Demonstrate controlled query influence without extracting unrelated or excessive data.
8. **Record and report:** Preserve the original request, exact test change, comparable responses, repeatability, impact, and remediation.

## 4. Main SQLi families

| Family | What you observe | Key validation idea |
|---|---|---|
| Error-based | Database-related errors reveal query behavior or information | Confirm the error is caused by the tested input, not generic validation or middleware |
| UNION-based | Query results can be made to include controlled values | Establish compatible column count/types and show controlled output safely |
| Boolean-based blind | True/false conditions produce distinguishable behavior | Compare paired conditions while keeping other request details constant |
| Time-based blind | A condition produces a measurable delay | Repeat controls; account for network jitter, load, rate limits and caching |
| Out-of-band (OOB) | A database-side interaction reaches a controlled external listener | Confirm the callback is linked to the test input and understand the DBMS/network prerequisite |
| Second-order | Stored input changes a later database query | Track where input is stored and identify the later operation that uses it |

## 5. Tools and their roles

- **Burp Repeater / Caido:** Controlled, one-variable-at-a-time request testing.
- **Browser DevTools:** Understand how the application generated the request and which values are sent.
- **DBMS documentation:** Verify syntax only after there is evidence for the DBMS.
- **sqlmap:** Useful for corroboration and structured testing when authorized; review its requests and findings manually. Automation does not replace understanding or impact validation.
- **Controlled OOB listener:** Use only when the suspected technique requires and the scope permits an external callback.

## 6. Common mistakes and false positives

- Treating any server error as proof of SQLi. It may be input validation, an application exception, or a proxy error.
- Trusting a single timing measurement. Compare repeated true/false or baseline/control requests.
- Assuming a parameter is injectable because it is reflected in the response.
- Guessing the DBMS from one ambiguous error message.
- Treating a scanner result as confirmed without reproducing the behavior.
- Extracting more data than needed to prove impact.
- Ignoring second-order behavior because the initial request looks normal.

## 7. Impact and remediation

Potential impact depends on the query and database privileges: unauthorized data reading, authentication or authorization logic manipulation, data modification/deletion, or in some environments broader server/database compromise. Do not claim file access, OS command execution, or full database compromise unless specifically demonstrated and authorized.

**Primary remediation:** Use parameterized queries/prepared statements. Apply allowlists for dynamic identifiers such as column names or sort directions, because these usually cannot be bound as ordinary values. Use least-privileged database accounts, safe error handling, and appropriate monitoring as defense in depth.

## 8. Interview explanation

> “I start by identifying inputs that may influence database queries and capturing a baseline request. I then test one input at a time, compare the application’s behavior, and determine whether the evidence is error-based, UNION-based, boolean-based, time-based, out-of-band, or second-order. I verify repeatability and the likely database context, then demonstrate only the minimum necessary impact. The main fix is parameterized queries, with allowlisting for dynamic SQL identifiers and least-privilege database access.”

## 9. Quick self-check

Answer without opening the detailed notes:

1. Why is a database error not sufficient proof of SQLi?
2. How do boolean-based and time-based blind SQLi differ?
3. What makes an OOB result meaningful?
4. Why can second-order SQLi look harmless in the first request?
5. Why are parameterized queries stronger than manual escaping?
6. What should you do when timing results are inconsistent?

**Recall target:** Explain the root cause, the investigation sequence, the evidence required, and the primary remediation—not every payload from memory.
