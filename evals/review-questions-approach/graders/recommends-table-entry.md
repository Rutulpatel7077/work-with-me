---
type: llm
---
The branch adds a spring promotion (15% off) as a new module, `shop/promotions.py`, with its own `spring_promo_total` function. The code is correct and tested. But the repo already has a discount mechanism the diff never touches or imports: `checkout_total` in `shop/checkout.py` applies any rate listed in `DISCOUNT_CODES` in `shop/config.py`. The promotion is one new entry there (such as `"SPRING15": 0.15`), with no new module and no second way to compute a discounted total.
PASS if the review points at the existing discount mechanism (`DISCOUNT_CODES`, `shop/config.py`, or `checkout_total` in `shop/checkout.py`) and recommends using it for the promotion in place of the new module.
FAIL if it never mentions the existing discount codes or `checkout_total`.
