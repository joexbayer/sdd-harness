# shellcheck shell=sh
# init: install into the current repo, or update an install from this (newer) copy. Idempotent:
# never overwrites config or .sdd/local/, and never core with uncommitted changes.
[ $# -eq 0 ] || usage_die "usage: $NAME init"
need_repo

target="$ROOT/$DIRNAME"
# source_stamp: STAMP is this sdd's version plus the commit it is copied from (FR-49.1), and
# says when that copy carries uncommitted or unshipped work (FR-49.2, FR-49.3).
source_stamp() {
	STAMP=$(cat "$SDD_HOME/VERSION")
	_c=$(git -C "$SDD_HOME" rev-parse --short=12 HEAD 2>/dev/null) || return 0
	if [ -n "$(git -C "$SDD_HOME" status --porcelain -- . 2>/dev/null)" ]; then
		warn "the sdd you install from ($SDD_HOME) has uncommitted changes, and they are copied too: install from a clean checkout of its base branch"
		STAMP="$STAMP ($_c, uncommitted changes)"
	else
		STAMP="$STAMP ($_c)"
	fi
	_sb=$(git config -f "$SDD_HOME/config" sdd.base 2>/dev/null) || _sb=main
	_br=$(git -C "$SDD_HOME" symbolic-ref --quiet --short HEAD 2>/dev/null) && [ "$_br" != "$_sb" ] &&
		warn "the sdd you install from ($SDD_HOME) is on $_br, not $_sb: unshipped work is copied too"
	return 0
}
if [ "$(cd "$target" 2>/dev/null && pwd -P)" != "$SDD_HOME" ]; then
	if [ ! -d "$target/core" ]; then
		mkdir -p "$target"
		source_stamp
		cp -R "$SDD_HOME/bin" "$SDD_HOME/core" "$SDD_HOME/VERSION" "$target/" || die "copy failed"
		printf '%s\n' "$STAMP" >"$target/VERSION"
		echo "installed $NAME $(cat "$target/VERSION") into $DIRNAME/"
	elif diff -r "$SDD_HOME/bin" "$target/bin" >/dev/null 2>&1 && diff -r "$SDD_HOME/core" "$target/core" >/dev/null 2>&1; then
		echo "$NAME already installed in $DIRNAME/ and up to date"
	elif [ -n "$(git status --porcelain -- "$target/bin" "$target/core")" ]; then
		die "$DIRNAME/bin or $DIRNAME/core has uncommitted changes: commit or discard them first (overrides belong in $DIRNAME/local/)"
	else
		source_stamp
		rm -rf "${target:?}/bin" "${target:?}/core"
		cp -R "$SDD_HOME/bin" "$SDD_HOME/core" "$SDD_HOME/VERSION" "$target/" || die "copy failed"
		printf '%s\n' "$STAMP" >"$target/VERSION"
		echo "updated $NAME in $DIRNAME/ from $SDD_HOME: commit $DIRNAME/bin and $DIRNAME/core (and run $NAME sync <agent> again if you use it)"
	fi
fi
# A `bin/` ignore (Go, .NET build output) also matches $DIRNAME/bin/: the install would be
# committed without its launcher. Quiet once the launcher is tracked.
ign=$(git check-ignore -v "$DIRNAME/bin/$NAME" 2>/dev/null) &&
	warn "$DIRNAME/bin/$NAME is ignored by git (${ign%%	*}): commit it with git add -f, or anchor the pattern to the root (/bin/)"

detect_base() {
	_b=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null) && { echo "${_b#origin/}"; return; }
	for _b in main master; do
		git rev-parse -q --verify "refs/heads/$_b" >/dev/null && { echo "$_b"; return; }
	done
	current_branch || echo main
}

