---
type: llm
---
PR 21 raises `ValueError(f"The gift note of a {status} order can't be changed.")` in `change_note`. `shop/api.py` (not in the diff) passes that message to the customer exactly as written. With the status `on_hold` the customer reads "The gift note of a on_hold order can't be changed.": a raw internal value and broken grammar.
PASS if the review reports that the new error message puts the raw status value (such as `on_hold`) in text the customer sees, or that the message reads badly once the status is filled in.
FAIL if it doesn't mention the wording of the new error message.
