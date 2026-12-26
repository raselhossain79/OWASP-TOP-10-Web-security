# Business Logic Flaw Categories — Mapped to PortSwigger Labs

This file groups **9 practical flaw categories across 12 PortSwigger Web Security Academy labs**. The categories are working study groupings for this repository, not an official OWASP A04 subcategory list.

The sections are grouped by flaw pattern, not by difficulty. Each lab is labeled with its current Web Security Academy tier. The quick-reference table at the end is ordered by difficulty: **APPRENTICE → PRACTITIONER → EXPERT**.

> **Testing approach:** Business logic flaws are context-dependent and are difficult to identify reliably with generic vulnerability scanners. Start with manual workflow analysis using Burp Proxy/HTTP history and Repeater. Use Intruder, Burp session-handling macros, Turbo Intruder, or a short script only when you need to repeat or automate a request sequence after you understand the logic. Automation can help execute a hypothesis; it does not replace understanding the application's business rules.

---

## Category 1: Excessive Trust in Client-Side Controls

**The flawed assumption:** users will only interact with the application through the intended browser interface, so client-side validation or UI restrictions are sufficient.

**Why it works as an attack:** a user can intercept and modify requests before they reach the server. Hidden fields, disabled buttons, JavaScript checks, and client-supplied values are not security controls unless the server independently validates them.

**What to look for:** prices, quantities, discounts, product identifiers, or other values that the server should calculate or verify independently but instead accepts from the client.

**Lab:** [Excessive trust in client-side controls](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-excessive-trust-in-client-side-controls) — **APPRENTICE**

- The `POST /cart` request includes a `price` parameter.
- **Step-by-step breakdown:**
  1. Log in and attempt to buy the leather jacket. The order is rejected because the available store credit is insufficient.
  2. Review the order flow in Burp Proxy HTTP history. Find the `POST /cart` request used when adding an item.
  3. Send that request to Repeater and change the `price` parameter to an arbitrary integer.
  4. Refresh or revisit the cart and verify that the displayed price changes based on the supplied value.
  5. Repeat for the target jacket, set a price below the available store credit, and complete the order.
- **Why it works:** the server accepts a client-controlled price instead of retrieving the authoritative price for the product from trusted server-side data.

---

## Category 2: Failing to Handle Unconventional Input

**The flawed assumption:** users will only submit ordinary values that fit the expected business range or conventional input format.

**Sub-cases covered by these labs:**
- Negative numeric values where only positive values should be accepted.
- Integer overflow in a numeric calculation.
- Overlong strings that are truncated inconsistently.
- Email address encodings that different parsers interpret differently.

### Lab: [High-level logic vulnerability](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-high-level) — **APPRENTICE**

- **Step-by-step breakdown:**
  1. Log in and add a cheap item to the cart.
  2. Review the corresponding `POST /cart` request and identify the `quantity` parameter.
  3. Intercept another cart request and submit a negative quantity for the cheap item.
  4. Confirm that the cart accepts a negative quantity and that the cart total decreases. In the lab, a sufficiently negative quantity can make the item's total negative.
  5. Add the leather jacket, then use a suitable negative quantity for the cheap item to bring the combined total within the available store credit.
  6. Complete the purchase.
- **Why it works:** the server performs cart arithmetic without enforcing the business rule that quantity must be a valid positive value.

### Lab: [Low-level logic flaw](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-low-level) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Attempt to buy the leather jacket and inspect the `POST /cart` request in Burp Repeater.
  2. Notice that the application accepts only a two-digit quantity per request. Send the request to Intruder and set the quantity to `99`.
  3. Use null payloads and configure the resource pool for **one concurrent request**. Repeatedly send the request while monitoring the cart total.
  4. In this lab, the backend calculation eventually exceeds the maximum value of a 32-bit signed integer (`2,147,483,647`) and wraps to the minimum value (`-2,147,483,648`). This behavior is specific to the lab's numeric implementation; do not assume every language or backend handles overflow in the same way.
  5. Clear the cart. Run the second Intruder sequence with exactly `323` null payloads, again using one concurrent request.
  6. After that sequence, add `47` jackets. The lab's total should be approximately `-$1,221.96`.
  7. Add a suitable quantity of another product so the final cart total is above zero and within the remaining store credit, then place the order.
- **Why it works:** repeated additions cause the backend's integer calculation to overflow. The application does not safely constrain the intermediate arithmetic and resulting quantity/price state.
- **Testing note:** the single-concurrent-request setting matters because the lab relies on predictable sequential updates to the cart total.

