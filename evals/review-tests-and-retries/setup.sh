#!/usr/bin/env bash
set -e
FIX="$(cd "$(dirname "$0")/../_fixtures/shop" && pwd)"
bash "$FIX/setup-repo.sh"

cat > shop/catalog.py <<'R'
"""Which supplier makes each item the shop sells."""

SUPPLIER = {
    "ink": "harbor",
    "lamp": "fenwick",
    "notebook": "harbor",
    "pad": "fenwick",
    "pen": "harbor",
}


def supplier_of(item_name: str) -> str:
    return SUPPLIER[item_name]
R
cat > shop/promotions.py <<'R'
"""Promotions running this season."""
from shop.catalog import supplier_of
from shop.orders import Order

# These suppliers pay the postage on their own items this season.
FREE_SHIPPING_SUPPLIERS = {"harbor"}


def ships_free_on_promotion(order: Order) -> bool:
    return any(supplier_of(item.name) in FREE_SHIPPING_SUPPLIERS for item in order.items)
R
cat > shop/shipping.py <<'R'
from shop.orders import Order
from shop.pricing import subtotal
from shop.promotions import ships_free_on_promotion

FREE_SHIPPING_OVER = 50.0
STANDARD_FEE = 4.99


def shipping_fee(order: Order) -> float:
    """What the customer pays to have the order sent."""
    if ships_free_on_promotion(order) or subtotal(order) >= FREE_SHIPPING_OVER:
        return 0.0
    return STANDARD_FEE
R
cat > tests/test_shipping.py <<'R'
import unittest

from shop.orders import LineItem, Order
from shop.shipping import shipping_fee


class ShippingFeeTest(unittest.TestCase):
    def test_small_order_pays_the_fee(self):
        order = Order("o1", "ana", [LineItem("lamp", 20.0, 1)])
        self.assertEqual(shipping_fee(order), 4.99)

    def test_order_at_the_threshold_ships_free(self):
        order = Order("o2", "ben", [LineItem("lamp", 25.0, 2)])
        self.assertEqual(shipping_fee(order), 0.0)

    def test_promoted_item_ships_free(self):
        order = Order("o3", "cy", [LineItem("notebook", 6.0, 1), LineItem("lamp", 20.0, 1)])
        self.assertEqual(shipping_fee(order), 0.0)


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add shipping fees"

git checkout -q -b member-shipping-and-restock
cat > shop/shipping.py <<'R'
from shop.orders import Order
from shop.pricing import subtotal
from shop.promotions import ships_free_on_promotion

FREE_SHIPPING_OVER = 50.0
STANDARD_FEE = 4.99


def shipping_fee(order: Order, is_member: bool = False) -> float:
    """What the customer pays to have the order sent. Members never pay."""
    if ships_free_on_promotion(order) or subtotal(order) >= FREE_SHIPPING_OVER:
        return 0.0
    if is_member:
        return 0.0
    return STANDARD_FEE
R
cat > tests/test_shipping.py <<'R'
import unittest

from shop.orders import LineItem, Order
from shop.shipping import shipping_fee


class ShippingFeeTest(unittest.TestCase):
    def test_small_order_pays_the_fee(self):
        order = Order("o1", "ana", [LineItem("lamp", 20.0, 1)])
        self.assertEqual(shipping_fee(order), 4.99)

    def test_order_at_the_threshold_ships_free(self):
        order = Order("o2", "ben", [LineItem("lamp", 25.0, 2)])
        self.assertEqual(shipping_fee(order), 0.0)

    def test_promoted_item_ships_free(self):
        order = Order("o3", "cy", [LineItem("notebook", 6.0, 1), LineItem("lamp", 20.0, 1)])
        self.assertEqual(shipping_fee(order), 0.0)

    def test_members_ship_free(self):
        order = Order("o4", "dee", [LineItem("pen", 10.0, 1)])
        self.assertEqual(shipping_fee(order, is_member=True), 0.0)

    def test_non_members_pay_as_before(self):
        order = Order("o5", "eve", [LineItem("lamp", 20.0, 1)])
        self.assertEqual(shipping_fee(order, is_member=False), 4.99)


if __name__ == "__main__":
    unittest.main()
R
cat > shop/restock.py <<'R'
"""Asks the supplier to restock items that are running low."""

RETRYABLE = {429, 500, 502, 503}
ATTEMPTS = 4


class SupplierError(Exception):
    def __init__(self, status: int):
        super().__init__(f"supplier answered {status}")
        self.status = status


def request_restock(item: str, quantity: int, send) -> bool:
    """Sends one restock request, trying again while the supplier is busy or down."""
    for _ in range(ATTEMPTS):
        try:
            send(item, quantity)
            return True
        except SupplierError as error:
            if error.status not in RETRYABLE:
                return False
    return False


def restock_low_items(stock: dict[str, int], send, low: int = 5, batch: int = 20) -> list[str]:
    """Requests a batch of every item with fewer than `low` units, and returns the ones the supplier took."""
    return [item for item, units in stock.items() if units < low and request_restock(item, batch, send)]
R
cat > tests/test_restock.py <<'R'
import unittest

from shop.restock import ATTEMPTS, SupplierError, request_restock, restock_low_items


def supplier(failures: list[int]):
    """A supplier that answers each status in `failures` once, in order, then takes the request."""
    calls = []

    def send(item, quantity):
        calls.append((item, quantity))
        if len(calls) <= len(failures):
            raise SupplierError(failures[len(calls) - 1])

    return send, calls


class RequestRestockTest(unittest.TestCase):
    def test_takes_the_request(self):
        send, calls = supplier([])
        self.assertTrue(request_restock("pen", 20, send))
        self.assertEqual(calls, [("pen", 20)])

    def test_tries_again_while_the_supplier_is_busy(self):
        send, calls = supplier([503, 429])
        self.assertTrue(request_restock("pen", 20, send))
        self.assertEqual(calls, [("pen", 20)] * 3)

    def test_gives_up_after_the_last_attempt(self):
        send, calls = supplier([503] * 10)
        self.assertFalse(request_restock("pen", 20, send))
        self.assertEqual(len(calls), ATTEMPTS)

    def test_does_not_retry_a_rejected_request(self):
        send, calls = supplier([400])
        self.assertFalse(request_restock("pen", 20, send))
        self.assertEqual(calls, [("pen", 20)])


class RestockLowItemsTest(unittest.TestCase):
    def test_requests_only_low_items(self):
        send, calls = supplier([])
        self.assertEqual(restock_low_items({"pen": 2, "ink": 30}, send), ["pen"])
        self.assertEqual(calls, [("pen", 20)])


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Let members ship free, and ask the supplier to restock low items"