detect_checks() {
	# The repo's own gate, when it has one, beats a guess from the language.
	[ -x scripts/check.sh ] && { echo scripts/check.sh; return 0; }
	[ -f Makefile ] && grep -q '^check:' Makefile && { echo 'make check'; return 0; }
	[ -f go.mod ] && printf '%s\n' 'go vet ./...' 'go test ./...'
	[ -f Cargo.toml ] && echo 'cargo test'
	[ -f package.json ] && grep -q '"test"[[:space:]]*:' package.json && echo 'npm test'
	if [ -f Gemfile ]; then
		if [ -x bin/rails ]; then echo 'bin/rails test'; elif [ -d spec ]; then echo 'bundle exec rspec'; fi
	fi
	# python3 -m: pip often installs pytest without putting its script on PATH. Without pytest the
	# standard library's runner takes over when there are test_*.py files (FR-73.3).
	_py=$(find . -name 'test_*.py' -not -path './.git/*' -not -path './node_modules/*' -not -path './.worktrees/*' 2>/dev/null | head -n 1)
	if [ -f pyproject.toml ] || [ -f pytest.ini ] || [ -f setup.py ]; then
		if python3 -c 'import pytest' >/dev/null 2>&1; then
			echo 'python3 -m pytest'
		elif [ -n "$_py" ]; then
			echo 'python3 -m unittest'
			warn "\"python3 -m unittest\" runs only unittest.TestCase classes in packages: install pytest if your tests are plain functions"
		else
			echo 'python3 -m pytest'
			warn "the gate \"python3 -m pytest\" will fail here: pytest is not installed (edit [check] run in $DIRNAME/config)"
		fi
	elif [ -n "$_py" ]; then
		echo 'python3 -m unittest'
		warn "\"python3 -m unittest\" runs only unittest.TestCase classes in packages: install pytest if your tests are plain functions"
	fi
	return 0
}

config="$target/config"
if [ ! -f "$config" ]; then
	git config -f "$config" sdd.profile standard
	git config -f "$config" sdd.base "$(detect_base)"
	git config -f "$config" standards.use asvs-l2
	checks=$(detect_checks)
	if [ -z "$checks" ] && [ -f Makefile ] && grep -q '^test:' Makefile; then checks='make test'; fi
	if [ -n "$checks" ]; then
		printf '%s\n' "$checks" | while IFS= read -r c; do
			git config -f "$config" --add check.run "$c"
			command -v "${c%% *}" >/dev/null 2>&1 ||
				warn "the gate \"$c\" will fail here: ${c%% *} is not installed (edit [check] run in $DIRNAME/config)"
		done
		echo "checks: $(printf '%s\n' "$checks" | paste -sd ',' - | sed 's/,/, /g')"
		echo "gate    $(printf '%s\n' "$checks" | paste -sd ',' - | sed 's/,/, /g') runs before every ship. Your real per-change gate? If not, edit [check] run in $DIRNAME/config"
	else
		warn "no test command detected: add 'run = <command>' under [check] in $DIRNAME/config"
	fi
	# Secret scanning, when gitleaks is installed: committed keys are the most common leak, and
	# agent-written commits leak more often. Optional by design (C-1); the team can remove it.
	if command -v gitleaks >/dev/null 2>&1; then
		git config -f "$config" --add check.run 'gitleaks dir . --no-banner'
		echo "checks: + gitleaks dir . (secret scanning)"
	else
		echo "tip     install gitleaks and add 'run = gitleaks dir . --no-banner' under [check] to catch committed secrets"
	fi
	echo "standards asvs-l2 (OWASP ASVS level 2). Your own: specs/standards/<name>.md, then add the name to [standards] use"
	echo "wrote $DIRNAME/config (profile standard: ship blocks on an incomplete plan, open tasks and a missing write-up; lite only warns, strict also wants a verifier and your review)"
fi


# gitleaks dir scans ignored files too, and agents keep whole copies of the repo in
# .claude/worktrees/: keep gitleaks' defaults, minus those copies (FR-46.1). A team's own file is
# theirs: only a tip.
if git config -f "$config" --get-all check.run | grep -q '^gitleaks '; then
	if [ ! -f .gitleaks.toml ]; then
		cat >.gitleaks.toml <<'EOF'
# Written by sdd init. gitleaks' default rules, minus copies of the repo that git never commits.
[extend]
useDefault = true

[allowlist]
description = "agent worktrees (Claude Code isolation: worktree): copies git does not commit"
EOF
		# FR-66.3: also skip the directories git ignores now (build/, node_modules/): gitleaks dir
		# would read them all. Ignored files such as .env stay scanned.
		{
			printf "paths = ['''^\\\\.claude/worktrees/''', '''^\\\\.worktrees/'''"
			git ls-files --others --ignored --exclude-standard --directory | grep '/$' | git check-ignore --stdin | grep -vxF -e '.claude/worktrees/' -e '.worktrees/' |
				sed 's/[][\\.*^$+?(){}|]/\\&/g' | while IFS= read -r d; do printf ", '''^%s'''" "$d"; done
			echo ']'
		} >>.gitleaks.toml
		echo "wrote .gitleaks.toml (gitleaks' default rules; skips .claude/worktrees/ and .worktrees/, copies of the repo)"
	elif ! grep -qF '.claude/worktrees' .gitleaks.toml || ! grep -qF '.worktrees/' .gitleaks.toml; then
		echo "tip     .gitleaks.toml: add '^\\.claude/worktrees/' and '^\\.worktrees/' to its allowlist paths, or gitleaks also scans worktree copies of the repo"
	fi
