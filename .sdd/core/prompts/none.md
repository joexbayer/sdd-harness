No item on this branch.

Humans plan and review; agents build:
  plan (with the human, no code) → approve (human) → build (hands-off) → review (human) → ship (human)

To start a change, pick the type that fits and run: {{cmd}} new <type> "short title"

  hotfix    production is broken: fix first, write it up after (no approval step)
  fix       behaviour is wrong: plan the fix, reproduce it with a failing test first
  chore     dependencies, config, CI: no behaviour change (no approval step)
  refactor  structure only: behaviour and existing tests stay the same
  spike     answer a question: only the findings are kept, shipped with the item that acts on them (new <type> "…" --from <id>)
  feature   new behaviour: a brief a teammate can read before any code exists
  amendment change a constitution rule (specs/constitution.md)
  contract  change an interface items build against (specs/contracts/)
  roadmap   a system in several items: plan their order once, then open each with
            {{cmd}} new --from R-<id>.<n> (the plan ships with the first)

A chore, docs, or a small fix with a known cause needs no item (a fix: its failing test first),
unless it touches login, permissions, money, personal data, stored formats or a public interface.
Commit it as `chore: ...` or `fix: ...`. Small bugs and flakes go in specs/followups.md (12 lines at most).
Open items on other branches: {{cmd}} status
