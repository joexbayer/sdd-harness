---
id: 98
type: feature
title: An item cannot loosen the gates that judge it
status: shipped
created: 2026-12-14
approved: 26e9a7cd937dde1df03b5f5f2fe6f6a6a2046e9b 2026-12-14 joexbayer
shipped: 2026-12-14
---
# 98 An item cannot loosen the gates that judge it

## Why
An item branch can edit .sdd/config to set `profile = lite`, drop a gate from `gates`, or set a type's gate
to off, and ship then judges the item by those weaker rules. Review only lists the file as sensitive.
Factory's "Earning autonomy" talk (AI Engineer Code 2026): the risk judge reads its policy from main, so
a change cannot rewrite its own rules. sdd already does this for [check] (FR-75.1, check_edited) and for
the constitution (constitution_guard), not for the gates.

## What changes
US-98.1 As a human shipping an item I know it was judged by the gates on the base branch, so that an
  item cannot pass by loosening its own rules.
FR-98.1 WHEN an item that is not a chore changes, from where it branched, any value of sdd.profile,
  sdd.gates, profile.*, type.* or standards.* in .sdd/config THE SYSTEM SHALL refuse to ship it,
  naming the keys.
  e.g. a fix sets `profile = lite` → ✗ item 1: changes the gates that judge it (sdd.profile): change
  them in a chore
FR-98.2 WHEN review runs on such an item THE SYSTEM SHALL warn with the same line.
  e.g. `sdd review` → ⚠ item 1: changes the gates that judge it (type.fix.verified): change them in a chore
FR-98.3 WHEN a chore changes those keys, or any item changes other [sdd] keys (e.g. sdd.remote) THE
  SYSTEM SHALL ship it as now.
  e.g. a chore sets `profile = strict` → ships

## Not in scope (optional)
- The user's own ~/.config/sdd/config: it only applies where the project sets nothing.
- Reading the gates from the base branch instead of refusing: a refusal is what [check] already does,
  and it is one rule to learn.

## How
common.sh: check_edited (FR-75.1) becomes config_edited <regex> <what>, called twice:
  config_edited '^check\.' "the check that judges it ... change [check] in a chore"   (unchanged text)
  config_edited '^(sdd\.(profile|gates)|profile\.|type\.|standards\.)' "the gates that judge it ..."
ship.sh:197 and review.sh:50 call both.
D-98.1 Any change to those keys is refused, stricter too, because telling stricter from looser across
  profiles, types and gate lists is complex and a chore is the place for policy changes.
D-98.2 Same merge-base comparison as check_edited (common.sh:1276), so a rebase never trips it.

## Security
- An item could weaken its own gates → FR-98.1 refuses it at ship, FR-98.2 warns at review.
Standards: plain-writing (messages)

## Questions (optional)


## Done when
DOD-98.1 `sdd check` passes and `SDD_PERF=1 sh tests/run.sh /bin/sh` passes.

## Tasks (optional)
- [x] T-98.1 Tests for gate-key edits, FR-98.1 FR-98.2 FR-98.3 (files: tests/t_ship.sh, tests/t_reviewed.sh; test: SRC=$PWD SH=dash dash tests/t_ship.sh && SRC=$PWD SH=dash dash tests/t_reviewed.sh; size: S; expect: fail)
- [x] T-98.2 config_edited for [check] and the gate keys, in ship and review, FR-98.1 FR-98.2 FR-98.3 (files: .sdd/core/lib/common.sh, .sdd/core/cmd/ship.sh, .sdd/core/cmd/review.sh; test: SRC=$PWD SH=dash dash tests/t_ship.sh && SRC=$PWD SH=dash dash tests/t_reviewed.sh; size: S)

## Built
- FR-98.1 to FR-98.3: .sdd/core/lib/common.sh ~1274 config_edited <regex> <what> <hint> (the old check_edited
  body); check_edited now calls it for `^check\.` (message unchanged) and for
  `^(sdd\.(profile|gates)|profile\.|type\.|standards\.)` ("changes the gates that judge it (<keys>): change
  them in a chore"). ship.sh:197, review.sh:50 and approve.sh:58 already call check_edited, so all three
  report both; approve now also warns on gate keys.
- Tests: tests/t_ship.sh (a fix setting sdd.profile or type.fix.verified is refused; a chore setting
  sdd.profile ships; sdd.remote stays free), tests/t_reviewed.sh (the review warning). tests/lib.sh gets
  `maincfg` (set config on main, rebase the item onto it), used where older tests set gate keys on an item
  branch: t_reviewed, t_verified, t_phase, t_batch, t_task, t_forge.
- Security pass (lead): this closes a hole (an item lowering its own gates); no new input.
- Full check not run yet. Builder: Sonnet; verifier: Opus (15 test files under dash, mutations).
- Follow-ups (nits): the regex has no end anchor (sdd.profiles would match; no such key today); when
  [check] and gate keys both change, ship shows the second line without the `sdd:` prefix. Pre-existing:
  approve judges the analyzed gate by the branch's config.
Verified by: claude-opus-5-5 at b0d6447: 3 of 3 FRs proven; nits: unanchored regex, unprefixed second ship line

## Review (optional)
<!-- What to change, one per line (the agent writes what the human asks). The agent works through them
and says under "## Built" what it changed for each. -->
