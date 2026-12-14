---
id: 102
type: feature
title: Regret-free rate: shipped items that later needed a fix
status: shipped
created: 2026-12-14
approved: a273502088a01721e20ee1561eef3f1305f039b5 2026-12-14 joexbayer
shipped: 2026-12-14
---
# 102 Regret-free rate: shipped items that later needed a fix

## Why
sdd counts items shipped but not how many later needed a fix, so a team cannot tell whether a lighter
profile or a cheaper verifier model costs them rework. Factory ("Earning autonomy", AI Engineer Code
2026) tracks a regret-free merge rate: merges with no revert and no follow-up fix.

## What changes
US-102.1 As a team lead I see what share of shipped items needed no later fix, overall and per verifier
  model, so that I can choose profiles and model tiers on numbers.
FR-102.1 WHEN a fix or hotfix item is planned for a bug a shipped item caused THE SYSTEM SHALL let it
  record that item as `fixes: <id>` in its frontmatter, and the fix plan step SHALL ask for it.
  e.g. `sdd new fix "Frost bolt ignores crit"` → plan step: "Caused by a shipped item? Add fixes: <id>"
FR-102.2 WHEN `sdd summary` runs THE SYSTEM SHALL end with one line: the shipped items in its window that
  no fixes: names, out of all shipped there, and which were fixed by which.
  e.g. `regret-free: 18 of 20 shipped (85 fixed by 97, 89 by 98)`
FR-102.3 WHEN the shipped items have "Verified by:" lines THE SYSTEM SHALL add the rate per verifier model
  (the first word after "Verified by:"), and count items with none as "unverified".
  e.g. `  by verifier: claude-opus-5-5 9 of 10, sonnet 7 of 9, unverified 1 of 2`
FR-102.4 WHEN no item shipped in the window THE SYSTEM SHALL leave the line out.
  e.g. `sdd summary --since today` on a quiet day → no regret-free line

## Not in scope (optional)
- git reverts: sdd ships through its own merge; a revert is a new item with fixes:.
- The builder's model: not recorded per item today; the verifier's is.

## How
new.sh/templates: fix.md and hotfix.md frontmatter gain an empty `fixes:` line.
plan.fix.md and plan.hotfix.md: one sentence asking for it.
summary.sh: after the table, read fixes: from every item (archive and open), then for shipped rows in the
  window count those not named; per verifier model from verified_by of each archived item file.
D-102.1 A frontmatter key, like depends:, because sdd already reads frontmatter (fm_get) and a human can
  set it by hand.
D-102.2 In summary, not a new command, because summary already picks the window and the shipped rows.

## Security
none: reads item files the repo already holds.
Standards: plain-writing

## Questions (optional)


## Done when
DOD-102.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.

## Tasks (optional)
- [ ] T-102.1 Tests for fixes: and the summary line, FR-102.1 FR-102.2 FR-102.3 FR-102.4 (files: tests/t_summary.sh; test: SRC=$PWD SH=dash dash tests/t_summary.sh; size: M; expect: fail)
- [ ] T-102.2 fixes: in the fix and hotfix templates and plan prompts; the regret-free lines in summary, FR-102.1 FR-102.2 FR-102.3 FR-102.4 (files: .sdd/core/templates/fix.md, .sdd/core/templates/hotfix.md, .sdd/core/prompts/plan.fix.md, .sdd/core/prompts/plan.hotfix.md, .sdd/core/cmd/summary.sh; test: SRC=$PWD SH=dash dash tests/t_summary.sh; size: M)

## Built
<!-- Written by the agent at the end of the build, for the review: per requirement what
changed (file:line) and which test proves it; deviations from the plan and why; follow-ups. -->

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
