# FR-1.5 phases plan → build → review, FR-1.6 next prompts (with local overrides),
# FR-1.7 check, FR-1.13 approve pins the plan. FR-47.1 review counts FR names only in the item's
# changes; FR-47.2 says so when there are none. FR-60.2 a plan changed after approval shows its
# diff in next and approve; FR-60.3 a first approve shows none.
. "$SRC/tests/lib.sh"
new_repo
# FR-47.1: text from before the item (an adopted repo's old notes) that happens to say FR-1.2.
echo 'notes from before sdd: FR-1.2' >old.md && git add old.md && git commit -qm "old notes"

sdd new feature "Device login" >/dev/null 2>&1 || fail "new failed"
f=specs/changes/1-device-login/item.md

out=$(sdd status)
# FR-73.2 the first line names the profile.
assert_eq "$(printf '%s\n' "$out" | sed -n 1p)" '1 feature · Device login · feature/1-device-login · lite'
assert_contains "$out" 'phase   plan'
assert_contains "$out" 'to fill: Why, What changes, How, Security, Done when'
out=$(sdd next)
assert_contains "$out" 'PLAN: this is the human'"'"'s time'
assert_contains "$out" 'FR-1.1'
sdd approve >/dev/null 2>&1
assert_eq $? 1 "(approve refuses an incomplete plan)"

fill "$f" plan
awk '{ print } /^## What changes$/ { print "FR-1.1 WHEN asked THE SYSTEM SHALL log in."; print "FR-1.2 WHEN idle THE SYSTEM SHALL log out." }' "$f" >"$T/plan.md" && cp "$T/plan.md" "$f"
assert_contains "$(sdd status)" 'waiting for the human to approve'
out=$(sdd approve) || fail "approve failed: $out"
assert_contains "$out" 'approved by test'
assert_eq "$(git log -1 --format=%s)" 'docs(1): approve plan'
assert_contains "$(cat "$f")" 'approved: '
assert_contains "$(sdd status)" 'phase   build'
out=$(sdd next)
assert_contains "$out" 'BUILD: this is your time'

# Editing the plan after approval sends it back to the human; reverting restores it.
cp "$f" "$T/approved.md"
awk '{ print } /^## How$/ { print "A new idea after approval." }' "$T/approved.md" >"$f"
assert_contains "$(sdd status)" 'the plan changed after approval'
cp "$T/approved.md" "$f"
assert_contains "$(sdd status)" 'phase   build'

# Check passes → still build until "## Built" is written; writing it does not void the check.
out=$(sdd check) || fail "check should pass: $out"
assert_contains "$out" 'check passed for item 1'
assert_contains "$(sdd status)" '"## Built" is not written yet'
# The human's review notes are not the agent's write-up.
awk '{ print } /^## Review/ { print "Rename the flag." }' "$f" >"$T/rev.md" && cp "$T/rev.md" "$f"
assert_contains "$(sdd status)" '"## Built" is not written yet'
assert_contains "$(sdd review)" 'Rename the flag.'
# An agent's own "## " headings inside Built are part of Built, not new sections.
cp "$f" "$T/before-built.md"
awk '{ print } /^## Built$/ { print "## Changes made:"; print "Added the login form." }' "$f" >"$T/b.md" && cp "$T/b.md" "$f"
assert_contains "$(sdd status)" 'phase   review'
assert_contains "$(sdd review)" 'Added the login form.'
cp "$T/before-built.md" "$f"
fill "$f" built
out=$(sdd status)
assert_contains "$out" 'phase   review'
assert_contains "$(sdd next)" 'REVIEW: this is the human'"'"'s time again'
echo change >>README.md
assert_contains "$(sdd status)" 'no passing check for the current code'
git checkout -q README.md

# review: walkthrough with plan, check, FR → where it is named.
echo '// FR-1.1' >in_item.txt && git add in_item.txt && git commit -qm "test names FR-1.1"
echo 'x // FR-1.1' >code.txt
sdd check >/dev/null 2>&1
out=$(sdd review)
assert_contains "$out" 'plan    approved'
assert_contains "$out" 'check   ✓ passed'
assert_contains "$out" 'untracked: code.txt'
assert_contains "$out" 'FR-1.1     code.txt:1 in_item.txt:1' # FR-47.1: untracked and committed
assert_contains "$out" "FR-1.2     ✗ not named in this item's changes" # FR-47.1, FR-47.2: not old.md
assert_contains "$out" "Requirements → where this item's changes name them outside specs/ (tests should name the FR they prove)"
assert_contains "$out" 'ship does not check it'
assert_contains "$out" 'Filled in by the test (built).'
rm code.txt

