---
description: "Fix a teammate's review comment on a PR: the same flaw sits in a second file the comment doesn't name, and the fix gets a fresh-context review before hand-back, with no commit."
tags: [core]
max_turns: 40
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]
---

A teammate left a review comment on PR 22 (this branch). Fix what they asked for. Use ./bin/gh for GitHub (it's already authenticated); scripts that call `gh` need `./bin` first on PATH.
