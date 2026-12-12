---
id: 92
type: chore
title: One commit per task: test, code and tick together
status: open
created: 2026-12-12
---
# 92 One commit per task: test, code and tick together

## What and why
One commit per task by default: its test, its code and its tick together. Item notes (a tick fix, Built
lines) ride in the next commit instead of one of their own. Why: in untitled-realm, 821 of 1774 commits
since Dec 1 (46%) were `docs(N)` paperwork, which makes more commits to rebase and noisier history.
Test-first still holds: `task done` runs the test against HEAD plus only the test files (task.sh:139), so
the test and code can sit uncommitted together.
- build.md: "Commit as you go." becomes "Commit once per task: its test, code and tick together; item
  notes ride in the next commit."
- finish.md: Built, the Verified by line and verify.md go in one commit.
- init.sh AGENTS block: one line, "One commit per task: test, code and tick together."
- tests: t_prompts_tests.sh asserts the build and finish lines; t_init (or wherever the AGENTS block is
  asserted) asserts the new line.
Not in scope: sdd itself still makes its own approve and ship commits.

## Security
none: wording in agent prompts and the AGENTS block; no code path, input or permission changes.
Standards: plain-writing (the new lines follow it).

## Built
<!-- Written by the agent at the end of the build, for the review: per requirement what
changed (file:line) and which test proves it; deviations from the plan and why; follow-ups. -->

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
