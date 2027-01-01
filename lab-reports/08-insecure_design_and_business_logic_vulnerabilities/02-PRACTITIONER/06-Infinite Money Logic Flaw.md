# Lab: Infinite Money Logic Flaw

**Difficulty:** Practitioner  
**Category:** Business Logic Vulnerability  
**Platform:** PortSwigger Web Security Academy  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates a business logic vulnerability in an e-commerce purchasing workflow that allows an attacker to generate unlimited store credit by exploiting the interaction between promotional discounts and gift card redemption.

The application provides a `SIGNUP30` coupon that applies a 30% discount to purchases. However, the discount can also be applied when purchasing gift cards.

A gift card with a face value of $10 can therefore be purchased for $7. After purchasing it, the application allows the user to redeem the gift card for its full $10 value.

This creates a $3 profit per transaction.

By automating the purchase and redemption workflow using Burp Suite Macro, Session Handling Rules, and Intruder, the attacker can repeatedly generate store credit and purchase the target product:

**Lightweight "l33t" Leather Jacket — $1,337.00**

## 2. Source & Sink Identification

### Relevant Application Endpoints

| Endpoint | Method | Purpose |
|---|---|---|
| `/cart` | POST | Add gift cards to the shopping cart |
| `/cart/coupon` | POST | Apply the promotional coupon |
| `/cart/checkout` | POST | Complete the purchase |
| `/cart/order-confirmation?order-confirmed=true` | GET | Display the generated gift card code |
| `/gift-card` | POST | Redeem a gift card and increase store credit |

### Value Source

The gift card purchase workflow creates a gift card with a fixed face value of $10.

### Value Credit Sink

The `/gift-card` endpoint accepts a gift card code and credits the full face value to the user's store credit.

The important inconsistency is that the amount paid during the purchase is lower than the amount credited during redemption.

## 3. Vulnerable Code Analysis

The initial account balance was:

```text
Store credit: $100.00
```

The application offered a $10 gift card and a 30% promotional coupon.

### Step 1: Purchase the Gift Card

Original gift card value:

```text
$10.00
```

Coupon:

```text
SIGNUP30
```

Discount:

```text
30% of $10 = $3
```

Actual purchase cost:

```text
$10 - $3 = $7
```

The checkout response confirmed the purchase and provided a gift card code.

### Step 2: Redeem the Gift Card

The generated code was submitted to:

```http
POST /gift-card
```

The application credited the full $10 to the account.

The resulting balance was:

| Transaction | Balance |
|---|---:|
| Initial balance | $100 |
| Gift card purchase | $93 |
| Gift card redemption | $103 |

**Net profit: $3**

### Root Cause

The application calculates the discounted purchase price but does not account for that discount when crediting the gift card's full face value during redemption.

The same promotional coupon was also accepted across separate purchase cycles in this lab, allowing the process to be repeated.

The application therefore fails to enforce the intended economic constraints of its purchasing and redemption workflow.

## 4. Proof of Concept (PoC)

### Initial Manual Testing

First, I logged in using the provided credentials:

```text
Username: wiener
Password: peter
```

I identified the following:

- Initial store credit: $100.
- Gift card price: $10.
- Available coupon: `SIGNUP30`.
- Coupon discount: 30%.

I added a gift card to the cart and applied the coupon.

The cart showed:

```text
Original price: $10.00
Discount:       -$3.00
Total:           $7.00
```

I completed checkout and received a gift card code through the order confirmation page.

After navigating to the account page, I submitted the generated code using the gift card redemption form.

The account balance increased from $93 to $103.

This confirmed that the application credited the full $10 gift card value despite receiving only $7 during checkout.

### Financial Calculation

Each successful purchase and redemption cycle generated:

```text
Gift card face value: $10
Purchase cost:         $7
Net profit:            $3
```

The balance increases by $3 per successful cycle.

The required number of cycles can be calculated using:

```text
N = ceil((Target balance - Current balance) / 3)
```

