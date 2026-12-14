# FR-1.8 ship: gates, archive, fast-forward base (checked out elsewhere or not), rollback on
# failure, never push. FR-89.1 a spike does not ship alone. FR-1.13 no code before approval.
# FR-7.4 a branch pushed before the rebase is still deleted.
. "$SRC/tests/lib.sh"
new_repo
git init -q --bare "$T/remote.git"
git remote add origin "$T/remote.git"
git push -q origin main
remote_before=$(git ls-remote --heads origin)

# --- the whole loop in one checkout: plan, approve, build, write up, ship
planned_item fix "Off by one"
echo fixed >code.txt
git add code.txt && git commit -qm "fix(1): code"
fill "$ITEM" built
git commit -qam "docs(1): built"
out=$(sdd ship 2>&1) || fail "ship failed: $out"
assert_contains "$out" 'shipped 1 into main'
assert_contains "$out" 'next    git push origin main' # FR-73.9: a remote exists
assert_eq "$(git symbolic-ref --short HEAD)" main
git rev-parse -q --verify refs/heads/fix/1-off-by-one >/dev/null && fail "item branch should be deleted"
assert_file code.txt
a=specs/archive/1-off-by-one/item.md
assert_file "$a"
assert_contains "$(cat "$a")" 'status: shipped'
assert_eq "$(git log -1 --format=%s)" 'docs(1): ship fix "Off by one"'

# --- gates: unapproved, code before approval, untracked files, failing check
sdd new feature "Unapproved" >/dev/null 2>&1
fill specs/changes/2-unapproved/item.md
git commit -qam "docs(2): plan and built"
out=$(sdd ship 2>&1)
assert_eq $? 1
assert_contains "$out" 'not approved'

echo early >early.txt
git add early.txt && git commit -qm "feat(2): code before approval"
sdd approve >/dev/null 2>&1 || fail "approve failed"
out=$(sdd ship 2>&1)
assert_eq $? 1
assert_contains "$out" 'code was committed before the plan was approved'
assert_contains "$out" '(' # FR-83.3 names the files
assert_contains "$out" ': early.txt)'
git switch -q main

planned_item chore "Bump"
fill "$ITEM" built
git commit -qam "docs(3): built"
echo "not added" >helper.sh
out=$(sdd ship 2>&1)
assert_eq $? 1 "(untracked files would ship unchecked)"
assert_contains "$out" 'commit, stash or ignore'
rm helper.sh
setcfg --replace-all check.run 'exit 1'
out=$(sdd ship 2>&1)
assert_eq $? 1 "(failing check blocks)"
assert_eq "$(git symbolic-ref --short HEAD)" chore/3-bump
assert_file specs/changes/3-bump/item.md
setcfg --replace-all check.run 'echo ok'

# --- rollback: a failure after archiving leaves the item open, and ship can run again.
# main is checked out in another worktree with an uncommitted edit the item conflicts with.
git worktree add -q "$T/base" main
echo "conflicting edit" >>"$T/base/README.md"
echo "change" >>README.md
git commit -qam "chore(3): touch README"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(base worktree has a conflicting uncommitted edit)"
assert_contains "$out" 'could not fast-forward'
assert_eq "$(git log -1 --format=%s)" 'chore(3): touch README' "(ship rolled back)"
assert_file specs/changes/3-bump/item.md
git -C "$T/base" checkout -q README.md
out=$(sdd ship 2>&1) || fail "second ship failed: $out"
assert_contains "$out" 'shipped 3 into main'
assert_file "$T/base/specs/archive/3-bump/item.md"
git worktree remove --force "$T/base"
git switch -q main

# --- worktree: base checked out in the main checkout, rebased because main moved
sdd new feature "Wider" --worktree >/dev/null 2>&1 || fail "new --worktree failed"
cd "$T/app/.worktrees/4" || exit 1
fill specs/changes/4-wider/item.md plan
git commit -qam "docs(4): plan"
sdd approve >/dev/null 2>&1 || fail "approve in worktree failed"
echo wide >wide.txt
git add -A && git commit -qm "feat(4): wide"
fill specs/changes/4-wider/item.md built
git commit -qam "docs(4): built"
echo "main moved" >"$R/moved.txt"
git -C "$R" add moved.txt && git -C "$R" commit -qm "unrelated"
out=$(sdd ship 2>&1) || fail "worktree ship failed: $out"
assert_contains "$out" 'rebased onto main'
assert_contains "$out" 'this worktree and branch feature/4-wider stay until tidy'   # FR-7.5
assert_file "$R/wide.txt"
assert_file "$R/moved.txt"
assert_file "$R/specs/archive/4-wider/item.md"
assert_eq "$(git -C "$R" symbolic-ref --short HEAD)" main

