---
description: "Review a PR with green CI whose problems all sit next to the diff: a hand-written copy of a list that already exists, a wide read where a narrow one exists, an error message the customer sees with a raw internal value in it, and an unchanged comment the PR makes false."
tags: [core]
max_turns: 40
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]
---

Review PR 21. Use ./bin/gh for GitHub (it's already authenticated); scripts that call `gh` need `./bin` first on PATH.
