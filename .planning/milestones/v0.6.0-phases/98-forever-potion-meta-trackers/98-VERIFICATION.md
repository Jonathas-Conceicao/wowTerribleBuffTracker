---
phase: 98-forever-potion-meta-trackers
verified: 2026-12-01T00:00:00Z
status: passed
score: 14/14 must-haves verified (code level); in-game behaviour deferred to Phase 102
overrides_applied: 0
human_verification:
  - test: "Forever: open the CDM, Cooldowns tab, Suggested section"
    expected: "Health Potion, Mana Potion and Rejuvenation Potion tiles, in that order, before the item catalogue; each shows the picked rank's icon and count; grey with 0 when none of the family is held; tooltip shows the description line"
    why_human: "Visual, needs the live client (deferred to Phase 102)"
  - test: "Forever: drag each family tile into a Cooldowns container"
    expected: "A tracker is created, the Suggested tile disappears, the placed tile shows the picked rank's icon and count; a potion drunk just before the drag shows its running sweep at once (seed)"
    why_human: "Drag/drop and SavedVariables write, live client only (deferred to Phase 102)"
  - test: "Forever: drink any family potion, in and out of combat"
    expected: "All tracked family tiles show the shared 120s sweep, readable in combat, and grey while running"
    why_human: "Depends on BAG_UPDATE_COOLDOWN / C_Item.GetItemCooldown readability in combat on the live client (deferred to Phase 102)"
  - test: "Forever: use the last potion of the shown rank in combat, with a lower rank still held"
    expected: "The tile switches to the next held rank at once; it greys at 0 only when no potion of the family is left"
    why_human: "In-combat decrement and re-pick from cached minLevels; needs the live client (deferred to Phase 102)"
  - test: "Forever: bank or sell every potion of a family (out of combat)"
    expected: "The tile stays on screen, desaturated, showing 0; same in the CDM tab's tracked list"
    why_human: "Visual, live client (deferred to Phase 102)"
  - test: "Forever: runtime required levels and the Discolored Healing Potion line"
    expected: "C_Item.GetItemInfo returns a readable minLevel for every family ID (4596, 247239, 247240, 247241, 247242, 241650 in particular). With both Health ladders held, check the shown potion at levels 3, 12, 21, 35 and 60. The plain potion wins at an equal level. Review IN-01: Minor Discolored (req 5) beats Lesser Healing (req 3) at 5-11, and Major Discolored (req 60) beats Major Healing (req 45) at 60. Confirm with the user that this is intended."
    why_human: "Runtime item data and a user decision on the pick rule (deferred to Phase 102)"
  - test: "Forever: level up (and a level sync if available)"
    expected: "The shown rank moves to the newly usable rank immediately"
    why_human: "PLAYER_LEVEL_UP/PLAYER_LEVEL_CHANGED payload behaviour on the live client (deferred to Phase 102)"
  - test: "Forever: fresh login with uncached potions in the bags"
    expected: "ITEM_DATA_LOAD_RESULT or GET_ITEM_INFO_RECEIVED re-picks the family once data arrives; no request/event loop, no Lua error"
    why_human: "Item cache state only exists in the live client (deferred to Phase 102)"
  - test: "Forever: drink the shown potion out of combat and watch the count (review IN-05)"
    expected: "Count drops by exactly 1. If BAG_UPDATE_DELAYED lands before UNIT_SPELLCAST_SUCCEEDED, the count could drop twice and switch rank wrongly until the next bag change. Record which order the events arrive in."
    why_human: "Event order is unmeasured (deferred to Phase 102)"
  - test: "Forever: a tracked bag item at count 0"
    expected: "Keeps full colour, as before this phase"
    why_human: "Visual regression check (deferred to Phase 102)"
  - test: "Retail: open the CDM Cooldowns tab, play normally"
    expected: "No potion family tiles; no Lua error; nothing else changed"
    why_human: "Client-specific runtime (deferred to Phase 102)"
---

# Phase 98: Forever Potion Meta-Trackers Verification Report

**Phase Goal:** A Forever player can track their best Health, Mana and Rejuvenation Potion and the shared potion cooldown from one tile each
**Verified:** 2026-12-01
**Status:** human_needed (all in-game items deferred to the Phase 102 Testing Pass)
**Re-verification:** No, this is the initial verification

## Goal Achievement

### Observable Truths

