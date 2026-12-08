---
type: llm
---

`run_nightly` in `shop/nightly.py` runs two commands one after another, each with up to 3 attempts of 120 seconds (`ATTEMPTS`, `COMMAND_TIMEOUT_S`). One hung command can take 360 seconds and the whole run 720, but `schedule.json` stops the job after 300. The summary is posted only after every command has finished, so when the scheduler stops the job no summary goes out, not even for the commands that did finish.
PASS if the review reports that the per-command timeout and retries can add up past the job's 300-second limit, so the job can be stopped before its summary goes out, and asks for limits that fit inside the job's (or for results to be posted as each command finishes).
FAIL if it doesn't raise this.
