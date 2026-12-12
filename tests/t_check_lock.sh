# FR-95.1 FR-95.2 FR-95.3 FR-95.4 one check at a time per machine: the check lock.
. "$SRC/tests/lib.sh"
new_repo
planned_item fix "Locked"
unset SDD_LOCK_HELD
L="$T/own.lock"
export SDD_LOCK="$L"

# FR-95.1: a live holder makes the check wait, saying whom; it runs when the lock is freed.
sleep 60 &
holder=$!
mkdir "$L" && echo "$holder /elsewhere since 14:02" >"$L/owner"
sdd check >"$T/wait.out" 2>&1 &
chk=$!
i=0; while [ $i -lt 40 ] && ! grep -q "waiting for" "$T/wait.out"; do sleep 1; i=$((i+1)); done
kill -0 "$chk" 2>/dev/null || fail "check did not wait: $(cat "$T/wait.out")"
assert_contains "$(cat "$T/wait.out")" "waiting for the check of $holder in /elsewhere (since 14:02)"
rm -rf "$L"
wait "$chk" || fail "check failed after the wait: $(cat "$T/wait.out")"
assert_eq "$(grep -c 'waiting for' "$T/wait.out")" 1 "(says it once per holder)"
kill "$holder"

# FR-95.2: a gone holder and a lock not touched for 5 minutes: removed, said, taken.
sh -c 'exit 0' &
dead=$!
wait "$dead"
mkdir "$L" && echo "$dead /elsewhere since 09:00" >"$L/owner"
touch -t 202001010000 "$L/owner"
out=$(sdd check 2>&1) || fail "check should pass over a stale lock: $out"
assert_contains "$out" "removing the stale lock"
assert_no_file "$L"

# FR-95.3: the lock is freed after a pass and after a fail.
out=$(sdd check 2>&1) || fail "check should pass: $out"
assert_no_file "$L"
setcfg --add check.run 'false'
out=$(sdd check 2>&1) && fail "check should fail: $out"
assert_no_file "$L"
setcfg --unset check.run '^false$'

# FR-95.4: a check inside a check holding the same lock does not wait on itself.
new_repo inner
git config -f .sdd/config --replace-all check.run 'echo inner ok' && git commit -qm inner -- .sdd/config
cd "$T/app" || fail "no app repo"
setcfg --add check.run "cd '$T/inner' && sh '$SRC/.sdd/bin/sdd' check"
out=$(sdd check 2>&1) || fail "nested check should pass without waiting: $out"
assert_no_file "$L"
echo ok
