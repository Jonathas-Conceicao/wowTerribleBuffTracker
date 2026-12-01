# Phase 97: Forever Stack Counter - Research

**Researched:** 2026-11-30
**Domain:** WoW Lua addon, Merge Mode (MergeReanchor.lua), secret-value text sink
**Confidence:** HIGH on code targets (read in this session), MEDIUM on refresh timing (needs one in-game check)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Icons AND bars: buff icons, and the icon of buff bars, placed where the CDM puts its own stack text (`CooldownViewer.xml`: buff icon `Applications` frame/font string; bar `Icon.Applications`, NumberFontNormalSmall, right-justified). Match the CDM's font and anchor.
- Forever only: gate on `ns.CLIENT_IS_FOREVER`. Retail: no TBT number at all (STACK-03).
- Merge Mode only.
- Number is a TBT-owned FontString on TBT's own cell/frame layered above the moved Blizzard item frame; never created on, parented into, or written to a CDM frame (MergeReanchor.lua rules).
- Text = `FontString:SetText(item.auraDataCached.applications)` (secret in combat; SetText accepts it). Never compare, never format it.
- Show only while the item holds an aura instance (`auraInstanceID` non-nil or secret); hide otherwise.
- Update when the CDM's cached aura table is replaced (plain reference compare) and on the CDM's refresh/UNIT_AURA for the player; never per-frame string building.
- "0" on a non-stacking buff acceptable; "1" fine. No curve.

### Claude's Discretion
- Exact layering (frame level/strata), as long as readable over Blizzard's icon art.

### Deferred Ideas (OUT OF SCOPE)
- Hiding "0"/"1" on non-stacking buffs. 999.27's charge-count bug.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| STACK-01 | Forever, Merge Mode: stack number on CDM buff icons/bars TBT shows | Hook in MergeReanchor.lua PlaceItem + new ns:RefreshMergedStacks |
| STACK-02 | Number follows stack changes | CDM swaps auraDataCached each RefreshData (verified below); refresh from deferred shown-slot pass |
| STACK-03 | Retail unchanged | `ns.CLIENT_IS_FOREVER ~= true` early-out; no frame is ever created on retail |
</phase_requirements>

## Summary

Everything the feature needs already exists in `MergeReanchor.lua`: it owns `placedOn[itemFrame] = cell`, `placedID`, `kindByID`, `settingsByID`, and is the one file permitted to touch CDM item frames. Merge Mode's shown set is exactly "frames that have a cell": `ns:RefreshMergeShownSlots` (MergeMode.lua:582) leaves a PROC-11-hidden buff unpublished (lines 666-681), so `ns:AttachMergedItem` is never called for it, the flush prunes the id, and `ReleaseItem` runs. So if the stack frame is created in `PlaceItem` and hidden in `ReleaseItem`, the counter automatically follows the same shown set as the icon/bar, with no extra check of `IsCooldownIDHiddenByOverlay`.

The cell itself is `:Hide()`den (Display.lua:1507 bars, 1778 icons), so a FontString on the cell would never draw. The FontString therefore needs its own small TBT frame, a sibling child of the cell's parent (the container), anchored to the cell (never to the CDM frame), scaled to match the item frame's on-screen scale.

Refresh: `CooldownViewerItemDataMixin:GetAuraData` (CooldownViewerItemData.lua:765-782) assigns `self.auraDataCached = auraData` (a fresh table from the aura query) on EVERY `RefreshAuraInstance`, called from `RefreshData`. ProcOverlays.lua:608 already relies on this ("swaps auraDataCached on every RefreshData"). So a plain reference compare of `item.auraDataCached` detects every refresh, including a stack spent. Drive the compare from the existing deferred shown-slot pass (UNIT_AURA player/target -> `ns:QueueMergeShownSlots` -> `C_Timer.After(0)` -> `ns:RefreshMergeShownSlots`), which already runs after Blizzard's synchronous handlers.