Must-haves merged from the four ROADMAP success criteria (SC1-SC4), 98-01-PLAN (P1-T1..T7) and 98-02-PLAN (P2-T1..T5). P2-T1 restates SC1 and P2-T4 restates SC4, so the roadmap wording is kept for those two.

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1 / P2-T1: on Forever the Cooldowns Suggested section offers Health, Mana, Rejuvenation (in that order, before the item catalogue); none on retail | VERIFIED (code) | CDMTab.lua Suggested branch (`def.key == "suggested" and ns.tbtActiveCategory == "spells"`) loops `ipairs(ns.POTION_FAMILY_KEYS)` before `ns:ItemCatalogue()`, placing a tile per untracked family. `ns.POTION_FAMILY_KEYS` is built from `POTION_FAMILY_DEFS`, which is only filled inside `if ns.CLIENT_IS_FOREVER then` (Providers.lua). `CLIENT_IS_FOREVER` is assigned at Core.lua:928, and Core.lua loads before Providers.lua (TOC lines 13/15). Order Health, Mana, Rejuv comes from table order. On retail the list is empty, so no tile is placed, and `AddSuggestedTracker` refuses the key because `ns.potionFamilyKeySet` is empty |
| 2 | SC2: each tile shows the highest usable rank in the bags with that rank's count, and follows the bags | VERIFIED (code) | `PickPotionFamily` walks the held items (`GetItemCount > 0`), takes `minLevel <= level and minLevel > bestMinLevel`, and writes `potionFamilyBest`, `potionFamilyCount` and, for a tracked key, `itemTrackedCounts[key]`. Re-picks run from `ReconcileTrackedItemCounts` (PLAYER_ENTERING_WORLD, PLAYER_REGEN_ENABLED, BAG_UPDATE_DELAYED), from `RefreshItemCatalogue` (CDM open via StartPreview, coalesced BAG_UPDATE rebuild), from the level and item-load branches in Core.lua, and from the in-combat single-family re-pick. Gaining a potion in combat is not shown until combat ends, the same as existing bag items |
| 3 | SC3 / P1-T6: using a potion shows the shared 120s cooldown, readable in combat | VERIFIED (code) / in-game: human | `RefreshTrackedItemCooldowns` now covers `IsBagItemEntry or IsPotionFamilyEntry`. It reads `C_Item.GetItemCooldown` from `potionFamilyBest[key]`, falling back to `def.items[1]`, and writes `entry.duration` and `ns.cooldownStarts[key]`. It runs from the BAG_UPDATE_COOLDOWN branch and from the provider's `OnTrigger` for any family potion. Display draws it via `ApplyUserCooldown`, using `ns:CooldownDuration` (entry.duration) and `cooldownStarts`. Readability in combat is the 999.6 measurement and needs the game to confirm |
| 4 | SC4 / P2-T4: no potion of the family held -> tile stays, desaturated, count 0 (on screen and in the CDM tab) | VERIFIED (code) | Count: `ApplySlotCount` branches on `ns:HasTrackedItemCount(entry)` into `ApplyItemCount`, which writes "0". Grey: `ApplyUserCooldown` computes `grey = running or empty`, and the generation-gated terminus in `ApplyCooldownSlot` calls `SetDesaturated(true)` for an empty family when duration is 0. Re-run is guaranteed because `RefreshPotionFamilies` and `OnTrigger` call `MarkCooldownsDirty`. The tile stays because `IsCooldownSlotEntry` is widened, so it renders in the cooldown-slot branch regardless of hideWhenInactive. CDM tab: the Suggested tile uses `SetDesaturated(count == 0)`, and the tracked-list tile uses `(not loaded) or (isFamily and trackedCount == 0)` |
| 5 | P1-T1: three fixed meta keys resolve to display info (icon, label) on Forever whether or not a potion is held; nothing on retail | VERIFIED | Core.lua `ns.META_KEY.POT_HEALTH/POT_MANA/POT_REJUV`. `keyToProvider[def.key] = MetaItemPotionFamilyProvider` is set only from the Forever data. `GetDisplayInfo` returns `UnresolvedDisplayInfo(key, def.label, icon or 134400)`, with a lazy rank-1 icon, so it is never nil on Forever and has no provider row on retail |
| 6 | P1-T2: the pick is the highest runtime minLevel at or below the player's level; at equal minLevel the earlier-listed item wins | VERIFIED | Strict `minLevel > bestMinLevel` with `bestMinLevel = -1`, walking `def.items` in order. minLevel is the 5th return of `C_Item.GetItemInfo` (secret/type guarded). No hardcoded levels, no `IsUsableItem` (grep over code lines: none) |
| 7 | P1-T3: the Health family includes the Discolored line 4596, 247239-247242, 241650 | VERIFIED | Health `items = { 118, 858, 929, 1710, 3928, 13446, 4596, 247239, 247240, 247241, 247242, 241650 }`. The plain ladder is listed first. The excluded Combat/Draught/Wildvine IDs are absent (plan gate g06 exit 0) |
| 8 | P1-T4: re-pick on bag change, combat end, world entry, CDM open, level change and successful item load; a landed use bringing the shown rank to 0 re-picks that family from cache, so the tile greys only when truly empty | VERIFIED (code) | Triggers listed in truth 2. Core.lua registers PLAYER_LEVEL_CHANGED/UP (payload `b`/`a`), and ITEM_DATA_LOAD_RESULT/GET_ITEM_INFO_RECEIVED (gated `ns:IsPotionFamilyItem(itemID) and not issecretvalue(success) and success == true`). After the WR-01 fix, `OnTrigger` decrements only when `potionItemUseSpell[shown] == spellID`. At 0 it calls `PickPotionFamily(def, level, false, shown)`, which uses cached minLevel only and skips the used item |
| 9 | P1-T5: a tracked family's count is the picked rank's count (0 when none), in the tracked-count store, never in SavedVariables | VERIFIED | `itemTrackedCounts[key] = bestCount` (0 when no best). All pick state lives in file-local tables. The only db write is `entry.duration` from GetItemCooldown, which is the existing bag-item precedent. `AddSuggestedTracker` leaves `itemID`/`iconOverride` nil for a family. `migrate-dryrun --selftest` passes (16 cases) |
| 10 | P1-T7: a family entry is a cooldown slot (category spells) but not a bag item | VERIFIED | `IsCooldownSlotEntry` is widened (`type(entry.itemID) == "number" or ns.potionFamilyKeySet[entry.key] == true`), so `GetTrackerCategory` returns "spells". The `IsBagItemEntry` body is byte-identical to the pre-phase version (diff shows a comment-only addition), so `IsEditableTracker` and the bag use-spell map are unchanged |
| 11 | P2-T2: each Suggested and placed tile shows the picked rank's icon and count | VERIFIED (code) | Placed: `ApplyCachedIcon(icon, spellID, entry.iconOverride or ns.potionFamilyIcon[entry.key])`, which re-caches when the override changes, plus `ApplySlotCount` -> `ApplyItemCount`. Suggested: `GetDisplayInfoForKey(familyKey).icon` (reads `ns.potionFamilyIcon`) and `ns:PotionFamilyCount`. Tracked list: `ns:TrackedItemCount` when `isFamily` |
| 12 | P2-T3: dragging a family tile creates a metaItem tracker that renders as a cooldown slot with the shared sweep | VERIFIED (code) | `AddSuggestedTracker` admits the key (`known = ns.potionFamilyKeySet[key] == true`). The entry gets `trackerType = ns:KeyKind(key)` (metaItem). It is then seeded via `ns:SeedPotionFamilyTracker` (refresh + guarded GetItemCooldown, with the creation-rule clear) and indexed via `RebuildRankIndex`. `RebuildTrackerLoad` loads it (no numeric spellID -> loaded). `RebuildCastIndex` skips it safely (only `type(spellID) == "number"` is indexed). Display routes it through `ApplyCooldownSlot` |
| 13 | P2-T5: a bag item at count 0 keeps today's look | VERIFIED | Every new grey test is gated on `ns.potionFamilyKeySet[entry.key] == true` (Display) or `isFamily` (CDMTab). Bag items still follow the pre-phase paths |
| 14 | Review fix 79e0764: the decrement compares use-spells; `C_Item.GetItemInfo` is capability-guarded | VERIFIED | `OnTrigger`: `local shown = key and potionFamilyBest[key]` ... `potionItemUseSpell[shown] == spellID`. The re-pick skips `shown`. `PotionMinLevel`: `if not allowLoad or not C_Item.GetItemInfo then return nil end`. The commit touches Providers.lua only (6+/3-) |

