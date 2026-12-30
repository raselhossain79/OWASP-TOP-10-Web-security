# Inconsistent Security Controls

**Difficulty:** Apprentice  
**Category:** Business Logic Vulnerabilities  
**Platform:** PortSwigger Web Security Academy

## 1. Vulnerability Overview

Inconsistent Security Controls occur when an application does not consistently enforce the same security requirements across different functionalities.

In this lab, the application allowed users to gain administrative access by changing their registered email address to an email using the company's domain.

The email change functionality did not require ownership verification of the new email address. As a result, an ordinary user could change their email to `@dontwannacry.com` and gain access to administrative functionality.

## 2. Reconnaissance and Discovery

Used Burp Suite's Engagement Tools → Discover Content to discover application endpoints.

During content discovery, I identified the `/admin` endpoint.

Initially, accessing `/admin` as an ordinary user did not provide administrative access.

The registration page displayed the following message:

> If you work for DontWannaCry, please use your @dontwannacry.com email address.

This suggested that the application used the company email domain to identify employees.

## 3. Account Registration

Created a normal account using the PortSwigger Exploit Server email address.

After registration, accessed the Exploit Server email client and followed the confirmation link to complete email verification.

Then logged in using the newly created account.

**Account:** `test`

## 4. Email Change Functionality Analysis

After logging in, navigated to `/my-account`.

The account page contained an email update form:

```http
POST /my-account/change-email

email=test%40dontwannacry.com&csrf=[CSRF_TOKEN]
```

Changed the email address to:

```text
test@dontwannacry.com
```

The server returned:

```http
HTTP/2 302 Found
Location: /my-account?id=test
```

After following the redirect, the account page displayed the updated company email address.

No additional email ownership verification was required.

This was the critical security weakness.

## 5. Privilege Escalation

After changing the email address, the account page displayed a new **Admin panel** link.

Accessed the `/admin` endpoint directly.

```http
GET /admin HTTP/1.1
```

**Response:**

```http
HTTP/2 200 OK
```

The administrative page displayed the user list, including `carlos`.

This confirmed that changing the email address had resulted in administrative access.

## 6. Proof of Concept (PoC)

From the admin panel, selected the delete action for `carlos`.

The browser generated the following request:

```http
GET /admin/delete?username=carlos HTTP/1.1
```

**Response:**

```http
HTTP/2 302 Found
Location: /admin
```

The redirected page displayed:

```text
User deleted successfully!
```

The lab status changed to **Solved**.

## 7. Attack Flow

1. Discover the `/admin` endpoint.
2. Register a normal account using an Exploit Server email address.
3. Verify the registration email.
4. Log in to the account.
5. Navigate to `/my-account`.
6. Change the email to `test@dontwannacry.com`.
7. Observe that no new email verification is required.
8. Access `/admin`.
9. Delete the user `carlos`.

## 8. Root Cause

The application failed to enforce email ownership verification when users updated their email addresses.

It also trusted the company email domain when granting administrative access.

Consequently, an unverified, user-controlled email attribute could influence access privileges.

## 9. Impact

An ordinary user could obtain unauthorized administrative access.

Depending on the available administrative functionality, this could expose sensitive information or allow unauthorized administrative actions.

## 10. Remediation

- Require email ownership verification whenever a user changes their email address.
- Do not treat an unverified email address as a trusted identity attribute.
- Do not grant administrative privileges based solely on an email domain.
- Use trusted employee provisioning, organization membership, or centralized identity management for employee privileges.
- Enforce authorization checks server-side on every administrative endpoint.

## 11. Key Learning Points

- Security controls must be consistently enforced across all application workflows.
- Email change functionality should be tested independently from registration.
- User-controlled attributes should not directly determine privilege levels.
- A successful UI change does not prove authorization; validate access to the protected endpoint.
- Business Logic testing requires understanding how changes in one functionality affect other parts of the application.