For example, starting with $103 and targeting $1,337:

```text
N = ceil((1337 - 103) / 3)

N = 412
```

Therefore, 412 successful cycles would generate $1,339 in store credit.

## 5. Payload Breakdown and Automation

Manually repeating the purchase and redemption process hundreds of times would be inefficient.

I used Burp Suite automation to execute the entire workflow repeatedly.

### A. Creating the Burp Macro

I created a Macro containing the following requests in the correct sequence:

```text
1. POST /cart
2. POST /cart/coupon
3. POST /cart/checkout
4. GET /cart/order-confirmation?order-confirmed=true
5. POST /gift-card
```

The sequence performs the following operations:

1. Adds a gift card to the cart.
2. Applies the `SIGNUP30` coupon.
3. Completes checkout.
4. Retrieves the newly generated gift card code.
5. Redeems the gift card.

### B. Extracting the Gift Card Code

The gift card code is dynamically generated after each successful purchase.

Therefore, hardcoding a single gift card code would not work for repeated execution.

Inside Macro Editor, I configured a custom parameter:

```text
Parameter name: gift-card
```

I selected the generated gift card code from the response body of:

```http
GET /cart/order-confirmation?order-confirmed=true
```

This allowed Burp to extract the newly generated code dynamically.

### C. Updating the Redemption Request

I configured the `POST /gift-card` request to use the extracted `gift-card` parameter.

Conceptually, the request contains:

```http
POST /gift-card

csrf=<csrf-token>&gift-card=<extracted-gift-card-code>
```

The extracted value is different for each purchase cycle.

This makes the macro capable of purchasing and redeeming newly generated gift cards without manually copying codes.

### D. Session Handling Rule

I created a Session Handling Rule to execute the macro automatically.

Configuration:

```text
Settings
  → Sessions
    → Session handling rules
      → Add
```

Under Rule Actions:

```text
Add → Run a macro
```

I selected the previously configured macro.

For this lab, I used:

```text
URL scope: Include all URLs
```

This allowed the macro to execute when the Intruder trigger request was sent.

**Important:** `Include all URLs` is a broad scope. In real engagements, the rule should be restricted to the intended target and trigger requests to avoid unnecessary execution on unrelated requests.

### E. CSRF Token Handling

The recorded requests contained CSRF tokens.

In my captured traffic, the token remained the same across the observed requests, and the macro test succeeded without requiring separate CSRF extraction.

However, Burp Macro does not automatically discover and refresh every dynamic CSRF token.

If an application generates a new token for each request, it may be necessary to extract the token from the previous response and update the corresponding parameter in subsequent requests.

### F. Testing the Macro

Before running Intruder, I used the Macro Editor's test functionality.

I verified that:

- The purchase workflow completed successfully.
- The confirmation response contained a newly generated gift card code.
- The redemption request used the extracted code.
- The redemption request completed successfully.

Testing the macro first was important because Intruder would execute the complete workflow repeatedly.

### G. Intruder Configuration

After confirming that the macro worked, I sent the following request to Intruder:

```http
GET /my-account
```

I configured:

| Setting | Configuration |
|---|---|
| Attack type | Sniper |
| Payload type | Null payloads |
| Session handling | Configured Macro Rule |
| Resource Pool | Single Resource Pool |
| Maximum concurrent requests | 1 |

The Null payloads generated repeated requests without requiring different parameter values.

Each Intruder request triggered the Session Handling Rule, which executed the complete macro workflow.

I used a single-request resource pool to keep the state-changing transactions sequential and avoid unnecessary concurrency issues.

As a result, the application repeatedly purchased discounted gift cards and redeemed their full values, increasing the account balance.

## 6. Attack Flow

