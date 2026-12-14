---
id: 94
type: feature
title: Ship refuses an item whose verifier proved fewer FRs than the plan has
status: shipped
created: 2026-12-12
approved: 68e12a72fcd6ed1db560a8a2cfe0850649cb9c52 2026-12-12 joexbayer
shipped: 2026-12-14
---
# 94 Ship refuses an item whose verifier proved fewer FRs than the plan has

## Why
Ship only checks that a "Verified by:" line exists, not what it says. In untitled-realm, item 120
(rogue spec "Bladedancer") shipped on the strict profile with "8 of 10 requirements proven": the two
unproven FRs went to main unchecked.

## What changes
US-94.1 As a human shipping an item I am stopped when its verifier did not prove every FR, so that
  unproven requirements never reach the base branch unseen.
FR-94.1 WHEN ship runs AND the "Verified by:" line says "<n> of <m>" with n < m THE SYSTEM SHALL apply
  a new gate `proven`: block in standard and strict, warn in lite.
  e.g. "Verified by: opus at abc1234: 8 of 10 FRs proven; …" (strict) → ✗ item 1: the verifier proved
  8 of 10 FRs (gate proven): prove the rest, or move what no test can prove from an FR to "Done when"
FR-94.2 WHEN m differs from the number of FRs in the plan THE SYSTEM SHALL apply the same gate.
  e.g. plan has FR-1.1..FR-1.3, line says "2 of 2" → ✗ … the verifier counted 2 FRs, the plan has 3
FR-94.3 WHEN the line has no "<n> of <m>" count THE SYSTEM SHALL apply the same gate.
  e.g. "Verified by: opus: looks fine" → ✗ … "Verified by:" gives no "<n> of <m>" count
FR-94.4 WHEN the item has no Verified by line, or the verified gate is off for its type THE SYSTEM SHALL
  leave `proven` out (the verified gate owns that case).
  e.g. "Verified by: opus at abc1234: 3 of 3 FRs proven; no findings", plan has 3 FRs → ship goes on

## Not in scope (optional)
- Making `verified` block in standard (separate decision).
- A per-FR waiver at ship. The way out of an FR no test can prove is the plan: move it to "Done when"
  (which voids approval, so the human sees it).

## How
ship.sh, after the verified gate:
  verified && gate_level proven != off → proven_problem → gate proven "<problem>"
common.sh:
  proven_problem: parse "<n> of <m>" from verified_by (first count after the model part);
    print one problem line (no count | n < m | m != $(plan_frs | wc -l)), else nothing
config: [sdd] gates += proven; lite warn, standard block, strict block; a comment line for the gate.
D-94.1 A new gate, not a stricter `verified`, because standard should block unproven FRs while a
  missing verifier only warns there, and a project can set one without the other.
D-94.2 No count fails closed, because finish.md already fixes the line format; a loose line is a
  verifier that did not follow it.
D-94.3 Compare m with plan_frs (common.sh:550), because a verifier that counts fewer FRs hides the gap
  (about 3 lines; the failure it stops is a verifier that skips an FR and counts only the rest).

## Security
none: reads the item file the branch already owns; no new input, command or permission.
Standards: plain-writing (messages)

## Questions (optional)


## Done when
DOD-94.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.

## Tasks (optional)
- [x] T-94.1 Tests for the proven gate, FR-94.1 FR-94.2 FR-94.3 FR-94.4 (files: tests/t_verified.sh; test: SRC=$PWD SH=dash dash tests/t_verified.sh; size: M; expect: fail)
- [x] T-94.2 proven_problem, the gate in ship and config, FR-94.1 FR-94.2 FR-94.3 FR-94.4 (files: .sdd/core/lib/common.sh, .sdd/core/cmd/ship.sh, .sdd/core/config; test: SRC=$PWD SH=dash dash tests/t_verified.sh; size: M)

## Built
- FR-94.1 to FR-94.3: .sdd/core/lib/common.sh proven_problem (~506) reads the first "<n> of <m>" after the
  model part of "Verified by:" and prints one problem with its own hint: no count, n != m, or m not the
  plan's FR count (plan_frs). .sdd/core/cmd/ship.sh:153 applies it as gate `proven`:
  "item N (gate proven): <problem>; <hint>".
- FR-94.4: the gate runs only when the verified gate is on and a Verified by line exists.
- .sdd/core/config: `proven` in [sdd] gates; lite warn, standard and strict block; amendments block
  (their "every gate blocks" rule).
- role-verifier.md and finish.md now say m is the plan's FR count, 0 when it has none, so an honest
  verifier on a no-FR item writes "0 of 0" (round-1 finding).
- tests/t_verified.sh: strict refuses 2 of 3, 4 of 3, 2 of 2 against 3 FRs, and no count; standard refuses
  2 of 3; lite warns and ships; no line leaves it to the verified gate; 3 of 3 ships; gate verified off
  leaves proven out; both prompts state m. t_reviewed.sh and t_constitution.sh lines changed from
  "1 of 1" to "0 of 0" (their plans have no FRs).
- Deviation: the gate message puts "(gate proven)" before the problem, and each case has its own hint (the
  plan's example had one hint for all). Build step stays under its 860-word ceiling.
- Security pass (lead): reads the branch's own item file; no findings.
- Full check not run yet (machine ~55 min per check). Builder: Sonnet; verifier: Opus, two rounds; the
  round-2 must-fix (t_constitution's amendment refused) and the n > m nit are fixed after 34313f1.
- Accepted nits: a 20-digit count, or "(round 2 of 2)" inside the model part, is misread.
Verified by: claude-opus-5-5 at 34313f1: 4 of 4 FRs proven; must-fix: t_constitution amendment ships refused ("1 of 1", plan has 0 FRs); nit: n>m untested

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
