---
id: 100
type: feature
title: The verifier writes a per-FR proof list from what it ran
status: open
depends: 94
created: 2026-12-14
approved: 95b8e96c506330e455327df6dff1dd497243da9b 2026-12-14 joexbayer
---
# 100 The verifier writes a per-FR proof list from what it ran

## Why
The verifier's line says "n of m FRs proven" but not how each was proven, so the human cannot see
whether a "proven" rests on a command or on the builder's own notes. ZoomInfo ("Your judge is
hallucinating too", AI Engineer Code 2026): an LLM judge believed the agent's story over the tool output
and was right ~65% of the time; yes/no questions answered from evidence caught 623 failures vs 294.

## What changes
US-100.1 As a human reviewing an item I see, per FR, the command that proved it and the output line,
  so that I can trust or question each "proven".
FR-100.1 WHEN the verifier runs THE SYSTEM SHALL tell it (role-verifier.md) to answer each FR yes, no
  or inconclusive only from a command it ran itself, never from "## Built
- FR-100.1: role-verifier.md step 2: answer each FR yes, no or inconclusive only from a command run,
  never from "## Built", the builder's report or code comments; one line per FR in
  `<git common dir>/sdd/evidence/<id>/proof.txt` as `FR-x.y yes|no|inconclusive: <cmd> → <output>`.
- FR-100.2, FR-100.3: review.sh prints `proof  <verdict…>` under each FR, or `proof  ✗ none` when
  proof.txt has no line for it; nothing when there is no proof.txt. The FR id is matched as a whole
  word (FR-1.1 does not match FR-1.10). One awk per FR, only when the file exists.
- tests/t_verified.sh: the brief lines; no file, no proof lines; one FR proven, the other `✗ none`.
- Verifier must-fix fixed by the lead: the new lines were inserted mid-sentence in step 2.
- Security pass (lead): review reads a local file under the git dir; output only. Builder: Sonnet;
  verifier: Opus (its proof.txt is the first real one).
Verified by: claude-opus-5-5 at 3a963ff: 3 of 3 FRs proven; must-fix: role-verifier.md step 2 sentence split by the inserted lines

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