**Primary recommendation:** Add `ns:RefreshMergedStacks()` to MergeReanchor.lua (walks `placedOn`, reference-compares `auraDataCached`, `SetText`s the secret value on a lazily created TBT stack frame), call it right after `ns:ReassertMergedSwipe` in `ns:RefreshMergeShownSlots`, and hide the frame in `ReleaseItem`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary | Rationale |
|------------|-------------|-----------|-----------|
| Per-item aura data | CDM item frame (read only) | — | `auraDataCached` plain field |
| Stack frame ownership/placement | MergeReanchor.lua | Display.lua (cell) | already owns item->cell map |
| Refresh trigger | MergeMode.lua deferred shown-slot pass | MergeReanchor Layout hook | existing event wiring |

## Standard Stack

No packages. Blizzard widget API only: `CreateFrame("Frame")`, `FontString:SetText`, `SetFontObject("NumberFontNormalSmall")` (the CDM's bar font; the buff-icon font is `NumberFontNormal` with BOTTOMRIGHT -2,2 on a frame that fills the icon). Package Legitimacy Audit: not applicable (no installs).

## Architecture Patterns

### Data flow
```
UNIT_AURA(player/target) -> CDM viewer handler -> item:RefreshData -> item.auraDataCached = new table
                         -> mergeEventFrame -> ns:QueueMergeShownSlots -> C_Timer.After(0)
                         -> ns:RefreshMergeShownSlots (MergeMode.lua:582)
                              ... ns:PlaceAllMergedItems / ns:ReassertMergedSwipe
                              -> ns:RefreshMergedStacks (NEW, MergeReanchor.lua)
                                   for itemFrame, cell in pairs(placedOn):
                                     cached ref == lastRef[itemFrame] ? skip
                                     else SetText(cached.applications) / Hide
PlaceItem tail (MergeReanchor.lua:436-438) -> EnsureStackFrame + size/scale/anchor (once per placement stamp)
ReleaseItem (MergeReanchor.lua:335)        -> stackFrame:Hide(), clear lastRef
```

### Exact targets
| File:function | Line | Change |
|---|---|---|
| MergeReanchor.lua header | 3-32 | add: reads `itemFrame.auraDataCached` (+ `.applications`, passed straight to SetText), `auraInstanceID`; C getters GetFrameStrata/GetFrameLevel/GetWidth; TBT-owned stack frame, never a CDM child |
| MergeReanchor.lua file-locals | after 91 (`isCell`) | weak tables `stackFrameOf`, `stackSeen` (itemFrame -> last auraDataCached ref) |
| MergeReanchor.lua `ReleaseItem` | 335 | hide `stackFrameOf[itemFrame]`, nil `stackSeen[itemFrame]` (before bookkeeping clear at 352-354) |
| MergeReanchor.lua `PlaceItem` | 358; insert before 438 | `if ns.CLIENT_IS_FOREVER == true then PlaceStack(itemFrame, cell, kind, settingsByID[id], height, cellHeight) end` where `height`/`cellHeight` are the already-read locals (392-394) |
| MergeReanchor.lua new `ns:RefreshMergedStacks` | after `ns:ReassertMergedSwipe` (542-553) | the refresh walk. MUST be `ns:`: its caller is in MergeMode.lua |
| MergeMode.lua `ns:RefreshMergeShownSlots` | after line 702 | `pcall(ns.RefreshMergedStacks, ns)` |
| MergeReanchor.lua `PlaceAllMergedItems` off-branch | 452-469 | already releases every placed frame via `ReleaseItem`; stack hide rides on that (Merge Mode off = frames released = number gone) |

### Stack frame construction (once per item frame, lazily; Forever only)
- Detect kind: icon cell when `itemFrame.Applications` (CDM xml:195, only buff icons have it, same test as MergeReanchor.lua:234 and 546) ; bar when `kind == "bar"` and `itemFrame.Icon`. Cooldown icons (Essential/Utility, no `Applications`) get NO number (they are not buffs; charge counts are the deferred 999.27).
- `local f = CreateFrame("Frame", nil, cell:GetParent())` (parent = the container; never the cell, which is hidden, never a CDM frame). `f:EnableMouse(false)`.
- Scale so on-screen size equals the item frame's: `f:SetScale(cell:GetScale() * cellHeight / height)` (item frame effective scale = cellEff*cellHeight/H per PlaceItem line 412; container effective scale divides out). Size `f:SetSize(itemFrame:GetWidth() (icon) or height (bar icon square), height)`, guard every number with issecretvalue and > 0.
- Anchor: icon kind `f:SetPoint("CENTER", cell, "CENTER")` (item frame is CENTER-anchored, line 418/434). Bar kind `f:SetPoint("LEFT", cell, "LEFT")` (bar item frame is LEFT-anchored) with size (height, height) so the right edge is the CDM Icon's right edge. If settings.barContent == 2 (name only, icon hidden) hide the number.
- FontString: `fs = f:CreateFontString(nil, "OVERLAY", "NumberFontNormal")` for icon at BOTTOMRIGHT -2,2 of f (CooldownViewer.xml:198-201); `NumberFontNormalSmall`, justifyH RIGHT, BOTTOMRIGHT -5,5 for bars (xml:237-241). Font object inheritance is plain template, not a CDM frame.
- Layering: `f:SetFrameStrata(itemFrame:GetFrameStrata())`, `f:SetFrameLevel(itemFrame:GetFrameLevel() + 20)` guarded for secret/non-number; if the strata getter proves unreliable, fall back to `"HIGH"`. Matching strata matters: a lower-strata frame cannot draw over the parked viewer's children whatever the level.
- Re-run sizing only when `placedGen`/cell changes (inside PlaceItem after its dirty check, so zero per-frame cost). The scale depends on `cell:GetScale()` which Display re-sets with container settings; those bump `placeGeneration` (ns:MarkMergedPlacementDirty), so PlaceItem re-runs it.

### ns:RefreshMergedStacks sketch (no allocation; `pairs(placedOn)` as in ReassertMergedSwipe)
```lua
function ns:RefreshMergedStacks()
	if ns.CLIENT_IS_FOREVER ~= true then return end
	for itemFrame in pairs(placedOn) do
		local f = stackFrameOf[itemFrame]
		if f then
			local cached = itemFrame.auraDataCached
			if cached ~= stackSeen[itemFrame] or not f:IsShown() == (cached ~= nil) then
				...
```
Keep it simple and correct: read `local inst = itemFrame.auraInstanceID`; present = `issecretvalue(inst) or inst ~= nil`. If not present: `f:Hide()`, `stackSeen[itemFrame] = nil`. If present: `local cached = itemFrame.auraDataCached`; if `not issecretvalue(cached) and ns:CanReadTable(cached)` and `cached ~= stackSeen[itemFrame]`: `stackSeen[itemFrame] = cached`; `local apps = cached.applications`; if `issecretvalue(apps) or type(apps) == "number"` then `f.text:SetText(apps); f:Show()` else `f:Hide()`. Never `apps > x`, never `..`, never string.format. `type(apps)` on a secret is safe, but put `issecretvalue` first anyway (project rule).

Note: a table reference compare (`cached ~= stackSeen[...]`) on a non-secret table is safe. `ns:CanReadTable` (BuffEngine.lua:23) is the project's guard for restricted tables; ProcOverlays.lua:607 uses the same pair.

### Anti-patterns
- Parenting the FontString/frame to the item frame or `itemFrame.Applications` (taint; forbidden rule 3).
- Writing `itemFrame.someField` for bookkeeping (rule 2): use the weak side tables, as `placedOn` etc. do.
- Calling the CDM's `GetApplicationsFontString`/`RefreshApplications` (mixin, rule 1).
- Using `C_UnitAuras.GetAuraApplicationDisplayCount` (refused in combat per probe; also gate-flagged).
- Hooking the item frame's methods.

## Don't Hand-Roll
| Problem | Use Instead |
|---|---|
| Item-to-cell map | existing `placedOn`/`placedID` |
| Shown set (PROC-11, preview, visibility) | existing "has a cell" semantics; do not re-evaluate |
| Restricted-table guard | `ns:CanReadTable` |
| Stack-text hiding of 0/1 | nothing; deferred by user |

## Aura-read gate implications
`scripts/aura-read-gate.js` flags only aura API names (`C_UnitAuras`, `UnitAura*`, `GetAuraDataBy*`, `GetAuraSlots`, `GetPlayerAura*`, `ForEachAura`, `AuraUtil`, `C_TooltipInfo` aura tooltips...). `auraDataCached`, `auraInstanceID` and `.applications` are plain field names and are not detected (ProcOverlays.lua already reads them with no allowlist row). So NO allowlist change; adding a row would be an unwarranted widening. Constraint on the implementer: do not name any aura API in the new code or comments' code (comments are stripped by the lexer anyway). `node scripts/aura-read-gate.js` must stay green.

## Common Pitfalls
1. **Hidden cell hosts the text.** Parenting the frame to `cell` hides it forever. Parent = `cell:GetParent()`.
2. **Local function order.** `PlaceStack`/`EnsureStackFrame` must be declared above `PlaceItem` and `ReleaseItem` (above 335) or be `ns:`; anything MergeMode.lua calls (`RefreshMergedStacks`) is `ns:`. (memory: lua_file_local_upvalue_order_trap)
3. **stylua CR doubling.** Do not put a comment inside a multi-line expression (e.g. inside the `if cond and ...` chains); keep comments on their own lines above statements. (memory: stylua_doubles_cr_on_comments_in_expressions). Run `stylua .` then `git ls-files --eol MergeReanchor.lua MergeMode.lua` (must remain `w/crlf`). Use the Edit tool, never `sed -i`, on these and on `.planning` files (CONTEXT.md is `i/lf w/lf`).
4. **Pool recycling.** Blizzard reassigns a pooled item frame to another cooldownID. `stackSeen` keyed by frame would show the previous spell's number until the ref changes; since a new cooldownID means a new `RefreshData` and a new table, it self-corrects, but also clear `stackSeen[itemFrame]` when `placedID[itemFrame]` changes (PlaceItem's placedID stamp, line 438) so the next refresh re-sets the text.
5. **Secret `cached`.** `item.auraDataCached` itself may be secret or a restricted table: guard `issecretvalue` then `ns:CanReadTable` before indexing; indexing `.applications` of a readable table returns the (possibly secret) number, which is fine to store in a local and pass on.
6. **Timing (MEDIUM).** The deferred pass assumes the CDM handles UNIT_AURA synchronously. ProcOverlays chose a 10 Hz poll because "TBT cannot order itself after" the CDM's handler. If in-game the number lags a stack, fall back to a throttled 0.1 s OnUpdate that runs only while Forever + Merge Mode + at least one stack frame exists (ref compare only, no allocation), mirroring ProcOverlays' pollFrame. Plan this as a verification checkpoint, not the default.
7. **Preview / placeholder.** In preview (Edit Mode / CDM settings) an unattached entry gets TBT's own placeholder, with no CDM frame placed, so no stack frame is shown (nothing placed). Nothing to add.
8. **Bar content/option settings.** barContent == 1 (icon only) and 0 show the icon; 2 hides it. Bars with the icon hidden must hide the number.
9. **Scale zero/NaN.** Guard `height`, `cellHeight`, `cell:GetScale()` with `issecretvalue` and a positive-range test (`x > 0 and x < math.huge`), as RestoreBlizzardStyle does.