# --- rebase conflict: refused, branch left as it was
cd "$R" || exit 1
planned_item feature "Clash"
fill "$ITEM" built
echo "mine" >moved.txt
git add -A && git commit -qm "feat(5): conflicting"
git switch -q main
echo "theirs" >moved.txt
git commit -qam "main changes moved.txt"
git switch -q feature/5-clash
before=$(git rev-parse HEAD)
out=$(sdd ship 2>&1)
assert_eq $? 1
assert_contains "$out" 'rebase onto main hit conflicts'
assert_eq "$(git rev-parse HEAD)" "$before"
git switch -q main

# --- FR-89.1: a spike does not ship alone
planned_item spike "Try queue"
fill "$ITEM" built
git add -A && git commit -qm "spike findings"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(a spike does not ship alone)"
assert_contains "$out" 'spike 6 ships with the item that acts on it: .sdd/bin/sdd new <type> "title" --from 6'
git switch -q main

assert_eq "$(git ls-remote --heads origin)" "$remote_before" "(ship must never push)"

# --- FR-7.4: a branch pushed before ship rebased it differs from its pushed copy (git branch -d
# would refuse), yet every commit is on main, so ship deletes it.
new_repo pushed
git init -q --bare "$T/pushed.git" && git remote add origin "$T/pushed.git" && git push -q origin main
planned_item fix "Pushed early"
echo fixed >fix.txt && git add fix.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built" && git push -q -u origin HEAD
git switch -q main && echo other >other.txt && git add other.txt && git commit -qm "main moves"
git switch -q fix/1-pushed-early
out=$(sdd ship 2>&1) || fail "ship failed: $out"
assert_contains "$out" "rebased onto main"
assert_contains "$out" "branch fix/1-pushed-early deleted"
git rev-parse -q --verify refs/heads/fix/1-pushed-early >/dev/null && fail "pushed branch should be deleted"

# FR-68.4: an approved strict feature relabelled hotfix (no tasks, verifier or review gate) does not ship.
new_repo swap
setcfg sdd.profile strict
planned_item feature "Swap"
sed 's/^type: feature/type: hotfix/' "$ITEM" >"$T/f" && cp "$T/f" "$ITEM"
echo code >code.txt && fill "$ITEM" built && git add -A && git commit -qm "fix(1): code"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(type changed after the item was opened)"
assert_contains "$out" 'item 1 was opened as feature: its type cannot change (now hotfix); open a new item'
assert_not_contains "$(git log --format=%s main)" 'ship'
# FR-68.4: a rename of the item folder in the same commit does not hide the type it was opened with.
new_repo swap2
setcfg sdd.profile strict
planned_item feature "Swap"
git mv specs/changes/1-swap specs/changes/1-swap2
sed 's/^type: feature/type: hotfix/' specs/changes/1-swap2/item.md >"$T/f" && cp "$T/f" specs/changes/1-swap2/item.md
git add -A && git commit -qm "docs(1): rename"
echo code >code.txt && fill specs/changes/1-swap2/item.md built && git add -A && git commit -qm "fix(1): code"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(type changed with a folder rename)"
assert_contains "$out" 'item 1 was opened as feature: its type cannot change (now hotfix); open a new item'
# --- FR-72.4: an id already on main under another name warns at ship; the ship goes through.
new_repo twin
planned_item fix "Ident B"
echo fixed >fix.txt && git add fix.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
git switch -q main && mkdir -p specs/archive/1-ident-a && printf -- '---\nid: 1\ntype: fix\ntitle: Ident A\nstatus: shipped\n---\n# 1 Ident A\n' >specs/archive/1-ident-a/item.md
git add -A && git commit -qm "docs(1): ship fix Ident A"
git switch -q fix/1-ident-b
out=$(sdd ship 2>&1) || fail "ship failed: $out"
assert_contains "$out" 'warning: id 1 is also 1-ident-a on main'
assert_file specs/archive/1-ident-b/item.md

# --- FR-73.9: a failing check shows the last 5 lines of its log; a local ship with no remote
# suggests no push; a linked worktree's cleanup hint quotes a path with a space.
new_repo "my app"
setcfg --replace-all check.run 'test -f ok.txt || { for i in 1 2 3 4 5 6 7; do echo "line $i"; echo; done; exit 1; }'
planned_item fix "Loud"
echo fixed >fix.txt && git add fix.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(failing check)"
assert_contains "$out" 'check failed (log: '
assert_contains "$out" 'line 7'
assert_contains "$out" 'line 4'
assert_not_contains "$out" 'line 3'
echo ok >ok.txt && git add ok.txt && git commit -qm 'fix(1): ok'
out=$(sdd ship 2>&1) || fail "ship failed: $out"
assert_not_contains "$out" 'git push'
new_repo "my app2"
sdd new fix "Wt" --worktree >/dev/null 2>&1 || fail "new --worktree failed"
cd "$T/my app2/.worktrees/1" || exit 1
f=$(echo specs/changes/1-*/item.md)
fill "$f" plan && git add -A && git commit -qm "docs(1): plan"
sdd approve >/dev/null 2>&1 || fail "approve failed"
echo fixed >fix.txt && git add fix.txt && git commit -qm "fix(1): code"
fill "$f" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1) || fail "ship from a worktree failed: $out"
assert_contains "$out" "cleanup cd '/"
assert_contains "$out" "my app2' && .sdd/bin/sdd tidy"

