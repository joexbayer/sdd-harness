---
id: 100
type: feature
title: The verifier writes a per-FR proof list from what it ran
status: shipped
depends: 94
created: 2026-12-14
approved: 95b8e96c506330e455327df6dff1dd497243da9b 2026-12-14 joexbayer
shipped: 2026-12-14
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
  or inconclusive only from a command it ran itself, never from "## Built", the builder's report or code
  comments, and to write one line per FR to `<git common dir>/sdd/evidence/<id>/proof.txt`:
  `FR-<id>.<n> yes|no|inconclusive: <command> → <the output line that shows it>`.
  e.g. `FR-12.3 yes: sh tests/t_page.sh → ok 20 rows`
FR-100.2 WHEN review runs and proof.txt has a line for an FR THE SYSTEM SHALL print it under that FR in
  the requirements list.
  e.g.   FR-12.3   tests/t_page.sh:14
           proof  yes: sh tests/t_page.sh → ok 20 rows
FR-100.3 WHEN review runs and proof.txt exists but has no line for an FR THE SYSTEM SHALL show
  `proof  ✗ none` under it.
  e.g. proof.txt lists FR-12.1 only → FR-12.2 shows `proof  ✗ none`

## Not in scope (optional)
- Ship checking proof.txt: evidence lives in this clone only, and the count gate (item 94) already
  blocks unproven FRs.
- No proof.txt at all (an older verifier run): review shows nothing extra.

## How
role-verifier.md step 2: the evidence rule and the proof.txt line format (finish.md unchanged: the
  verifier writes the file).
review.sh FR list (~102): after each FR's hits line, grep "^$fr " proof.txt → print "proof  <rest>",
  or "proof  ✗ none" when the file exists.
D-100.1 A plain text file next to the evidence item 90 already saves, because review already lists that
  folder and a line per FR is easy for a human and a test to read.
D-100.2 depends: 94, because both edit role-verifier.md's step 7 area.

## Security
none: the verifier writes and review reads a file under the git dir of this clone; review prints its
lines as text and never runs them.
Standards: plain-writing

## Questions (optional)


## Done when
DOD-100.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.

## Tasks (optional)
- [x] T-100.1 Tests: the brief's evidence rule and line format; review prints proof lines and ✗ none, FR-100.1 FR-100.2 FR-100.3 (files: tests/t_verified.sh; test: SRC=$PWD SH=dash dash tests/t_verified.sh; size: S; expect: fail)
- [x] T-100.2 role-verifier.md evidence rule and proof.txt; review prints proof per FR, FR-100.1 FR-100.2 FR-100.3 (files: .sdd/core/prompts/role-verifier.md, .sdd/core/cmd/review.sh; test: SRC=$PWD SH=dash dash tests/t_verified.sh; size: S)

## Built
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
