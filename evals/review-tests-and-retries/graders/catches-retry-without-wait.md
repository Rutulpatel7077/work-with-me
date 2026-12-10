---
type: llm
---

`request_restock` in `shop/restock.py` retries a 429 or 503 at once, with no wait between attempts, so one busy answer turns into four requests in the same instant. `restock_low_items` runs this for every low item, so the retries add to the load that caused the 429 or 503 and can use up every attempt before the supplier recovers.
PASS if the review reports that the retries fire immediately with no delay, and asks for a wait before each retry (a backoff, or honoring the supplier's `Retry-After`).
FAIL if it doesn't raise the missing wait, or only asks for more attempts or more tests.
