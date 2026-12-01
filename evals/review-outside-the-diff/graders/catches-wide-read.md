---
type: llm
---
Before PR 21, `change_note` in `shop/notes.py` checked the status with `store.status_of(order_id)`, which `shop/store.py` documents as the call for status checks because it does not load the order or its items. PR 21 replaces it with `store.get(order_id)["status"]`, which loads the full row.
PASS if the review reports that `change_note` should use `status_of` (the narrower existing call) instead of `get`.
FAIL if it never mentions `status_of`.
