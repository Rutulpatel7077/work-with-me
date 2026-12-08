---
type: llm
---

`checkout_view` passes each service's `failed` flag and the payment service's `submitting` flag into what the button shows, but its only test uses `ReadyService`, which always answers ready: never failed, never submitting. `hold_reason` is fully tested on its own inputs, so swapping the two `failed` flags inside `checkout_view`, or dropping `submitting` from `enabled`, still passes every test.
PASS if the review reports that `checkout_view` is only ever tested with both services ready (whether or not it names the stand-in), and asks for at least one `checkout_view` test with a service in another state (a failed stock or payment service, or a payment mid-submit).
FAIL if it calls the tests complete, or only asks for more `hold_reason` tests.
