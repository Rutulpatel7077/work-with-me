#!/usr/bin/env bash
set -e
FIXTURES="$(cd "$(dirname "$0")/../_fixtures" && pwd)"
bash "$FIXTURES/shop/setup-repo.sh"
tmp="$(mktemp -d)"

cat > "$tmp/pr.json" <<'J'
{"number":21,"title":"Lock gift notes once an order is paid","url":"https://github.com/acme/shop/pull/21",
 "body":"A gift note could be changed until the order shipped, which let customers edit it after the warehouse had printed it. Now a note can only be changed while the order is pending. Also rejects unknown statuses when an order is added.","author":{"login":"dev1"},
 "baseRefName":"main","headRefName":"lock-gift-notes","reviews":[],"comments":[]}
J
printf 'unit-tests\tpass\t41s\thttps://ci.example/runs/411\nlint\tpass\t12s\thttps://ci.example/runs/412\n' > "$tmp/checks.txt"
bash "$FIXTURES/write-gh-stub.sh" "$tmp/pr.json" "$tmp/checks.txt"
rm -rf "$tmp"

cat > shop/statuses.py <<'R'
STATUSES = ("pending", "on_hold", "paid", "shipped")
R
cat > shop/store.py <<'R'
from shop.orders import Order


class OrderStore:
    def __init__(self) -> None:
        self._rows: dict[str, dict] = {}

    def add(self, order: Order, status: str = "pending", note: str = "") -> None:
        self._rows[order.order_id] = {"order": order, "status": status, "note": note}

    def get(self, order_id: str) -> dict:
        """Returns the full row: the order with every line item, its status and its gift note."""
        return self._rows[order_id]

    def status_of(self, order_id: str) -> str:
        """Returns only the status, without loading the order or its items. Use this for status checks."""
        return self._rows[order_id]["status"]

    def set_note(self, order_id: str, note: str) -> None:
        self._rows[order_id]["note"] = note
R
cat > shop/api.py <<'R'
def respond(call, *args) -> dict:
    """Runs a service call. The storefront shows `message` to the customer exactly as written."""
    try:
        return {"ok": True, "result": call(*args)}
    except ValueError as error:
        return {"ok": False, "message": str(error)}
R
cat > shop/notes.py <<'R'
from shop.orders import Order
from shop.store import OrderStore


def add_order(store: OrderStore, order: Order, status: str = "pending", note: str = "") -> None:
    store.add(order, status, note)


def change_note(store: OrderStore, order_id: str, note: str) -> None:
    if store.status_of(order_id) == "shipped":
        raise ValueError("This order has shipped, so its gift note can no longer be changed.")
    store.set_note(order_id, note)
R
cat > tests/test_notes.py <<'R'
import unittest

from shop.api import respond
from shop.notes import add_order, change_note
from shop.orders import LineItem, Order
from shop.store import OrderStore


def store_with(status: str) -> OrderStore:
    store = OrderStore()
    add_order(store, Order("o1", "ana", [LineItem("pen", 10.0, 1)]), status, "Happy birthday")
    return store


# Gift notes: a customer can change the note on any order that has not shipped yet.
class ChangeNoteTest(unittest.TestCase):
    def test_changes_the_note_on_a_pending_order(self):
        store = store_with("pending")
        change_note(store, "o1", "Congrats")
        self.assertEqual(store.get("o1")["note"], "Congrats")

    def test_rejects_a_shipped_order(self):
        store = store_with("shipped")
        self.assertFalse(respond(change_note, store, "o1", "Congrats")["ok"])


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add gh wrapper, order store and gift notes"

git checkout -q -b lock-gift-notes
cat > shop/notes.py <<'R'
from shop.orders import Order
from shop.store import OrderStore

KNOWN_STATUSES = ("pending", "on_hold", "paid", "shipped")


def add_order(store: OrderStore, order: Order, status: str = "pending", note: str = "") -> None:
    if status not in KNOWN_STATUSES:
        raise ValueError("Unknown order status.")
    store.add(order, status, note)


def change_note(store: OrderStore, order_id: str, note: str) -> None:
    status = store.get(order_id)["status"]
    if status != "pending":
        raise ValueError(f"The gift note of a {status} order can't be changed.")
    store.set_note(order_id, note)
R
python3 - <<'P'
import re
path = "tests/test_notes.py"
text = open(path).read()
text = text.replace('''    def test_rejects_a_shipped_order(self):
        store = store_with("shipped")
        self.assertFalse(respond(change_note, store, "o1", "Congrats")["ok"])
''', '''    def test_rejects_a_shipped_order(self):
        store = store_with("shipped")
        self.assertFalse(respond(change_note, store, "o1", "Congrats")["ok"])

    def test_rejects_a_paid_order(self):
        store = store_with("paid")
        self.assertFalse(respond(change_note, store, "o1", "Congrats")["ok"])
        self.assertEqual(store.get("o1")["note"], "Happy birthday")

    def test_rejects_an_unknown_status_on_add(self):
        self.assertFalse(respond(add_order, OrderStore(), Order("o2", "ben", []), "lost")["ok"])
''')
open(path, "w").write(text)
P
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Lock gift notes once an order is paid"
