# Lab: Insufficient Workflow Validation

**Difficulty:** Practitioner  
**Topic:** Business Logic Vulnerabilities  
**Status:** Solved

## 1. Vulnerability Overview

Insufficient Workflow Validation occurs when an application fails to enforce the correct sequence of steps in a business process.

In this lab, the application implements a purchasing workflow where users are expected to add products to their cart, complete checkout, and receive an order confirmation.

However, the application does not properly validate whether the current cart is the same cart that was previously validated during checkout.

By reusing a previously captured order confirmation request after changing the cart contents, it was possible to purchase an expensive product without having sufficient store credit.

**Target:** Lightweight l33t Leather Jacket  
**Price:** $1337.00  
**Available Store Credit:** $94.44

## 2. Initial Investigation

I started by logging into my account and exploring the normal purchasing workflow.

Instead of immediately attempting to exploit the application, I first added a low-priced product to the cart to understand how the checkout process worked.

I observed the following workflow:

1. Add a product to the cart.
2. Navigate to the cart.
3. Submit the checkout request.
4. Receive a redirect to the order confirmation page.
5. View the completed order.

### Checkout Request

```http
POST /cart/checkout HTTP/1.1
Host: <lab-host>
Cookie: session=<session-cookie>
Content-Type: application/x-www-form-urlencoded

csrf=<csrf-token>
```

### Server Response

```http
HTTP/1.1 303 See Other
Location: /cart/order-confirmation?order-confirmed=true
```

The server redirected the browser to the order confirmation endpoint after checkout.

The browser subsequently made this request:

```http
GET /cart/order-confirmation?order-confirmed=true HTTP/1.1
Host: <lab-host>
Cookie: session=<session-cookie>
```

The response displayed:

```text
Your order is on its way!

Product: First Impression Costumes
Price: $5.56
Quantity: 1
```

The initial purchase was successful.

## 3. Identifying the Vulnerability

While examining the order confirmation request, I noticed something important.

The request contained:

```http
GET /cart/order-confirmation?order-confirmed=true
```

There was no explicit order identifier or product reference in the request.

The application appeared to rely on the existing session and its current cart state when processing the confirmation request.

This raised an important question:

**Does the application verify that the current cart is the same cart that was previously validated during checkout?**

To investigate this, I decided to modify the cart after completing a successful purchase and reuse the previously captured confirmation request.

## 4. Exploitation / Proof of Concept

### Step 1: Complete a legitimate purchase

I added a low-priced product to the cart and completed the normal checkout process.

I intercepted the resulting request:

```http
GET /cart/order-confirmation?order-confirmed=true HTTP/1.1
Host: <lab-host>
Cookie: session=<session-cookie>
```

I sent this request to Burp Repeater for later testing.

### Step 2: Modify the cart

Next, I added the target product to the cart:

```text
Product: Lightweight l33t Leather Jacket
Product ID: 1
Price: $1337.00
```

The available store credit was still only $94.44.

### Step 3: Replay the previous confirmation request

I returned to Burp Repeater and resent the previously captured request:

```http
GET /cart/order-confirmation?order-confirmed=true HTTP/1.1
Host: <lab-host>
Cookie: session=<session-cookie>
```

I did not need to perform the normal checkout process again.

### Step 4: Observe the response

The server returned:

```http
HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
```

The response displayed:

```text
Your order is on its way!

Product: Lightweight "l33t" Leather Jacket
Price: $1337.00
Quantity: 1

Total: $1337.00
```

The page also showed:

```text
Store credit: $94.44
Cart: 0
```

The lab status changed to:

```text
Solved
Congratulations, you solved the lab!
```

The expensive jacket was successfully ordered despite the insufficient store credit.

## 5. Vulnerable Code Analysis

The observed behavior indicates two related validation failures.

### A. Insufficient Workflow Validation

The application did not properly verify whether the current purchasing workflow had completed all required steps before processing the order.

A previously successful checkout appeared to leave the confirmation endpoint accessible for subsequent order processing.

### B. Missing Cart-to-Checkout Binding

This was the most important observation during the investigation.

The application did not properly bind the previously validated checkout state to the specific cart contents.