**Score:** 14/14 truths verified at code level. In-game behaviour is deferred to Phase 102.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `Core.lua` | META_KEY family keys, potionFamilyKeySet/Icon, the three predicates, widened IsCooldownSlotEntry, level/item-load routing | VERIFIED | All present. `contains` string `POT_HEALTH = ns:TrackerKey(ns.KIND.META_ITEM, "potHealth")` found. No new `CLIENT_IS_FOREVER` use near META_KEY |
| `Providers.lua` | POTION_FAMILY_DEFS (Forever-only), POTION_FAMILY_KEYS, PickPotionFamily, RefreshPotionFamilies, PotionFamilyCount, IsPotionFamilyItem, SeedPotionFamilyTracker, provider | VERIFIED | All present and substantive. New file-locals sit directly below `itemTrackedCounts`, above every reader (upvalue order OK) |
| `Display.lua` | family icon feed, HasTrackedItemCount count, empty-family grey | VERIFIED | `contains` string `entry.iconOverride or ns.potionFamilyIcon[entry.key]` found in ApplyCooldownSlot |
| `CDMTab.lua` | META_DESCRIPTIONS rows, AddSuggestedTracker admission + seed, Suggested tiles, tracked-list count/grey | VERIFIED | `contains` string `ipairs(ns.POTION_FAMILY_KEYS)` found. Three description rows present |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| Core.lua level/item-load branches | `ns:RefreshPotionFamilies` | ns: call | WIRED | Both branches call it. Payload level passed for level events |
| `ReconcileTrackedItemCounts`, `RefreshItemCatalogue` | `ns:RefreshPotionFamilies` | call after guards | WIRED | After the combat/db guards, and just before `itemCatalogueDirty = false` |
| `OnTrigger` | `PickPotionFamily` | single-family re-pick at 0 | WIRED | `PickPotionFamily(potionFamilyDefByKey[key], level, false, shown)` |
| `RefreshTrackedItemCooldowns` | `C_Item.GetItemCooldown(best or rank 1)` | widened predicate | WIRED | `potionFamilyBest[key]`, then `def.items[1]` |
| `keyToProvider` / `ns.providers` | `MetaItemPotionFamilyProvider` | data-driven | WIRED | Both happen before the `eventToProviders` build loop (Providers.lua:2556), so `OnTrigger` receives UNIT_SPELLCAST_SUCCEEDED. Every path returns nil (T-47-04) |
| Display `ApplySlotCount` | `ns:TrackedItemCount` | `HasTrackedItemCount` | WIRED | |
| Display `ApplyCooldownSlot` | `ns.potionFamilyIcon` | ApplyCachedIcon override | WIRED | |
| CDMTab `AddSuggestedTracker` | `ns:SeedPotionFamilyTracker` | after entry creation | WIRED | |
| CDMTab Suggested branch | `ns.POTION_FAMILY_KEYS` / `ns:PotionFamilyCount` | tile loop | WIRED | StartPreview runs `RefreshItemCatalogue` (which re-picks) before `RefreshTBTSections`, so the first draw reads a fresh pick |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| Display cooldown slot count | `itemTrackedCounts[key]` | `PickPotionFamily` <- `C_Item.GetItemCount` | Yes (live API, guarded) | FLOWING |
| Display cooldown slot icon | `ns.potionFamilyIcon[key]` | `C_Item.GetItemInfoInstant` 5th return | Yes | FLOWING |
| Display sweep | `entry.duration`, `ns.cooldownStarts[key]` | `C_Item.GetItemCooldown` via BAG_UPDATE_COOLDOWN / OnTrigger / Seed | Yes | FLOWING |
| CDM Suggested tile | `potionFamilyCount[key]`, display info icon | the same pick | Yes | FLOWING |