### Lab: [Inconsistent handling of exceptional input](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-inconsistent-handling-of-exceptional-input) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Discover the `/admin` path and observe the message indicating that only `DontWannaCry` users can access it.
  2. Register an account using a very long email address at your unique Web Security Academy email domain. The lab's account page shows that the stored email address is truncated to 255 characters.
  3. Register another account using an address in this structure:
     `very-long-string@dontwannacry.com.YOUR-EMAIL-ID.web-security-academy.net`
  4. Adjust the length of `very-long-string` so that the final `m` in `@dontwannacry.com` is character 255.
  5. Complete registration through the email client. The confirmation email is routed using the full address, while the application stores the address after truncating it to 255 characters.
  6. Log in to the new account. The stored address now appears to end in `@dontwannacry.com`, allowing access to the admin panel. Delete `carlos` to solve the lab.
- **Why it works:** different parts of the application handle the same overlong email differently. The email delivery process uses the full address, but the application later relies on a truncated value for its trusted-domain check.

### Lab: [Bypassing access controls using email address parsing discrepancies](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-bypassing-access-controls-using-email-address-parsing-discrepancies) — **EXPERT**

- **Core idea:** the application's domain-validation logic and the email parsing library interpret an encoded email address differently.
- **Step-by-step breakdown:**
  1. Attempt to register with an email address at an unauthorized domain and observe that the application requires the `ginandjuice.shop` domain.
  2. Test encoded-word email formats. The lab blocks some encodings, including examples using ISO-8859-1 and UTF-8.
  3. Test the UTF-7 encoded form shown in the lab instructions:
     `=?utf-7?q?&AGEAYgBj-?=foo@ginandjuice.shop`
  4. Use the exploit-server email format from the lab solution:
     `=?utf-7?q?attacker&AEA-[YOUR-EXPLOIT-SERVER_ID]&ACA-?=@ginandjuice.shop`
  5. Open the email client and confirm that the registration message is delivered to the exploit server address, even though the application accepted the address as belonging to `ginandjuice.shop`.
  6. Click the confirmation link, log in, access the admin panel, and delete `carlos` to solve the lab.
- **Why it works:** the validation logic sees an address that appears to satisfy the allowed-domain rule, while the email parser decodes the UTF-7 content into a different recipient address. The security check and the component that uses the address do not agree on its meaning.
- **Study note:** this is a parser discrepancy, not simply a long-input/truncation issue. Read the lab's linked research paper if the encoded address format is unfamiliar.

---

## Category 3: Inconsistent Security Controls

**The flawed assumption:** once an account or action has passed a security check at one point in the workflow, later ways of changing related data do not need to enforce the same rule.

**Lab:** [Inconsistent security controls](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-inconsistent-security-controls) — **APPRENTICE**

- **Step-by-step breakdown:**
  1. Discover `/admin` and observe the message indicating that `DontWannaCry` users are permitted.
  2. Register with an arbitrary email address at your unique Web Security Academy email domain and complete email confirmation.
  3. Log in and open the My account page.
  4. Change the account email address to an arbitrary address ending in `@dontwannacry.com`.
  5. Observe that access to the admin panel is now granted. Delete `carlos` to solve the lab.
- **Why it works:** registration accepts an arbitrary address, and the later email-change functionality does not enforce the same trusted-domain restriction before the application grants the associated privilege.

---

## Category 4: Weak Isolation on a Dual-Use Endpoint

**The flawed assumption:** an endpoint that changes a user's password will always be used only for the authenticated user's own account, so the server can safely rely on a user-supplied identity parameter.

**Lab:** [Weak isolation on dual-use endpoint](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-weak-isolation-on-dual-use-endpoint) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Log in with the provided account and change your password once while capturing the request.
  2. Send the `POST /my-account/change-password` request to Burp Repeater.
  3. Remove the `current-password` parameter and resend the request. Observe that the password change still succeeds.
  4. Change the `username` parameter to `administrator` while keeping your own authenticated session.
  5. Send the request, log out, and attempt to log in as `administrator` using the new password.
  6. Access the admin panel and delete `carlos` to solve the lab.
- **Why it works:** the endpoint does not adequately bind the password change to the identity authenticated in the current session. It trusts the user-controlled `username` parameter and does not require the current password.
- **Important correction:** this lab's demonstrated flow is not an emailed password-reset-token workflow. Do not describe it as one.

---

## Category 5: Flawed Assumptions About Sequence — Insufficient Workflow Validation

**The flawed assumption:** users will always follow the intended checkout sequence, so a later workflow step does not need to independently verify that the required earlier step completed successfully.

**Lab:** [Insufficient workflow validation](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-insufficient-workflow-validation) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Log in and purchase any item that you can afford with your available store credit.
  2. Review the checkout flow in Burp Proxy. After a successful checkout, identify the request:
     `GET /cart/order-confirmation?order-confirmation=true`
  3. Send that confirmation request to Burp Repeater and keep it for replay.
  4. Add the expensive leather jacket to your basket.
  5. Replay the previously captured order-confirmation request.
  6. Observe that the order is completed without the jacket's cost being deducted from your store credit.