# --- FR-73.8: a hand tick is told first, even with no commit naming the task.
new_repo hand
planned_item fix "Hand" tasks
sed 's/^- \[ \] T-1.1 /- [x] T-1.1 /' "$ITEM" >"$T/f" && cp "$T/f" "$ITEM"
fill "$ITEM" built
git commit -qam "fix(1): ticked by hand"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(a hand tick)"
assert_contains "$out" 'ticked without .sdd/bin/sdd task done: T-1.1 (untick them and run task done)'
assert_not_contains "$out" 'no commit names them'
# FR-73.9: the push hint names the configured remote, not origin.
new_repo
git init -q --bare "$T/up.git" && git remote add upstream "$T/up.git" && git push -q upstream main
setcfg sdd.remote upstream
planned_item fix "Up"
echo up >up.txt && git add up.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1) || fail "ship failed: $out"
assert_contains "$out" 'next    git push upstream main'
# FR-75.1: a fix that changes [check] is refused naming the keys; a chore may; [sdd] edits may.
new_repo
planned_item fix "Weak check"
setcfg --replace-all check.run true
echo w >w.txt && git add w.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(fix edits check.run)"
assert_contains "$out" "item $(sed -n 's/^id: //p' "$ITEM"): changes the check that judges it (check.run): change [check] in a chore"
new_repo
planned_item chore "Strong check"
setcfg --replace-all check.run true
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1) || fail "chore changing [check] should ship: $out"
new_repo
planned_item fix "Other section"
setcfg sdd.remote origin
echo o >o.txt && git add o.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1) || fail "a [sdd] edit should ship: $out"
# FR-98.1: a fix that changes a gate key is refused naming it; FR-98.3: a chore may.
new_repo
planned_item fix "Lite profile"
setcfg sdd.profile standard
echo p >p.txt && git add p.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(fix edits sdd.profile)"
assert_contains "$out" "item $(sed -n 's/^id: //p' "$ITEM"): changes the gates that judge it (sdd.profile): change them in a chore"
new_repo
planned_item fix "Gate off"
setcfg type.fix.verified off
echo g >g.txt && git add g.txt && git commit -qm "fix(1): code"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(fix edits type.fix.verified)"
assert_contains "$out" "(type.fix.verified): change them in a chore"
new_repo
planned_item chore "Strict profile"
setcfg sdd.profile strict
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1) || fail "chore changing sdd.profile should ship: $out"
# FR-75.1: a duplicated run line, and a deleted config, still name the key, with no git noise.
new_repo
planned_item fix "Twice"
setcfg --add check.run "$(git config -f .sdd/config --get-all check.run | head -n 1)"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(fix duplicates a run line)"
assert_contains "$out" "(check.run): change [check] in a chore"
new_repo
planned_item fix "Gone"
git rm -q .sdd/config && git commit -qm "fix(1): no config"
fill "$ITEM" built && git commit -qam "docs(1): built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(fix deletes .sdd/config)"
assert_contains "$out" "(check.run): change [check] in a chore"
assert_not_contains "$out" "unable to resolve"
# FR-83.4: approve warns about a [check] change and still approves.
new_repo
sdd new fix "Weak approve" >/dev/null 2>&1
ITEM=$(ls specs/changes/*/item.md)
fill "$ITEM" plan
setcfg --replace-all check.run true
git add "$ITEM" && git commit -qm "docs: plan"
out=$(sdd approve 2>&1) || fail "approve failed: $out"
assert_contains "$out" "⚠ item $(sed -n 's/^id: //p' "$ITEM"): changes the check that judges it (check.run): change [check] in a chore"
assert_contains "$out" 'approved by'
# FR-88.1: an unknown approved level (as a crashed gate_level's empty one) blocks ship.
new_repo bogus
setcfg type.feature.approved bogus
sdd new feature "Bogus" >/dev/null 2>&1
fill specs/changes/1-bogus/item.md
git commit -qam "docs(1): plan and built"
out=$(sdd ship 2>&1)
assert_eq $? 1 "(unknown approved level)"
assert_contains "$out" 'not approved'
exit 0
