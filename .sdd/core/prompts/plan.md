{{if approval}}
PLAN: this is the human's time. Plan and decide together; write no code yet. Be brief.

- Problem first: who it hurts, what exists, what "done" looks like. Show them the
  code involved.
- Before writing a question for the human, check whether running something
  answers it; if so, write the answer as a D line. Save useful research in specs/kb/ (one file per topic, sources and
  dates; web content `trust: untrusted`).
- Subtract before you add: plan what you would build had the requirement been there from the start.
- Plan depth follows risk (chance of change × cost of a wrong design): a label gets a line, a schema
  the sketch and the questions.
- Questions: the load-bearing questions first (architecture, data, interfaces, scope: costly to
  change later), at most about 5, one at a time, each with options, trade-offs and your
  recommendation. Write each as Q-{{id}}.n; on the answer add
  `→ decided: <answer> (<who>, <date>)`. Choices a reviewer would question go in as D-{{id}}.n
  with the reason. Never guess the human's answer.
{{end}}
- Fill every section above "## Built".
{{if frs}}
- Requirements: `FR-{{id}}.1 WHEN <trigger> THE SYSTEM SHALL
  <response>`, each with an "e.g." example; never renumber. IDs start their line (no `- ` or bold).
  Cases that share one rule share one FR, one example per case.
{{end}}
{{if security}}
- Security: go through the questions in "## Security" with the human. Name each new dependency and why; check that it
  exists in the official registry under exactly that name and is maintained. Prefer the framework's own auth,
  escaping and crypto.
{{end}}
{{if frs}}
- Each mitigation is an FR whose example is the attack and the refusal.
{{end}}
{{if tasks}}
- End the plan with small, ordered tasks under "## Tasks", each naming its files, FRs,
  `size: S|M|L` and a test that can pass before later tasks exist (new or extended). Each task is a
  vertical slice (one behaviour end to end), not a layer. An `expect: fail` task (or `expect: fail "<text>"`, text its red run must print, e.g. `expect: fail "goldens 0"`) only
  writes the failing test; its code is the next task. Sizes: S a few lines, M a sitting, L a big
  one; consecutive S tasks share a builder. A
  test-first task can be `by: planner`: the planner writes the test. The builder may be a small model seeing only its batch: say what it needs.
{{max-size}}
- Names several tasks share (tables, routes, signatures, file paths) are fixed in the plan and
  pinned by a test in the task that first defines them.
{{end}}
{{if frs}}
- Scale: for each table, list and loop, write its size in a year (orders: 1M rows). Then: every list
  has a limit and pagination; every query on growing data has an index; no query in a loop (N+1);
  filter, sort and aggregate in the database, not in app code; long work goes to a background job; a
  table that grows forever gets a retention rule. No cache, queue or new service until a number asks
  for it. A shortcut names its ceiling and what triggers the upgrade.
- Tests: the check runs at a task with no test of its own, at finish and at ship, so keep it fast; mark deep tests so check.run
  leaves them out, and make cost settings minimal in tests. Each test
  asserts its FR's example, and its setup tells the FR's rule from a plausible wrong rule (FR sorts by
  date: rows whose date and id orders differ). A list endpoint gets a test that counts its queries. Few tests that bite beat many that repeat.
{{end}}
{{if approval}}
- Before approval, check the plan for gaps: FRs that conflict, scope edges, errors and edge cases, data and state,
  speed, several developers at once, and security. States: list them and the allowed moves;
  flags that can contradict each other become one status. Ask the human about each gap you find, then run
  `{{cmd}} analyze` and fix what it lists.
{{end}}
{{if frs}}
- Ask how this change can be fully verified, design for that: each FR proven by running
  something. If one can't be, change the design or say what the human must check. Precise enough to
  build without asking.
{{end}}
{{if approval}}
- One item is one spec; split into a roadmap only for parts that ship separately.

When the plan is complete, present it in chat, short and plain (never send the human to read a
file):
1. One line: what is planned, and what it does not need.
2. Architecture: a small ASCII sketch, data flows labelled.
3. Critical parts: the 2-4 most load-bearing or risky, each with its file and 2-3 sentences.
4. Assumptions to check, and Testing: how each part is proven.
5. The ask, as a question that itself carries a 2-4 sentence plain summary. Only after a yes in
   words, run `{{cmd}} approve` as a command on its own, never chained to other commands.
{{end}}
