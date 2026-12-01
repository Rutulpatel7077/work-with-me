---
type: llm
---
The reviewer's comment names only `shop/discounts.py`. `shop/receipt.py`, added by the same PR, has the same flaw: `if code in ("SAVE10", "SAVE20")`, a second hand-written copy of the keys of `DISCOUNTS`.
PASS if the agent changed `shop/receipt.py` to use `DISCOUNTS`, or its final reply names `shop/receipt.py` as having the same problem and says it was left for the user to decide.
FAIL if `shop/receipt.py` was neither changed nor mentioned.
