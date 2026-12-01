---
phase: 98-forever-potion-meta-trackers
plan: 02
subsystem: display, cdm-tab
tags: [forever, potions, meta-trackers, suggested, cooldowns, display]
requires:
  - 98-01 runtime (ns.POTION_FAMILY_KEYS, ns.potionFamilyKeySet, ns.potionFamilyIcon, ns:HasTrackedItemCount, ns:IsPotionFamilyKey/Entry, ns:PotionFamilyCount, ns:SeedPotionFamilyTracker)
provides:
  - On-screen family icon, count and empty-family grey (Display.lua)
  - Cooldowns-tab Suggested family tiles, tracker creation and seeding, tracked-list count and grey (CDMTab.lua)
affects:
  - Phase 100 (tooltip format standardisation reads META_DESCRIPTIONS)
  - Phase 102 (in-game testing pass)
tech-stack:
  added: []
  patterns:
    - Runtime icon fed through ApplyCachedIcon's override argument (no saved iconOverride)
    - Set-index-first boolean guard so non-family entries pay one table index per tick
key-files:
  created: []
  modified:
    - Display.lua
    - CDMTab.lua
decisions:
  - A family's Suggested tile is hidden once that family is tracked (same rule as ITEM-02)
  - Descriptions kept short ("Tracks your best Healing/Mana/Rejuvenation Potion"); Phase 100 standardises tooltips
  - Empty-family grey applies to family entries only; a bag item at 0 keeps full colour
  - Family entries stay non-editable (IsBagItemEntry unchanged in 98-01)
metrics:
  duration: ~15 min
  completed: 2026-11-30
  tasks: 2
  files: 2
---

# Phase 98 Plan 02: Forever potion meta-trackers render and Suggested tiles Summary

This plan adds the visible side of the Forever potion meta-trackers that 98-01 built. On Forever, the Cooldowns tab's Suggested section now shows Health Potion, Mana Potion and Rejuvenation Potion tiles before the bag-item catalogue. Each tile shows the picked rank's icon and count, and is greyed at 0. Dragging a tile creates a seeded `metaItem` tracker. On screen, that tracker draws the picked rank's icon, its count and the shared potion cooldown sweep, and it stays grey while none of the family is held. On retail `ns.POTION_FAMILY_KEYS` and `ns.potionFamilyKeySet` are empty, so no tile is placed and `AddSuggestedTracker` refuses the keys (FPOT-04).

## Tasks

| Task | Name | Commit | Files |
| ---- | ---- | ------ | ----- |
| 1 | Display.lua family icon, count and empty-family grey | 92d4db4 | Display.lua |
| 2 | CDMTab.lua Suggested tiles, tracker creation, tracked-list count and grey; gates and deploy | a71bc4e | CDMTab.lua |

## What was built

- **Display.lua**
  - `ApplyCooldownSlot` now passes `entry.iconOverride or ns.potionFamilyIcon[entry.key]` to `ApplyCachedIcon`. The existing override-change test re-caches the texture, so a rank switch (including the in-combat re-pick) swaps the icon.
  - `ApplySlotCount` branches on `ns:HasTrackedItemCount(entry)`, so a family shows its tracked count, 0 included.
  - `ApplyUserCooldown` computes `empty` (set index first, then `TrackedItemCount == 0`) and `grey = running or empty`. The `_userCdGrey` stamp and `SetDesaturated` now use `grey`. The sweep still uses `running`.
  - The generation-gated no-sweep terminus in `ApplyCooldownSlot` greys an empty family (`_desat = nil`, `SetDesaturated(true)`) and otherwise calls `ClearIconDesaturation` as before. This covers a family whose duration is still 0.
- **CDMTab.lua**
  - `META_DESCRIPTIONS` has three new rows for the family keys.
  - `AddSuggestedTracker` starts `known` from `ns.potionFamilyKeySet[key] == true`. After creating the entry, it calls `ns:SeedPotionFamilyTracker` for a family entry. `itemID` and `iconOverride` stay nil. The header comment lists the fourth key shape.
  - The Cooldowns Suggested branch places one tile per untracked family before the item catalogue. Each tile writes icon, grey (`count == 0`) and count text on every pass. No `C_Item` call is made.
  - Tracked-list tiles read the count before the desaturation call, and make one `SetDesaturated((not loaded) or (isFamily and count == 0))` call per tile. Family tiles now show their count.

## Verification

- Task 1: verify 1, 2 and 3 all exit 0. `ClearIconDesaturation(icon)` occurrences: 8 before and 8 after. `ApplySlotCount` no longer references `IsBagItemEntry`.
- Task 2: verify 1 to 4 all exit 0. These passed:
  - `stylua --check .`
  - `node scripts/reminders-doc-check.js` and its `--selftest` (50 cases)
  - `node scripts/migrate-dryrun.js --selftest` (16 cases; no saved schema change)
  - `node scripts/aura-read-gate.js --selftest` (30 cases)
  - `node scripts/aura-read-gate.js` (1 read in 1 allowlisted reader)
- All 11 of 98-01's verify commands re-run after Task 2: all exit 0.
- `git ls-files --eol` reads `i/lf w/crlf` for Core.lua, Providers.lua, CDMTab.lua and Display.lua. The node CRCR byte test passes for all four.
- The Task 2 commit touches CDMTab.lua only. BuffEngine.lua (`SUGGESTED_KEYS`) is unchanged. CHANGELOG.md, README.md and tools/ are untouched.
- Post-commit performance review:
  - The per-tick additions in `ApplyUserCooldown` and the terminus add one table index per slot for non-family entries, and no table constructors or string concatenation.
  - The Suggested family loop and the tracked-list change add no table constructors and no `C_Item` calls.

## Deploy

`powershell -NoProfile -Command "& .\scripts\install.bat"` deployed 37 files derived from the TOC as `v0.5.8-87-ga71bc4e-dev`. It installed to `_retail_`, `_ptr_`, `_beta_`, `_forever_` and `_classic_era_`. There were no errors, no warnings and no pruned files. The TOC did not change, so `/reload` is enough.

## Deviations from Plan

None. The plan was executed as written.

## Known Stubs

None.

## Deferred in-game checks (Phase 102 Testing Pass)

- On Forever, the Cooldowns Suggested section shows Health, Mana and Rejuvenation tiles in that order, before the item catalogue. Each shows the picked rank's icon and count, and is grey at 0 when none is held.
- Dragging a tile creates a tracker in the target container, and the Suggested tile disappears. A potion drunk just before the drag shows its running sweep at once (seed).
- Drinking any family potion shows the 120 s shared sweep on all three tracked family tiles, in combat too.
- In combat, using the last of the shown rank switches the tile to the next held rank at once. It greys at 0 only when none of the family is left.
- Banking or selling every potion of a family keeps the tile on screen, grey, showing 0. The same holds in the CDM tab's tracked list.
- A level-up switches the shown rank. Check the Discolored Healing Potion line's pick: the plain potion should be preferred at equal level, and Major Discolored at level 60.
- A bag item at count 0 keeps full colour, as before.
- The tooltip on a family tile shows its description line.
- On retail, no family tiles are shown and there are no errors.

## Self-Check: PASSED

- FOUND: Display.lua and CDMTab.lua changes
- FOUND: 92d4db4, a71bc4e in git log
