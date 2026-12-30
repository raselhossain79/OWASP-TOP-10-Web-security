# Low-Level Logic Flaw — Integer Overflow

## 1. Vulnerability Overview

The application does not adequately validate numeric input and fails to handle integer overflow during cart total calculation.

By repeatedly adding products, it was possible to exceed the maximum value of a signed 32-bit integer. This caused the calculated cart total to wrap around into a negative value, allowing products to be purchased at an unintended price.

## 2. Source & Sink Identification

**Endpoint:** `POST /cart`

**Request parameters:**

```http
productId=1&redir=PRODUCT&quantity=1
```

| Parameter | Purpose |
|---|---|
| `productId` | Identifies the product |
| `quantity` | Controls how many units are added |
| `redir` | Controls the redirect destination |

- **Source:** User-controlled `quantity` parameter.
- **Calculation:** Product price × cumulative quantity.
- **Sink:** Cart total calculation and checkout workflow.

## 3. Vulnerable Behavior Analysis

Initial testing revealed two important behaviors:

1. The application accepted a maximum of two-digit quantities per request (`99` accepted, while `100` was rejected).
2. Repeated requests accumulated the quantity instead of replacing the existing cart quantity.

This restriction could therefore be bypassed by sending multiple requests.

## 4. Investigation & Integer Overflow Identification

The backend's integer type was not directly visible, so its behavior had to be investigated through black-box testing.

The jacket price was `$1,337.00`, stored in cents as `133700`.

After repeatedly adding jackets, the cart contained `16,830` units.

**Expected calculation:**

```text
133700 × 16830 = 2,250,171,000 cents
```

However, the application displayed:

```text
Cart total: -$20,447,962.96
```

Converting the response into cents:

```text
-2,044,796,296 cents
```

Comparing the expected and actual values:

```text
2,250,171,000 - (-2,044,796,296)
= 4,294,967,296
= 2^32
```

This behavior strongly indicated signed 32-bit integer wraparound.

A signed 32-bit integer has the following range:

```text
Maximum:  2,147,483,647
Minimum: -2,147,483,648
```

The calculated value exceeded the maximum representable value, resulting in a negative value due to integer wraparound.

**Investigation takeaway:** In a black-box assessment, the backend data type may not be directly identifiable. However, unexpected calculation results and their mathematical relationship can provide strong evidence of integer overflow.

## 5. Exploitation & Proof of Concept

### Step 1 — Trigger Integer Overflow

Sent repeated requests using Burp Intruder:

```http
POST /cart HTTP/1.1

productId=1&redir=PRODUCT&quantity=99
```

Intruder configuration:

- Payload type: Null payloads
- Initial attack: Continue indefinitely
- Maximum concurrent requests: 1

The cart total eventually became negative, confirming the overflow behavior.

### Step 2 — Calculate the Required Quantity

The objective was to reach a negative cart total of `$1,221.96`.

In cents:

```text
-122196
```

For signed 32-bit wraparound:

```text
2^32 - 122196
= 4,294,845,100 cents
```

Required quantity:

```text
4,294,845,100 / 133700
= 32,123 jackets
```

### Step 3 — Distribute Quantity Across Requests

Because each request accepted a maximum quantity of `99`, multiple requests were required.

In my run:

```text
323 × 99 = 31,977

31,977 + 47 = 32,024
```

After checking the actual cart quantity, another request containing `quantity=99` was sent.

```text
32,024 + 99 = 32,123
```

The resulting cart total was:

```text
-$1,221.96
```

Burp Intruder was configured with a maximum concurrency of one to keep the cumulative updates predictable.

### Step 4 — Bring the Cart Total Within Store Credit

Added another product:

**Product:** The Trapster  
**Product ID:** `6`  
**Unit price:** `$76.89`  
**Quantity:** `16`

Calculation:

```text
76.89 × 16 = $1,230.24
```

Final cart calculation:

```text
-1221.96 + 1230.24 = $8.28
```

The resulting total was within the available `$100` store credit.

### Step 5 — Complete the Purchase

Placed the order successfully.

<text>Lab status: Solved</text>

## 6. Payload & Tool Breakdown

| Tool / Technique | Purpose |
|---|---|
| Burp Proxy | Observe the purchasing workflow |
| Burp Repeater | Modify quantity and verify responses |
| Burp Intruder | Send repeated quantity requests |
| Null payloads | Generate repeated requests |
| Resource pool | Limit concurrent requests to one |
| Mathematical analysis | Identify overflow behavior and calculate target quantity |

## 7. Impact

An attacker could exploit integer overflow in the purchasing workflow to manipulate the calculated cart total.

Potential consequences include:

- Purchasing products at unintended prices.
- Bypassing expected payment calculations.
- Financial loss to the business.
- Integrity issues in purchasing and transaction workflows.

## 8. Remediation

- Validate quantity limits on the server side.
- Use appropriate numeric data types for financial calculations.
- Implement checked arithmetic to detect overflow before accepting calculated values.
- Reject negative or otherwise invalid cart totals.
- Validate the final calculated price independently before checkout.
- Ensure cumulative quantities cannot bypass individual request limits.

## 9. Key Learning Points

- Integer overflow can create unexpected negative values during arithmetic operations.
- Individual input restrictions do not guarantee safe cumulative calculations.
- Black-box testing can reveal integer overflow through controlled boundary testing and mathematical analysis.
- Burp Intruder can help investigate cumulative numeric behavior.
- Always verify the final business impact rather than stopping after identifying an unexpected calculation result.

**Main takeaway:** Input validation must protect not only individual values but also the results of calculations performed using those values.
