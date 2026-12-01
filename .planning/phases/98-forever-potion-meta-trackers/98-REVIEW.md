---
phase: 98-forever-potion-meta-trackers
reviewed: 2026-12-01T02:56:27Z
depth: standard
files_reviewed: 4
files_reviewed_list:
  - Core.lua
  - Providers.lua
  - Display.lua
  - CDMTab.lua
findings:
  critical: 0
  warning: 1
  info: 5
  total: 6
status: issues_found
---

# Phase 98: Code Review Report

**Reviewed:** 2026-12-01T02:56:27Z
**Depth:** standard
**Files Reviewed:** 4
**Status:** issues_found

## Summary

Reviewed `git diff a6cfc78..HEAD -- Core.lua Providers.lua Display.lua CDMTab.lua` (commits 8068329,
01a4d6b, 92d4db4, a71bc4e), plus the code those changes call into: `ns:SeedItemTracker`,
`ns:RegisterTrackedItemUseSpell`, `MetaItemBagProviderMixin:OnTrigger`, `ns:DispatchEventToProviders`,
`ns:GetDisplayInfoForKey`, `ns:IsEditableTracker` / `ns:UpdateTrackedBuff`, `ns:GetTrackerCategory`,
`ns:RebuildCastIndex`'s `cdKeys`, Display's `ApplyCachedIcon` / `ClearIconDesaturation` / timer branch,
and the PLAYER_ENTERING_WORLD and PLAYER_REGEN_ENABLED handlers.

These project rules all hold:

- **Client test.** `ns.CLIENT_IS_FOREVER` is the only client test, used once to gate the data block (Providers.lua:1690). It is assigned at Core.lua:928, before Providers.lua loads. Everything else is data-driven: the provider insert, the `keyToProvider` rows, the Suggested loop, `AddSuggestedTracker` admission and the Core level branch.
- **Secret values.** Every new API read is checked with `issecretvalue` before any `type()` or compare. This covers `GetItemInfo` minLevel, `GetItemSpell`, `GetItemCount`, `GetItemInfoInstant`, `GetItemCooldown`, `UnitLevel`, the level payload and the `success` payload.
- **Upvalue order.** `PotionMinLevel`, `PotionPlayerLevel`, `PickPotionFamily`, `itemTrackedCounts` and the family tables are declared above every function that reads them. Cross-file callers go through `ns`. `ns.potionFamilyKeySet` and `ns.potionFamilyIcon` are declared in Core.lua before the predicates read them, and Providers.lua fills them at file load.
- **Allocation.** The render and cast paths allocate nothing. Display adds one table index per slot per tick, and `OnTrigger` adds one hash lookup per cast.
- **Retail.** Retail is unaffected: every family structure is empty, no provider is registered and `AddSuggestedTracker` refuses the keys.
- **SavedVariables.** Runtime counts never reach SavedVariables. `entry.itemID` and `entry.iconOverride` stay nil, so `ns:IsBagItemEntry` stays false and the entry is neither editable nor registered in the bag use-spell map. `entry.duration` is written exactly as for bag items.

One warning. The landed-use decrement identifies "the shown rank was drunk" through a one-to-one
use-spell to item map. Nothing verified that one-to-one property for the six Discolored items added
after research. The rest are info items: a ranking consequence of including the Discolored ladder,
one unguarded first-use API sitting on the login path before `InitDisplay`, events registered on
retail for a Forever-only feature, duplication introduced in this milestone, and an event-order
dependency in the out-of-combat decrement.

## Warnings

### WR-01: Decrement identity relies on an unverified one-to-one use-spell to item map

**File:** `Providers.lua:1793`, `Providers.lua:2394-2401`
**Issue:** `PickPotionFamily` writes `potionUseSpellToItem[useSpellID] = itemID` for every family
item, and a later write wins. `OnTrigger` then decrements only when
`potionFamilyBest[key] == potionUseSpellToItem[spellID]`. The research verified that the use-spells
are distinct only for the original 14 IDs (98-RESEARCH.md:147). The six Discolored Healing Potion
IDs (4596, 247239-247242, 241650) were added afterwards by orchestrator decision. Their use-spells
were never checked against the plain ladder, and they are parallel ranks with the same instant-heal
effect.

If any Discolored item shares a use-spell with its plain twin, the map holds the item listed later,
which is the Discolored one (Providers.lua:1696). Two failures follow:

- Drinking the shown plain potion never decrements. The count stays one high all fight, and the in-combat re-pick at 0 never fires.
- Drinking an unshown Discolored potion is attributed to whichever item the map holds.

Nothing errors and nothing logs, so the problem would only show up as a wrong number in Phase 102.

**Fix:** Compare use-spells instead of resolving the spell back to one item. `potionItemUseSpell`
already exists for this:

```lua
-- OnTrigger: keep the cheap gate (one lookup) but stop trusting the item it returns
local mappedItemID = potionUseSpellToItem[spellID]
if mappedItemID == nil then
	return nil
end
local key = potionItemFamilyKey[mappedItemID]
local best = key and potionFamilyBest[key]
if key and tracked and tracked[key] and best and potionItemUseSpell[best] == spellID then
	-- decrement; pass `best` (not mappedItemID) as skipItemID to PickPotionFamily
end
```

## Info

### IN-01: Including the Discolored ladder makes the pick prefer the drawback potion at non-tie levels

**File:** `Providers.lua:1696`, `Providers.lua:1800`
**Issue:** The comment says the plain potions come first so they win, but that only applies at an
exact required-level tie. With the researched levels, held Minor Discolored (4596, req 5) beats
Lesser Healing (858, req 3) at levels 5-11. Major Discolored (241650, req 60) beats Major Healing
(13446, req 45) at 60. Both times the tile shows a potion with a 75% self-damage drawback while a
plain potion is in the bags. This follows the locked "highest required level" rule. Research flagged
it (98-RESEARCH.md:153) and an orchestrator call settled it while the user was away.
**Fix:** No code change unless the user wants one. Put these two level bands on the Phase 102 checklist explicitly, and confirm with the user that this is the intended pick. If it is not, drop the Discolored IDs, or rank them below their plain twins at any level.

### IN-02: First use of `C_Item.GetItemInfo` is unguarded and now runs before `InitDisplay` at login

**File:** `Providers.lua:1754`, reached from `Core.lua:2180`
**Issue:** `PotionMinLevel` is the first caller of `C_Item.GetItemInfo` anywhere in the addon, and
it calls it bare. `RequestLoadItemDataByID` on the next lines has a capability check and a pcall.
`ns:ReconcileTrackedItemCounts` now calls `ns:RefreshPotionFamilies` first. The
PLAYER_ENTERING_WORLD handler calls that before `ns:InitEditModeFrames()` and `ns:InitDisplay()`, so
any raise in the pick on Forever would stop TBT's display from initialising at all. The API almost
certainly exists on Forever, so the risk is low, but the cost of an error is the whole addon.
**Fix:** Capability-guard it as with the sibling call: `local getInfo = C_Item.GetItemInfo; if not getInfo then return nil end`. The call could also go through `pcall`, as `RequestLoadItemDataByID` does.

### IN-03: Item-load and level events are registered on retail, where the feature does not exist

**File:** `Core.lua:2023-2026`, `Core.lua:2286-2308`
**Issue:** `GET_ITEM_INFO_RECEIVED` and `ITEM_DATA_LOAD_RESULT` fire in bursts on any client (loot,
AH, other addons' item loads). On retail each one walks the whole OnEvent `elseif` chain, then makes
two `ns:` calls, only to find an empty family table. Behaviour is unchanged, but this is new
per-event work on retail for a Forever-only feature. The comment says the registration in Core.lua
is a capability check, but it registers unconditionally.
**Fix:** Register these four events from Providers.lua's data-driven block (`if POTION_FAMILY_DEFS[1] ~= nil`) through an `ns`-exposed `TryRegisterEvent`/event frame, so retail never receives them.

### IN-04: Milestone-introduced duplication (cleanup-phase candidates)

**File:** `CDMTab.lua:1263-1281`, `Providers.lua:1871-1889`
**Issue:**
- The family Suggested loop re-implements `PlaceSuggestedKeyTile` (CDMTab.lua:1149) line for line, apart from the grey and the count.
- `ns:SeedPotionFamilyTracker` copies `ns:SeedItemTracker`'s guarded `GetItemCooldown` block, which is now the third copy of that block alongside `ns:RefreshTrackedItemCooldowns`.

**Fix:**
- Call `PlaceSuggestedKeyTile(section, familyKey, suggestedSlot)` and then override the desaturation and count on the returned item.
- Factor out a local `ReadItemCooldown(itemID)` that returns `start, duration` only when the result is readable, enabled and positive.

### IN-05: Out-of-combat decrement depends on event order; a spurious 0 triggers a wrong re-pick

**File:** `Providers.lua:2401-2413`
**Issue:** Out of combat, `BAG_UPDATE_DELAYED` runs `ns:ReconcileTrackedItemCounts`, which re-picks
from live bag counts. If that lands before the potion's `UNIT_SPELLCAST_SUCCEEDED`, `OnTrigger`
subtracts the use a second time. This off-by-one already exists for bag items. For a family it is
worse: when the double count reaches 0, `PickPotionFamily(..., skipItemID)` switches the tile to a
lower rank, or greys it, while one of the best rank is still in the bags. That state lasts until the
next bag change or combat end. The order of these two events has not been measured.
**Fix:** Out of combat the reconcile is authoritative, so decrement only under `InCombatLockdown()`. Otherwise call `ns:RefreshPotionFamilies()`, which reads fresh counts. Failing that, add the event-order check to the Phase 102 list.

---

_Reviewed: 2026-12-01T02:56:27Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
