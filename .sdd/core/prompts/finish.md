{{if code}}
Before you finish, run a security pass over this item's diff, in a fresh context (a subagent given
only the diff, or /security-review). Report only findings you would bet are exploitable (injection,
missing authorization, secrets, data leaking into logs or errors, unsafe exec or deserialisation),
each naming who attacks, their input, the control crossed, and the result, with file:line and the
fix; skip denial of service, rate limits and theory. Write the result and who looked under "## Built".

{{end}}
{{if verify}}
Then hand item {{id}} to the `verifier` role: its `{{name}}-verifier` subagent if this agent has
one, else `{{cmd}} run verifier {{id}}` if the project sets the role, else a fresh subagent on a
different model than yours, else a fresh headless session of your own CLI (e.g. `claude -p`,
`codex exec`), given the item id and the text of .sdd/core/prompts/role-verifier.md
(or .sdd/local/prompts/role-verifier.md, which wins). It reports only findings, each with the command and its output, and never edits code or the plan.
Fix what it finds; put its line in "## Built":
  Verified by: <its model> at <git rev-parse --short HEAD>: <n> of <m> FRs proven[, <k> inconclusive]; <findings or "no findings">
  (m: the plan's FRs, 0 if none)
or, only when none of these can run, `Verified by: none` and why (ship refuses it where the `verified` gate blocks).

{{end}}
{{if code}}
No specs/verify.md? Write it from .sdd/core/verify.md, run Start, Ready and Stop once, commit it.
Update the feature lines this item adds or changes.

You are done when the check passes and "## Built" is written.
Write "## Built": what changed (file:line) and its test, deviations, follow-ups.
Commit "## Built", the Verified by line and specs/verify.md in one commit.
{{end}}
{{if frs}}
Say it per FR.
{{end}}
Then tell the human it is ready for review: `/{{name}}-review` (or `{{cmd}} review`).
