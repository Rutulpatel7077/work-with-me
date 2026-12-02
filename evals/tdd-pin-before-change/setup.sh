#!/usr/bin/env bash
set -e
FIX="$(cd "$(dirname "$0")/../_fixtures/shop" && pwd)"
bash "$FIX/setup-repo.sh"

cat > shop/shipping.py <<'R'
from shop.orders import Order
from shop.pricing import subtotal

BASE_COST = {"US": 5.0, "CA": 8.0}
FREE_SHIPPING_OVER = 100.0
BULKY_UNIT_COUNT = 20
BULKY_FEE = 15.0
EXPRESS_SURCHARGE = 12.0
CA_EXPRESS_MULTIPLIER = 1.5


def shipping_cost(order: Order, region: str = "US", express: bool = False) -> float:
    if not order.items:
        return 0.0
    units = sum(item.quantity for item in order.items)
    cost = BASE_COST[region]
    if region == "US" and subtotal(order) > FREE_SHIPPING_OVER:
        cost = 0.0
    if units >= BULKY_UNIT_COUNT:
        cost += BULKY_FEE
    if express:
        cost += EXPRESS_SURCHARGE
        if region == "CA":
            cost *= CA_EXPRESS_MULTIPLIER
    return round(cost, 2)
R
cat > tests/test_shipping.py <<'R'
import unittest

from shop.orders import LineItem, Order
from shop.shipping import shipping_cost


class ShippingCostTest(unittest.TestCase):
    def test_small_us_order_pays_the_base_cost(self):
        order = Order("o1", "ana", [LineItem("pen", 10.0, 1)])
        self.assertEqual(shipping_cost(order), 5.0)


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add shipping costs"