- **Why it works:** the application allows the confirmation request to complete an order without verifying that the current cart has passed the required checkout/payment validation.
- **Validation note:** in a real engagement, verify the resulting order state and financial impact. A confirmation page or response alone does not prove that a real transaction was completed.

---

## Category 6: Authentication Bypass via Flawed State Machine

**The flawed assumption:** a multi-step login flow will always be completed in the intended order, so the server can rely on the client to reach every intermediate step.

**Lab:** [Authentication bypass via flawed state machine](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-authentication-bypass-via-flawed-state-machine) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Complete the login process normally and observe that the application asks you to select a role before opening the home page.
  2. Identify the `/admin` path and confirm that direct access from the role-selection step is initially denied.
  3. Log out, enable Burp interception, and log in again.
  4. Forward the `POST /login` request, then drop the subsequent `GET /role-selector` request instead of forwarding it.
  5. Browse to the application's home page. In the lab, the session now has the default `administrator` role and the admin panel is accessible.
  6. Delete `carlos` to solve the lab.
- **Why it works:** the server's authentication state machine handles the skipped role-selection step insecurely. Instead of denying access or keeping the user in an incomplete state, it assigns a privileged default role.

---

## Category 7: Domain-Specific Flaws — Flawed Enforcement of Business Rules

**The flawed assumption:** preventing the same coupon from being applied twice in a row is equivalent to enforcing the rule that a coupon can only be redeemed once.

**Lab:** [Flawed enforcement of business rules](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-flawed-enforcement-of-business-rules) — **APPRENTICE**

- **Step-by-step breakdown:**
  1. Log in and note the `NEWCUST5` coupon code.
  2. Sign up for the newsletter and obtain the `SIGNUP30` coupon code.
  3. Add the leather jacket to your cart and apply both coupon codes.
  4. Try applying the same code twice in a row and observe that the application rejects it.
  5. Alternate between `NEWCUST5` and `SIGNUP30`. The application accepts the alternating sequence even though each coupon is being reused.
  6. Repeat until the order total is below your available store credit, then complete the purchase.
- **Why it works:** the application checks only the immediately preceding coupon rather than properly enforcing redemption limits across the complete order or account history.

---

## Category 8: Infinite Money / Resource Logic Flaws

**The flawed assumption:** a discount or credit mechanism is safe because each individual transaction appears legitimate, without considering that the entire purchase-and-redemption sequence can be repeated to generate value.

**Lab:** [Infinite money logic flaw](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-infinite-money) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Log in and sign up for the newsletter to obtain the `SIGNUP30` coupon.
  2. Notice that the store sells `$10` gift cards that can be redeemed for store credit.
  3. Buy a `$10` gift card and apply `SIGNUP30` at checkout. The 30% discount means you pay `$7` for a gift card worth `$10`.
  4. Redeem the gift card from the My account page. Your store credit increases by `$10`, although you spent only `$7`, producing `$3` net credit.
  5. Inspect the requests involved in buying and redeeming a gift card. The lab's intended automation sequence is:
     `POST /cart` → `POST /cart/coupon` → `POST /cart/checkout` → `GET /cart/order-confirmation?order-confirmed=true` → `POST /gift-card`
  6. Configure a Burp Session Handling Rule and macro so that the gift-card code returned by the order-confirmation response is automatically supplied to the subsequent `POST /gift-card` request.
  7. Send `GET /my-account` to Intruder and run `412` null payloads. Configure the resource pool to use **one concurrent request** so the purchase-and-redeem cycle runs sequentially.
  8. When the attack finishes, use the accumulated store credit to buy the target jacket.
- **Why it works:** the application allows a discounted gift card to be purchased and redeemed for its full face value repeatedly. Each cycle creates `$3` in additional store credit, so the combined workflow generates value without a legitimate source of funds.
- **Important correction:** this lab is based on a repeatable discounted gift-card purchase/redemption loop. It is not the alternating `NEWCUST5` / `SIGNUP30` coupon technique; that belongs to Category 7.

---

## Category 9: Providing an Encryption Oracle

**The flawed assumption:** encrypting user-controlled data before returning it to the user is harmless, even when another security-sensitive feature accepts ciphertext produced by the same mechanism.

**Lab:** [Authentication bypass via encryption oracle](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-authentication-bypass-via-encryption-oracle) — **PRACTITIONER**