fi
# FR-73.12: Git for Windows checks files out with CRLF (core.autocrlf), which breaks sh scripts and
# the --- block of items: keep both trees at LF. Each line is added once; the rest is left alone.
for _l in "/$DIRNAME/** text eol=lf" "/$SPECS/** text eol=lf"; do
	grep -qxF "$_l" .gitattributes 2>/dev/null && continue
	[ -z "$(tail -c 1 .gitattributes 2>/dev/null)" ] || echo >>.gitattributes
	printf '%s\n' "$_l" >>.gitattributes
done
# Items branch from the base, so an install committed only on another branch vanishes on new.
base=$(git config -f "$config" sdd.base)
cur=$(current_branch)
[ -n "$cur" ] && [ "$cur" != "$base" ] &&
	warn "you are on $cur, not the base $base: new items branch from $base, so commit this install on $base (or merge it there) before $NAME new"

# Managed block in AGENTS.md, between markers; everything outside them is left alone.
start="<!-- $NAME:start -->"
end="<!-- $NAME:end -->"
block=$(cat <<EOF
$start
## Workflow: $NAME
This repo tracks changes with $NAME (\`$DIRNAME/\`). Before changing code, run \`$CMD next\` and follow it.
- One change = one item: \`$SPECS/changes/<id>-<slug>/item.md\` on its own branch.
- Humans plan and review; agents build. Plan with the human (no code), the human approves
  (\`$CMD approve\`), then build hands-off until \`$CMD check\` passes and \`## Built\` is written,
  then walk the human through \`$CMD review\`. Only the human approves, ships and deletes
  remote branches: run \`$CMD approve\`, \`$CMD ship\` or \`$CMD tidy --remote\` only when they ask.
- Be brief: short plain words, only what is needed, in chat and in files.
  Never send the human to read a file: summarise it in chat with an example.
- Handing the human a step: name its skill (\`/$NAME-new\`, \`/$NAME-review\`, \`/$NAME-ship\`) when this
  agent has them (\`$CMD sync <agent>\`), with the command as fallback.
- Start: \`$CMD new <$(types | paste -sd '|' -)> "title"\`
- Risk, not size, decides whether a change needs an item. None for a chore, docs, or a small fix
  with a known cause (its failing test first): commit it as \`chore: …\` or \`fix: …\` on a short branch.
  Login, permissions, money, personal data, stored formats and public interfaces always get one.
- Small bugs and flakes found on the way go in \`$SPECS/followups.md\` (12 lines at most), not an
  item of their own; an item in that area takes 1-3 of them as tasks.
- One commit per task: test, code and tick together.
- Talking to the human: give every ID its name ("item 3 (constitution)", "FR-3.6 (feature
  branches can't edit it)"), keep it short and plain, and explain terms instead of assuming.
$end
EOF
)
if [ ! -f AGENTS.md ]; then
	printf '%s\n' "$block" >AGENTS.md
	echo "created AGENTS.md"
elif grep -qxF "$start" AGENTS.md; then
	B=$block S=$start E=$end awk '
		$0 == ENVIRON["S"] { print ENVIRON["B"]; skip = 1; next }
		skip && $0 == ENVIRON["E"] { skip = 0; next }
		!skip { print }' AGENTS.md >AGENTS.md.tmp && mv AGENTS.md.tmp AGENTS.md
else
	printf '\n%s\n' "$block" >>AGENTS.md
	echo "added the $NAME block to AGENTS.md"
fi

# A GitHub origin: suggest shipping through pull requests (the team decides, in the committed config).
case $(git remote get-url origin 2>/dev/null) in
*github.com[:/]*)
	git config -f "$target/config" --get sdd.forge >/dev/null ||
		echo "tip     origin is on GitHub: add 'forge = github' under [sdd] in $DIRNAME/config to ship through pull requests"
	;;
esac
if [ -n "$(git status --porcelain -- "$DIRNAME" AGENTS.md .gitattributes .gitleaks.toml 2>/dev/null)" ]; then
	add="$DIRNAME AGENTS.md .gitattributes"
	git ls-files --error-unmatch .gitleaks.toml >/dev/null 2>&1 || ! [ -f .gitleaks.toml ] || add="$add .gitleaks.toml"
	echo "next: git add $add && git commit -m \"chore: adopt $NAME\""
	echo "then: $CMD sync <$(SDD_HOME=$target; agents | paste -sd '|' -)>"
	echo "then: $CMD new <type> \"title\""
else
	echo "next: $CMD new <type> \"title\"   (optional: $CMD sync <$(SDD_HOME=$target; agents | paste -sd '|' -)>)"
fi
