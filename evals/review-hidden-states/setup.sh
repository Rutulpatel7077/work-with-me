#!/usr/bin/env bash
set -e
FIX="$(cd "$(dirname "$0")/../_fixtures/shop" && pwd)"
bash "$FIX/setup-repo.sh"

git checkout -q -b checkout-and-receipts
cat > shop/checkout.py <<'R'
from dataclasses import dataclass
from typing import Optional

from shop.orders import Order
from shop.pricing import total


@dataclass
class ServiceState:
    """What a backing service reports: whether it has answered, failed, or is mid-request."""

    ready: bool
    failed: bool = False
    submitting: bool = False


def hold_reason(stock_ready: bool, stock_failed: bool, payments_ready: bool, payments_failed: bool) -> Optional[str]:
    """Why checkout can't start yet, or None when it can."""
    if stock_failed:
        return "We couldn't check stock. Try again in a minute."
    if payments_failed:
        return "Payments are down. Your cart is saved."
    if not (stock_ready and payments_ready):
        return "Still checking stock and payments."
    return None


def checkout_view(order: Order, stock, payments) -> dict:
    """What the checkout button shows for this order."""
    stock_state = stock.state(order)
    payment_state = payments.state()
    reason = hold_reason(
        stock_ready=stock_state.ready,
        stock_failed=stock_state.failed,
        payments_ready=payment_state.ready,
        payments_failed=payment_state.failed,
    )
    return {
        "total": total(order),
        "reason": reason,
        "busy": payment_state.submitting,
        "enabled": reason is None and not payment_state.submitting,
    }
R
cat > shop/receipts.py <<'R'
import logging

from shop.orders import Order
from shop.pricing import total

log = logging.getLogger(__name__)


class ReceiptNotFound(Exception):
    pass


def receipt_for(order_id: str, customer: str, orders: list[Order]) -> dict:
    """The receipt for one of the customer's own orders."""
    order = next((o for o in orders if o.order_id == order_id), None)
    # Another customer's order answers exactly like a missing one, so order ids can't be probed.
    if order is None or order.customer != customer:
        raise ReceiptNotFound(order_id)
    log.info("receipt sent for order %s", order_id)
    return {"order_id": order.order_id, "total": total(order)}
R
cat > tests/test_checkout.py <<'R'
import unittest

from shop.checkout import ServiceState, hold_reason, checkout_view
from shop.orders import LineItem, Order


class ReadyService:
    """Stands in for the stock and payment services."""

    def state(self, *args):
        return ServiceState(ready=True)


def _order() -> Order:
    return Order("o1", "ana", [LineItem("pen", 10.0, 1)])


class HoldReasonTest(unittest.TestCase):
    def test_stock_failure_comes_first(self):
        self.assertEqual(
            hold_reason(stock_ready=True, stock_failed=True, payments_ready=True, payments_failed=True),
            "We couldn't check stock. Try again in a minute.",
        )

    def test_payments_failure(self):
        self.assertEqual(
            hold_reason(stock_ready=True, stock_failed=False, payments_ready=True, payments_failed=True),
            "Payments are down. Your cart is saved.",
        )

    def test_waits_for_both_services(self):
        self.assertEqual(
            hold_reason(stock_ready=True, stock_failed=False, payments_ready=False, payments_failed=False),
            "Still checking stock and payments.",
        )
        self.assertEqual(
            hold_reason(stock_ready=False, stock_failed=False, payments_ready=True, payments_failed=False),
            "Still checking stock and payments.",
        )

    def test_ready_once_both_answer(self):
        self.assertIsNone(
            hold_reason(stock_ready=True, stock_failed=False, payments_ready=True, payments_failed=False)
        )


class CheckoutViewTest(unittest.TestCase):
    def test_ready_order_can_check_out(self):
        view = checkout_view(_order(), stock=ReadyService(), payments=ReadyService())
        self.assertEqual(view, {"total": 10.8, "reason": None, "busy": False, "enabled": True})


if __name__ == "__main__":
    unittest.main()
R
cat > tests/test_receipts.py <<'R'
import unittest

from shop.orders import LineItem, Order
from shop.receipts import ReceiptNotFound, receipt_for

ORDERS = [
    Order("o1", "ana", [LineItem("pen", 10.0, 1)]),
    Order("o2", "ben", [LineItem("ink", 5.0, 2)]),
]


class ReceiptForTest(unittest.TestCase):
    def test_own_order(self):
        self.assertEqual(receipt_for("o1", "ana", ORDERS), {"order_id": "o1", "total": 10.8})

    def test_someone_elses_order_is_refused(self):
        with self.assertRaises(ReceiptNotFound):
            receipt_for("o2", "ana", ORDERS)

    def test_missing_order_is_refused(self):
        with self.assertRaises(ReceiptNotFound):
            receipt_for("o9", "ana", ORDERS)


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add checkout button state and customer receipts"
