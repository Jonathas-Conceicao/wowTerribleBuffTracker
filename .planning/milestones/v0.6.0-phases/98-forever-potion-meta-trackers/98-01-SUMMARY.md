---
phase: 98-forever-potion-meta-trackers
plan: 01
subsystem: providers
tags: [forever, potions, meta-trackers, item-tracking, cooldowns]
requires:
  - Phase 46/47 tracked-count store (itemTrackedCounts), ns:RefreshTrackedItemCooldowns, ns:ReconcileTrackedItemCounts
provides:
  - ns.META_KEY.POT_HEALTH / POT_MANA / POT_REJUV
  - ns.potionFamilyKeySet, ns.potionFamilyIcon, ns.POTION_FAMILY_KEYS
  - ns:IsPotionFamilyKey, ns:IsPotionFamilyEntry, ns:HasTrackedItemCount (widened ns:IsCooldownSlotEntry)
  - ns:RefreshPotionFamilies, ns:PotionFamilyCount, ns:IsPotionFamilyItem, ns:SeedPotionFamilyTracker
  - MetaItemPotionFamilyProvider (decrement + display info)
affects:
  - Plan 98-02 (Display.lua ApplySlotCount, CDMTab Suggested tiles / AddSuggestedTracker)
tech-stack:
  added: []
  patterns:
    - Forever-only data block (`if ns.CLIENT_IS_FOREVER then`) with derived lookups built once at file load (empty on retail)
    - Runtime minLevel pick with strict greater-than so table order is the tie-break
key-files:
  created: []
  modified:
    - Core.lua
    - Providers.lua
decisions:
  - Discolored Healing Potion line included in the Health family (orchestrator decision, locked CONTEXT wording)
  - Combat Healing/Mana Potion, Battleground Draughts and Wildvine Potion excluded (named in a comment, no IDs)
  - The decrement also mirrors the new value into potionFamilyCount so the Suggested tile count agrees with the tracked count until the next pick
  - The Core.lua comment above ns.potionFamilyKeySet says "the Forever flag" rather than naming CLIENT_IS_FOREVER, to meet the acceptance criterion of no new CLIENT_IS_FOREVER occurrence near META_KEY
metrics:
  duration: ~25 min
  completed: 2026-11-30
  tasks: 2
  files: 2
---

# Phase 98 Plan 01: Forever potion meta-trackers runtime Summary

This plan adds the runtime side of the Forever Health, Mana and Rejuvenation potion meta-trackers. On Forever, each family picks the held potion with the highest required level the player can use. The required level comes from `C_Item.GetItemInfo` at runtime and is never hardcoded. When two potions need the same level, the one listed first in the family table wins. The picked potion's count goes into the existing tracked-count store, and its cooldown goes through `ns:RefreshTrackedItemCooldowns`. When the shown potion's count drops to 0 after a use, including in combat, that family is picked again from cached data. On retail every structure is empty and no provider is registered.

## Tasks

| Task | Name | Commit | Files |
| ---- | ---- | ------ | ----- |
| 1 | Core.lua meta keys, family predicates and level/item-load routing | 8068329 | Core.lua |
| 2 | Providers.lua Forever family table, best-rank pick, count/cooldown integration and decrement provider | 01a4d6b | Providers.lua |

## What was built

- **Core.lua:** adds three new keys to `ns.META_KEY`, plus `ns.potionFamilyKeySet` and `ns.potionFamilyIcon`, declared empty. Adds the `IsPotionFamilyKey`, `IsPotionFamilyEntry` and `HasTrackedItemCount` predicates. `IsCooldownSlotEntry` now also accepts the family keys. The body of `IsBagItemEntry` is unchanged, so a family entry is not editable and never enters the bag use-spell map. `PLAYER_LEVEL_CHANGED`, `PLAYER_LEVEL_UP`, `ITEM_DATA_LOAD_RESULT` and `GET_ITEM_INFO_RECEIVED` are registered through `TryRegisterEvent` and handled in new branches:
  - The level branches pass the level from the event payload to `ns:RefreshPotionFamilies`.
  - The item-load branches re-pick only when the item is a family item and `success` is readable and `true`.