The first checkout was performed for:

```text
First Impression Costumes
Price: $5.56
```

Afterward, I modified the cart:

```text
Lightweight l33t Leather Jacket
Price: $1337.00
```

However, replaying the old confirmation request resulted in the newly added jacket being ordered.

This demonstrates that the application processed the current cart instead of ensuring that it matched the cart previously validated during checkout.

**Important:** The missing order identifier and cart binding are conclusions based on the observed request and response behavior. The application's internal implementation is not directly visible.

## 6. Attack Flow

```text
Legitimate Checkout
        |
        v
Purchase Low-Priced Product
        |
        v
Capture Confirmation Request
        |
        v
Modify Current Cart
        |
        v
Add Expensive Leather Jacket
        |
        v
Replay Previous Confirmation Request
        |
        v
Server Processes Current Cart
        |
        v
Order Completed Without
Sufficient Store Credit
```

## 7. Impact

In a real-world e-commerce application, similar flaws could allow attackers to:

- Purchase products without completing the required payment workflow.
- Bypass checkout or payment validation.
- Manipulate cart contents after checkout validation.
- Abuse order confirmation functionality to process unauthorized orders.
- Potentially cause financial losses for the business.

The actual impact depends on how the application's order processing, payment verification, inventory management, and fulfillment systems are implemented.

## 8. Remediation

### 1. Enforce Server-Side Workflow Validation

Every critical workflow transition must be validated on the server.

An order should not be processed unless the required checkout and payment steps have been successfully completed.

### 2. Bind Checkout to Specific Cart Contents

The server should associate the validated checkout with an immutable or securely versioned cart/order state.

If cart contents, quantities, prices, or other relevant attributes change, the previous checkout validation must no longer authorize the modified order.

### 3. Validate Payment Before Order Completion

The application must independently verify that the payment has been successfully authorized or completed before processing an order.

### 4. Use Unique Order Identifiers

Generate a unique order identifier and associate it with the validated order.

Confirmation should retrieve and display the status of that specific order rather than processing whichever items happen to be in the current session cart.

### 5. Avoid State-Changing GET Requests

GET requests should not initiate purchases or modify order state.

Order creation and payment operations should use appropriate state-changing methods with server-side authorization, validation, and replay protection.

## 9. Real Engagement Testing Methodology

During real-world web application testing, the following investigation approach can help identify similar vulnerabilities.

**Step 1 — Understand the workflow**

Complete a legitimate transaction and identify all requests involved in the process.

**Step 2 — Identify important state transitions**

Look for endpoints responsible for:

- Checkout initiation
- Payment processing
- Order creation
- Order confirmation
- Subscription activation
- Account upgrades

**Step 3 — Capture workflow requests**

Keep copies of successful requests that move the application from one state to another.

**Step 4 — Modify the application state**

Within the authorized test scope, modify relevant business data after completing an earlier workflow step.

Examples include:

- Changing cart contents.
- Increasing product quantities.
- Changing subscription plans.
- Modifying transaction amounts.
- Altering relevant account or order state.

**Step 5 — Replay previous requests**

Replay previously captured requests and observe whether the server validates the current state or incorrectly trusts an earlier successful workflow.

**Step 6 — Verify the actual impact**

Do not rely only on HTTP 200 responses or success messages.

Verify the resulting order, transaction, account state, or other relevant business data.

## 10. Key Learning Points

1. Never assume that completing one workflow step permanently validates all subsequent operations.
2. A previously successful request may become dangerous when the underlying application state changes.
3. Server-side workflow validation must consider the current state, not merely whether an earlier step was completed.
4. Checkout validation must be bound to the exact cart or order being processed.
5. Confirmation endpoints should not silently create or process new orders.
6. During business logic testing, request replay combined with state manipulation can expose flaws that ordinary functional testing may miss.

**Final Takeaway:**

The core issue was not simply that an order confirmation request could be replayed. The deeper problem was that the application failed to verify whether the cart being processed was the same cart that had previously passed checkout validation.

This is why testing state transitions and the consistency of business data is essential when assessing business logic vulnerabilities.