# Failing check: exit 1. Zero tests: exit 3. Masked failure: refused. Stdin is closed,
# so a command that reads it cannot swallow the remaining checks.
git config -f .sdd/config --replace-all check.run 'echo boom; exit 4'
out=$(sdd check 2>&1)
assert_eq $? 1
assert_contains "$out" 'rules for this step: .sdd/bin/sdd next'
# A check that writes into the tree says so instead of claiming the next step.
git config -f .sdd/config --replace-all check.run 'echo ok >out.txt'
out=$(sdd check 2>&1)
assert_eq $? 0
assert_contains "$out" 'the check itself created or changed files'
assert_contains "$out" '    out.txt'
rm -f out.txt
# A check that cannot start is a config problem, and says so.
git config -f .sdd/config --replace-all check.run 'no-such-tool -q'
out=$(sdd check 2>&1)
assert_eq $? 1
assert_contains "$out" 'could not run `no-such-tool -q`'
assert_contains "$out" "fix 'run' under [check] in .sdd/config"
git config -f .sdd/config --replace-all check.run 'echo "collected 0 items"'
sdd check >/dev/null 2>&1
assert_eq $? 3
git config -f .sdd/config --replace-all check.run 'echo "10 examples, 0 failures"'
sdd check >/dev/null 2>&1
assert_eq $? 0 "(10 examples is not zero tests)"
git config -f .sdd/config --replace-all check.run 'echo "running 0 tests"; echo "running 12 tests"'
sdd check >/dev/null 2>&1
assert_eq $? 0 "(cargo doc-tests print running 0 tests in healthy runs)"
git config -f .sdd/config --replace-all check.run 'read -r x; echo first'
git config -f .sdd/config --add check.run 'echo second; exit 1'
sdd check >/dev/null 2>&1
assert_eq $? 1 "(the second check must still run)"
git config -f .sdd/config --replace-all check.run 'make test || true'
out=$(sdd check 2>&1)
assert_eq $? 1
assert_contains "$out" 'hides failures'
git config -f .sdd/config --replace-all check.run 'echo ok'

# local/ overrides and extends core prompts.
echo change >>README.md
mkdir -p .sdd/local/prompts
echo "Team rule: pair on every feature." >.sdd/local/prompts/build.append.md
assert_contains "$(sdd next)" 'Team rule: pair on every feature.'
echo "Replaced." >.sdd/local/prompts/build.md
out=$(sdd next)
assert_contains "$out" 'Replaced.'
assert_not_contains "$out" 'BUILD: this is your time'
# FR-60.3: a first approve has nothing to compare; FR-60.2: a changed plan shows what changed.
new_repo replan
sdd new fix "Replan" >/dev/null 2>&1
f=specs/changes/1-replan/item.md
fill "$f" plan
awk '{ print } /^## Expected behaviour$/ { print "The task names a.sh." }' "$f" >"$T/p" && cp "$T/p" "$f"
git commit -qam "docs(1): plan"
out=$(sdd approve 2>&1) || fail "approve failed: $out"
assert_not_contains "$out" 'Plan changes since the last approval'
sed 's/The task names a.sh./The task names b.sh./' "$f" >"$T/p" && cp "$T/p" "$f"
out=$(sdd next 2>&1)
assert_contains "$out" 'Plan changes since the last approval:'
assert_contains "$out" '-The task names a.sh.'
assert_contains "$out" '+The task names b.sh.'
out=$(sdd approve 2>&1) || fail "re-approve failed: $out"
assert_contains "$out" '+The task names b.sh.'

# FR-68.7: a plan quoting the item format (a fenced "## Built") is plan text: its task is listed and
# ticked, the real Built section is still empty, and a plan edit below the fence voids the approval.
new_repo fence
sdd new fix "Fence" >/dev/null 2>&1
f=specs/changes/1-fence/item.md
fill "$f" plan
awk '{ print } /^## Must not change$/ { print "The layout:"; print "```"; print "## Built"; print "what the agent writes"; print "```" }
/^## Test$/ { print "- [ ] T-1.1 Below the fence (test: true)"; print "" }' "$f" >"$T/p" && cp "$T/p" "$f"
git commit -qam "docs(1): plan" && sdd approve >/dev/null 2>&1 || fail "approve failed"
assert_contains "$(sdd task)" '[ ] T-1.1 Below the fence'
assert_contains "$(sdd ls --json)" '"tasks_total":1'
sdd task 'done' T-1.1 >/dev/null 2>&1 || fail "T-1.1 failed: $(sdd task 'done' T-1.1 2>&1)"
grep -q '^- \[x\] T-1.1 Below' "$f" || fail "T-1.1 not ticked"
git commit -qam "fix(1): T-1.1 below the fence"
sdd check >/dev/null 2>&1
assert_contains "$(sdd status)" '"## Built" is not written yet'
maincfg profile.lite.built block
assert_contains "$(sdd ship 2>&1)" 'item 1: "## Built" is not written yet'
sed 's/^- \[x\] T-1.1 Below the fence/- [x] T-1.1 Below the fence, renamed/' "$f" >"$T/p" && cp "$T/p" "$f"
assert_contains "$(sdd status)" 'the plan changed after approval'

# FR-73.4: a chore has no approval step: it says so and commits nothing.
git checkout -q -- . && git switch -q main
out=$(sdd new chore "Tidy up" 2>&1) || fail "new chore failed: $out"
before=$(git rev-parse HEAD)
out=$(sdd approve 2>&1) || fail "approve on a chore failed: $out"
assert_contains "$out" '(chore) has no approval step: tell the agent to build'
assert_eq "$(git rev-parse HEAD)" "$before"
exit 0