- **Providers.lua:**
  - `POTION_FAMILY_DEFS` lives inside the Forever block and covers 20 item IDs.
  - Lookups derived from it: `ns.POTION_FAMILY_KEYS`, `potionFamilyDefByKey`, `potionItemFamilyKey`.
  - Runtime-only state for the pick, never written to SavedVariables.
  - `PotionMinLevel` requests an item's data load out of combat only, at most once per item per session.
  - `PotionPlayerLevel` uses whichever is higher: the last readable level from a level event, or `UnitLevel`.
  - `PickPotionFamily` is the one pick function, shared by the full refresh and the in-combat re-pick, and allocates no tables.
  - New entry points: `ns:RefreshPotionFamilies`, `ns:PotionFamilyCount`, `ns:IsPotionFamilyItem`, `ns:SeedPotionFamilyTracker`.
  - `RefreshTrackedItemCooldowns`, `ReconcileTrackedItemCounts` and `RefreshItemCatalogue` now also cover the families.
  - `MetaItemPotionFamilyProvider` returns nil on every path. It is inserted into the provider list before `UserSpellProvider`, and the family keys are mapped to it, only when the family table is non-empty.

## Verification

- Task 1: gates 1 to 5 all exit 0. `ns:IsBagItemEntry` is untouched (gate 2 did not return exit code 2). The only `CLIENT_IS_FOREVER` occurrence in Core.lua is the existing assignment.
- Task 2: gates 1 to 6 all exit 0. These passed:
  - `node scripts/reminders-doc-check.js` and its `--selftest`
  - `node scripts/migrate-dryrun.js --selftest` (16 cases)
  - `node scripts/aura-read-gate.js --selftest` (30 cases)
  - `node scripts/aura-read-gate.js`
- `stylua --check .` is clean.
- `git ls-files --eol Core.lua Providers.lua` reads `i/lf w/crlf` for both, and the node CRCR byte test passes for both.
- There is no Lua interpreter on this machine, so `stylua` successfully parsing both files is the only syntax check.
- Post-commit performance review: `PickPotionFamily`, `ns:RefreshPotionFamilies`, `OnTrigger` and the widened `RefreshTrackedItemCooldowns` contain no table constructors. An ordinary cast costs `OnTrigger` one hash lookup.

## Deviations from Plan

**1. [Rule 2 - Consistency] The decrement also updates potionFamilyCount**
- **Found during:** Task 2
- **Issue:** The plan writes the decremented count into `itemTrackedCounts` only. That leaves `ns:PotionFamilyCount(key)`, which Plan 02 reads for the Suggested tile, one higher until the next pick.
- **Fix:** `potionFamilyCount[key] = itemTrackedCounts[key]` right after the decrement. This is one assignment and allocates nothing.
- **Commit:** 01a4d6b

**2. [Acceptance wording] The Core.lua comment avoids the CLIENT_IS_FOREVER token**
- **Found during:** Task 1
- **Issue:** Acceptance requires no new `CLIENT_IS_FOREVER` occurrence near META_KEY. The first draft of the comment named it.
- **Fix:** Reworded the comment to "the Forever flag" and amended the unpushed Task 1 commit.
- **Commit:** 8068329

## Known Stubs

None. Plan 02 owns Display and the CDM tab. `ns:SeedPotionFamilyTracker` and `ns.POTION_FAMILY_KEYS` are not called yet, by design.

## Deferred in-game checks (Phase 102 Testing Pass)

- On Forever, check what `C_Item.GetItemInfo` returns as the required level for each family ID. Check the Discolored line in particular: 4596, 247239, 247240, 247241, 247242, 241650.
- With both Health ladders held, check which potion is shown at levels 3, 12, 21, 35 and 60. At equal levels the plain potion should be shown, and the Discolored potion should be shown where it is the only best rank.
- On a fresh login with uncached potions, check that `ITEM_DATA_LOAD_RESULT` or `GET_ITEM_INFO_RECEIVED` re-picks the family and nothing loops.
- On a level-up, check that the pick moves to the new rank right away, using the level from the event payload.
- In combat, when the shown rank runs out, check that the tile switches to the next held rank, and greys only when the family is empty.
- Check that drinking any family potion stamps the shared 120 s cooldown on every tracked family tile.
- On retail, check there are no family keys, no provider and no errors.

## Self-Check: PASSED

- FOUND: Core.lua, Providers.lua changes
- FOUND: 8068329, 01a4d6b in git log
