# How to run this app
sdd is a CLI: no server. "The app" is sdd run inside a scratch git repo.

## Start
d=$(mktemp -d) && cd "$d" && git init -q && echo hi >README.md && git add . && git commit -qm init &&
<repo>/.sdd/bin/sdd init && git add -A && git commit -qm adopt
(Not install.sh: it installs sdd on your PATH.)

## Ready
`.sdd/bin/sdd next` in "$d" says "To start a change, pick the type that fits and run: .sdd/bin/sdd new …".

## Drive
The CLI itself, under the shell in question: `sh .sdd/bin/sdd …` and `dash .sdd/bin/sdd …`.
A hook: `printf '%s' '<hook JSON>' | .sdd/bin/sdd hook <event>`.

## Evidence
A transcript: the commands and their output (`script` or `cmd 2>&1 | tee`), plus `git log --oneline` for commits.

## Stop
`rm -rf "$d"` (only the scratch repo you made).

## Features
- new · `sdd new feature "x" --worktree` · a branch, a worktree under .worktrees/, one commit with the item
- next · `sdd next` · the current phase and its prompt
- approve · `sdd approve` on a planned feature · `approved:` set, a "docs(<id>): approve plan" commit
- task done · `sdd task done T-<id>.1` · the box ticked only when its test passes
- check · `sdd check` · "✓ check passed for item <id>" or the failing command's output
- review · `sdd review` · check, verify, since, evidence lines and the constitution list
- ship · `sdd ship` · the item archived on the base (or a PR with forge = github)
- tidy · `sdd tidy` · shipped items' branches and worktrees removed
- hook · `sdd hook stop` with a Claude/Codex JSON · block or warn per the finish gate
