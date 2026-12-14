---
id: 92
type: chore
title: One commit per task: test, code and tick together
status: shipped
created: 2026-12-12
shipped: 2026-12-14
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
- .sdd/core/prompts/build.md:61: "Commit as you go." → "Commit once per task: its test, code and tick together;
  notes ride in the next commit." To stay under the 860-word ceiling, five lines were shortened without
  changing their rule (dependency, FR test, query, two comment lines); the six protected sentences stay.
- .sdd/core/prompts/finish.md: "Commit "## Built", the Verified by line and specs/verify.md in one commit."
- .sdd/core/cmd/init.sh:174 and this repo's AGENTS.md: "- One commit per task: test, code and tick together."
- Tests: t_prompts_tests.sh asserts both prompt lines and that "Commit as you go" is gone; t_init.sh
  asserts the AGENTS line. Both pass under dash.
- Deviation: .sdd/config gets `[worktree] setup = cd server && npm ci`. The first check failed because the
  new worktree had no server/node_modules (the third time this session); sdd's worktree.setup (FR-66.1)
  now installs them.
- Check: shell tests all pass under sh and dash. The server test "serve picks up a push within the
  interval" fails here and alone: rebuild rounds take 1.7-9.5 s on this machine (Microsoft Defender
  scanning every process, load 9-11). It fails on main the same way (68 pass, 1 fail); rerun when quiet.
- Built by the lead directly (text only), no builder; no verifier (chore: no verified gate).

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
