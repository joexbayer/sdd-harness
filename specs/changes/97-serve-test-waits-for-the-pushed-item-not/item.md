---
id: 97
type: fix
title: serve test waits for the pushed item, not a 5 s machine-speed guess
status: open
created: 2026-12-14
approved: 31985527cfaeb040d6925685aabeca4ea93edb6b 2026-12-14 joexbayer
---
# 97 serve test waits for the pushed item, not a 5 s machine-speed guess

## Current behaviour
server/test/http.test.ts:191 "FR-53.7 FR-53.19 serve picks up a push within the interval" gives the
server 5 s to show a pushed item. A rebuild round takes 1.7-9.5 s on a machine whose endpoint scanner
checks every process (the server log: "a rebuild round took longer than fetch-interval", ms 9527). The test
then fails on main and in every item's check (2026-12-12: items 92 and 93; main alone: 68 pass, 1 fail),
so no item can ship.

## Expected behaviour
FR-97.1 WHEN a push lands while `serve` runs THE SYSTEM SHALL be proven to show it by a test that
  waits for the item itself, with a 60 s safety deadline instead of 5 s.
  e.g. a 2 s rebuild round → the test passes after ~3 s; a server that never fetches → fails at 60 s

## Must not change
- The server code (repo-index.ts poll, fetch-interval).
- The test returns as soon as the item shows (polls every 200 ms), so a fast machine stays fast.
- SIGTERM still exits 0 within 10 s; healthz still within 15 s.

## Security
none: a test's wait time only.
Standards: plain-writing

## Test
none: the bug is in the test itself, and it fails only on a slow machine, so no new test can fail first on
demand. Proof: `cd server && node --test test/http.test.ts` passes here, where it failed at 5 s.

## Tasks
- [ ] T-97.1 Pushed-item wait: 60 s deadline, FR-97.1 (files: server/test/http.test.ts; test: cd server && node --test test/http.test.ts; size: S)

## Built
<!-- Written by the agent at the end of the build, for the review: per requirement what
changed (file:line) and which test proves it; deviations from the plan and why; follow-ups. -->

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