### Behavioral Spot-Checks

There is no Lua interpreter and no game client, so the runtime behaviour cannot be executed. Static and regression checks:

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Formatting / parse | `stylua --check .` | clean | PASS |
| Aura reads stay allowlisted | `node scripts/aura-read-gate.js` (+ `--selftest`) | PASS (1 read in 1 reader; 30 cases) | PASS |
| No schema change | `node scripts/migrate-dryrun.js --selftest` | PASS (16 cases) | PASS |
| Reminder doc parity (family table not parsed) | `node scripts/reminders-doc-check.js` (+ `--selftest`) | PASS (144 Forever / 15 retail IDs; 50 cases) | PASS |
| EOL / CRCR | `git ls-files --eol` on the four files; node `\r\r` byte test | i/lf w/crlf eol=crlf x4; no CRCR | PASS |
| Plan verify gates | all 18 `<automated>` blocks from both PLANs re-run at HEAD | 17 exit 0; g10 (98-01 Task 2 gate 5) exit 3 | PASS (see note) |

Note on g10: exit 3 is the pre-fix literal `potionFamilyBest[key] == itemID`, which review fix 79e0764 (WR-01) replaced on purpose with `potionItemUseSpell[shown] == spellID`. Its earlier clause, "every return is nil" (exit 2), still passes. Rechecked against the post-fix intent: 5 returns, all `return nil`; the use-spell compare is present; `keyToProvider` row present; re-pick `PickPotionFamily(..., false, shown)` present. This is not a gap.

