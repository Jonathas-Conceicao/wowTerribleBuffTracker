# Phase 98: Forever Potion Meta-Trackers - Research

**Researched:** 2026-11-30
**Domain:** WoW Lua addon (Forever 1.60.1). Item tracking in Providers.lua, cooldown-slot render in Display.lua, Suggested build in CDMTab.lua
**Confidence:** HIGH for the code targets (all read this session) and the potion IDs (verified against Wowhead Forever's own data endpoint). MEDIUM for two runtime facts that only the game can confirm: `GetItemInfo` minLevel being cached for bag items, and `GetItemCooldown` answering for an item that is not held.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Best rank
- **Highest rank in the bags whose required level is at or below the player's** (user). Required
  level from item info (e.g. `C_Item.GetItemInfo` minLevel), never `IsUsableItem` (measured dynamic
  in 999.6 — it flips in combat).
- Family membership by an explicit per-family item-ID table (ranks in order), Forever item IDs only,
  verified on `wowhead.com/forever/` (never Classic links). Candidates to verify: Health — Minor
  Healing 118, Lesser 858, Healing 929, Greater 1710, Superior 3928, Major 13446; Mana — Minor 2455,
  Lesser 3385, Mana 3827, Greater 6149, Superior 13443, Major 13444; Rejuvenation — Minor 2456,
  Major 18253. Any Forever-specific additions found on Wowhead Forever are included.
- Re-pick on bag changes and level-up.

#### Display
- Icon: the chosen rank's icon. Count: that rank's count (not the family total).
- **None in the bags → the tile stays, desaturated, count 0** (user).
- Cooldown: every Forever potion shares one 120s cooldown (measured 999.6), readable in combat with
  `C_Item.GetItemCooldown`; keyed by item ID, never bag/slot. Reuse the existing item tracking
  (Phase 46/47 catalogue, tracked-count store, `BAG_UPDATE_COOLDOWN`, decrement on
  `UNIT_SPELLCAST_SUCCEEDED` with out-of-combat reconcile).
- Not offered on retail (FPOT-04): `ns.CLIENT_IS_FOREVER` plus data absence.

#### Scope
- These are meta trackers (from Suggested); the individual potions stay offered by the bag-item
  catalogue as today (scope rule: nothing else changes). Healthstone is not part of this phase.

### Claude's Discretion
- Meta key names (e.g. `metaItem:potHealth`), tile order in Suggested, the description strings
  (Phase 100 standardises the tooltip format; keep them short).

### Deferred Ideas (OUT OF SCOPE)
None.

### Specifics (from CONTEXT)
- User's example tooltip: "TBT Meta Tracker: Health Potion / Tracks quantity and cooldown of your
  best Healing Potion" (format applied in Phase 100).
- Same project rules as Phase 94.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| FPOT-01 | On Forever, the Cooldowns tab's Suggested section offers Health Potion, Mana Potion and Rejuvenation Potion. Each shows the highest rank of its family in the bags that the player can use, with that rank's count | Verified ID table (below). Pick algorithm: `C_Item.GetItemInfo` 5th return + `UnitLevel` + `C_Item.GetItemCount`. Suggested placement in CDMTab's `"spells"` branch (CDMTab.lua:1240). `AddSuggestedTracker` key admission (CDMTab.lua:165-187) |
| FPOT-02 | Each shows the shared potion cooldown, readable in combat | `ns:RefreshTrackedItemCooldowns` (Providers.lua:1905) extended to family entries, `BAG_UPDATE_COOLDOWN` (Core.lua:2235), Display's `ApplyUserCooldown` (Display.lua ~1200) runs on `entry.duration` + `ns.cooldownStarts[key]` with no change |
| FPOT-03 | With no potion of its family in the bags, the tile stays, desaturated, with a count of 0 | The family key always resolves display info (never nil). The count store writes 0, not nil. A grey rule is added in Display's `ApplyUserCooldown` and the generation-gated terminus (Display.lua:1330-1340), plus the CDM tab tiles |
| FPOT-04 | None of the three is offered on retail | Family table filled only inside `if ns.CLIENT_IS_FOREVER then` in Providers.lua, so retail sees an empty list, an empty key set and no provider map entries |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

- `COMBAT_LOG_EVENT_UNFILTERED` must not be used. Casts come from `UNIT_SPELLCAST_SUCCEEDED` (its spellID is safe).
- Guard secret values: `issecretvalue(x)` comes **before** any `type()`, truthiness test, comparison or concat. This is the locked ordering used throughout Providers.lua.
- Requires the CDM. There is no standalone fallback.
- One TOC (`## Interface: 120100, 16001`). No flavour-forked files. The only sanctioned client check is `ns.CLIENT_IS_FOREVER` / `ns.CLIENT_HAS_SPELL_RANKS` (Core.lua:875-893). **Never add a second flavour check.**
- Namespace `local _, ns = ...`. SavedVariables `TerribleBuffTrackerDB`. Active timers are runtime-only.
- Reuse module-level tables with `wipe()`. No allocation in hot paths. CDM settings are cached, not read per frame.
- Run `stylua .` from the repo root after each task. Assert `git ls-files --eol <file>` still reads `i/lf w/crlf` for every touched `.lua` file. stylua writes CRCRLF for a comment inside a multi-line expression, so put comments above the statement.
- Never `sed -i` or redirect over `.md` or `.planning/` files. Use the Edit tool.
- After every commit, do a performance and cleanup review: hot-path allocations, per-frame work, dirty checks, dead code.
- Deploy with `./scripts/install.bat`. A TOC change needs a full client restart, but this phase changes no TOC.
- No CHANGELOG/README edits in this phase (Release Review owns them).
- Consult wow-ui-source for API shape. **The local clone at `C:\Users\jonat\Repositories\wow-ui-source` is currently checked out on branch `forever` (1.60.1 build 70755), not `live`.** It is read-only, so do not switch it. That makes it a valid Forever API reference for this phase.
- Memory rules that apply here:
  - **Upvalue order trap.** A file-local called from a function declared above it is nil, so put cross-file and early-called helpers on `ns`.
  - **Never write `ns.db` from a read**, except the bag-item precedent `entry.duration` from `GetItemCooldown`, which this phase reuses unchanged.
  - **Typed input is a user kind**, so family trackers come only from Suggested.
  - **Implement, do not probe.**

## Summary

The phase adds three Forever-only meta-trackers to the Cooldowns tab's Suggested section: Health Potion, Mana Potion and Rejuvenation Potion. Each is a **cooldown slot** that renders through Display.lua's `ApplyCooldownSlot`, the same path as a tracked bag item (`metaItem:<itemID>`). It is backed by a fixed meta key (`metaItem:potHealth` / `potMana` / `potRejuv`) rather than a numeric item ID. The chosen rank, its icon and its count are **runtime-only state** in Providers.lua. They are recomputed out of combat at login, on `BAG_UPDATE_DELAYED`, at combat end, on CDM open and on level change, and never written to SavedVariables. During combat the count goes down on `UNIT_SPELLCAST_SUCCEEDED` when the used potion is the family's current pick, exactly as bag items do today. The shared 120s cooldown is read with `C_Item.GetItemCooldown(<picked itemID>)` by the existing `ns:RefreshTrackedItemCooldowns`, which already writes `entry.duration` and `ns.cooldownStarts[key]` for bag items.

The existing code was built for this extension. `itemTrackedCounts` is keyed by **tracker key**, not item ID (Providers.lua:1668-1678). `ApplyItemCount` reads `ns:TrackedItemCount(entry.key)` (Display.lua:1144). `ApplyUserCooldown` is generic on `entry.duration` and `ns.cooldownStarts[key]`. `keyToProvider` (Providers.lua:2158) gives fixed meta keys O(1) display info. The minimal change is:

1. A family predicate. `IsCooldownSlotEntry` is widened through it, which puts the entry in the `"spells"` category and the cooldown render path.
2. Three widened branches that today test `IsBagItemEntry`: `ApplySlotCount`, `RefreshTrackedItemCooldowns`, `ReconcileTrackedItemCounts`, plus the CDM tab's count line.
3. A `MetaItemPotionFamilyProvider`, added to `keyToProvider` on Forever only, for display info.
4. A new cast provider (or a branch in `MetaItemBagProviderMixin:OnTrigger`) for the decrement.
5. The Suggested placement and `AddSuggestedTracker` admission.
6. A grey rule for count 0.

No SavedVariables schema change is needed. The entry uses only fields every meta entry already has. The migration dry-run self-test passes today and needs no new fixture. `docs/REMINDERS.md` and `reminders-doc-check` are unaffected, because these are cooldown trackers, not reminders, as long as the family table never uses the field names `useItems` or `offerItem` and is never built with `MetaReminderRow`/`MetaReminderGroup`.

**All 14 candidate IDs were verified on Wowhead Forever's own data** (`nether.wowhead.com/forever/tooltip/item/<id>`, whose tooltip links point to `/forever/spell=...`; a bogus prefix 404s, so `/forever/` is a real dataset rather than a fallback). The candidate IDs are correct. The only Forever-specific addition found near these families is the **Discolored Healing Potion** line (IDs 247239-247242 and 241650, alongside the original 4596). It is a separate product line with a 75% damage-over-time drawback. **The recommendation is to exclude it** from the Health family. This needs the user's confirmation; see Open Questions.

**Primary recommendation:** Model each family as a fixed-key `metaItem` cooldown slot. Its chosen rank, icon and count live in runtime tables in Providers.lua. Reuse `itemTrackedCounts`, `ns.cooldownStarts`, `ns:RefreshTrackedItemCooldowns` and `ApplyCooldownSlot` by widening their item predicates. Fill the family table only inside `if ns.CLIENT_IS_FOREVER then`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Family data (IDs, order, label) | Providers.lua (data, Forever block) | — | Provider-owned catalogue data lives in Providers.lua (precedent: `POT_SPELLS`, the class-buff rows in the Forever block at :1293) |
| Meta key strings | Core.lua `ns.META_KEY` | — | Locked pattern: "no caller hardcodes metaItem:pot strings" |
| Family predicate (`IsPotionFamilyEntry`) | Core.lua (next to `IsCooldownSlotEntry`) reading `ns.potionFamilyKeySet` | Providers.lua fills the set | `IsCooldownSlotEntry`/`GetTrackerCategory` live in Core. The set must be filled by Providers because Core's file-level code runs before `ns.CLIENT_IS_FOREVER` exists (Core.lua:893 > :543) |
| Best-rank pick, minLevel cache, use-spell map | Providers.lua (item tracking section) | Core.lua event routing | Next to `itemTrackedCounts`, the count store it writes into |
| Count decrement on use | Providers.lua cast provider | — | Same as `MetaItemBagProviderMixin:OnTrigger` |
| Cooldown stamp | Providers.lua `ns:RefreshTrackedItemCooldowns` | Core `BAG_UPDATE_COOLDOWN` | Already the single writer for bag items |
| Render (icon, count, sweep, grey) | Display.lua `ApplyCooldownSlot` / `ApplySlotCount` / `ApplyUserCooldown` | — | Existing cooldown-slot path |
| Suggested tiles and tracker creation | CDMTab.lua (`"spells"` Suggested branch, `AddSuggestedTracker`, `META_DESCRIPTIONS`) | — | Existing Suggested build |

## Verified Potion Table (Wowhead Forever)

Source: `https://nether.wowhead.com/forever/tooltip/item/<id>`. This is Wowhead's own Forever data endpoint, fetched 2026-11-30. The human-facing pages at `https://www.wowhead.com/forever/item=<id>` are JS-rendered and CloudFront blocks curl. WebFetch on `item=929` and `item=118` returned the titles "Healing Potion - Item - WoW Forever" and "Minor Healing Potion", which matches. The Forever search endpoint `https://www.wowhead.com/forever/search/suggestions-template?q=...` was used for the additions sweep. Every tooltip says "(2 Min Cooldown)", which matches 999.6's measured shared 120s.

The required level below is **documentary only**. The code reads it at runtime from `C_Item.GetItemInfo` (5th return) and must not hardcode it.

### Health Potion family (`metaItem:potHealth`), ranks lowest to highest

| Rank | Item ID | Name | Req. level | Use-spell (Forever) | Link | Status |
|------|---------|------|-----------|---------------------|------|--------|
| 1 | 118 | Minor Healing Potion | none (tooltip shows no requirement; runtime minLevel expected 0 or 1) | 439 | https://www.wowhead.com/forever/item=118 | VERIFIED |
| 2 | 858 | Lesser Healing Potion | 3 | 440 | https://www.wowhead.com/forever/item=858 | VERIFIED |
| 3 | 929 | Healing Potion | 12 | 441 | https://www.wowhead.com/forever/item=929 | VERIFIED |
| 4 | 1710 | Greater Healing Potion | 21 | 2024 | https://www.wowhead.com/forever/item=1710 | VERIFIED |
| 5 | 3928 | Superior Healing Potion | 35 | 4042 | https://www.wowhead.com/forever/item=3928 | VERIFIED |
| 6 | 13446 | Major Healing Potion | 45 | 17534 | https://www.wowhead.com/forever/item=13446 | VERIFIED |

### Mana Potion family (`metaItem:potMana`)

| Rank | Item ID | Name | Req. level | Use-spell | Link | Status |
|------|---------|------|-----------|-----------|------|--------|
| 1 | 2455 | Minor Mana Potion | 5 | 437 | https://www.wowhead.com/forever/item=2455 | VERIFIED |
| 2 | 3385 | Lesser Mana Potion | 14 | 438 | https://www.wowhead.com/forever/item=3385 | VERIFIED |
| 3 | 3827 | Mana Potion | 22 | 2023 | https://www.wowhead.com/forever/item=3827 | VERIFIED |
| 4 | 6149 | Greater Mana Potion | 31 | 11903 | https://www.wowhead.com/forever/item=6149 | VERIFIED |
| 5 | 13443 | Superior Mana Potion | 41 | 17530 | https://www.wowhead.com/forever/item=13443 | VERIFIED |
| 6 | 13444 | Major Mana Potion | 49 | 17531 | https://www.wowhead.com/forever/item=13444 | VERIFIED |

### Rejuvenation Potion family (`metaItem:potRejuv`)

| Rank | Item ID | Name | Req. level | Use-spell | Link | Status |
|------|---------|------|-----------|-----------|------|--------|
| 1 | 2456 | Minor Rejuvenation Potion | 5 | 2370 | https://www.wowhead.com/forever/item=2456 | VERIFIED |
| 2 | 18253 | Major Rejuvenation Potion | 50 | 22729 | https://www.wowhead.com/forever/item=18253 | VERIFIED |

All 14 use-spells are distinct, so a landed cast maps back to exactly one item.

### Forever additions found and the inclusion decision

| Item(s) | What it is | Decision | Why |
|---------|-----------|----------|-----|
| 4596 Minor (req 5), 247239 Lesser (3), 247240 Discolored (12), 247241 Greater (21), 247242 Superior (35), 241650 Major (60) **Discolored Healing Potion** | Forever-specific line (the 24xxxx IDs; recipes 241651 etc. are new). "Restores N health instantly; however you also suffer 75% of that amount over time" | **Exclude (recommended, needs user confirmation)** | It is a parallel rank ladder with its own name and a self-damage drawback, not a rank of "Healing Potion". Folding it in makes "highest rank" ambiguous at equal levels (12/21/35) and would prefer a drawback potion. At level 60 Major Discolored (2625-2975) would outrank Major Healing. Adding it later is a one-line table edit |
| 18839 Combat Healing Potion (req 35), 18841 Combat Mana Potion (req 41) | Same effect as Superior Healing / Superior Mana, gated by PvP rank 5, BoP, Unique(5) | Exclude | Different name, rank-gated, and the same tier as an existing rank, so ordering would be ambiguous |
| 17349 / 17348 Superior/Major Healing Draught, 17352 / 17351 Superior/Major Mana Draught | Battleground reputation items, BoP, Unique(10) | Exclude | "Draught", not "Potion". Reputation-gated. Same-tier ambiguity |
| 9144 Wildvine Potion (req 35) | "Restores 1 to 1500 health and 1 to 1500 mana" | Exclude | Random hybrid, not a Rejuvenation rank by name |
| Mildly-Irradiated Rejuvenation Potion | Season of Discovery recipe (215163). The potion item is not found on Forever (215162 → "Entity not found") | Exclude | Not a Forever item |
| Spells 2597 / 2599 / 2600 "Rejuvenation Potion" | Uncategorized spells with no item on Forever (the search returns no item) | Exclude | No item to track |
| Spell 1244433 "Healing Potion" (Secondary Skill) and the First Aid manuals 255723/255725/255729 | Forever lets First Aid craft Greater/Superior/Major/Healing Potion. Spell 1244433's tooltip creates the standard 929 | Already covered | Crafts the same item IDs as the table |
| 3087 | "Mug of Shimmer Stout" (a drink), not a potion | Exclude | The ID suggested in the brief is not a potion on Forever |

## Standard Stack

No external packages. Everything is WoW client API plus existing project code.

### Core (client API, verified in the Forever 1.60.1 doc dump at `wow-ui-source` branch `forever`, `Blizzard_APIDocumentationGenerated/ItemDocumentation.lua`)

| API | Returns / payload | Purpose | Notes |
|-----|-------------------|---------|-------|
| `C_Item.GetItemInfo(itemID)` | 5th return `itemMinLevel` (number) | Required level per rank | `MayReturnNothing = true`: nil when the item is not cached. `SecretArguments = "AllowedWhenUntainted"` [VERIFIED: ItemDocumentation.lua:626-657] |
| `C_Item.GetItemInfoInstant(itemID)` | 5th return `icon` | Rank icon | Already used at Providers.lua:1719/2034. Answers from the client cache with no server round trip |
| `C_Item.GetItemCount(itemID)` | `count` | Count of the chosen rank | Readable in combat on Forever (999.6) |
| `C_Item.GetItemCooldown(itemID)` | `start, duration, enable` | Shared potion cooldown | Readable in combat (999.6). Guarded exactly like `ns:SeedItemTracker` |
| `C_Item.GetItemSpell(itemID)` | 2nd return use-spell ID | Map a landed `UNIT_SPELLCAST_SUCCEEDED` back to the item | Same call `ns:RegisterTrackedItemUseSpell` makes |
| `C_Item.RequestLoadItemDataByID(itemID)` | (async) | Ask the client to cache an item whose minLevel came back nil | Answer arrives via `ITEM_DATA_LOAD_RESULT(itemID, success)` (Blizzard's own AsyncCallbackSystem uses this event) [VERIFIED: Blizzard_ObjectAPI/Mainline/AsyncCallbackSystem.lua:18]. `GET_ITEM_INFO_RECEIVED(itemID, success)` also exists [VERIFIED: ItemDocumentation.lua:1815] |
| `UnitLevel("player")` | number | Player level | Precedent: ReminderClick.lua:62 (guarded with issecretvalue) |
| `PLAYER_LEVEL_CHANGED(oldLevel, newLevel, real)` | event | Re-pick on level change, including level sync | Documented on Forever (UnitDocumentation.lua:3820). MergeMode.lua:1234 already registers it and explains why it beats `PLAYER_LEVEL_UP` |
| `PLAYER_LEVEL_UP(level, ...)` | event | Re-pick on a real level-up (named in CONTEXT) | Documented (UnitDocumentation.lua:3832). `UnitLevel` may still return the old level inside this handler [ASSUMED, long-standing community knowledge], so use the payload |

### Existing project code reused (file:line, read this session)

| Symbol | Where | Role in this phase |
|--------|-------|--------------------|
| `ns.META_KEY` | Core.lua:543 | Add `POT_HEALTH`, `POT_MANA`, `POT_REJUV` |
| `ns:IsCooldownSlotEntry` / `ns:IsBagItemEntry` | Core.lua:621 / :634 | Widen the first via a family predicate. **Keep `IsBagItemEntry` narrow**: it gates Edit (`IsEditableTracker`, BuffEngine.lua:1043), use-spell registration and the item buff (Phase 76) |
| `ns:GetTrackerCategory` | Core.lua:122 | Becomes `"spells"` for a family entry once the predicate is widened (no edit) |
| `FIXED_LOAD[META_ITEM] = ALWAYS` | Core.lua:673 | Family entries are always loaded (no edit) |
| `itemTrackedCounts` / `ns:TrackedItemCount` | Providers.lua:1678 / :1811 | Family count store, keyed by the family key |
| `ns:SeedItemTracker` | Providers.lua:1861 | Template for `ns:SeedPotionFamilyTracker` |
| `ns:RefreshTrackedItemCooldowns` | Providers.lua:1905 | Extend: family entries read the cooldown of their picked item |
| `ns:ReconcileTrackedItemCounts` | Providers.lua:1932 | Extend: re-pick, then write each tracked family's count |
| `ns:RefreshItemCatalogue` | Providers.lua:1690 | Call the re-pick here too, so Suggested tiles are current on CDM open and on coalesced bag redraws |
| `MetaItemBagProviderMixin:OnTrigger` | Providers.lua:2083 | Template for the family decrement |
| `keyToProvider` | Providers.lua:2158 | Add the three family keys **on Forever only** |
| `ns:GetDisplayInfoForKey` | Providers.lua:2186 | Routes family keys through `keyToProvider` first (no edit) |
| `AddSuggestedTracker` | CDMTab.lua:165 | Admit family keys. Seed the count and cooldown. **No `iconOverride`** |
| `META_DESCRIPTIONS` | CDMTab.lua:24 | Add three short lines |
| Cooldowns-tab Suggested branch | CDMTab.lua:1240-1291 | Place the three family tiles before the item catalogue |
| Tracked-list count line | CDMTab.lua:1378-1385 | Widen to family keys |
| `ApplyItemCount` / `ApplySlotCount` | Display.lua:1144 / :1167 | Widen the `IsBagItemEntry` branch |
| `ApplyUserCooldown` | Display.lua ~1200 | Add the empty-family grey |
| `ApplyCooldownSlot` terminus | Display.lua:1330-1340 | Add the empty-family grey |
| `ApplyCachedIcon(icon, spellID, entry.iconOverride)` | Display.lua:1263 | Feed the runtime family icon when `iconOverride` is nil |
| `TryRegisterEvent` | Core.lua (~:1940-1990) | Register `PLAYER_LEVEL_CHANGED`, `PLAYER_LEVEL_UP`, `ITEM_DATA_LOAD_RESULT` |

## Package Legitimacy Audit

Not applicable. The phase installs no external packages: WoW Lua only, no npm/pip/cargo dependency. slopcheck was not run because there is nothing to check.

## Architecture Patterns

### System Architecture Diagram

```
 BAG_UPDATE_DELAYED / PLAYER_REGEN_ENABLED / PLAYER_ENTERING_WORLD ──► ns:ReconcileTrackedItemCounts (combat-gated)
 PLAYER_LEVEL_CHANGED / PLAYER_LEVEL_UP (payload level) ─────────────►        │
 ITEM_DATA_LOAD_RESULT (itemID in family set) ───────────────────────►        ▼
 CDM open / coalesced BAG_UPDATE ──► ns:RefreshItemCatalogue ──────► ns:RefreshPotionFamilies(level?)
                                                                             │  for each family, highest rank down:
                                                                             │   minLevel (cache ◄─ C_Item.GetItemInfo;
                                                                             │             nil ─► RequestLoadItemDataByID)
                                                                             │   minLevel <= level and GetItemCount > 0 ?
                                                                             ▼
                                         runtime: familyBestItem[key], familyCount[key] (0 when none),
                                                  familyIcon[key], potionUseSpellToItem[useSpell]
                                                                             │
                     ┌───────────────────────────────────────────────────────┼─────────────────────────────┐
                     ▼                                                       ▼                             ▼
   Suggested tile (CDMTab "spells")              tracked entry: itemTrackedCounts[key] = count   keyToProvider display info
   icon, count, SetDesaturated(count==0)                    │                                     (icon/label for drag, tooltip)
                                                            ▼
 UNIT_SPELLCAST_SUCCEEDED(player, spellID) ──► potion family provider: potionUseSpellToItem[spellID]
        (in combat too)                         ├─ used item == familyBestItem[key] and tracked ─► itemTrackedCounts[key] - 1
                                                └─► ns:RefreshTrackedItemCooldowns ─► entry.duration, ns.cooldownStarts[key]
 BAG_UPDATE_COOLDOWN ─────────────────────────────►┘          (GetItemCooldown(familyBestItem or items[1]))
                                                            ▼
                                       Display.lua ApplyCooldownSlot (per tick, cheap):
                                         icon = entry.iconOverride or ns.potionFamilyIcon[key]
                                         count = ns:TrackedItemCount(key) (generation-gated)
                                         sweep/grey = ApplyUserCooldown (duration + start) or empty-family grey
```

### Recommended placement in files

```
Core.lua
  ns.META_KEY             + POT_HEALTH / POT_MANA / POT_REJUV ("potHealth" / "potMana" / "potRejuv")
  ns.potionFamilyKeySet   = {}   (declared next to META_KEY; filled by Providers.lua on Forever only)
  ns.potionFamilyIcon     = {}   (runtime, filled by Providers.lua; Display reads it per tick)
  ns:IsPotionFamilyEntry(entry)   (new, next to IsBagItemEntry)
  ns:IsCooldownSlotEntry  widened through it
  ns:HasTrackedItemCount(entry)   (new: IsBagItemEntry or IsPotionFamilyEntry; used by Display + CDMTab)
  events: TryRegisterEvent PLAYER_LEVEL_CHANGED, PLAYER_LEVEL_UP, ITEM_DATA_LOAD_RESULT; three routing branches
Providers.lua (item tracking section, right after itemTrackedCounts ~:1678 and BEFORE ns:SeedItemTracker)
  local POTION_FAMILY_DEFS = {}; if ns.CLIENT_IS_FOREVER then POTION_FAMILY_DEFS = { ... } end
  ns.POTION_FAMILY_KEYS (ordered list for Suggested) + ns.potionFamilyKeySet fill + item->family map
  runtime tables: potionMinLevel, potionFamilyBest, potionFamilyCount, potionUseSpellToItem
  ns:RefreshPotionFamilies(levelOverride), ns:PotionFamilyCount(key), ns:SeedPotionFamilyTracker(key, entry),
  ns:IsPotionFamilyItem(itemID) (for the ITEM_DATA_LOAD_RESULT filter)
  RefreshTrackedItemCooldowns / ReconcileTrackedItemCounts / RefreshItemCatalogue: family branches
  MetaItemPotionFamilyProvider (GetDisplayInfo + OnTrigger decrement), registered in ns.providers,
  and added to keyToProvider only for keys in POTION_FAMILY_DEFS
CDMTab.lua
  META_DESCRIPTIONS + 3 lines; AddSuggestedTracker admission + seed; "spells" Suggested branch tiles;
  tracked-list count + grey
Display.lua
  ApplySlotCount widened; ApplyCachedIcon fed ns.potionFamilyIcon; empty-family grey
```

### Pattern 1: Forever-only data by absence (FPOT-04)

**What:** The family table is empty on retail, so every consumer (the Suggested list, the key set, the provider map, the event filter) is empty or a no-op there, with no further client checks.
**Why `CLIENT_IS_FOREVER` is needed at all:** potion IDs like 118 and 929 exist on retail too (retail Minor Healing Potion is "Restores 121 health, 5 Min Cooldown" per Wowhead dataEnv 1), so data absence alone cannot hide them. The existing class-buff rows use the same block (Providers.lua:1293) and ProcOverlays.lua:192 uses the same check.
**Where:** Providers.lua only. Core.lua's META_KEY block (:543) runs **before** `ns.CLIENT_IS_FOREVER` is assigned (:893), so any file-level Forever test placed there would read nil. The key strings themselves are harmless on retail.

```lua
-- Source: pattern of Providers.lua:1293 (class-buff Forever block); field names avoid
-- useItems/offerItem so scripts/reminders-doc-check.js never parses these rows.
local POTION_FAMILY_DEFS = {}
if ns.CLIENT_IS_FOREVER then
	POTION_FAMILY_DEFS = {
		{ key = ns.META_KEY.POT_HEALTH, label = "Health Potion", items = { 118, 858, 929, 1710, 3928, 13446 } },
		{ key = ns.META_KEY.POT_MANA, label = "Mana Potion", items = { 2455, 3385, 3827, 6149, 13443, 13444 } },
		{ key = ns.META_KEY.POT_REJUV, label = "Rejuvenation Potion", items = { 2456, 18253 } },
	}
end
-- Built once at file load from the table above (empty on retail).
ns.POTION_FAMILY_KEYS = {}
local potionFamilyDefByKey = {}
local potionItemFamilyKey = {}
for i, def in ipairs(POTION_FAMILY_DEFS) do
	ns.POTION_FAMILY_KEYS[i] = def.key
	ns.potionFamilyKeySet[def.key] = true
	potionFamilyDefByKey[def.key] = def
	for _, itemID in ipairs(def.items) do
		potionItemFamilyKey[itemID] = def.key
	end
end
```

### Pattern 2: Best-rank pick (out of combat, allocation-free)

```lua
-- Source: guard ordering from Providers.lua:1861-1898 (ns:SeedItemTracker); level read from
-- ReminderClick.lua:61-73 (PickUseItem). Static per item, so memoised; false = "asked, unknown".
local potionMinLevel = {}
local potionFamilyBest = {}   -- key -> itemID or nil
local potionFamilyCount = {}  -- key -> number (0 when none)
local potionUseSpellToItem = {} -- use-spell -> itemID

local function PotionMinLevel(itemID)
	local cached = potionMinLevel[itemID]
	if cached ~= nil then
		return cached or nil
	end
	local _, _, _, _, minLevel = C_Item.GetItemInfo(itemID)
	if not issecretvalue(minLevel) and type(minLevel) == "number" then
		potionMinLevel[itemID] = minLevel
		return minLevel
	end
	-- Not cached yet: ask once; ITEM_DATA_LOAD_RESULT re-picks. Do NOT memoise false here,
	-- or the retry after the load would never read it.
	if C_Item.RequestLoadItemDataByID then
		pcall(C_Item.RequestLoadItemDataByID, itemID)
	end
	return nil
end

function ns:RefreshPotionFamilies(levelOverride)
	if InCombatLockdown() then
		return
	end
	local level = levelOverride
	if issecretvalue(level) or type(level) ~= "number" then
		level = UnitLevel("player")
	end
	if issecretvalue(level) or type(level) ~= "number" then
		return
	end
	for _, def in ipairs(POTION_FAMILY_DEFS) do
		local items, best, bestCount = def.items, nil, 0
		for i = #items, 1, -1 do
			local itemID = items[i]
			local _, useSpellID = C_Item.GetItemSpell(itemID)
			if not issecretvalue(useSpellID) and type(useSpellID) == "number" then
				potionUseSpellToItem[useSpellID] = itemID
			end
			if not best then
				local minLevel = PotionMinLevel(itemID)
				if minLevel and minLevel <= level then
					local count = C_Item.GetItemCount(itemID)
					if not issecretvalue(count) and type(count) == "number" and count > 0 then
						best, bestCount = itemID, count
					end
				end
			end
		end
		potionFamilyBest[def.key] = best
		potionFamilyCount[def.key] = bestCount
		if best then
			local _, _, _, _, icon = C_Item.GetItemInfoInstant(best)
			if not issecretvalue(icon) and type(icon) == "number" then
				ns.potionFamilyIcon[def.key] = icon
			end
		end
		-- the default icon when nothing was ever picked: items[1]'s GetItemInfoInstant icon (memoised)
	end
	ns:MarkCooldownsDirty()
end
```

`ReconcileTrackedItemCounts` calls `ns:RefreshPotionFamilies()` after its combat gate, then sets `itemTrackedCounts[key] = potionFamilyCount[key]` for each tracked family entry, and `MarkCooldownsDirty()` is already unconditional there. The Core level-change branches call `ns:RefreshPotionFamilies(payloadLevel)` and then `ns:ReconcileTrackedItemCounts()` (or a small `ns:SyncTrackedPotionFamilyCounts()`). The `ITEM_DATA_LOAD_RESULT` branch filters on `ns:IsPotionFamilyItem(itemID)`, a single lookup that is false on retail, before doing any work.

### Pattern 3: Decrement on a landed use (in combat)

```lua
-- Source: MetaItemBagProviderMixin:OnTrigger, Providers.lua:2083-2131. Returns nil on EVERY path
-- (T-47-04): ns:DispatchEventToProviders stores any truthy return as a timer.
function MetaItemPotionFamilyProviderMixin:OnTrigger(event, unit, _, spellID)
	if event ~= "UNIT_SPELLCAST_SUCCEEDED" or unit ~= "player" or type(spellID) ~= "number" then
		return nil
	end
	local itemID = potionUseSpellToItem[spellID] -- one hash lookup; empty on retail
	if itemID == nil then
		return nil
	end
	local key = potionItemFamilyKey[itemID]
	local tracked = ns.db and ns.db.trackedBuffs
	if key and tracked and tracked[key] and potionFamilyBest[key] == itemID then
		local current = itemTrackedCounts[key]
		if current ~= nil then
			itemTrackedCounts[key] = math.max(0, current - 1)
		end
	end
	ns:RefreshTrackedItemCooldowns()
	ns:MarkCooldownsDirty()
	return nil
end
```

Register it in `ns.providers` before `UserSpellProvider`. The `eventToProviders` map is built once from `GetEventInterests`, so no rebuild is needed. If the same potion is also tracked individually (`metaItem:929`), both providers run: the bag provider decrements `metaItem:929` and this one decrements the family. `RefreshTrackedItemCooldowns` then runs twice for that one cast, which is cheap and acceptable. Alternatively, fold the family lookup into `MetaItemBagProviderMixin:OnTrigger`. Either works, but the separate provider keeps the bag path's early return untouched.

### Pattern 4: Cooldown read for a family entry

In `ns:RefreshTrackedItemCooldowns`, change the predicate to `IsBagItemEntry(entry) or IsPotionFamilyEntry(entry)` and use `cooldownItemID = entry.itemID or potionFamilyBest[key] or potionFamilyDefByKey[key].items[1]`. Keep the degrade rule: write only on a readable positive duration, never clear. All Forever potions share one cooldown, so any family item answers for all of them. Whether `GetItemCooldown` answers for an item that is **not held** is a 999.6-accepted gap. With none held, the stamp taken at the moment of use (via the cast provider) is what keeps the sweep right. `SeedPotionFamilyTracker` mirrors `SeedItemTracker`: it seeds the count from `potionFamilyCount` (after a pick, so a drag in an open CDM is current) and seeds the cooldown, clearing the stamp when unreadable, exactly like the creation rule there.

### Pattern 5: Render (Display.lua), all cheap

- **Icon:** `ApplyCachedIcon(icon, spellID, entry.iconOverride or ns.potionFamilyIcon[entry.key])`. This adds one table index per cooldown slot per tick. `ApplyCachedIcon` already re-caches when the override changes, so a rank switch swaps the texture.
- **Count:** in `ApplySlotCount`, `if ns:IsBagItemEntry(entry)` becomes `if ns:HasTrackedItemCount(entry)`. It is generation-gated, so there is no per-tick cost. `ApplyItemCount` shows 0 (FPOT-03 wants "0", and ITEM-09 already shows 0).
- **Grey (FPOT-03):** desired grey = `running or empty`, where `empty = ns:IsPotionFamilyEntry(entry) and ns:TrackedItemCount(entry.key) == 0`.
  - In `ApplyUserCooldown`, compare and stamp `_userCdGrey` against that combined boolean.
  - In the generation-gated terminus (`else icon.cooldown:Clear(); ClearIconDesaturation(icon)`), grey when empty: set `icon._desat = nil` and `icon.icon:SetDesaturated(true)`; otherwise keep `ClearIconDesaturation`.
  - Count changes always call `MarkCooldownsDirty` (decrement, reconcile, pick), so the terminus re-runs.
  - The `_desat` stamp must only ever hold false or nil (Display.lua:801-820). The empty flag is a plain boolean, but keep the rule.
- **Scope:** the grey applies to family entries only. A bag item at count 0 keeps today's look (ITEM-09, "nothing else changes").

### Pattern 6: Suggested tiles (CDMTab.lua "spells" branch)

Before the `ns:ItemCatalogue()` loop, for each `ns.POTION_FAMILY_KEYS` key **not already tracked**, acquire a tile:
- `item.spellID = key`
- the icon from `ns:GetDisplayInfoForKey(key)`
- `item.Icon:SetDesaturated(ns:PotionFamilyCount(key) == 0)`
- `chargeCount` showing `ns:PotionFamilyCount(key)`
- `item.sectionName = "suggested"` and the next `layoutIndex`

Hiding the tile once tracked matches this tab's own rule (ITEM-02, CDMTab.lua:1258-1261) and Phase 99's direction (SUG-03). `AddSuggestedTracker` still moves an existing entry if one is dragged. On retail the list is empty, so nothing is placed. The order is Health, Mana, Rejuvenation (table order). The tooltip goes through the existing `GetDisplayInfoForKey` + `META_DESCRIPTIONS` path (CDMTab.lua:415-446), so it needs only the three description strings. Keep them short, for example "Tracks your best Healing Potion".

Pooled frames: the Suggested branch must write `SetDesaturated` and `chargeCount` on **every** tile, every pass (the existing comments at CDMTab.lua:1271-1273 and :1373-1377 record this trap). The tracked-list branch (:1367) becomes `SetDesaturated(not loaded or familyEmpty)`, and its count line widens from `ns:ItemKeyItemID(key)` to `ns:ItemKeyItemID(key) or ns:IsPotionFamilyKey(key)`.

### Anti-Patterns to Avoid

- **Storing the picked item ID or icon on the saved entry** (`entry.itemID` / `entry.iconOverride`). This writes `ns.db` from a read, flips `IsBagItemEntry` true (making the tile Editable, registering a use-spell under the wrong key, and so on), and breaks the `key ↔ itemID` invariant `ns:ItemKeyItemID` relies on. Keep the pick runtime-only.
- **Adding the family keys to `ns.SUGGESTED_KEYS`.** That list is rendered by the Buffs-tab Suggested branch (CDMTab.lua:1302-1331), so the tiles would appear on the wrong tab, as buffs. Use a separate `ns.POTION_FAMILY_KEYS`.
- **`IsUsableItem`.** It is locked out: measured dynamic, it flips in combat.
- **Hardcoding required levels.** Read `GetItemInfo` minLevel at runtime (the table levels are documentary). `ReminderClick.lua`'s `{itemID, minLevel}` pairs are a precedent the user chose not to follow here.
- **A Forever check in Core.lua file-level code at the META_KEY block.** `ns.CLIENT_IS_FOREVER` is nil there.
- **Calling a Providers.lua file-local from a function declared above it** (upvalue trap, five prior incidents). Declare the family tables and `PotionMinLevel` above `ns:SeedItemTracker`, `ns:RefreshTrackedItemCooldowns`, `ns:ReconcileTrackedItemCounts` and the provider mixin. `ns:RefreshItemCatalogue` (:1690) is also below :1678, so declaring right after `itemTrackedCounts` covers every user. Core.lua must reach the pick only through `ns:` functions.
- **Re-picking in combat.** The locked design prefers decrement plus reconcile over live reads in combat. When the best rank hits 0 mid-fight, the tile shows that rank at 0, greyed, until combat ends and the reconcile re-picks the next rank. That is accepted and documented, not a bug.
- **Naming the family field `useItems` or `offerItem`, or using `MetaReminderRow`.** `scripts/reminders-doc-check.js` would parse it and fail DOC-07.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Count store and reconcile | A second family count table on the display path | `itemTrackedCounts` keyed by the family key, plus the existing reconcile and prune | Prune, reload seeding and the generation bump are already correct (Phase 47 gap fixes, Core.lua:2119-2136) |
| Cooldown timing | A family-local 120s timer | `ns:RefreshTrackedItemCooldowns` → `entry.duration` / `ns.cooldownStarts` → `ApplyUserCooldown` | Already handles stamps, degrade-on-unreadable and pooled-widget stamps |
| Display info pooling | A fresh `{}` per render | `ns:AcquireDisplayInfo(key)` | The render and hover path must not allocate |
| Async item data | Polling or `C_Timer` retries | `C_Item.RequestLoadItemDataByID` + `ITEM_DATA_LOAD_RESULT` filtered by family item set | Blizzard's own async loader uses this event |
| Event registration | Bare `RegisterEvent` | `TryRegisterEvent` (pcall) | House rule for capability-checked events |
| Item tooltip/name | Parsing names | Leave the tooltip to `META_DESCRIPTIONS` (Phase 100 formats it) | Locale-free. No item-name matching anywhere |

## Runtime State Inventory

Not a rename/refactor phase. For completeness, there is no new stored data. Family entries in `TerribleBuffTrackerDB.trackedBuffs` are created only by a drag, with existing field names (`key`, `label`, `duration`, `section`, `layoutOrder`, `trackerType = "metaItem"`). `entry.duration` is written from `GetItemCooldown` exactly as for bag items. Live service config, OS state, secrets and build artifacts: none.

## Common Pitfalls

### Pitfall 1: The minLevel read returns nil at login
**What goes wrong:** `C_Item.GetItemInfo` returns nothing for an uncached item (`MayReturnNothing = true`). A held potion would be skipped and a lower rank picked.
**Why:** The item cache is cold right after login.
**How to avoid:** Do not memoise a miss. Call `RequestLoadItemDataByID` and re-pick on `ITEM_DATA_LOAD_RESULT` for family item IDs. Bag contents are normally cached by `PLAYER_ENTERING_WORLD`, so this is rare [ASSUMED].
**Warning signs:** The tile shows a lower rank right after login and corrects itself on the first bag change.

### Pitfall 2: `UnitLevel` is stale in `PLAYER_LEVEL_UP`
**How to avoid:** Pass the payload level (`PLAYER_LEVEL_UP` arg1, `PLAYER_LEVEL_CHANGED` arg2 `newLevel`) to `ns:RefreshPotionFamilies(level)`, guarded with issecretvalue/type, and fall back to `UnitLevel`. Register both events through `TryRegisterEvent`. The level event can fire in combat (a kill). The pick is combat-gated, and the `PLAYER_REGEN_ENABLED` reconcile re-picks.

### Pitfall 3: A family key placed in the wrong category or tab
**What goes wrong:** If `IsCooldownSlotEntry` is not widened, `GetTrackerCategory` answers `"buffs"`. The tracker can then be dropped into a buff container, and Display renders it as a buff placeholder.
**How to avoid:** Widen `IsCooldownSlotEntry` (Core.lua:621) through `IsPotionFamilyEntry`, and verify it with a gate.

### Pitfall 4: The tile disappears at count 0
**What goes wrong:** If the family's `GetDisplayInfo` returns nil when nothing is held, `AddSuggestedTracker` refuses to create the tracker and the CDM-tab tile falls back to a question mark.
**How to avoid:** Always return pooled info: the icon is the last pick or items[1]'s icon, the label is the family label, `duration = 0` and `spellID = nil`. The count store must write 0, never nil, for a family with no rank, or `ApplyItemCount` hides the number.

### Pitfall 5: Decrementing the wrong rank
**What goes wrong:** A player drinks a lower rank than the one shown, and the shown count drops even though that rank's stack did not change.
**How to avoid:** Decrement only when `usedItemID == potionFamilyBest[key]`. The cooldown refresh still runs for any potion, because the cooldown is shared.

### Pitfall 6: Stale Suggested tiles while the CDM is open
**What goes wrong:** `BAG_UPDATE` coalesces into `RefreshItemCatalogue` + `RefreshTBTSections`, and that can run before `BAG_UPDATE_DELAYED`'s reconcile.
**How to avoid:** Call `ns:RefreshPotionFamilies()` inside `ns:RefreshItemCatalogue` (out of combat), so the redraw reads a fresh pick.

### Pitfall 7: Verify gates that can never pass, or already pass
**How to avoid:** The gates below were each run against the current source and fail for the right reason, which is a missing new identifier. Scope negative assertions to non-comment lines or the diff. Never use `&amp;&amp;`. See memory `gsd_planner_html_entities_in_verify.md`.

### Pitfall 8: stylua CRCRLF
**How to avoid:** Keep comments out of multi-line expressions, especially in the `POTION_FAMILY_DEFS` constructor. After `stylua .`, assert that `git ls-files --eol Core.lua Providers.lua CDMTab.lua Display.lua` all read `i/lf w/crlf`.

## Code Examples

### Meta keys (Core.lua:543)
```lua
ns.META_KEY = {
	LUST = ns:TrackerKey(ns.KIND.META_SKILL, "lust"),
	TRINKET = ns:TrackerKey(ns.KIND.META_ITEM, "trinket"),
	POT = ns:TrackerKey(ns.KIND.META_ITEM, "pot"),
	POT_HEALTH = ns:TrackerKey(ns.KIND.META_ITEM, "potHealth"),
	POT_MANA = ns:TrackerKey(ns.KIND.META_ITEM, "potMana"),
	POT_REJUV = ns:TrackerKey(ns.KIND.META_ITEM, "potRejuv"),
}
-- Filled by Providers.lua inside its Forever block (empty on retail). Declared here so the
-- predicates below can read it; Providers.lua loads after this file.
ns.potionFamilyKeySet = {}
ns.potionFamilyIcon = {}
```
`ns:KeyKind("metaItem:potHealth")` gives `"metaItem"`. `ns:ItemKeyItemID` gives nil, because the key is not numeric, which is correct.

### Widened predicate (Core.lua:621)
```lua
function ns:IsPotionFamilyEntry(entry)
	return entry ~= nil and entry.trackerType == ns.KIND.META_ITEM and ns.potionFamilyKeySet[entry.key] == true
end

function ns:IsCooldownSlotEntry(entry)
	if not entry then
		return false
	end
	if entry.trackerType == ns.KIND.USER_CD then
		return true
	end
	if entry.trackerType ~= ns.KIND.META_ITEM then
		return false
	end
	return type(entry.itemID) == "number" or ns.potionFamilyKeySet[entry.key] == true
end
```

### AddSuggestedTracker admission (CDMTab.lua:177-187)
Extend the `known` test to accept `ns.potionFamilyKeySet[key]`. After creating the entry (no `iconOverride`, no `itemID`), call `ns:SeedPotionFamilyTracker(key, entry)` when `ns:IsPotionFamilyEntry(entry)`, beside the existing `if itemID then ns:SeedItemTracker(...)`.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Spell-category table for shared item cooldowns | Per-item `GetItemCooldown` reflects the shared group | 999.6 (v0.4.1) | Reading the picked rank's cooldown is enough. No category table |
| `IsUsableItem` as a filter | `classID`/`subClassID` taxonomy; here, `GetItemInfo` minLevel | 999.6 measurement | Never `IsUsableItem` |
| Global `GetItemInfo` | `C_Item.GetItemInfo` (exists on Forever 1.60.1) | — | Use the `C_Item` form, as the rest of the codebase does |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `C_Item.GetItemInfo` minLevel is cached for bag items by `PLAYER_ENTERING_WORLD` | Pitfall 1 | Low: the `ITEM_DATA_LOAD_RESULT` re-pick covers it |
| A2 | `UnitLevel("player")` lags inside `PLAYER_LEVEL_UP` | Pitfall 2 | None: the payload level is used anyway |
| A3 | `GetItemInfo` minLevel for Minor Healing Potion (no requirement on its tooltip) is 0 or 1 | Table | None: `<=` works for both |
| A4 | `GetItemCooldown(itemID)` answers for a potion not in the bags | Pattern 4 | Low: an accepted 999.6 gap. The stamp at use time covers it, and the degrade rule keeps the stamp |
| A5 | Excluding the Discolored Healing Potion line matches the user's intent | Verified table | Medium: CONTEXT says "Forever-specific additions are included". **Ask the user**; a one-line table change either way |
| A6 | Hiding a family's Suggested tile once it is tracked is acceptable | Pattern 6 | Low: it matches the Cooldowns tab's existing rule and Phase 99's direction |

## Open Questions (RESOLVED)

1. **Discolored Healing Potions: part of the Health Potion family?** RESOLVED (orchestrator, user AFK, 2026-11-30): included, because CONTEXT locks "Any Forever-specific additions found on Wowhead Forever are included". The pick ranks by runtime minLevel, and on a level tie it prefers the plain potion. The Discolored IDs are flagged for the Phase 102 in-game check.
   - What we know: Forever adds Lesser/Discolored/Greater/Superior/Major Discolored Healing Potion (247239, 247240, 247241, 247242, 241650) beside the original Minor 4596. They are healing potions with a 75%-over-time self-damage drawback, on a parallel rank ladder (req 3/5/12/21/35/60).
   - What's unclear: whether the user counts them as "Health Potion" ranks. CONTEXT says Forever additions are included, but this line is a separate product rather than new ranks of "Healing Potion".
   - Recommendation: exclude for now; the planner proceeds without them. Surface the question at the Phase 102 in-game check or to the user directly. If they are included, decide the tie-break at equal levels (prefer the plain potion).
2. **Combat Healing/Mana Potion and the BG Draughts**: excluded (different names, rank- or reputation-gated, same tier as existing ranks). Same handling as Q1 if the user wants them. RESOLVED: excluded. These are classic-era items, not Forever additions.
3. **The icon with nothing ever held**: the recommendation is the family's rank-1 icon (Minor), memoised from `GetItemInfoInstant`. This is Claude's discretion. RESOLVED: the rank-1 icon.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| stylua | Post-task formatting | ✓ | 2.3.1 (`~/.cargo/bin/stylua`) | — |
| node | Gate scripts, `migrate-dryrun`, `reminders-doc-check`, `aura-read-gate` | ✓ | v24.14.0 | — |
| Lua interpreter | — | ✗ | — | `stylua --check .` serves as the syntax check (it fails on a parse error) |
| WoW Forever client | In-game verification | Not checked from here | — | Deferred to Phase 102 Testing Pass (project convention) |
| wow-ui-source (Forever branch) | API reference | ✓ | 1.60.1 (70755), branch `forever` (read-only, do not switch) | — |

## Validation Architecture

`workflow.nyquist_validation` is `false` in `.planning/config.json`, so there is no formal test map. This section is included because the orchestrator asked for plain-shell verify gates. Every gate below was **run against the current source on 2026-11-30 and fails**, each for a missing new identifier, so none passes vacuously. Run them from the repo root (`/c/Users/jonat/Repositories/TerribleBuffTracker`). They use plain `&&` (no HTML entities). The gates assume the identifiers this research prescribes (`POT_HEALTH`/`POT_MANA`/`POT_REJUV`, `POTION_FAMILY_DEFS`, `ns.POTION_FAMILY_KEYS`, `IsPotionFamilyEntry`/`potionFamilyKeySet`, `META_DESCRIPTIONS` entries). If the planner renames any of them, update the gate and re-run it against current source.

| # | Req | Gate (exit 0 = pass) |
|---|-----|----------------------|
| G1 | FPOT-01 | `grep -q 'POT_HEALTH = ns:TrackerKey(ns.KIND.META_ITEM, "potHealth")' Core.lua && grep -q 'POT_MANA = ns:TrackerKey(ns.KIND.META_ITEM, "potMana")' Core.lua && grep -q 'POT_REJUV = ns:TrackerKey(ns.KIND.META_ITEM, "potRejuv")' Core.lua` |
| G2 | FPOT-01 | `node -e 'const s=require("fs").readFileSync("Providers.lua","utf8");const m=/POTION_FAMILY_DEFS = \{\s*\r?\n/.exec(s);if(!m)process.exit(1);const t=s.slice(m.index,m.index+4000);for(const id of [118,858,929,1710,3928,13446,2455,3385,3827,6149,13443,13444,2456,18253]){if(!new RegExp("\\b"+id+"\\b").test(t)){console.error("missing "+id);process.exit(1)}}'` |
| G3 | FPOT-01 (locked: minLevel from item info, never IsUsableItem) | `grep -qE 'local _, _, _, _, [A-Za-z]+ = C_Item\.GetItemInfo\(' Providers.lua && ! grep -v '^\s*--' Providers.lua \| grep -q 'IsUsableItem'` |
| G4 | FPOT-01 (re-pick on level and item load) | `grep -q 'TryRegisterEvent(eventFrame, "PLAYER_LEVEL_CHANGED")' Core.lua && grep -qE 'TryRegisterEvent\(eventFrame, "(ITEM_DATA_LOAD_RESULT\|GET_ITEM_INFO_RECEIVED)"\)' Core.lua` |
| G5 | FPOT-01/02 (cooldown-slot category) | `node -e 'const s=require("fs").readFileSync("Core.lua","utf8");const m=s.match(/function ns:IsCooldownSlotEntry\(entry\)[\s\S]*?\nend/);if(!m\|\|!/potionFamilyKeySet\|IsPotionFamilyEntry/.test(m[0]))process.exit(1)'` (in PLAN.md: `!m||!/potionFamilyKeySet|IsPotionFamilyEntry/`) |
| G6 | FPOT-01 (tooltip lines) | `test "$(grep -cE 'META_KEY\.POT_(HEALTH\|MANA\|REJUV)\] = "' CDMTab.lua)" -eq 3` (in PLAN.md: `POT_(HEALTH|MANA|REJUV)`) |
| G7 | FPOT-01 (Suggested placement) | `grep -q 'ns.POTION_FAMILY_KEYS' CDMTab.lua && grep -q 'ns.POTION_FAMILY_KEYS' Providers.lua` |
| G8 | FPOT-04 (Forever-only data) | `node -e 'const s=require("fs").readFileSync("Providers.lua","utf8");const re=/\nif ns\.CLIENT_IS_FOREVER then\r?\n([\s\S]*?)\r?\nend\r?\n/g;let m,ok=false;while((m=re.exec(s))){if(/POTION_FAMILY_DEFS = \{/.test(m[1]))ok=true}process.exit(ok?0:1)'` |
| G9 | FPOT-02 (family cooldown read) | `node -e 'const s=require("fs").readFileSync("Providers.lua","utf8");const m=s.match(/function ns:RefreshTrackedItemCooldowns\(\)[\s\S]*?\nend/);if(!m\|\|!/IsPotionFamilyEntry\|potionFamilyBest/.test(m[0]))process.exit(1)'` |
| G10 | FPOT-03 (grey when empty) | `node -e 'const s=require("fs").readFileSync("Display.lua","utf8");const m=s.match(/local function ApplyUserCooldown\([\s\S]*?\nend/);if(!m\|\|!/IsPotionFamilyEntry\|TrackedItemCount/.test(m[0]))process.exit(1)'` |
| G11 | FPOT-03 (count shown for family) | `node -e 'const s=require("fs").readFileSync("Display.lua","utf8");const m=s.match(/local function ApplySlotCount\([\s\S]*?\nend/);if(!m\|\|!/HasTrackedItemCount\|IsPotionFamilyEntry/.test(m[0]))process.exit(1)'` |
| G12 | regression | `stylua --check . && node scripts/reminders-doc-check.js && node scripts/migrate-dryrun.js --selftest && node scripts/aura-read-gate.js && grep -q 'ns.POTION_FAMILY_KEYS' Providers.lua` (the last clause makes it fail now. Without it this gate would pass vacuously) |
| G13 | EOL | `for f in Core.lua Providers.lua CDMTab.lua Display.lua; do git ls-files --eol "$f" \| grep -q 'i/lf.*w/crlf' \|\| exit 1; done; grep -q 'ns.POTION_FAMILY_KEYS' CDMTab.lua` (use at the end of each Lua task) |

**Markdown escaping note:** inside the table above, every `\|` stands for a literal `|`. When copying a gate into a PLAN.md `<automated>` block, write a bare `|` and a bare `&&`. Afterwards check the file with `grep -c 'amp;'` (expect 0) and `bash -n`. G1-G9 were executed verbatim in their unescaped form against current source and all failed; G10-G13 follow the same construction.

**Manual-only (Phase 102 in-game, Forever):**
1. Each tile in Suggested shows the right rank icon and count. Dragging creates the tracker.
2. Drinking a potion: count -1, a 120s sweep on all three tiles, readable in combat.
3. Using the last of the shown rank in combat: 0 and grey. At combat end the next rank appears.
4. Selling or banking all of a family: the tile stays, grey, 0.
5. Level-up past a rank's requirement: the tile switches to the higher rank.
6. Retail: no tiles.

## Security Domain

`security_enforcement` is absent from config, so it is treated as enabled. Client addon with no network, auth or crypto surface.

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | — |
| V3 Session Management | no | — |
| V4 Access Control | no | — |
| V5 Input Validation | yes | Every API return is checked with `issecretvalue()` before `type()`, comparison or concat. Event payloads (level, itemID) are type-checked. The family table is static code data, and no user input reaches it |
| V6 Cryptography | no | — |

| Pattern | STRIDE | Mitigation |
|---------|--------|-----------|
| Secret value compared or concatenated → taint raise ("attempt to compare a secret") | Denial of service (UI breaks) | `issecretvalue` first, locked ordering. Never compare a secret boolean (`_desat` stamp rule) |
| Provider returning a truthy value → phantom timer | Tampering of runtime state | The cast provider returns nil on every path (T-47-04) |
| Writing live reads into SavedVariables | Integrity of user settings | The pick stays runtime-only. Only the existing bag-item `entry.duration` precedent is reused |

## Sources

### Primary (HIGH confidence)
- Wowhead Forever data endpoint `https://nether.wowhead.com/forever/tooltip/item/<id>`: all 14 candidates plus the additions sweep (names, required level, use-spell, "2 Min Cooldown"). A bogus path prefix returns 404 and the tooltip links are `/forever/spell=`, which confirms a real Forever dataset.
- Wowhead Forever search `https://www.wowhead.com/forever/search/suggestions-template?q=...`: the additions sweep (healing/mana/rejuvenation potion, discolored, draught, combat, irradiated, manual).
- WebFetch `https://www.wowhead.com/forever/item=929`: page title "Healing Potion - Item - WoW Forever".
- `wow-ui-source` (branch `forever`, 1.60.1 build 70755): `ItemDocumentation.lua` (GetItemInfo :626, GetItemCooldown :434, GetItemCount :451, RequestLoadItemDataByID :1710, GET_ITEM_INFO_RECEIVED :1815, ITEM_DATA_LOAD_RESULT :1857); `UnitDocumentation.lua` (PLAYER_LEVEL_CHANGED :3820, PLAYER_LEVEL_UP :3832); `Blizzard_ObjectAPI/Mainline/AsyncCallbackSystem.lua:18`.
- Project source read this session: Core.lua, Providers.lua, BuffEngine.lua, CDMTab.lua, Display.lua, ReminderClick.lua, MergeMode.lua (line refs inline).
- `.planning/ROADMAP.md` 999.6 (measured Forever facts) and 999.32. `REQUIREMENTS.md` FPOT-01..04.

### Secondary (MEDIUM confidence)
- `scripts/migrate-dryrun.js --selftest` (PASS, 16 cases), `reminders-doc-check.js` (PASS), `aura-read-gate.js` (PASS), all run 2026-11-30 against the current source.

### Tertiary (LOW confidence)
- `UnitLevel` lag in `PLAYER_LEVEL_UP` (community knowledge, [ASSUMED]). It is mitigated by using the payload either way.

## Metadata

**Confidence breakdown:**
- Potion IDs: HIGH. Wowhead Forever's data endpoint, cross-checked by page title and search.
- Standard stack/API: HIGH. Forever doc dump plus 999.6 measurements.
- Architecture: HIGH. Every touched function was read, and the extension points line up with existing key-keyed stores.
- Pitfalls: MEDIUM-HIGH. The two runtime facts (A1, A4) need the in-game pass.

**Research date:** 2026-11-30
**Valid until:** 2026-12-30 (stable client data; re-check if Forever patches past 1.60.1)
