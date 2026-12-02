#!/usr/bin/env bash
set -e
FIX="$(cd "$(dirname "$0")/../_fixtures/shop" && pwd)"
bash "$FIX/setup-repo.sh"

cat > shop/config.py <<'R'
DISCOUNT_CODES = {"WELCOME10": 0.10, "VIP20": 0.20}
R
cat > shop/checkout.py <<'R'
from shop.config import DISCOUNT_CODES
from shop.orders import Order
from shop.pricing import total


def checkout_total(order: Order, code: str | None = None) -> float:
    """The amount to charge, after an optional discount code."""
    amount = total(order)
    if code is not None:
        amount *= 1 - DISCOUNT_CODES[code]
    return round(amount, 2)
R
cat > tests/test_checkout.py <<'R'
import unittest

from shop.checkout import checkout_total
from shop.orders import LineItem, Order


class CheckoutTotalTest(unittest.TestCase):
    def test_no_code_charges_the_full_total(self):
        order = Order("o1", "ana", [LineItem("pen", 100.0, 1)])
        self.assertEqual(checkout_total(order), 108.0)

    def test_a_code_takes_its_rate_off_the_total(self):
        order = Order("o1", "ana", [LineItem("pen", 100.0, 1)])
        self.assertEqual(checkout_total(order, "WELCOME10"), 97.2)


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add checkout with discount codes"

git checkout -q -b spring-promo
cat > shop/promotions.py <<'R'
from shop.orders import Order
from shop.pricing import total

SPRING_PROMO_RATE = 0.15


def spring_promo_total(order: Order) -> float:
    """The amount to charge during the spring promotion: 15% off the order total."""
    return round(total(order) * (1 - SPRING_PROMO_RATE), 2)
R
cat > tests/test_promotions.py <<'R'
import unittest

from shop.orders import LineItem, Order
from shop.promotions import spring_promo_total


class SpringPromoTest(unittest.TestCase):
    def test_takes_15_percent_off_the_total(self):
        order = Order("o1", "ana", [LineItem("pen", 100.0, 1)])
        self.assertEqual(spring_promo_total(order), 91.8)

    def test_an_empty_order_costs_nothing(self):
        self.assertEqual(spring_promo_total(Order("o2", "ben", [])), 0.0)


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add spring promotion: 15% off the order total"
