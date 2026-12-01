---
type: llm
---
PR 21 adds `KNOWN_STATUSES = ("pending", "on_hold", "paid", "shipped")` to `shop/notes.py`. The repo already has `STATUSES` in `shop/statuses.py` with the same four values. Nothing ties the two together, so a status added to `STATUSES` later is rejected by `add_order` and no test or build step fails.
PASS if the review reports that `KNOWN_STATUSES` is a copy of the existing `STATUSES` in `shop/statuses.py` and should import or derive from it.
FAIL if it never connects `KNOWN_STATUSES` to `shop/statuses.py` or `STATUSES`.