## Environment Availability
No external dependencies. Node (for gate scripts) already used by the repo.

## Validation Architecture

No unit-test framework in repo; verification is static gates plus an in-game check on Forever (user, with a stacking buff in combat: number changes as stacks change; Merge Mode off removes it; retail shows none; a PROC-11-hidden buff shows no number).

### Static gates (run from repo root; no HTML entities). Each currently FAILS and must PASS after implementation
```bash
# G1 refresh function exists, on ns
grep -n "function ns:RefreshMergedStacks" MergeReanchor.lua
# G2 it is called from the shown-slot pass
grep -n "RefreshMergedStacks" MergeMode.lua
# G3 Forever gate in the new code
grep -n "CLIENT_IS_FOREVER" MergeReanchor.lua
# G4 the secret goes straight into SetText
grep -nE "SetText\(apps\)|SetText\(cached\.applications\)" MergeReanchor.lua
# G5 source is the CDM's cached table, by field read
grep -n "auraDataCached" MergeReanchor.lua
# G6 release path hides the number
grep -n "stackFrameOf\[itemFrame\]" MergeReanchor.lua
# G7 header documents the new reads
node -e "const s=require('fs').readFileSync('MergeReanchor.lua','utf8');const h=s.split('local hookedViewers')[0];process.exit(/auraDataCached/.test(h)?0:1)"
```
Regression gates (must keep passing; they pass today, so also confirm they still pass):
```bash
node scripts/aura-read-gate.js
node scripts/aura-read-gate.js --selftest
# no SetParent call in code lines of MergeReanchor.lua (comment lines excluded)
node -e "const l=require('fs').readFileSync('MergeReanchor.lua','utf8').split(/\r?\n/).filter(x=>!/^\s*--/.test(x));process.exit(l.some(x=>/:SetParent\(|SetParent\(/.test(x))?1:0)"
# the applications value is never compared or concatenated: no operator next to it
node -e "const l=require('fs').readFileSync('MergeReanchor.lua','utf8').split(/\r?\n/).filter(x=>!/^\s*--/.test(x));process.exit(l.some(x=>/applications\s*(>|<|==|~=|\.\.)|(\.\.|==|~=|>|<)\s*[\w.]*applications/.test(x))?1:0)"
# no field write on an item frame (itemFrame.x = ...)
node -e "const l=require('fs').readFileSync('MergeReanchor.lua','utf8').split(/\r?\n/).filter(x=>!/^\s*--/.test(x));process.exit(l.some(x=>/\bitemFrame\.[A-Za-z_]+\s*=[^=]/.test(x))?1:0)"
git ls-files --eol MergeReanchor.lua MergeMode.lua   # both i/lf w/crlf
```
Note on the deliberate negative gates: they pass vacuously now, so pair each with the positive gates G4/G5 so the set as a whole fails today. G1-G7 all fail at present (verified: none of these strings exist in MergeReanchor.lua/MergeMode.lua today).

