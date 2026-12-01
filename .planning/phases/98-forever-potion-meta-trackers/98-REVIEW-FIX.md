---
phase: 98-forever-potion-meta-trackers
source: [98-REVIEW.md]
status: partial
fixed: [WR-01, IN-02]
deferred: [IN-01, IN-03, IN-04, IN-05]
date: 2026-11-30
---

# Phase 98 Review Fix Report

Applied by the orchestrator with the user AFK (conservative choice: fix the warning and the
cheap fail-safe guard; leave behaviour/scope questions for later phases).

## Fixed

- **WR-01** (`Providers.lua`, MetaItemPotionFamilyProvider OnTrigger): the decrement now
  compares the cast's spellID with the use-spell of the shown rank
  (`potionItemUseSpell[potionFamilyBest[key]] == spellID`) instead of the reverse-mapped item
  ID, so a Discolored potion sharing a spell with its plain twin can no longer block the
  decrement. The single-family re-pick skips the shown item.
- **IN-02** (`Providers.lua`, PotionMinLevel): capability guard on `C_Item.GetItemInfo`
  before the first-ever call to it, so a client without it returns nil instead of erroring
  at login.

## Deferred

- **IN-01** (Discolored potion shown over the plain one at levels 5-11 and 60): follows the
  locked CONTEXT inclusion; raise at Release Review, check in Phase 102.
- **IN-03** (item-load/level events registered on retail): no-op there; Phase 101 cleanup.
- **IN-04** (duplicated Suggested tile loop / guarded cooldown read): Phase 101 cleanup.
- **IN-05** (out-of-combat double decrement if BAG_UPDATE precedes the cast event): same
  ordering as the existing bag-item tracking it reuses; add the event order to the
  Phase 102 in-game checks.

## Checks

`stylua .` clean; `git ls-files --eol Providers.lua` = `i/lf w/crlf attr/text eol=crlf`; node
CRCR byte test ok; aura-read-gate (plain and `--selftest`), migrate-dryrun `--selftest`,
reminders-doc-check `--selftest` pass.