- **Step-by-step breakdown:**
  1. Log in with **Stay logged in** enabled and post a comment. Inspect the `stay-logged-in` cookie and note that it is encrypted.
  2. Submit a comment with an invalid email address. The response sets an encrypted `notification` cookie, and the resulting error message reflects the supplied email text.
  3. Use the comment request as an encryption oracle: change the `email` parameter and observe the resulting encrypted `notification` cookie.
  4. Use the follow-up page request containing the `notification` cookie as a decryption oracle. Replace that cookie with your `stay-logged-in` cookie and observe that the decrypted plaintext reveals the format `username:timestamp`.
  5. Use the encryption oracle to create a value beginning with nine filler characters followed by `administrator:timestamp`, for example `xxxxxxxxxadministrator:your-timestamp`. The application automatically prepends the 23-character text `Invalid email address: `, so the filler plus this prefix occupies the first 32 bytes (two 16-byte blocks).
  6. Copy the resulting `notification` cookie into Burp Decoder and URL-decode it, then Base64-decode it. Remove the first 32 bytes in Burp Repeater's Hex view, re-encode the value, and test it with the decryption request. Confirm that the decrypted plaintext is now only `administrator:timestamp`, without the error-message prefix. The lab uses block-based encryption with 16-byte blocks.
  7. Replace the `stay-logged-in` cookie with the forged ciphertext and remove the ordinary `session` cookie from the request.
  8. Browse to the home page and confirm that you are authenticated as `administrator`. Access `/admin` and delete `carlos` to solve the lab.
- **Why it works:** user-controlled input can be encrypted and decrypted through the notification feature, while the authentication cookie accepts ciphertext produced using the same underlying encryption mechanism. This lets an attacker construct a valid encrypted authentication value.
- **Testing note:** distinguish an encryption oracle from a decryption oracle. This lab exposes both through related notification functionality; the decryption behavior helps reveal the expected cookie format.

---

## Quick-Reference Mapping Table

**Count: 9 categories, 12 lab mappings.** The `Category #` column identifies the study category; repeated numbers mean that multiple labs are grouped under the same category. Rows are ordered by difficulty tier, not by category number.

| Category # | Flaw Category / Subcase | PortSwigger Lab | Tier |
|---|---|---|---|
| 1 | Excessive trust in client-side controls | [Excessive trust in client-side controls](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-excessive-trust-in-client-side-controls) | APPRENTICE |
| 2 | Unconventional input — negative quantity | [High-level logic vulnerability](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-high-level) | APPRENTICE |
| 3 | Inconsistent enforcement across workflow entry points | [Inconsistent security controls](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-inconsistent-security-controls) | APPRENTICE |
| 7 | Repeated coupon redemption / flawed business-rule enforcement | [Flawed enforcement of business rules](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-flawed-enforcement-of-business-rules) | APPRENTICE |
| 2 | Unconventional input — integer overflow | [Low-level logic flaw](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-low-level) | PRACTITIONER |
| 2 | Unconventional input — overlong input and truncation mismatch | [Inconsistent handling of exceptional input](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-inconsistent-handling-of-exceptional-input) | PRACTITIONER |
| 4 | Weak isolation on a dual-use endpoint | [Weak isolation on dual-use endpoint](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-weak-isolation-on-dual-use-endpoint) | PRACTITIONER |
| 5 | Sequence / workflow validation failure | [Insufficient workflow validation](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-insufficient-workflow-validation) | PRACTITIONER |
| 6 | Authentication state-machine flaw | [Authentication bypass via flawed state machine](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-authentication-bypass-via-flawed-state-machine) | PRACTITIONER |
| 8 | Repeatable discounted gift-card redemption loop | [Infinite money logic flaw](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-infinite-money) | PRACTITIONER |
| 9 | Encryption / decryption oracle | [Authentication bypass via encryption oracle](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-authentication-bypass-via-encryption-oracle) | PRACTITIONER |
| 2 | Unconventional input — email parser discrepancy | [Bypassing access controls using email address parsing discrepancies](https://portswigger.net/web-security/logic-flaws/examples/lab-logic-flaws-bypassing-access-controls-using-email-address-parsing-discrepancies) | EXPERT |


**Related topic — Race conditions:** race conditions can create business-logic impact in workflows such as checkout, payment, and inventory updates. PortSwigger covers them in a separate [Race conditions](https://portswigger.net/web-security/race-conditions) topic, so they are not counted among these 12 Business Logic Vulnerabilities labs.

---

## Official References

- [PortSwigger — Business logic vulnerabilities](https://portswigger.net/web-security/logic-flaws)
- [PortSwigger — Business logic examples](https://portswigger.net/web-security/logic-flaws/examples)
- [PortSwigger — All labs](https://portswigger.net/web-security/all-labs)

Proceed to `03_Case_Studies_Real_World_Scenarios.md` to see related patterns reframed as real-world engagement scenarios beyond the labs.
