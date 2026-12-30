# Excessive Trust in Client-Side Controls

**Category:** Business Logic Vulnerability  
**Difficulty:** Apprentice  
**Platform:** PortSwigger Web Security Academy  
**Status:** Solved

## 1. Vulnerability Overview

This lab demonstrates a business logic vulnerability caused by excessive trust in client-controlled input.

The purchasing workflow sends the product price from the browser to the server as part of the add-to-cart request. By modifying this value, it was possible to purchase a product for an unintended price.

The application failed to adequately validate the submitted price against the actual product price.

## 2. Initial Investigation

After logging into the application, I opened the **Lightweight l33t leather jacket** product page and added the product to the cart.

I intercepted the add-to-cart request using Burp Suite.

**Endpoint:**
```http
POST /cart
```

**Original Request:**
```http
POST /cart HTTP/1.1
Content-Type: application/x-www-form-urlencoded

productId=1&redir=PRODUCT&quantity=1&price=133700
```

### Parameter Analysis

| Parameter | Purpose |
|---|---|
| `productId` | Identifies the selected product |
| `redir` | Controls the redirect destination |
| `quantity` | Specifies the product quantity |
| `price` | Supplies the product price |

### Key Observation

The `price` parameter was being transmitted directly from the client.

This raised an important question:

**Was the server independently validating the product price, or trusting the value supplied by the browser?**

This became the primary testing hypothesis.

## 3. Vulnerable Request Analysis

I sent the intercepted request to Burp Repeater to investigate whether modifying the client-controlled price would affect the purchasing workflow.

Instead of changing multiple parameters, I modified only the `price` value.

**Modified Request:**
```http
POST /cart HTTP/1.1
Content-Type: application/x-www-form-urlencoded

productId=1&redir=PRODUCT&quantity=1&price=1
```

The only modification was:

```diff
- price=133700
+ price=1
```

## 4. Server Response Analysis

After sending the modified request, the server returned:

```http
HTTP/1.1 302 Found
Location: /product?productId=1
Content-Length: 0
```

The application redirected me to the product page without returning an error.

However, a successful redirect alone was not sufficient to confirm the vulnerability.

Further validation was required.

## 5. Proof of Concept (PoC)

I returned to the browser and inspected the shopping cart.

**Observed Results:**
- The product was successfully added to the cart.
- The modified price of $1 was reflected in the cart.
- I proceeded to checkout and clicked the Place Order button.
- The purchase completed successfully.

**Result:** The product was purchased for an unintended price of $1.

The lab was successfully solved.

## 6. Attack Flow

1. Access the product page.
2. Add the product to the shopping cart.
3. Intercept the `POST /cart` request using Burp Suite.
4. Identify the client-controlled `price` parameter.
5. Send the request to Burp Repeater.
6. Modify `price=133700` to `price=1`.
7. Send the modified request.
8. Verify the modified price in the shopping cart.
9. Complete the purchase.

## 7. Root Cause

The application trusted a price value supplied by the client instead of reliably determining the product price on the server side.

A client-controlled value must never be treated as an authoritative source for financial calculations.

The server should retrieve the actual product price from a trusted server-side data source.

## 8. Security Impact

In a real-world application, this type of vulnerability could allow attackers to:

- Purchase products below their intended prices.
- Manipulate transaction amounts.
- Cause financial losses to the business.
- Abuse purchasing workflows that rely on client-controlled financial values.

The actual impact depends on the application's server-side validation and transaction-processing mechanisms.

## 9. Remediation

**1. Calculate prices server-side**

Retrieve product prices from a trusted database using the product ID. Never rely on client-submitted prices.

**2. Validate purchasing data**

Validate product IDs, quantities, discounts, and other transaction-related inputs on the server.

**3. Recalculate totals during checkout**

The server should independently calculate the final transaction amount rather than trusting cart totals supplied by the client.

**4. Enforce business rules consistently**

Apply server-side validation across the entire purchasing workflow, including cart updates and final order processing.

## 10. Key Learning Points

- Client-side controls are not security boundaries.
- Any value transmitted by the browser can potentially be modified.
- Financial values must be validated and calculated server-side.
- HTTP success responses do not necessarily indicate secure business logic.
- A vulnerability should be confirmed by observing its actual effect on application behavior.
- Testing business logic requires understanding how the application's workflow is intended to operate.

**Main Takeaway:**

Never trust client-controlled values for critical business decisions. The server must independently enforce the application's business rules.
