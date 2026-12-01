---
phase: 98-forever-potion-meta-trackers
reviewed: 2026-12-01T03:05:38Z
depth: standard
iteration: 2
files_reviewed: 4
files_reviewed_list:
  - Core.lua
  - Providers.lua
  - Display.lua
  - CDMTab.lua
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
status: issues_found
---

# Phase 98: Code Review Report (iteration 2)

**Reviewed:** 2026-12-01T03:05:38Z
**Depth:** standard
**Files Reviewed:** 4
**Status:** issues_found (info only)

## Summary

Re-reviewed `git diff a6cfc78..HEAD -- Core.lua Providers.lua Display.lua CDMTab.lua`, focusing on
fix commit 79e0764 (WR-01, IN-02).

**The WR-01 fix is correct and causes no regression.** `OnTrigger` still uses
`potionUseSpellToItem[spellID]` as its one-lookup gate. That map is filled only from family items
(Providers.lua:1793), so `key` is never nil for an itemID that passes the gate. Dropping the leading
`key and` is safe either way, because `tracked[nil]` is a plain read that returns nil. The decrement
now compares `potionItemUseSpell[shown] == spellID` (Providers.lua:2404). With last-write-wins on
the reverse map, drinking the shown plain potion still decrements, even when a Discolored twin
shares its spell. That was the iteration 1 failure. The re-pick now skips `shown` instead of the
reverse-mapped item (Providers.lua:2412), which is the right item to skip. One leftover ambiguity
that the fix cannot remove is noted under IN-01.

**The IN-02 fix is correct.** `PotionMinLevel` now returns nil when `C_Item.GetItemInfo` is missing
(Providers.lua:1751). The failure mode is safe: the families show grey at 0, and nothing raises on
the login path before `InitDisplay`.

Re-checked against the project rules:

- **Client test.** `ns.CLIENT_IS_FOREVER` is still the only client test.
- **Secret values.** Every new read checks `issecretvalue` before `type()` or any compare.
- **Upvalue order.** No file-local is called from a function declared above it. Cross-file calls go through `ns`.
- **Allocation.** The render and cast paths still allocate nothing.
- **`COMBAT_LOG_EVENT_UNFILTERED`.** Not referenced.
- **Line endings.** All four files are `i/lf w/crlf attr/text eol=crlf`.
- **Pooled tiles.** The CDM tab's pooled tiles reset count and grey through the pool resetter (CDMTab.lua:1102-1103) and on every placement, so a recycled tile cannot inherit a stale count.

There are no new blockers or warnings, and two new info items.

## Info

### IN-01: A twin potion that shares a use-spell still decrements, and can grey out, the shown rank

**File:** `Providers.lua:2403-2412`
**Issue:** The fix makes the decrement depend only on the spell. If a plain potion and its
Discolored twin share a use-spell (still unverified, as iteration 1 noted), drinking the *unshown*
twin decrements the shown rank's count. When that count reaches 0, the re-pick passes
`skipItemID = shown`, so the tile moves to a lower rank or greys out while the shown item is still
in the bags. This lasts until the next out-of-combat reconcile. A spellID cannot tell the twins
apart, so this is the best result available from `UNIT_SPELLCAST_SUCCEEDED` alone. It is also much
less harmful than the iteration 1 failure, where the count never decremented at all.
**Fix:** No code change is needed unless the in-game check shows a shared spell. Add "drink the
unshown twin of the shown rank in combat" to the Phase 102 checklist, next to IN-01 below. If
the spells do turn out to be shared, re-pick without `skipItemID` when more than one family item
maps to `spellID`, and let `GetItemCount` decide.

### IN-02: The level hint is sticky through `math.max`, so a lower effective level never wins without a level event

**File:** `Providers.lua:1740`, `Providers.lua:1770-1778`, `Providers.lua:1841`
**Issue:** `potionPlayerLevelHint` is set from every readable level-event payload and never
cleared. `PotionPlayerLevel` returns `math.max(UnitLevel, hint)`, so once a hint exists,
`UnitLevel` can only raise the level and never lower it. The hint exists only to bridge the moment
when `UnitLevel` lags inside `PLAYER_LEVEL_UP`. Any later drop in effective level that does not
fire `PLAYER_LEVEL_CHANGED` with the new value keeps the old, higher level. In that case the pick
can show a rank the player cannot drink. This is low impact on Forever today, where nothing is
known to lower the level, but the hint outlives its purpose.
**Fix:** Clear the hint once `UnitLevel` has caught up:

```lua
local hint = potionPlayerLevelHint
if level and hint then
	if level >= hint then
		potionPlayerLevelHint = nil
		return level
	end
	return hint
end
return level or hint
```

## Carried over (deferred, not counted)

- **IN-01 (iter 1):** Discolored potion shown over the plain one at levels 5-11 and 60. Deferred to Phase 102 / Release Review.
- **IN-03 (iter 1):** Item-load and level events registered on retail. Deferred to Phase 101 cleanup.
- **IN-04 (iter 1):** Duplicated Suggested tile loop and guarded cooldown read. Deferred to Phase 101 cleanup.
- **IN-05 (iter 1):** Out-of-combat double decrement when `BAG_UPDATE_DELAYED` precedes the cast event. Deferred to Phase 102 in-game checks.

---

_Reviewed: 2026-12-01T03:05:38Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