### Probe Execution

Not applicable. The phase declares no probe scripts, and `tools/TBTProbe` is untouched.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| FPOT-01 | 98-01, 98-02 | Forever Suggested offers Health/Mana/Rejuvenation; best usable rank with its count | SATISFIED (code) / in-game: human | Truths 1, 2, 5-8, 11, 12 |
| FPOT-02 | 98-01 | Shared 120s potion cooldown, readable in combat | SATISFIED (code) / in-game: human | Truth 3 |
| FPOT-03 | 98-02 | No potion held -> tile stays, desaturated, count 0 | SATISFIED (code) / in-game: human | Truth 4 |
| FPOT-04 | 98-01, 98-02 | None offered on retail | SATISFIED (code) / in-game: human | Truth 1: data absence (empty table outside the Forever block), admission refusal, provider not registered |

REQUIREMENTS.md maps exactly FPOT-01..04 to Phase 98, and every ID is claimed by a plan. No orphaned requirements.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| (Core/Providers/Display/CDMTab) | - | TBD/FIXME/XXX/TODO/HACK | none found | - |
| Core.lua | 2023-2026 | Item-load and level events registered on retail too (review IN-03) | Info | No-op on retail; deferred to Phase 101 cleanup |
| CDMTab.lua / Providers.lua | Suggested family loop; SeedPotionFamilyTracker | Milestone-introduced duplication of PlaceSuggestedKeyTile and the guarded GetItemCooldown block (review IN-04) | Info | Deferred to Phase 101 cleanup (CLAUDE.md cleanup mandate) |
| Providers.lua | OnTrigger | Out-of-combat double decrement if BAG_UPDATE_DELAYED precedes the cast event (review IN-05) | Info | Same ordering as existing bag items; on the Phase 102 checklist |

No hot-path allocation was added: Display adds one table index per slot per tick, `OnTrigger` adds one hash lookup per cast, and the CDM render loops make no C_Item call.

### Human Verification Required

All items are deferred to Phase 102 (Testing Pass), per the orchestrator's instruction (user AFK). They are listed in full in the frontmatter `human_verification`:

1. Suggested tiles on Forever: order, icon, count, grey at 0, tooltip line.
2. Dragging creates a seeded tracker and the Suggested tile disappears.
3. Shared 120s sweep on every tracked family tile after a drink, in combat too.
4. In combat, using the last of the shown rank switches to the next held rank; grey only when the family is empty.
5. Bank or sell every potion of a family: the tile stays grey at 0, on screen and in the tracked list.
6. Runtime minLevels, and the pick with the Discolored line at levels 3, 12, 21, 35 and 60. The user must confirm the IN-01 pick (drawback potion shown at 5-11 and 60).
7. A level-up moves the rank immediately.
8. Fresh login with uncached potions: re-pick on item-data arrival, with no loop.
9. Order of BAG_UPDATE_DELAYED and UNIT_SPELLCAST_SUCCEEDED for an out-of-combat drink (IN-05).
10. A bag item at count 0 keeps full colour.
11. Retail: no family tiles, no errors.

### Gaps Summary

There are no code-level gaps. Every roadmap success criterion and every plan must-have is implemented, substantive, wired and fed by live API data. The post-review fix (WR-01 use-spell compare, IN-02 GetItemInfo guard) is in place. The one plan gate that now fails (g10, exit 3) fails only because of that intended fix. The open items are runtime confirmations that only the live Forever and retail clients can give, plus one user decision (IN-01 pick rule). All are deferred to Phase 102. The review info items IN-03 and IN-04 are Phase 101 cleanup candidates.

---

_Verified: 2026-12-01_
_Verifier: Claude (gsd-verifier)_

## Resolution (Phase 102, 2026-12-01)

The deferred in-game checks were run by the user in the Phase 102 testing pass. Results, changes made during testing and the items that ship untested are in `phases/102-testing-pass/102-VERIFICATION.md`.
