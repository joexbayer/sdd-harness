---
id: 90
type: feature
title: A how-to-run note the verifier drives the real app with
status: shipped
created: 2026-11-28
approved: 16c89f94b1ff56bbae392318c28445d197641219 2026-11-29 joexbayer
shipped: 2026-12-01
---
# 90 A how-to-run note the verifier drives the real app with

## Why
The verifier proves FRs mostly through tests. Behaviour a user sees in a running app (a page, a CLI
session, an API) goes unproven, because no agent knows how to start, drive and stop the project's app.
pstack's verification skill and the "trust pyramid" talk: a scripted way to run the app plus a feature
map makes proof by running cheap.

## What changes
US-90.1 As a verifier I start, drive and stop the real app from one note, so that I prove what a user sees.
FR-90.1 WHEN finish runs and specs/verify.md is missing THE SYSTEM SHALL tell the agent to write it from
the template (.sdd/core/verify.md) out of what the repo shows, and prove it once by running Start, Ready
and Stop.
  e.g. finish: "No specs/verify.md: write it from .sdd/core/verify.md (start, ready, drive, evidence, stop,
       features), run start → ready → stop once, commit it"
FR-90.2 WHEN an item adds or changes something a user reaches THE SYSTEM SHALL tell the agent at finish
to update that feature's line in specs/verify.md.
  e.g. "orders search · /orders?q= · a search for 'blue' lists only blue orders"
FR-90.3 WHEN the verifier proves an FR a user sees THE SYSTEM SHALL tell it to drive the app per
specs/verify.md and save evidence under <git common dir>/sdd/evidence/<item id>/, naming the files.
  e.g. evidence/42/search-blue.png, evidence/42/session.txt
FR-90.4 WHEN `sdd review` runs and evidence exists for the item THE SYSTEM SHALL print its folder and
file count.
  e.g. evidence  /repo/.git/sdd/evidence/42/ (2 files)

## Not in scope (optional)
A feature-map upkeep pass (pstack's maintain skill); committing evidence; launching apps from sdd itself.

## How
```
.sdd/core/verify.md (template, ~15 lines)        specs/verify.md (the project's, committed)
  Start   <command>                                written once at a finish (FR-90.1),
  Ready   <what shows it is usable>                features updated per item (FR-90.2)
  Drive   <harness: curl, browser, tmux, the CLI>           │
  Evidence <what to capture>                                ▼
  Stop    <kill what you started>               verifier: start → drive → evidence → stop (FR-90.3)
  Features: - <name> · <how to reach> · <what proves it>       │
                                                               ▼
                                                 .git/sdd/evidence/<id>/  ──>  sdd review (FR-90.4)
```
D-90.1 The note lives in specs/ (committed, one per repo), not specs/kb/ (research notes with sources).
D-90.2 The template is .sdd/core/verify.md, not templates/ (that folder defines item types).
D-90.3 Written at finish by the building agent, not at init or by the verifier: init cannot see how the
app runs yet, and the verifier never edits files.
D-90.4 Evidence stays local, under the shared git dir (all worktrees): screenshots would bloat the repo;
the verifier's report names the files and review prints the folder.

## Security
none: prompt text, a template, and review listing a local folder.

## Questions (optional)
<!-- Q-90.1 <question> → recommend: <answer>. Resolve before building. -->

## Done when
DOD-90.1 On this repo, a finish writes specs/verify.md and the verifier saves evidence that review lists.

## Tasks (optional)
- [x] T-90.1 Template .sdd/core/verify.md; finish writes it when missing and updates features, FR-90.1, FR-90.2 (files: .sdd/core/verify.md, .sdd/core/prompts/finish.md, tests/t_prompts_tests.sh; test: SRC=$PWD SH=dash dash tests/t_prompts_tests.sh; size: S)
- [x] T-90.2 Verifier drives the app per specs/verify.md and saves evidence, FR-90.3 (files: .sdd/core/prompts/role-verifier.md, tests/t_prompts_tests.sh; test: SRC=$PWD SH=dash dash tests/t_prompts_tests.sh; size: S)
- [x] T-90.3 review prints the evidence folder and count, FR-90.4 (files: .sdd/core/cmd/review.sh, tests/t_verified.sh; test: SRC=$PWD SH=dash dash tests/t_verified.sh; size: S)

## Built
- FR-90.1, FR-90.2: .sdd/core/verify.md (template: Start, Ready, Drive, Evidence, Stop, Features);
  finish.md (in {{if code}}): "No specs/verify.md? Write it from .sdd/core/verify.md, run Start, Ready
  and Stop once, commit it. Update the feature lines this item adds or changes." Test: t_prompts_tests.sh
  (on the rendered build step).
- FR-90.3: role-verifier.md step 2: drive the app per specs/verify.md, save evidence under
  <git common dir>/sdd/evidence/<id>/, name the files. Test: t_prompts_tests.sh.
- FR-90.4: review.sh prints `evidence  <dir>/ (<n> files)` when the folder has files. Test: t_verified.sh.
- specs/verify.md for sdd itself, written at this finish (start, ready, stop run once).
- Deviation: the build step's word ceiling went 830 → 860 for the finish text.
- Verifier fixes: T-90.3 was unticked; the finish tests read finish.md, not the rendered step (now $out);
  the text was shortened (ceiling 870 → 860); "1 file" for one file.
- The verifier used specs/verify.md and saved 3 files of evidence; review lists them (DOD-90.1).
- Security: none (prompt text, a template, review listing a local folder).
- Verified by: claude-opus-5-5 at a94ac06: 4 of 4 FRs proven; T-90.3 unticked, FR-90.1/90.2 tests grep the source not the rendered step, finish text could be shorter, "(1 files)"

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
