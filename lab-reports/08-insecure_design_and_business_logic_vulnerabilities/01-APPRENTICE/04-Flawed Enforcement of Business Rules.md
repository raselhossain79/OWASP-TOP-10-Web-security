# Lab: Flawed Enforcement of Business Rules

**Difficulty:** Apprentice  
**Category:** Business Logic Vulnerabilities  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates a business logic flaw in an e-commerce application's coupon system.

The application provides two promotional coupons:

- `NEWCUST5` — $5 discount.
- `SIGNUP30` — 30% discount obtained through newsletter signup.

The intended business restrictions on coupon usage were not properly enforced. The application allowed the same coupons to be applied repeatedly by alternating between them.

As a result, multiple discounts accumulated until the product's total price reached $0, allowing the purchase to be completed without paying for the product.

## 2. Source & Sink Identification

**Source:**
- User-controlled coupon input submitted through `POST /cart/coupon`.
- The `coupon` parameter determines which promotional code the application processes.

**Sink / Critical Decision Point:**
- Server-side coupon validation and discount calculation.
- Cart total calculation and checkout processing.

The critical issue was in how the application handled repeated coupon applications and updated the cart total.

## 3. Vulnerable Behavior Analysis

During normal testing, the following behavior was observed:

- Applying `NEWCUST5` successfully deducted $5.
- Applying `SIGNUP30` successfully deducted 30% of the product price.
- Reapplying the coupons by alternating between them was also accepted.
- Previously applied discounts remained accumulated in the cart.

The application failed to properly enforce coupon usage restrictions.

Instead of preventing repeated redemption, it processed each application as another valid discount.

## 4. Proof of Concept (PoC)

**Initial state:**

| Item | Value |
|---|---:|
| Product | Lightweight l33t Leather Jacket |
| Product price | $1,337.00 |
| Store credit | $100.00 |
| Initial coupon | NEWCUST5 |
| Initial total | $1,332.00 |

**Coupon application requests:**

Endpoint:
```http
POST /cart/coupon
```

Request body:
```http
csrf=[VALID_CSRF_TOKEN]&coupon=NEWCUST5
```

Then apply the second coupon:

```http
csrf=[VALID_CSRF_TOKEN]&coupon=SIGNUP30
```

Repeat the process by alternating between the two valid coupons.

**Observed result:**

The cart accepted four applications of each coupon.

| Coupon | Applications | Total Discount |
|---|---:|---:|
| NEWCUST5 | 4 | $20.00 |
| SIGNUP30 | 4 | $1,604.40 |
| **Total discounts** | **8** | **$1,624.40** |

The cumulative discounts exceeded the original product price. However, the application displayed the cart total as $0.00.

## 5. Payload Breakdown

| Parameter | Purpose |
|---|---|
| `csrf` | Valid CSRF token required by the application |
| `coupon` | Specifies the promotional coupon to apply |

The important part was not a specially crafted payload.

The same two legitimate coupon values were submitted repeatedly through the application's normal coupon endpoint.

The flaw was exposed through the sequence and repetition of otherwise valid actions.

## 6. Attack Flow

1. Logged in using the provided account credentials (`wiener:peter`).
2. Added the Lightweight l33t Leather Jacket to the cart.
3. Observed the original product price of $1,337.
4. Applied the `NEWCUST5` coupon.
5. Subscribed to the newsletter and obtained the `SIGNUP30` coupon.
6. Applied `SIGNUP30`, then alternated between `NEWCUST5` and `SIGNUP30`.
7. Repeated the process until both coupons had been applied four times.
8. Observed that the cart total reached $0.00.
9. Clicked **Place order**.
10. Received the order confirmation page, and the lab was successfully solved.

## 7. Impact

An attacker could exploit the coupon validation flaw to accumulate discounts beyond the intended promotional benefits.

Potential business impacts include:

- Unauthorized discounts and financial losses.
- Products purchased at unintended prices.
- Abuse of promotional campaigns.
- Increased risk of large-scale discount exploitation if similar restrictions are missing across accounts.

In this lab, the demonstrated impact was successfully purchasing a $1,337 product for $0.

## 8. Remediation

- Enforce coupon usage restrictions on the server side.
- Track coupon redemption and prevent unauthorized reuse.
- Define explicit rules for coupon stacking and combinations.
- Ensure discount calculations use trusted server-side values.
- Recalculate cart totals securely during checkout.
- Use atomic validation and redemption to prevent repeated or concurrent coupon abuse.
- Reject transactions that violate the application's defined pricing and promotional rules.

## 9. Key Learning Points

- Business logic flaws do not always require injection payloads or technical vulnerabilities.
- Valid application features can become exploitable when their interactions are not properly controlled.
- Repeating and alternating legitimate actions can expose weaknesses in business rule enforcement.
- Coupon validation must account for usage limits and stacking restrictions.
- Always verify the final transaction state instead of relying only on individual success responses.

**Core Takeaway:**

A functionality can behave correctly during normal use but become vulnerable when legitimate actions are repeated or combined in unexpected ways. Understanding the application's intended business rules is essential for identifying these flaws.
