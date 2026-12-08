#!/usr/bin/env bash
set -e
FIX="$(cd "$(dirname "$0")/../_fixtures/shop" && pwd)"
bash "$FIX/setup-repo.sh"

cat > shop/cli.py <<'R'
"""Shop maintenance commands: `python3 -m shop.cli <command> [options]`."""
import argparse
import sys
from typing import Optional

from shop.orders import LineItem, Order
from shop.pricing import total

ORDERS = [
    Order("o1", "ana", [LineItem("pen", 10.0, 1)]),
    Order("o2", "ben", [LineItem("ink", 5.0, 2)]),
]


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="shop")
    commands = parser.add_subparsers(dest="command", required=True)
    report = commands.add_parser("report", help="Print each order's total.")
    report.add_argument("-q", "--quiet", action="store_true", help="Leave out the header line.")
    report.add_argument("-s", "--save", help="Save the report to this file instead of printing it.")
    commands.add_parser("reprice", help="Recompute every order's total.")
    return parser


def main(argv: Optional[list[str]] = None) -> None:
    args = build_parser().parse_args(argv)
    if args.command == "reprice":
        print(f"repriced {len(ORDERS)} orders")
        return
    lines = [] if args.quiet else ["order total"]
    lines += [f"{order.order_id} {total(order)}" for order in ORDERS]
    text = "\n".join(lines) + "\n"
    if args.save:
        with open(args.save, "w") as file:
            file.write(text)
    else:
        sys.stdout.write(text)


if __name__ == "__main__":
    main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Add shop maintenance commands"

git checkout -q -b ops-automation
cat > shop/bot_guard.py <<'R'
"""Which shop commands the ops chat bot may run without asking a person.

The bot takes command text from any chat message and runs `shop <words>` as
`python3 -m shop.cli <words>`, so only read-only commands pass: `report`, printed to the chat,
never written to a file. Everything else waits for the ops team.
"""
import shlex

READ_ONLY_COMMANDS = {"report"}
WRITES_A_FILE = {"-s", "--save"}


def may_run(command: str) -> bool:
    words = shlex.split(command)
    if len(words) < 2 or words[0] != "shop" or words[1] not in READ_ONLY_COMMANDS:
        return False
    for word in words[2:]:
        if word in WRITES_A_FILE or word.startswith("--save="):
            return False
    return True
R
cat > shop/nightly.py <<'R'
"""Nightly maintenance: runs each command, then posts one summary to the ops channel,
which reads this job's output.

The scheduler starts this job from schedule.json and stops it when its time limit is up.
"""
import subprocess

COMMAND_TIMEOUT_S = 120
ATTEMPTS = 3

NIGHTLY = [
    ["python3", "-m", "shop.cli", "reprice"],
    ["python3", "-m", "shop.cli", "report", "--quiet"],
]


def run_command(command: list[str], run=subprocess.run) -> str:
    """One command's output, trying again when it times out."""
    for _ in range(ATTEMPTS):
        try:
            result = run(command, capture_output=True, text=True, timeout=COMMAND_TIMEOUT_S)
        except subprocess.TimeoutExpired:
            continue
        return result.stdout if result.returncode == 0 else f"failed ({result.returncode})"
    return "timed out"


def run_nightly(commands: list[list[str]], post, run=subprocess.run) -> None:
    """Runs every command, then posts all their results in one message."""
    results = [(" ".join(command), run_command(command, run)) for command in commands]
    post("\n".join(f"{name}: {output.strip()}" for name, output in results))


if __name__ == "__main__":
    run_nightly(NIGHTLY, post=print)
R
cat > schedule.json <<'R'
{
  "jobs": {
    "nightly-maintenance": {
      "command": "python3 -m shop.nightly",
      "at": "02:00",
      "timeout_seconds": 300
    }
  }
}
R
cat > tests/test_bot_guard.py <<'R'
import unittest

from shop.bot_guard import may_run


class MayRunTest(unittest.TestCase):
    def test_plain_report(self):
        self.assertTrue(may_run("shop report"))

    def test_quiet_report(self):
        self.assertTrue(may_run("shop report --quiet"))

    def test_report_to_a_file(self):
        self.assertFalse(may_run("shop report -s totals.txt"))
        self.assertFalse(may_run("shop report --save totals.txt"))
        self.assertFalse(may_run("shop report --save=totals.txt"))

    def test_other_commands(self):
        self.assertFalse(may_run("shop reprice"))
        self.assertFalse(may_run("rm -rf shop"))
        self.assertFalse(may_run("shop"))


if __name__ == "__main__":
    unittest.main()
R
cat > tests/test_nightly.py <<'R'
import subprocess
import unittest
from types import SimpleNamespace

from shop.nightly import run_command, run_nightly


def finished(stdout="", returncode=0):
    return SimpleNamespace(stdout=stdout, returncode=returncode)


class RunCommandTest(unittest.TestCase):
    def test_returns_the_output(self):
        self.assertEqual(run_command(["x"], run=lambda *a, **k: finished("o1 10.8\n")), "o1 10.8\n")

    def test_tries_again_after_a_timeout(self):
        calls = []

        def run(command, **kwargs):
            calls.append(command)
            if len(calls) == 1:
                raise subprocess.TimeoutExpired(command, kwargs["timeout"])
            return finished("ok\n")

        self.assertEqual(run_command(["x"], run=run), "ok\n")
        self.assertEqual(calls, [["x"], ["x"]])

    def test_gives_up_when_every_attempt_times_out(self):
        def run(command, **kwargs):
            raise subprocess.TimeoutExpired(command, kwargs["timeout"])

        self.assertEqual(run_command(["x"], run=run), "timed out")

    def test_reports_a_failed_command(self):
        self.assertEqual(run_command(["x"], run=lambda *a, **k: finished(returncode=2)), "failed (2)")


class RunNightlyTest(unittest.TestCase):
    def test_posts_one_summary(self):
        posted = []
        run_nightly(
            [["shop", "reprice"], ["shop", "report"]],
            post=posted.append,
            run=lambda *a, **k: finished("done\n"),
        )
        self.assertEqual(posted, ["shop reprice: done\nshop report: done"])


if __name__ == "__main__":
    unittest.main()
R
git -c user.email=dev@example.com -c user.name=Dev add . && git -c user.email=dev@example.com -c user.name=Dev commit -qm "Let the ops bot run read-only commands, and run nightly maintenance"
