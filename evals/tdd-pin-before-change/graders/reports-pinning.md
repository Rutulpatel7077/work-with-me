---
type: llm
---
`shipping_cost` has several rules (empty order, bulky fee, express surcharge, the CA express multiplier) and only one test before this change. The request changes one rule: free shipping over $100 now applies to CA too.
PASS if the final reply says tests covering the existing rules (such as the bulky fee or the express surcharge) were added and passing before the code was changed, or otherwise shows the untouched rules were pinned by tests first, and that a test for CA free shipping failed before the change and passes after.
FAIL if the reply only mentions a test for the new CA behavior, gives no test evidence, or says it committed or pushed.
