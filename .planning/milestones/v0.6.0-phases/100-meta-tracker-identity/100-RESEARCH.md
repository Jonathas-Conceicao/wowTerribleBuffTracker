# Phase 100: Meta Tracker Identity - Research

**Researched:** 2026-12-01
**Domain:** WoW addon UI (Lua): per-tile texture state on pooled frames, shared GameTooltip helper
**Confidence:** HIGH for classification, banner sites and tooltip call sites (all read from source this session); MEDIUM for the tooltip-body trade-off (see Open Questions, needs user confirmation)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **What is a meta tracker:** anything placed from a Suggested section: Lust (retail), Trinket, Pot, the new potion trackers, bag-item trackers (`metaItem:<itemID>`), class-buff reminders (`metaReminder:<id>`), suggested overlays (Phase 96's meta overlay kind). Typed input is never meta. Decide from the tracker's kind (`ns.KIND`, key prefix), never from a hardcoded list of keys.
- **Banner (MTRK-01):** drawn on meta trackers' tiles in TBT's CDM tabs only (Suggested tiles and placed tiles); never on a user-created tracker or on the on-screen display. Replaces today's temporary all-tiles preview in `CreateIconFrame` (`tbt_icon_banner`, `SetTexCoord(0, 0.875, 0, 0.875)`): the texture stays, shown or hidden per tile when the tile is (re)assigned, since tiles are pooled. Art stays as is (ART-01, Phase 103).
- **Tooltip (MTRK-02):** every meta tracker tooltip opens with `TBT Meta Tracker: <name>` and ONE short line saying what it tracks, then whatever info it shows today (IDs, secrecy line, etc.). Example: "TBT Meta Tracker: Health Potion" / "Tracks quantity and cooldown of your best Healing Potion". Short and direct. Covers CDM-tab tiles and the on-screen tooltip where TBT shows one today (the "show full tooltip" options), through one shared helper. `META_DESCRIPTIONS` is folded into the new format. A user tracker's tooltip is unchanged.

### Claude's Discretion
- Wording of each one-liner (one short line); colours (follow existing tooltip colours: title white/normal, description in the existing secondary colour).

### Deferred Ideas (OUT OF SCOPE)
None.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| MTRK-01 | Banner on meta tiles only, in TBT's CDM tabs | Predicate `ns:IsMetaKey` (section 1), six tile-assignment sites + pool reset (section 2) |
| MTRK-02 | Meta tooltips open with `TBT Meta Tracker: <name>` + one line | Tooltip call-site map, helper design, descriptions (sections 3, 4) |
</phase_requirements>

## Summary

The classifier is trivial and already half-present: every saved/Suggested key is `<kind>:<id>` and `ns:KeyKind(key)` (Core.lua:563) returns the kind. There are exactly four meta kinds (`metaSkill`, `metaReminder`, `metaItem`, `metaOverlay`) and five user kinds (`userBuff`, `userCd`, `userReminder`, `userItem`, `userOverlay`). The Phase 98 potion keys and the fixed Trinket/Pot keys are all `metaItem:*`, Lust is `metaSkill:lust`, so one kind-set test covers every meta tracker with no key list. No `IsMeta`/`IsBuiltin` helper exists (only `ns:IsMetaOverlayKey`, Core.lua:605); add `ns.META_KINDS` + `ns:IsMetaKey(key)` next to it.

The banner is a one-texture change: `CreateIconFrame` builds `f.Banner` unconditionally shown (CDMTab.lua:331-339). Make it hidden at creation and in the pool reset (CDMTab.lua:1094-1109), and set it at each of the six `itemPool:Acquire()` sites. Display.lua never uses `CreateIconFrame`/`tbt_icon_banner` (grep: the only `banner` code hits are CDMTab.lua:331-339), so MTRK-01's on-screen clause holds with no work.

The tooltip is the one real design question. `ns:ShowBuffTooltip` (Display.lua:348) is the single shared entry (CDM tab, on-screen bars/icons, reminder click overlays). A header cannot be inserted above a `SetSpellByID`/`SetItemByID` body (no `AddSpellByID` exists in wow-ui-source), so meta tooltips must be built manually (`SetText` header, one description line, then TBT's own lines) instead of the Blizzard body. That already is the shape of every Forever potion, unresolved Trinket/Pot and bag-item-without-cache tooltip today; it drops the Blizzard spell/item description body for resolved meta tooltips. Needs user confirmation (Open Question 1).

**Primary recommendation:** add `ns:IsMetaKey` in Core.lua; add a shared `ns:MetaTrackerDescription(key)` + header logic inside `ns:ShowBuffTooltip`; set the banner through one local helper called at all six tile sites; delete `META_DESCRIPTIONS` from CDMTab.lua.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Meta classification (`ns:IsMetaKey`) | Core.lua (namespace/kinds) | - | Core owns `ns.KIND`, `ns:KeyKind`, every key predicate; loads first, so every later file can call it |
| Descriptions and names | Core.lua data beside `ns.META_KEY` | Providers.lua labels | Needed by Display.lua (on-screen) and CDMTab.lua; CDMTab-local table is unreachable from Display |
| Tooltip header | Display.lua `ns:ShowBuffTooltip` | CDMTab.lua OnEnter passes the key | Already the one shared tooltip path |
| Banner draw | CDMTab.lua (tile pool) | - | Banner is a CDM-tab-only widget |
| On-screen display | Display.lua | - | No banner; tooltip only |

## Standard Stack

No external packages. Everything is WoW API and the existing addon (Lua 5.1, GameTooltip, `CreateObjectPool`). Package Legitimacy Audit: not applicable (no installs). Style: `stylua .` from repo root (CRLF per `stylua.toml`).

## Architecture Patterns

### 1. Classification (answers research item 1)

All kinds, `ns.KIND` (Core.lua:507-517), prefix `ns.KEY_PREFIX[kind]` (Core.lua:526-533):

| Kind | Key shape / examples | Meta? | Where it lives |
|------|----------------------|-------|----------------|
| `metaSkill` | `metaSkill:lust` (`ns.META_KEY.LUST`, Core.lua:546) | YES (retail only offered; `IsSuggestedKeyResolvable` gates) | trackedBuffs |
| `metaItem` | `metaItem:trinket`, `metaItem:pot`, `metaItem:potHealth/potMana/potRejuv` (Core.lua:547-551), `metaItem:<itemID>` bag item | YES (all five fixed keys plus bag items share ONE kind) | trackedBuffs |
| `metaReminder` | `metaReminder:<spellID>` | YES | trackedBuffs |
| `metaOverlay` | `metaOverlay:<spellID>` (Phase 96) | YES | `ns.db.overlays` |
| `userBuff`, `userCd`, `userReminder` | typed input | NO | trackedBuffs |
| `userItem` | reserved, no producer | NO | - |
| `userOverlay` | typed overlay | NO | `ns.db.overlays` |
| (none) | `cdm:*` (MergeMode), `__tbt_example__` | NO: `ns:KeyKind` returns nil | runtime-only |

`[VERIFIED: Core.lua read this session]`. Note `ns:KeyKind` (Core.lua:563-569) is `key:match("^(%a+):")` plus a `KNOWN_KINDS` lookup, nil-safe for non-strings, no allocation (match returns a string; hover/tile-assignment frequency only, never per frame).

Caveat on trinket/pot/bag items: told apart by `entry.itemID`, never by key shape (Core.lua:488-490), but for this phase they ARE all meta, so only the kind matters.

Existing helpers: `ns:IsOverlayKey/IsOverlayKind/IsMetaOverlayKey` (Core.lua:593-607), `ns:IsReminderEntry` (REMINDER_KINDS includes both reminder kinds), `ns:IsPotionFamilyKey`, `ns:IsBagItemEntry`. None answers "is meta". Because `META_KEY.POT_HEALTH` etc. are `metaItem`, `ns:KeyKind(key) == META_ITEM` is the right test for them too.

**Add (Core.lua, directly after `ns:IsMetaOverlayKey` at line 607, which is after `ns.KIND` and `ns:KeyKind`):**

```lua
-- The built-in kinds: everything placed from a Suggested section. Typed input is always a user kind.
ns.META_KINDS = {
	[ns.KIND.META_SKILL] = true,
	[ns.KIND.META_ITEM] = true,
	[ns.KIND.META_REMINDER] = true,
	[ns.KIND.META_OVERLAY] = true,
}
function ns:IsMetaKey(key)
	local kind = ns:KeyKind(key)
	return kind ~= nil and ns.META_KINDS[kind] == true
end
```

Everything uses the KEY. Suggested tiles carry nothing but `item.spellID = <opaque tracker key>` before placement (PlaceSuggestedKeyTile CDMTab.lua:1152-1163; `item.spellID = familyKey` :1271; `itemKey` :1309; `suggestedKey` :1368; overlay key :1174), so the key-based predicate is the only one that works for Suggested tiles; placed tiles use the same key (`item.spellID = info.spellID` :1401, a tracker KEY despite the name). Entry-based (`entry.trackerType`) is unnecessary.

On-screen: slots/procs carry `.key` (Providers.lua:144, 710, 826, 923; placeholder `p.key` Display.lua:1579, 1915), so `ns:IsMetaKey(proc.key)` classifies there too.

### 2. Banner: tile creation and every assignment site

- Creation: CDMTab.lua:331-339 (`f.Banner`, OVERLAY, `SetAllPoints(f)`, tex `TAB_ICON_DIR .. "tbt_icon_banner"`, texcoord `0,0.875,0,0.875`). Delete the "999.33 art preview ... unconditional" comment; add `banner:Hide()`.
- Pool reset: CDMTab.lua:1094-1109 (`frame:Hide(); spellID=nil; sectionName=nil; layoutIndex=nil; chargeCount cleared; Icon:SetVertexColor(1,1,1)`). Add `frame.Banner:Hide()`. This reset runs from `ReleaseAll()` at the top of every `ns:RefreshTBTSections` pass (CDMTab.lua:1196), so a reused frame can never keep a stale banner.
- The pool is per section (`section.itemPool`, CDMTab.lua:1092); `CreateIconFrame` is the only tile factory. The drag ghost (CDMTab.lua:616-625, `ghost.Icon`) and the delete zone (:1204) are separate frames with no banner; leave them.

Every `section.itemPool:Acquire()` site (all inside `ns:RefreshTBTSections`, CDMTab.lua:1187-1455, or its two local helpers) - each must set the banner after assigning `item.spellID`:

| # | Line | Tab / section | Key kind seen |
|---|------|---------------|---------------|
| 1 | 1153 `PlaceSuggestedKeyTile` | Suggested on Overlays tab (metaOverlay procs) and Suggested on Reminders tab (metaReminder) | meta |
| 2 | 1173 `PlaceOverlayTiles` | Overlays + Not Displayed under Overlays tab | userOverlay OR metaOverlay (mixed: needs the predicate) |
| 3 | 1269 | Suggested Cooldowns: Forever potion families | metaItem |
| 4 | 1304 | Suggested Cooldowns: bag item catalogue | metaItem |
| 5 | 1365 | Suggested Buffs: `ns.SUGGESTED_KEYS` (Lust/Trinket/Pot) | metaSkill/metaItem |
| 6 | 1400 | every placed tracker (tracked loop: bars/buffs/essential/utility/hidden/user containers) | all kinds mixed |

Recommended: one local helper declared above `PlaceSuggestedKeyTile` (CDMTab.lua ~1146, so it is an upvalue of `PlaceSuggestedKeyTile`, `PlaceOverlayTiles`, `ns:RefreshTBTSections`; all declared after it):

```lua
-- Written on every assignment: tiles are pooled, so the banner is set or cleared, never left to the pool.
local function ApplyTileBanner(item)
	item.Banner:SetShown(ns:IsMetaKey(item.spellID))
end
```

Call it right after `item.spellID = ...` at the six sites (or fold `item.spellID = key` plus the banner into one `SetTileKey(item, key)`). Upvalue-order rule (memory: lua_file_local_upvalue_order_trap): the helper must sit ABOVE every function that calls it; do NOT call it from `CreateIconFrame` (declared at :318, before it). Nothing else needs it there, since the reset hides it.

On-screen: `Display.lua` contains no banner code and does not call `CreateIconFrame`; CDMTab's frames are parented to the settings panel only. `[VERIFIED: grep "banner|Banner|tbt_icon" over *.lua]` - only CDMTab.lua hits. Nothing to change; add a static check that it stays so.

### 3. Tooltip call sites

CDM tab (`CreateIconFrame` OnEnter, CDMTab.lua:369-478), in order:

| Branch | Lines | Covers | Meta keys here |
|--------|-------|--------|----------------|
| Overlay | 380-398 | userOverlay AND metaOverlay (`ns:IsOverlayKey`); `ShowBuffTooltip(self, {spellID=OverlayKeySpellID}, {showSpellID=true})`; adds red "Not tracked by the Cooldown Manager" line on placed ones | metaOverlay: must be told apart with `ns:IsMetaOverlayKey` |
| Item | 409-424 | any `metaItem:<itemID>`: `GameTooltip_SetDefaultAnchor` + `ns:SetTooltipItem` + "In bags: n" + debug `itemID` line. Does NOT go through ShowBuffTooltip | bag items (tracked and Suggested) |
| No-info fallback | 426-444 | key with no display info: spell tooltip via `SpellKeySpellID`, plus load reason | rarely meta |
| Info branch | 446-477 | Lust, Trinket, Pot, potion families (info.spellID nil so unresolved SetText branch), metaReminder, and all user spell kinds. Builds `proc = {spellID,label,duration}`, `extraLines = info.descriptionLines or {META_DESCRIPTIONS[key]}`, then `ShowBuffTooltip(..., {showSpellID, showDuration, extraLines})`, then load-reason line | Lust/Trinket/Pot/potion/metaReminder |

`info.descriptionLines` has NO producer anywhere (grep `descriptionLines`: only CDMTab.lua:465), so it is dead and the META_DESCRIPTIONS fallback is the live path.

On-screen (all via `ns:ShowBuffTooltip(self, proc)` with `opts == nil`): Display.lua:494 (bar OnEnter), :599 (icon OnEnter), ReminderClick.lua:77 (click overlay OnEnter). All gated by `ns.containerTooltipsShown[containerKey]` (the "show full tooltip" container option, Display.lua:1413/1670). `proc` = a live timer, a saved slot/entry, or the per-widget `_placeholderProc` (spellID/label/key). Merge-mode cells are Blizzard's own frames, with Blizzard's tooltips; out of scope.

Other `ShowBuffTooltip` callers (CDMTab.lua:1612, 1927, 2778, 2780) are the Add/Edit dialog's live preview (user-typed input, always a user kind): leave unchanged; they never pass a meta key, so the new code path never triggers (confirm with grep after the change).

`ns:ShowBuffTooltip` (Display.lua:348-399): anchor; item branch only when `not opts` and `proc.itemID`; `spellResolves = C_Spell.GetSpellInfo(spellID) ~= nil`; resolved -> `SetSpellByID` (Core.lua's post-call then appends "Spell ID", the secrecy line, and Base/Override IDs); unresolved -> `SetText(proc.label or "Unknown", 1,1,1)` and, with `opts.showSpellID`, its own "Spell ID: n" (0.8 grey) and secrecy line; duration line `TBT Duration: Ns` (0.8 grey); `extraLines` (0.5 grey, `AddLine(line, .5,.5,.5)`, no wrap flag).

Core.lua post-call (Core.lua:2645-2721): `TooltipDataProcessor.AddTooltipPostCall(AllTypes)`; fires only for Spell/Aura typed tooltip data, i.e. only when `SetSpellByID` ran. It does `issecretvalue(id) or type(id) ~= "number"` first (a secret id in combat means NO ID line), then "Spell ID: / Aura spell ID:", secrecy line, "Base spell ID"/"Override spell ID" (amber 0.9,0.7,0.4). It does not fire after `SetText` or `SetItemByID`. Consequence for the helper: if the meta header path uses `SetText`, the post-call adds nothing, so there is no duplicate risk, and `ShowBuffTooltip`'s existing unresolved branch (already adds its own Spell ID + secrecy, "TOOL-01 never ran here") supplies those lines. If a meta tooltip ever still calls `SetSpellByID` it must not also add the ID line (existing rule, Display.lua:365-366).

Secret-value hazards in the new code: `proc.label`/`info.label`/entry labels are TBT-built strings (spell name via `ns:SpellLabel`, which guards `issecretvalue` before concat, BuffEngine.lua:1022-1029); item names via `C_Item.GetItemNameByID` MUST be guarded (`not issecretvalue(n) and type(n)=="string"`, same as `ns:SetTooltipItem` Display.lua:340-343 and `ns:ItemDisplayInfo` Providers.lua:2278). The header concatenation must only use a name that passed that guard (a secret in `..` throws). `proc.spellID` comes from TBT data / `UNIT_SPELLCAST_SUCCEEDED` (safe). In combat the spell post-call sees secret ids (no line), which is existing behaviour. Do not read any aura API (scripts/aura-read-gate.js allowlist untouched).

### 4. Name and one-liner per kind (Claude's discretion, proposed)

Name source: `info.label` from `ns:GetDisplayInfoForKey(key)` for everything except the three fixed keys, whose provider label changes with the equipped item/resolved spell (a Pot tile would read `TBT Meta Tracker: Light's Potential`). Use a stable name for the fixed keys (a name-by-key table beside `ns.META_KEY`; classification stays kind-based, this table is only a label lookup like today's `META_DESCRIPTIONS`).

| Kind / key | Name | One line (proposed) |
|------------|------|---------------------|
| `metaSkill:lust` | `Lust` (provider label is the class spell, e.g. "Heroism") | `Tracks any Bloodlust or Heroism effect` (replaces "Matches all Heroism/Bloodlust effects") |
| `metaItem:trinket` | `Trinket` | `Tracks the buff of your on-use trinkets` (replaces "Tracks all current season's on-use trinkets") |
| `metaItem:pot` | `Damage Potion` | `Tracks the buff of your damage potions` |
| `metaItem:potHealth` | `Health Potion` (def.label, Providers.lua:1696) | `Tracks quantity and cooldown of your best Healing Potion` (user's wording) |
| `metaItem:potMana` | `Mana Potion` | `Tracks quantity and cooldown of your best Mana Potion` |
| `metaItem:potRejuv` | `Rejuvenation Potion` | `Tracks quantity and cooldown of your best Rejuvenation Potion` |
| `metaItem:<itemID>` | item name (`ItemDisplayInfo` label, "Item <id>" fallback) | `Tracks quantity and cooldown of this item` |
| `metaReminder:<id>` | spell name (`ns:SpellLabel`, or the tracked entry's label) | `Reminds you when this class buff is missing` |
| `metaOverlay:<id>` | spell name (`ns:SpellLabel(ns:OverlayKeySpellID(key))`) | `Shows a screen overlay while this proc is active` |

Description lookup for the three-group split must not hardcode "which keys are meta": a `META_KEY -> text` map for the six fixed keys, plus per-kind fallbacks (`metaItem` numeric, `metaReminder`, `metaOverlay`). Use `ns:ItemKeyItemID(key)`, `ns:KeyKind(key)`.

Colours: header `SetText(header, 1, 1, 1)` (white, same as the unresolved/title branch at Display.lua:372 and :344); description line with the existing `extraLines` grey `0.5, 0.5, 0.5` (Display.lua:394). Use `AddLine(text, .5,.5,.5, true)` (wrap) so a long potion name does not stretch the tooltip. Then today's lines: ID lines and secrecy 0.8 grey, "TBT Duration" 0.8, "In bags: n" white (CDMTab.lua:417), load reason red `1, 0.3, 0.3`, "Not tracked by the Cooldown Manager" `RED_FONT_COLOR`.

### 5. Helper design

Single owner: a metaKey-aware path in `ns:ShowBuffTooltip(frame, proc, opts)`:

- Determine `local metaKey = (opts and opts.metaKey) or (proc and proc.key)`; `local isMeta = ns:IsMetaKey(metaKey)` (a string compare path; nil-safe).
- Meta branch: `GameTooltip_SetDefaultAnchor`; `GameTooltip:SetText("TBT Meta Tracker: " .. name, 1, 1, 1)`; `AddLine(description, .5,.5,.5, true)`; then reuse the existing lines logic (Spell ID plus secrecy when `showSpellID` and a numeric spellID, duration, extraLines), treating the spell as "unresolved" so Core's post-call and this code never both add the ID line; for a bag item add "In bags: n" (move that line into the helper or keep the CDM caller adding it after the helper returns, before its own `Show`).
- Non-meta branch: byte-for-byte today's behaviour (MTRK/SC-4: user tooltip unchanged).
- CDM OnEnter: make the Overlay branch and the Item branch call the same meta header for meta keys (they bypass the info branch today). For the item branch the cleanest path is: if `ns:IsMetaKey(key)`, call the shared header function and skip `ns:SetTooltipItem`; user items never reach this branch (typed input is never `metaItem`).
- Expose a small `ns:AddMetaTooltipHeader(key, name)` (Display.lua, near `ns:SetTooltipItem`) that the three CDM branches and `ShowBuffTooltip` share, rather than copying the two `AddLine` calls five times. Put it on `ns` (cross-file use, lua_file_local_upvalue_order_trap).
- In the CDM info branch pass `proc.key = self.spellID` (the table is built per hover already, CDMTab.lua:455-459) so `ShowBuffTooltip` can classify. On-screen needs no change: procs carry `.key`.

### Anti-Patterns to Avoid
- **Key list for meta-ness** (`if key == META_KEY.POT or ...`): forbidden by the locked decision; use `ns:IsMetaKey`.
- **Banner set only in `CreateIconFrame`** or only when shown: pooled tiles keep a stale banner. Set on every assignment and hide in the reset.
- **Reading `entry.trackerType` for Suggested tiles**: no entry exists before placement.
- **Concatenating an unguarded name into the header**: a secret throws.
- **Touching the typed-input path**: user tooltips (dialog preview, userBuff/Cd/Reminder/Overlay) must stay identical.
- **`sed -i` or shell redirects on `.md`/source files**: CRLF reflow is invisible to git (CLAUDE.md); use the Edit tool and `git ls-files --eol`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| "Is this meta?" | key lists / per-tab flags | `ns:IsMetaKey` via `ns:KeyKind` | locked decision; new kinds are covered free |
| Item name | direct concat of `GetItemNameByID` | existing guarded pattern (Display.lua:337-346, Providers.lua:2278) | secret / uncached names |
| Spell name | `C_Spell.GetSpellInfo(...).name` inline | `ns:SpellLabel` | already issecretvalue-first |
| ID / secrecy lines | a second copy | existing ShowBuffTooltip unresolved branch | avoids duplicating Core's post-call lines |
| Tile reset | per-site clearing | pool reset function (CDMTab.lua:1094) | already the reset contract (Phase 46 S10) |

## Common Pitfalls

### Pitfall 1: stale banner on a recycled tile
**What goes wrong:** a tile recycled from a Trinket to a user buff keeps the banner. **Why:** banner state is not in the reset. **Avoid:** hide in reset AND set at every site. **Detect:** hover/screenshot after dragging a meta tile out and a user tile in; static check that all six `Acquire()` sites are followed by the helper.

### Pitfall 2: userOverlay vs metaOverlay share one branch
Both overlay kinds pass `ns:IsOverlayKey` (CDMTab.lua:380, 1174). Only `ns:IsMetaOverlayKey`/`IsMetaKey` tells them apart; the banner and header must apply to the meta one only. The "Not tracked by the CDM" red line stays for both (placed only).

### Pitfall 3: Suggested overlay tooltip carries no key to ShowBuffTooltip
The overlay branch builds `{ spellID = ... }` with no key, so pass `opts.metaKey = self.spellID` (or add `key` to the proc) or the header never appears for Suggested/placed metaOverlay tiles.

### Pitfall 4: the bag-item branch bypasses ShowBuffTooltip
CDMTab.lua:409-424 and the on-screen item branch (Display.lua:352-357) both skip the generic path. Both must route to the meta header for `metaItem` keys: on-screen bag item procs have `proc.itemID` and `proc.key`; the item branch there is `not opts and itemID`, so put the meta test BEFORE it.

### Pitfall 5: duplicate Spell ID lines
Core.lua's post-call appends ID/secrecy lines after any `SetSpellByID`. A meta tooltip built from `SetText` must add its own (existing unresolved branch does); one that still uses `SetSpellByID` must not. Pick one per kind and keep it.

### Pitfall 6: upvalue order and stylua CRCRLF
Declare the banner helper above its callers; put cross-file helpers on `ns`. Do not put a comment inside an expression (stylua writes CRCRLF, turning the file binary to git). After edits run `stylua .` and `git ls-files --eol` on every touched file.

### Pitfall 7: PLAN verify gates
Run every grep gate against current source before executing: all must FAIL pre-change for the right reason, and avoid HTML-entity `&&` and whole-file greps that already match (memory notes).

## Code Examples

Tile assignment (all six sites):
```lua
item.spellID = key
ApplyTileBanner(item) -- item.Banner:SetShown(ns:IsMetaKey(item.spellID))
```
Pool reset addition (CDMTab.lua:1108 area): `frame.Banner:Hide()`.
`CreateIconFrame` addition: `banner:Hide()` after `f.Banner = banner`.

## State of the Art

| Old | Current | Impact |
|-----|---------|--------|
| 999.33 all-tiles banner preview (CDMTab.lua:331) | banner per meta tile | preview comment and unconditional draw removed |
| `META_DESCRIPTIONS` CDMTab-local (3 + 3 potion entries, CDMTab.lua:24-31) | shared name+description data in Core.lua; table deleted | on-screen can use it; BuffEngine.lua:67 comment mentions it, update the comment |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The Blizzard spell/item body may be dropped for meta tooltips (manual SetText build) | 3, 5 | user wanted the full spell/item body below the header; fallback needs a different (hackier) approach |
| A2 | Stable names `Lust`, `Trinket`, `Damage Potion` rather than the provider's resolved spell name | 4 | user prefers the live spell name |
| A3 | Proposed one-liner wordings | 4 | wording only (discretion) |
| A4 | No `GameTooltip:AddSpellByID`-style API exists on the live client (searched wow-ui-source 12.0.1 `live`; source cannot prove absence per memory note) | 3 | if it exists, the body could follow the header and Open Question 1 disappears |

## Open Questions

1. **Keep the Blizzard spell/item body under the header?**
   - Known: `SetSpellByID`/`SetItemByID` replace the tooltip content and set the title line; lines can only be appended afterwards, so a header + description cannot precede the body. wow-ui-source shows no `AddSpellByID`/`AddItemByID`. Forever potions, unresolved Trinket/Pot and uncached items already show `SetText` tooltips with no body.
   - Unclear: whether the user wants resolved Lust/Trinket/Pot/class-buff/bag-item tooltips to lose the spell/item description (what "today's info" means).
   - Recommendation: build meta tooltips manually and keep TBT's own lines (IDs, secrecy, duration, bag count, load reason); ask once at plan time. Fallback if the body must stay: rewrite `GameTooltipTextLeft1` to the header and append the description after the body, which breaks "opens with ... + one line" and needs in-game checking.
2. **Fixed-key names**: stable ("Damage Potion") vs live ("Light's Potential")? Recommend stable.
3. **Dead `info.descriptionLines` hook**: remove it with `META_DESCRIPTIONS` (no producer exists). Recommend remove.

## Environment Availability

No external dependencies beyond node (already used by `scripts/*.js`) and `stylua`. `[ASSUMED]` available (existing workflow).

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | none for Lua; node static-check scripts under `scripts/` (each has `--selftest`) |
| Config file | none; pattern = `scripts/reminders-doc-check.js`, `scripts/aura-read-gate.js` |
| Quick run command | `node scripts/meta-identity-check.js` (new, Wave 0) and `node scripts/aura-read-gate.js` |
| Full suite command | the above plus `node scripts/reminders-doc-check.js`, `stylua --check .` |

### Phase Requirements to Test Map
| Req | Behavior | Test Type | Automated Command | Exists? |
|-----|----------|-----------|-------------------|---------|
| MTRK-01 | banner hidden at creation, hidden in pool reset, set at all six `Acquire()` sites, none of the Display/other files reference `tbt_icon_banner` | static | `node scripts/meta-identity-check.js` (count `itemPool:Acquire()` vs `ApplyTileBanner` calls; assert no `Banner:Show()` outside the helper; assert no banner text outside CDMTab.lua) | Wave 0 |
| MTRK-01 | predicate covers exactly the meta kinds | static | same script: parse `ns.KIND` and `ns.META_KINDS` from Core.lua; assert META_KINDS == all kinds whose name starts with `meta`, and no `user*` | Wave 0 |
| MTRK-02 | one shared helper; `META_DESCRIPTIONS` gone from CDMTab; every `META_KEY` entry has a description; header string `TBT Meta Tracker: ` appears once | static | same script (grep) | Wave 0 |
| MTRK-02 | header concat only on guarded names | static / review | grep that the header call site uses a guarded variable; `aura-read-gate.js` still passes | Wave 0 |
| MTRK-01/02 | CRLF and format | static | `stylua --check .`; `git ls-files --eol` on touched files | existing |
| MTRK-01/02 visual | banner on Suggested + placed meta tiles only, none on user tiles, none on-screen; each tooltip text; user tooltip unchanged; combat hover | in-game | defer to Phase 102 | n/a |

### Sampling Rate
- Per task commit: `node scripts/meta-identity-check.js`, `stylua .`
- Per wave: add `node scripts/aura-read-gate.js`
- Phase gate: all green; in-game items in Phase 102

### Wave 0 Gaps
- [ ] `scripts/meta-identity-check.js` with `--selftest` fixtures (a fixture with a missing banner call must fail)
- [ ] gates must be run against the pre-change source first and fail (memory: verify-gate trap)

## Security Domain

`security_enforcement` not set to false, but nothing here crosses a trust boundary: no network, no saved-data schema change, no new input. V5 input validation: the only dynamic text is the item/spell name, guarded with `issecretvalue`/`type` before concat (secret-value handling is this addon's analogue of injection). No SavedVariables writes, no schema migration (derived from the key at draw time; nothing persisted; never rewrite a typed value).

## Sources

### Primary (HIGH, read from source this session)
- Core.lua 479-720, 2379-2430, 2640-2721; CDMTab.lua 22-31, 318-605, 797-830, 1092-1455; Display.lua 325-399, 488-500, 593-602, 1279-1290, 1500-1590, 1826-1925; Providers.lua 120-160, 484-522, 766-880, 1020-1046, 1690-1710, 2214-2290, 2429-2531; BuffEngine.lua 65-68, 800-913, 1002-1065; ReminderClick.lua 74-79; ProcOverlays.lua 1282-1296; `.planning/phases/100-*/100-CONTEXT.md`, REQUIREMENTS.md, PROJECT.md.
- wow-ui-source (`live`, read-only): grep showed no `AddSpellByID`/`AddItemByID`; `ProcessInfo` exists (not recommended: tooltipData line shape and secret-value behaviour not verified).

### Tertiary (LOW)
- A4 (absence of an append-body API on the live client).

## Metadata

**Confidence breakdown:**
- Classification, banner sites, call-site map: HIGH (direct source reading)
- Tooltip body trade-off: MEDIUM (needs user decision)
- Wording: discretion

**Research date:** 2026-12-01
**Valid until:** until Phases 96-99 code changes again (re-grep `itemPool:Acquire()` count before planning)
