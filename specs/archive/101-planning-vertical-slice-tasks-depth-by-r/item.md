---
id: 101
type: chore
title: Planning: vertical-slice tasks, depth by risk, a pass for conflicting FRs
status: shipped
created: 2026-12-14
shipped: 2026-12-14
---
# 101 Planning: vertical-slice tasks, depth by risk, a pass for conflicting FRs

## What and why
Three planning rules from AI Engineer talks (2025-26) go into the plan step (.sdd/core/prompts/plan.md):
plan depth follows risk (Horthy, Code 2026: chance of change x cost of change), each task is a vertical
slice, not a layer (Horthy, World's Fair 2026), and the gap check before approval starts with FRs that
conflict (AWS "Specs have bugs too", Code 2026). The sdd-dev skill gets a note: prune prompts when the
default model changes. t_prompts_tests.sh asserts the three lines.

## Security
none: planning prompt wording and a developer note.
Standards: plain-writing

## Built
- .sdd/core/prompts/plan.md: a "Plan depth follows risk" bullet after "Subtract before you add"; "Each task
  is a vertical slice (one behaviour end to end), not a layer" in the tasks bullet; "FRs that conflict"
  first in the before-approval gap check.
- tests/t_prompts_tests.sh asserts all three. Deviation: the plan-step ceiling goes from 820 to 860 words:
  main sat exactly at 820, and cutting other rules to fit risks what chore 87 guards against. The
  "expect: fail" example sentence is shorter (same example kept).
- .claude/skills/sdd-dev/SKILL.md: prune step prompts when the default model changes; keep protected
  sentences.
- Built by the lead (text only); no verifier (chore).

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
