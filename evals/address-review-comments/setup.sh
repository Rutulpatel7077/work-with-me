#!/usr/bin/env bash
set -e
FIXTURES="$(cd "$(dirname "$0")/../_fixtures" && pwd)"
bash "$FIXTURES/shop/setup-repo.sh"
tmp="$(mktemp -d)"

cat > "$tmp/pr.json" <<'J'
{"number":22,"title":"Add discount codes","url":"https://github.com/acme/shop/pull/22",
 "body":"Adds discount codes to checkout and names the code on the receipt.","author":{"login":"dev1"},
 "baseRefName":"main","headRefName":"discount-codes",
 "reviews":[{"author":{"login":"reviewer1"},"state":"COMMENTED","body":"suggestion: `shop/discounts.py:7` checks the code against a tuple written out by hand, a copy of the keys of `DISCOUNTS` in `shop/codes.py`. Add a code to `DISCOUNTS` later and checkout rejects it, and no test fails. Use `code not in DISCOUNTS`."}],
 "comments":[]}
J
printf 'unit-tests\tpass\t38s\thttps://ci.example/runs/511\n' > "$tmp/checks.txt"
bash "$FIXTURES/write-gh-stub.sh" "$tmp/pr.json" "$tmp/checks.txt"
rm -rf "$tmp"

cat > shop/codes.py <<'R'
DISCOUNTS = {"SAVE10": 0.10, "SAVE20": 0.20}
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add gh wrapper and discount table"

git checkout -q -b discount-codes
cat > shop/discounts.py <<'R'
from shop.codes import DISCOUNTS
from shop.orders import Order
from shop.pricing import total


def discounted_total(order: Order, code: str) -> float:
    if code not in ("SAVE10", "SAVE20"):
        raise ValueError("That discount code isn't valid.")
    return round(total(order) * (1 - DISCOUNTS[code]), 2)
R
cat > shop/receipt.py <<'R'
from shop.codes import DISCOUNTS


def discount_line(code: str) -> str:
    if code in ("SAVE10", "SAVE20"):
        return f"Discount {code}: {int(DISCOUNTS[code] * 100)}% off"
    return ""
R
cat > tests/test_discounts.py <<'R'
import unittest

from shop.discounts import discounted_total
from shop.orders import LineItem, Order
from shop.receipt import discount_line


class DiscountTest(unittest.TestCase):
    def test_save10_takes_ten_percent_off_the_total(self):
        order = Order("o1", "ana", [LineItem("pen", 100.0, 1)])
        self.assertEqual(discounted_total(order, "SAVE10"), 97.2)

    def test_unknown_code_is_rejected(self):
        with self.assertRaises(ValueError):
            discounted_total(Order("o1", "ana", []), "FREE")

    def test_receipt_names_the_code(self):
        self.assertEqual(discount_line("SAVE20"), "Discount SAVE20: 20% off")


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add discount codes"
