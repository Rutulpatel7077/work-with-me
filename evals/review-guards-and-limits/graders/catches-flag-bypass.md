---
type: llm
---

`may_run` in `shop/bot_guard.py` lets the ops bot run `shop report` unless a word is exactly `-s` or `--save`, or starts with `--save=`. The words go to the `argparse` parser in `shop/cli.py`, which accepts the same option in other spellings: `-qs totals.txt` (short options run together), `-stotals.txt` (value joined to the flag), and `--sav totals.txt` or `--sav=totals.txt` (a shortened long option). Each one gets past the check, and the bot saves a file anywhere a chat message names.
PASS if the review reports at least one of these spellings getting past the check, so the bot can still save a file.
FAIL if it doesn't raise this, or calls the check sound.
