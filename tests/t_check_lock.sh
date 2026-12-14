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
sleep 5 # two more rounds of the wait loop: still said once
rm -rf "$L"
wait "$chk" || fail "check failed after the wait: $(cat "$T/wait.out")"
assert_eq "$(grep -c 'waiting for' "$T/wait.out")" 1 "(says it once per holder)"
kill "$holder"

# FR-95.2: a gone holder and a lock not touched for 5 minutes: removed, said, taken.
sh -c 'exit 0' &
dead=$!
wait "$dead"
mkdir "$L" && echo "$dead /elsewhere since 09:00" >"$L/owner"
# A gone holder alone is not enough: the lock was touched within 5 minutes, so the check waits.
sdd check >"$T/stale.out" 2>&1 &
chk=$!
i=0; while [ $i -lt 40 ] && ! grep -q "waiting for" "$T/stale.out"; do sleep 1; i=$((i+1)); done
sleep 3
assert_not_contains "$(cat "$T/stale.out")" "removing the stale lock"
kill -0 "$chk" 2>/dev/null || fail "check did not wait on a fresh lock: $(cat "$T/stale.out")"
touch -t 202001010000 "$L/owner"
wait "$chk" || fail "check should pass over a stale lock: $(cat "$T/stale.out")"
assert_contains "$(cat "$T/stale.out")" "removing the stale lock"
assert_no_file "$L"

# FR-95.3: the lock is freed after a pass and after a fail.
out=$(sdd check 2>&1) || fail "check should pass: $out"
assert_no_file "$L"
setcfg --add check.run 'false'
out=$(sdd check 2>&1) && fail "check should fail: $out"
assert_no_file "$L"
setcfg --unset check.run '^false$'
# FR-95.3: Ctrl-C (TERM here) frees the lock too.
setcfg --add check.run 'sleep 30'
sdd check >"$T/int.out" 2>&1 &
chk=$!
i=0; while [ $i -lt 40 ] && [ ! -s "$L/owner" ]; do sleep 1; i=$((i+1)); done
kill -TERM "$(cut -d ' ' -f 1 "$L/owner")"
wait "$chk"
assert_eq $? 130 "(TERM exits 130)"
assert_no_file "$L"
setcfg --unset check.run '^sleep 30$'
# A lock folder that cannot exist: say so, never wait in silence.
out=$(SDD_LOCK="$T/nope/x.lock" sdd check 2>&1) && fail "check should refuse: $out"
assert_contains "$out" "cannot make the check lock $T/nope/x.lock"

# FR-95.4: a check inside a check holding the same lock does not wait on itself.
new_repo inner
git config -f .sdd/config --replace-all check.run 'echo inner ok' && git commit -qm inner -- .sdd/config
cd "$T/app" || fail "no app repo"
setcfg --add check.run "cd '$T/inner' && sh '$SRC/.sdd/bin/sdd' check"
out=$(sdd check 2>&1) || fail "nested check should pass without waiting: $out"
assert_no_file "$L"
echo ok
