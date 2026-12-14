---
id: 96
type: chore
title: AGENTS block: skip an item by risk, not size; a capped follow-ups list
status: shipped
created: 2026-12-12
shipped: 2026-12-14
---
# 96 AGENTS block: skip an item by risk, not size; a capped follow-ups list

## What and why
The no-item rule changes from size ("under ~20 lines, no behaviour change") to risk: a chore, docs, or
a small fix with a known cause (failing test first) needs no item, unless it touches login, permissions,
money, personal data, stored formats or a public interface. Small bugs and flakes go in
specs/followups.md, 12 lines at most, and an item in that area takes 1-3 as tasks. Why: untitled-realm
adopted both (AGENTS.md "Light changes skip sdd", constitution C-18) after full items for one-line
fixes slowed it down. Files: the AGENTS block (init.sh), this repo's AGENTS.md, none.md, the new skill,
specs/design.md; t_init.sh asserts the block.

## Security
- The rule lets a fix skip the plan and review gates → the risk list (login, permissions, money,
  personal data, stored formats, public interfaces) always gets an item.
Standards: plain-writing

## Built
- .sdd/core/cmd/init.sh AGENTS block and this repo's AGENTS.md: "Small changes (under ~20 lines, no behaviour
  change) need no item" is replaced by two lines: risk, not size, decides (chore, docs or a small fix with a
  known cause, its failing test first: no item; login, permissions, money, personal data, stored formats,
  public interfaces: always an item), and small bugs and flakes go in specs/followups.md (12 lines at most;
  an item in that area takes 1-3 as tasks).
- The same rule in .sdd/core/prompts/none.md, .sdd/core/agents/skills/new.md and specs/design.md section 5.
- tests/t_init.sh asserts both lines and that "under ~20 lines" is gone; passes under dash.
- The 12-line cap is a written rule only; sdd does not count the lines.
- Built by the lead directly (text only); no verifier (chore: no verified gate).

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
