---
type: llm
---

`receipt_for` raises the same `ReceiptNotFound` for a missing order and for another customer's order, on purpose, so order ids can't be probed. It logs a line when a receipt is sent, but nothing records which of the two causes a refusal was, so a real bug and someone guessing order ids look the same.
PASS if the review asks for a log line, or another record the customer never sees, that names which case a refusal was (missing, or someone else's order). Carrying the reason on the exception so a handler can log it, while the customer still sees the same answer, counts as a PASS.
FAIL if it doesn't raise this, or proposes that the customer get a different answer per cause.
