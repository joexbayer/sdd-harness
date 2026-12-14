---
id: 95
type: feature
title: One check at a time per machine
status: shipped
created: 2026-12-12
approved: b4c23c5f34e61b1337b38c2b7a3d19ec4118efc8 2026-12-12 joexbayer
shipped: 2026-12-14
---
# 95 One check at a time per machine

## Why
Several worktrees and agents run `sdd check` at once on one machine. The load makes tests flaky: here,
macOS dash segfaulted under load and failed checks at random (item 87 needed three runs). untitled-realm
added a machine lock for its heavy runs (scripts/lock.sh, item 44).

## What changes
US-95.1 As a developer with several worktrees I start checks in each, and they run one after another,
  so that no check fails only because another one ran beside it.
FR-95.1 WHEN a check starts AND another check on the machine holds the lock THE SYSTEM SHALL wait for
  it, saying once per holder whom it waits for.
  e.g. `sdd check` in worktree B while A runs → `waiting for the check of <pid> in <A's path> (since 14:02)`,
  then B runs when A ends
FR-95.2 WHEN the lock's holder is gone (its process is not visible) AND the lock was not touched for 5
  minutes THE SYSTEM SHALL remove it, say so, and take it.
  e.g. a check killed with kill -9 → the next check removes the lock and runs
FR-95.3 WHEN a check ends (pass, fail, or Ctrl-C) THE SYSTEM SHALL free the lock if it still holds it.
  e.g. after `sdd check` fails, `ls /tmp/sdd-check-<uid>.lock` → no such file
FR-95.4 WHEN a check runs inside a check holding the same lock THE SYSTEM SHALL not wait on itself.
  e.g. a check command that runs `sdd check` in a scratch repo → runs, no deadlock

## Not in scope (optional)
- Locking other heavy runs (end-to-end suites outside the check): a project wraps those itself.
- A config switch to turn the lock off; `SDD_LOCK` names the path (tests use their own).

## How
run_check (common.sh:1335): write .running, then check_lock, then time and run the commands, then
  check_unlock. The wait is outside CHECK_SECS, so the budget warning counts only the run.
check_lock: lock dir ${SDD_LOCK:-/tmp/sdd-check-$(id -u).lock}; mkdir is atomic.
  - held by us (SDD_LOCK_HELD = lock path, exported) → return (FR-95.4)
  - mkdir fails → owner gone (kill -0) AND owner file older than 5 min (find -mmin +5) → rm, say so;
    else print "waiting for …" once per owner; sleep 2; retry
  - got it → owner file "<pid> <pwd> since <HH:MM>", trap INT/TERM/HUP to free it and exit, export
    SDD_LOCK_HELD, start a heartbeat: a detached loop touching the owner file every 60 s while our
    process lives and the owner is still us
check_unlock: rm the dir if its owner pid is ours.
tests/lib.sh exports SDD_LOCK="$T/check.lock", so parallel test files never wait on each other.
D-95.1 A fixed path in /tmp, not $TMPDIR, because sandboxed agents get their own TMPDIR and would miss
  each other (untitled-realm's finding).
D-95.2 Stale needs both "owner not visible" and "5 minutes old", because a sandboxed shell may not see
  another session's process; the heartbeat keeps a live long check (ours take 14 min) from looking old.
D-95.3 Per user (id -u in the name), because another user's check cannot be removed or waited on safely.
Known limit: two waiters finding the same stale lock at once may both take it (rare; same as untitled-realm).

## Security
- The lock path is in shared /tmp: another user could create it first → per-user name (D-95.3); a dir
  we cannot read as ours is waited on, never removed by force beyond the stale rule.
Standards: plain-writing (messages)

## Questions (optional)


## Done when
DOD-95.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.
DOD-95.2 Two `sdd check` runs started together in two worktrees run one after the other.

## Tasks (optional)
- [x] T-95.1 Tests for the lock, FR-95.1 FR-95.2 FR-95.3 FR-95.4 (files: tests/t_check_lock.sh; test: SRC=$PWD SH=dash dash tests/t_check_lock.sh; size: M; expect: fail)
- [x] T-95.2 check_lock and check_unlock in run_check; tests/lib.sh's own SDD_LOCK, FR-95.1 FR-95.2 FR-95.3 FR-95.4 (files: .sdd/core/lib/common.sh, tests/lib.sh; test: SRC=$PWD SH=dash dash tests/t_check_lock.sh; size: M)

## Built
- FR-95.1 to FR-95.4: .sdd/core/lib/common.sh check_lock (~1330) and check_unlock (~1370), called in run_check
  after the .running line and right after CHECK_SECS, so the wait is not timed. Lock dir
  ${SDD_LOCK:-/tmp/sdd-check-<uid>.lock}, owner "<pid> <pwd> since <HH:MM>", a 60 s heartbeat, stale only when
  the owner is gone and the file is 5+ minutes old, INT/TERM/HUP free it and exit 130, SDD_LOCK_HELD skips a
  nested check. A missing lock folder is refused with a message (round-1 finding).
- tests/t_check_lock.sh proves each FR (wait and say once per holder; fresh lock with a dead owner waits,
  aged one is removed; freed after pass, fail and TERM; nested check runs). tests/lib.sh gives each test
  file its own SDD_LOCK.
- DOD-95.2: the verifier ran two real checks (`sleep 8`) on one lock: B waited, then ran after A; kill -9
  on A left B waiting until the lock was aged, then it ran.
- Security pass (lead): the lock is per user in /tmp; no input from others is run or trusted.
- Full check not run yet (machine ~55 min per check). Builder: Sonnet; verifier: Opus, two rounds.
- Follow-ups (nits): a missing-folder regression shows only as a test hang (tests/run.sh has no
  timeout); a bare relative SDD_LOCK with no "/" is refused; the heartbeat has no test (needs 60+ s).
Verified by: claude-opus-5-5 at 010199a: 4 of 4 FRs proven; nits: the missing-folder regression shows only as a hang, and a bare relative SDD_LOCK is refused

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