```text
Initial Store Credit: $100
          |
          v
Add $10 Gift Card to Cart
          |
          v
Apply SIGNUP30 Coupon
          |
          v
Purchase Gift Card for $7
          |
          v
Extract Generated Gift Card Code
          |
          v
Redeem Gift Card for $10
          |
          v
Store Credit Increases by $3
          |
          v
Burp Intruder Triggers Macro
          |
          v
Repeat Purchase and Redemption
          |
          v
Accumulate Store Credit
          |
          v
Purchase $1,337 Leather Jacket
          |
          v
          LAB SOLVED
```

## 7. Impact

If exploited in a real e-commerce application, this type of vulnerability could lead to direct financial losses.

Potential impacts include:

- Unauthorized generation of store credit.
- Repeated exploitation of promotional discounts.
- Purchase of expensive products using artificially generated credit.
- Financial losses for the business.
- Abuse of gift card and promotional systems.
- Potential large-scale exploitation through automated transactions.

The actual impact depends on the application's financial controls, coupon restrictions, gift card policies, and transaction limits.

## 8. Remediation

### 1. Restrict Coupon Eligibility

Promotional coupons should have clearly defined eligibility rules.

For example, if a signup coupon is intended for one-time use, enforce that restriction server-side using the authenticated customer's account and redemption history.

### 2. Exclude Stored-Value Products When Appropriate

Gift cards and other stored-value products should be excluded from promotional discounts when those discounts could create an unintended arbitrage opportunity.

### 3. Enforce Consistent Financial Accounting

The purchase, issuance, and redemption workflows should follow consistent business rules.

The application must explicitly define whether a discounted gift card retains its full face value and whether that behavior is permitted by the promotion.

### 4. Enforce One-Time Gift Card Redemption

Each gift card should have a server-side redemption status.

Once redeemed, the same code must not be accepted again.

### 5. Use Atomic Transactions

Gift card issuance and redemption should be implemented using transactional operations to prevent inconsistent account balances and race conditions.

### 6. Add Transaction Monitoring

Monitor repeated promotional purchases, unusual gift card redemption patterns, and abnormal increases in store credit.

Rate limits and fraud detection can help identify abuse, but they should not replace proper business logic validation.

## 9. Real-World Testing Considerations

This lab demonstrates why business logic testing must examine how multiple application features interact.

During a real engagement, I would investigate the following areas:

**Coupon Restrictions**
- Is the coupon reusable across different orders?
- Is it restricted to one use per account or customer?
- Can it be applied to gift cards or other stored-value products?
- Are coupon eligibility rules enforced server-side?

**Gift Card Workflow**
- Is the issued gift card value consistent with the business rules?
- Does redemption credit the correct amount?
- Can a gift card be redeemed more than once?
- Is redemption properly linked to a completed purchase?

**Transaction Workflow**
- Can checkout and redemption operations be repeated unexpectedly?
- Does the application handle concurrent transactions safely?
- Can an inconsistent order state generate additional credit?

**Automation**
- Can Burp Macros reproduce the workflow reliably?
- Are dynamically generated values extracted and reused correctly?
- Do CSRF tokens rotate between requests?
- Are session handling rules scoped correctly?

A key distinction is that coupon reuse is not automatically a vulnerability. Some promotions are intentionally reusable. The tester must establish the application's intended business rules and demonstrate the actual financial impact.

## 10. Key Learning Points

- Business logic vulnerabilities often result from inconsistent validation across multiple legitimate application features.
- Discounts and stored-value products can create financial inconsistencies when their rules are not designed together.
- Gift card purchase and redemption workflows must be tested as a complete transaction.
- Burp Macro can automate multi-step workflows involving dynamically generated values.
- Session Handling Rules can trigger macros automatically during Intruder attacks.
- Null payloads are useful when repeated execution is required but different parameter values are not.
- Dynamic response extraction is essential when subsequent requests depend on newly generated values.
- CSRF token handling must be investigated rather than assumed to be automatic.
- Automation should follow successful manual verification, not replace the initial investigation.

**Final Result:** Successfully exploited the purchasing workflow using Burp Suite Macro, Session Handling Rules, and Intruder to accumulate store credit and purchase the Lightweight "l33t" Leather Jacket for $1,337.
