# FR-99.1 a protected path (a [protect] path glob) puts every gate of the item's type at block at ship.
# FR-99.2 review lists the protected files first. FR-99.3 no protect path, or none touched: judged as now.
# FR-99.4 a fix cannot change protect.*.
. "$SRC/tests/lib.sh"

# built_item <title> <file>: a lite fix that changes <file>, written up with no Verified by line.
built_item() {
	mkdir -p "$(dirname "$2")"
	echo x >"$2" && git add "$2" && git commit -qm "fix(1): code"
	fill "$ITEM" built && git commit -qam "docs(1): built"
}

# FR-99.1 FR-99.2: a protected file with no verifier is refused, naming the path.
new_repo r1
planned_item fix "Login"
maincfg protect.path 'src/auth/*'
built_item Login src/auth/login.sh
out=$(sdd review 2>&1)
assert_contains "$out" 'Protected files changed (strict gates; read these diffs in full)'
assert_contains "$out" '  src/auth/login.sh'
out=$(sdd ship 2>&1)
assert_eq $? 1 "(protected path, no verifier)"
assert_contains "$out" 'protected path src/auth/login.sh: strict gates'
assert_contains "$out" 'not verified (gate verified)'

# FR-99.3: the same set-up touching other files ships with a warning.
new_repo r2
planned_item fix "Button"
maincfg protect.path 'src/auth/*'
built_item Button src/ui/button.sh
out=$(sdd ship 2>&1) || fail "an unprotected change should ship: $out"
assert_contains "$out" 'not verified (gate verified)'
assert_not_contains "$out" 'protected path'

# FR-99.1: a glob with a space is one glob.
new_repo r5
planned_item fix "Spaced"
maincfg protect.path 'src/my dir/*'
built_item Spaced 'src/my dir/a.sh'
assert_contains "$(sdd review 2>&1)" '  src/my dir/a.sh'
out=$(sdd ship 2>&1)
assert_eq $? 1 "(protected glob with a space)"
assert_contains "$out" 'protected path src/my dir/a.sh: strict gates'

# FR-99.3: no [protect] path at all.
new_repo r3
planned_item fix "Plain"
built_item Plain src/auth/login.sh
assert_not_contains "$(sdd review 2>&1)" 'Protected files changed'
out=$(sdd ship 2>&1) || fail "no protect path should ship: $out"
assert_not_contains "$out" 'protected path'

# FR-99.4: a fix that drops protect.path is refused.
new_repo r4
planned_item fix "Drop"
maincfg protect.path 'src/auth/*'
setcfg --unset-all protect.path
built_item Drop src/ui/x.sh
out=$(sdd ship 2>&1)
assert_eq $? 1 "(fix removes protect.path)"
assert_contains "$out" "changes the gates that judge it (protect.path)"
