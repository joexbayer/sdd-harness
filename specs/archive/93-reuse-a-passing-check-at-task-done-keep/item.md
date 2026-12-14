---
id: 93
type: feature
title: Reuse a passing check at task done; keep the previous check log
status: shipped
created: 2026-12-12
approved: b0c9da3b8af09e2f9fb3363aa3edebb208c0897d 2026-12-12 joexbayer
shipped: 2026-12-14
---
# 93 Reuse a passing check at task done; keep the previous check log

## Why
Ticking a task with no test of its own runs the full check, even when one just passed for the same
code: minutes per tick (untitled-realm patched its copy on 2026-12-06, commit d272c59a). And each check
run empties its log first, so running it again wipes the only record of a failure (patched there in
f66f5bdf). Both patches live in a vendored copy; the next sdd update drops them.

## What changes
US-93.1 As a builder I tick a task without a test of its own and get no second check run, so that
  ticks stay fast.
FR-93.1 WHEN `task done` ticks a task with no `test:` AND a check passed for exactly this code (specs/
  aside, as the fingerprint already works) THE SYSTEM SHALL tick it without running the check again.
  e.g. check passes, `task done T-1.3` → `✓ T-1.3 done (the check already passed for this exact code)`
FR-93.2 WHEN the code changed since the last passing check THE SYSTEM SHALL run the check as now.
  e.g. edit a file, `task done T-1.3` → `✓ T-1.3 done (the check passed)`
FR-93.3 WHEN a check runs and the item's log is not empty THE SYSTEM SHALL keep it as
  `<id>.prev.log` beside the new one.
  e.g. a check fails, a second check runs → `$ST/checks/<id>.prev.log` holds the failure

## Not in scope (optional)
- Keeping more than one previous log.
- `sdd check` itself skipping a run on unchanged code (the build step already tells agents not to).

## How
task.sh (no test:) → check_passed_here "$ID" ? tick : run_check (as untitled-realm's d272c59a)
run_check            → [ -s log ] && mv log <id>.prev.log; then : >log (as f66f5bdf)
D-93.1 Reuse the existing check_passed_here (common.sh:1040), because ship and review already trust it.
D-93.2 One previous log, not a history, because the case is "a rerun wiped the failure"; more is
  speculative.

## Security
none: reads sdd's own state files under the git dir; no new input, command or permission.
Standards: plain-writing (messages)

## Questions (optional)


## Done when
DOD-93.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.

## Tasks (optional)
- [x] T-93.1 Tests for FR-93.1 and FR-93.2, FR-93.1 FR-93.2 (files: tests/t_task.sh; test: SRC=$PWD SH=dash dash tests/t_task.sh; size: S; expect: fail)
- [x] T-93.2 task done reuses a passing check, FR-93.1 FR-93.2 (files: .sdd/core/cmd/task.sh; test: SRC=$PWD SH=dash dash tests/t_task.sh; size: S)
- [x] T-93.3 Test for FR-93.3, FR-93.3 (files: tests/t_check.sh; test: SRC=$PWD SH=dash dash tests/t_check.sh; size: S; expect: fail)
- [x] T-93.4 run_check keeps the previous log, FR-93.3 (files: .sdd/core/lib/common.sh; test: SRC=$PWD SH=dash dash tests/t_check.sh; size: S)

## Built
- FR-93.1, FR-93.2: .sdd/core/cmd/task.sh:190 ticks a task with no test via check_passed_here when a check
  passed for this exact code ("the check already passed for this exact code"), else runs the check as
  before. tests/t_task.sh: a new no-test task T-1.4 proves the check runs once, not twice (FR-93.1); a
  staged change after a pass makes T-1.3 run it (FR-93.2). The task count moved from 3 to 4.
- FR-93.3: .sdd/core/lib/common.sh:1352 run_check moves a non-empty log to <id>.prev.log first.
  tests/t_check.sh: a failing then a passing check leaves the failure in 1.prev.log.
- Security pass (lead, over the diff): no findings; reads sdd's own state files only.
- Full check not run here: the machine runs it in ~55 min (Defender scans each process); the verifier
  ran t_task and t_check under dash and sh. Full check before ship.
- Follow-up (pre-existing nit): a developer's own check.run in user config is outside the fingerprint,
  so changing it does not void an earlier pass (ship and review trust the same record).
Verified by: claude-opus-5-5 at 08e4a64: 3 of 3 FRs proven; no findings (one pre-existing nit: user-config check.run is not in the fingerprint)

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
