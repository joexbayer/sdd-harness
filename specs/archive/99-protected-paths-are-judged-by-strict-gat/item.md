---
id: 99
type: feature
title: Protected paths are judged by strict gates
status: shipped
depends: 98
created: 2026-12-14
approved: 80c7c678eaeeee782ffaf613ef8bbfbbb5f55d5a 2026-12-14 joexbayer
shipped: 2026-12-14
---
# 99 Protected paths are judged by strict gates

## Why
A team picks one profile for the whole repo, but risk is per path: a change to login or a migration
needs more than a change to a button. Robinhood ("Who reviews the bots?", AI Engineer Code 2026) puts
protected paths in their own review tier that an agent may flag but never clear.

## What changes
US-99.1 As a team lead I list the paths that always get the full process, so that a change there is
  judged strictly even in a lite repo.
FR-99.1 WHEN an item's diff from where it branched touches a path matching a `[protect] path` glob
  THE SYSTEM SHALL apply every gate its type has at block at ship, whatever the profile or type
  levels say, and say why once.
  e.g. lite, `path = src/auth/*`, a fix edits src/auth/login.ts with no verifier →
  `protected path src/auth/login.ts: strict gates` then ✗ item 1: not verified (gate verified) …
FR-99.2 WHEN review runs on such an item THE SYSTEM SHALL list the protected files first, under
  "Protected files changed (strict gates; read these diffs in full)".
  e.g. `sdd review` → Protected files changed … / src/auth/login.ts
FR-99.3 WHEN no `[protect] path` is set, or the diff touches none THE SYSTEM SHALL judge as now.
  e.g. lite, no [protect] → a fix with no verifier ships with a warning
FR-99.4 WHEN an item that is not a chore changes a protect.* value in .sdd/config THE SYSTEM SHALL
  refuse it like the other gate keys (item 98).
  e.g. a fix removes `path = src/auth/*` → ✗ … changes the gates that judge it (protect.path)

## Not in scope (optional)
- Default protected paths: none, the project names its own (sdd cannot know where auth lives).
- Gates the type has off (a chore's gates list) stay off: protection raises levels, it does not add gates.

## How
common.sh: protected_files: the diff from the merge base (as review's sensitive list, review.sh:68)
  matched against cfg_every protect.path globs.
gate_level: when PROTECTED=1 (set by ship and review after protected_files), a gate in the type's gates
  list is "block".
ship.sh item_gates: protected_files → PROTECTED=1, print the reason once.
review.sh: the protected list printed before "Sensitive files".
config_edited's gate regex (item 98) adds `protect\.`.
D-99.1 A new [protect] list, not [review] sensitive, because sensitive holds lockfiles and CI config:
  forcing strict on every dependency bump is too heavy.
D-99.2 Every gate at block, not a per-path profile, because one rule is easy to read and the case is
  "this path always gets the full process".

## Security
- A protected change could ship on lite gates → FR-99.1.
- An item could drop its own protection → FR-99.4.
Standards: plain-writing (messages)

## Questions (optional)


## Done when
DOD-99.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.

## Tasks (optional)
- [x] T-99.1 Tests for protected paths, FR-99.1 FR-99.2 FR-99.3 FR-99.4 (files: tests/t_protect.sh; test: SRC=$PWD SH=dash dash tests/t_protect.sh; size: M; expect: fail)
- [x] T-99.2 protected_files, gate_level at block, ship and review, the protect key guard, FR-99.1 FR-99.2 FR-99.3 FR-99.4 (files: .sdd/core/lib/common.sh, .sdd/core/cmd/ship.sh, .sdd/core/cmd/review.sh, .sdd/core/config; test: SRC=$PWD SH=dash dash tests/t_protect.sh; size: M)

## Built
- FR-99.1: common.sh protected_files (changed and untracked files since the merge base, against each
  `[protect] path` glob, one per line); gate_level prints block for every gate in the type's list when
  PROTECTED=1. ship.sh item_gates sets it and prints `protected path <first>[ and N more]: strict gates`.
- FR-99.2: review.sh sets PROTECTED and lists "Protected files changed (strict gates; read these diffs
  in full)" before "Sensitive files".
- FR-99.3: no protect path: protected_files returns before any git call; nothing printed.
- FR-99.4: `protect\.` added to item 98's gate-key regex in config_edited.
- tests/t_protect.sh: FR-99.1 to 99.4, plus a glob with a space and review with nothing protected.
- Verifier should-fix fixed by the lead: globs split on spaces, so `src/my dir/*` protected nothing;
  now read one per line. Pre-existing, left: review.sensitive has the same split (follow-up).
- Security pass (lead): a stricter gate only; the item can't drop its own protect paths (FR-99.4).
  Builder: Sonnet; verifier: Opus.
Verified by: claude-opus-5-5 at 62cea53: 4 of 4 FRs proven; a protect glob with a space is silently ignored (should-fix), and no test fails if review prints the protected section unconditionally (nit)

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