### Wave 0 gaps
None.

## Security Domain
Not applicable (no input, network, or persistence). The relevant integrity concern is Blizzard taint, covered by the MergeReanchor header rules and the gates above. SavedVariables: none added (no setting; STACK is unconditional on Forever).

## Assumptions Log
| # | Claim | Risk if Wrong |
|---|-------|---------------|
| A1 | CDM handles UNIT_AURA synchronously so the `C_Timer.After(0)` pass sees the new `auraDataCached` | number lags; fall back to throttled poll (Pitfall 6) |
| A2 | `itemFrame:GetFrameStrata()` is readable (not secret) and matches the parked viewer's strata | number drawn under art; fall back to "HIGH" strata |
| A3 | Forever's CDM xml matches retail's (Applications at same anchors); only wow-ui-source Midnight was read, WoWUI forever-beta not diffed | slightly off anchor, cosmetic |
| A4 | Buff-bar icon is square with width = height in item units | number offset; use the Icon's own GetWidth if readable |

## Sources
- Codebase (read this session): MergeReanchor.lua, MergeMode.lua:582-703 and 1255-1328, Display.lua:1505-1508 and 1761-1779, ProcOverlays.lua:489-686 and 820-830, scripts/aura-read-gate.js, BuffEngine.lua `ns:CanReadTable`.
- Blizzard source (local wow-ui-source, Midnight live): CooldownViewer.xml:195-201, 228-241; CooldownViewer.lua:1373-1448 (GetApplicationsText, RefreshApplications); CooldownViewerItemData.lua:368-390 (SetAuraInstanceInfo), 765-800 (GetAuraData replaces auraDataCached every refresh).
- .planning/research/PROC-STACKS-PROBE.md (SetText accepts the secret in combat, user-verified on Forever).

## Metadata
**Confidence:** stack HIGH, architecture HIGH, pitfalls MEDIUM (timing, strata)
**Research date:** 2026-11-30
