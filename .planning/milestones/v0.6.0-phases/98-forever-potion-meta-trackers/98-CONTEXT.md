# Phase 98: Forever Potion Meta-Trackers - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; grey areas answered by the user up front (2026-11-30).

<domain>
## Phase Boundary

On Forever, the Cooldowns tab's Suggested section offers three meta-trackers — Health Potion, Mana
Potion, Rejuvenation Potion — each showing the best usable rank of its family in the bags, that
rank's count, and the shared potion cooldown; with none in the bags the tile stays, desaturated,
count 0. Not offered on retail. Requirements: FPOT-01..04.

</domain>

<decisions>
## Implementation Decisions

### Best rank
- **Highest rank in the bags whose required level is at or below the player's** (user). Required
  level from item info (e.g. `C_Item.GetItemInfo` minLevel), never `IsUsableItem` (measured dynamic
  in 999.6 — it flips in combat).
- Family membership by an explicit per-family item-ID table (ranks in order), Forever item IDs only,
  verified on `wowhead.com/forever/` (never Classic links). Candidates to verify: Health — Minor
  Healing 118, Lesser 858, Healing 929, Greater 1710, Superior 3928, Major 13446; Mana — Minor 2455,
  Lesser 3385, Mana 3827, Greater 6149, Superior 13443, Major 13444; Rejuvenation — Minor 2456,
  Major 18253. Any Forever-specific additions found on Wowhead Forever are included.
- Re-pick on bag changes and level-up.

### Display
- Icon: the chosen rank's icon. Count: that rank's count (not the family total).
- **None in the bags → the tile stays, desaturated, count 0** (user).
- Cooldown: every Forever potion shares one 120s cooldown (measured 999.6), readable in combat with
  `C_Item.GetItemCooldown`; keyed by item ID, never bag/slot. Reuse the existing item tracking
  (Phase 46/47 catalogue, tracked-count store, `BAG_UPDATE_COOLDOWN`, decrement on
  `UNIT_SPELLCAST_SUCCEEDED` with out-of-combat reconcile).
- Not offered on retail (FPOT-04): `ns.CLIENT_IS_FOREVER` plus data absence.

### Scope
- These are meta trackers (from Suggested); the individual potions stay offered by the bag-item
  catalogue as today (scope rule: nothing else changes). Healthstone is not part of this phase.

### Claude's Discretion
- Meta key names (e.g. `metaItem:potHealth`), tile order in Suggested, the description strings
  (Phase 100 standardises the tooltip format; keep them short).

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `Providers.lua`: `PotProviderMixin` (retail damage-pot meta tracker: icon of the first matching
  potion in the bags), `ItemProviderMixin`, the tracked-count store (`"metaItem:<itemID>"` keys).
- `BuffEngine.lua` `ns.SUGGESTED_KEYS` and META-01's data-driven tile hide.
- `CDMTab.lua` Suggested build for the Cooldowns tab (meta tiles in reserved order, then the item
  catalogue).

### Established Patterns
- Meta ids live in `ns.META_KEY` (Core.lua); no caller hardcodes `"metaItem:pot"` strings.

### Integration Points
- `Core.lua` registers `BAG_UPDATE_COOLDOWN`; the item hooks stamp effect spell IDs.

</code_context>

<specifics>
## Specific Ideas

- User's example tooltip: "TBT Meta Tracker: Health Potion / Tracks quantity and cooldown of your
  best Healing Potion" (format applied in Phase 100).
- Same project rules as Phase 94.

</specifics>

<deferred>
## Deferred Ideas

None.

</deferred>
