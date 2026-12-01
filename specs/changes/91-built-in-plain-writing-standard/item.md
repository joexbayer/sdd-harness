---
id: 91
type: chore
title: Built-in plain-writing standard
status: open
created: 2026-12-01
---
# 91 Built-in plain-writing standard

## What and why
Add .sdd/core/standards/plain-writing.md (status: advisory): rules PW-1..PW-10 for prose an item
writes (docs, prompts, item text, UI copy, comments), drawn from pstack's unslop skill (MIT). Teams turn
it on with `[standards] use = plain-writing`; the verifier then checks the diff's prose against it.
Why: "be brief, plain words" is only prose in AGENTS.md today; a standard puts it in review and the
verifier's step 4. Test: t_standards.sh lints it with the other built-ins.

## Security
none: a text file of rules.

## Built
<!-- Written by the agent at the end of the build, for the review: per requirement what
changed (file:line) and which test proves it; deviations from the plan and why; follow-ups. -->

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
