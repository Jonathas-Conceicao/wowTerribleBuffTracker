---
phase: 100-meta-tracker-identity
reviewed: 2026-12-01T00:00:00Z
depth: standard
iteration: 2
files_reviewed: 6
files_reviewed_list:
  - BuffEngine.lua
  - CDMTab.lua
  - CLAUDE.md
  - Core.lua
  - Display.lua
  - scripts/meta-identity-check.js
findings:
  critical: 0
  warning: 2
  info: 3
  total: 5
status: issues_found
---

# Phase 100: Code Review Report (iteration 2)

**Reviewed:** 2026-12-01
**Depth:** standard (diff 61f832b..HEAD, focus on fix commits eabb2f7..1176e04)
**Files Reviewed:** 6
**Status:** issues_found

## Narrative Findings (AI reviewer)

## Summary

This pass re-checks the five iteration-1 fixes. The hand-built meta tooltip design is locked and is not re-flagged.

These parts hold up:
- **WR-01 refresh wiring.** `ITEM_DATA_LOAD_RESULT` and `GET_ITEM_INFO_RECEIVED` are registered unconditionally (Core.lua:2042-2043, `TryRegisterEvent`), so the hook runs on every flavour.
  - The new branch costs one nil test plus one compare per event. Nothing runs per frame.
  - `itemID` is screened with `issecretvalue` before the compare, and so is `success`.
  - The pending slot is cleared before the re-show, and the request fires once per item, so there is no request/event loop.
  - `GameTooltip:IsOwned(frame)` gates the re-run, and every OnEnter it can re-run (CDM tile, bar, icon, ReminderClick overlay) only rebuilds the tooltip.
  - Upvalue order is safe: `AppendBlizzardBody`, `AppendSpellDescription` and `WaitForMetaItemData` are all declared above `ns:ShowMetaTrackerTooltip`, and the Core.lua entry point is on `ns`.
- **WR-03 signatures.** `AddLine(text, r, g, b, wrap, leftOffset)` and `AddDoubleLine(..., wrap, leftOffset)` match `GameTooltip_AddColoredLine` / `GameTooltip_AddColoredDoubleLine` (SharedTooltipTemplates.lua:166-187). The `wrapText or false` default matches `AddLineDataText`.
- **WR-04.** The doc comment is contiguous again. The change only moves code.
- **WR-05.** The checker normalises `\r` before matching (meta-identity-check.js:83), so the column-0 `end` regex works on the CRLF working tree. The repo check passes, and `--selftest` passes 20 of 20 cases.

Two defects remain in the new body code. There are also three info items: one gap in the pending-slot logic, and the two iteration-1 info items, which are still unfixed.

## Warnings

### WR-01: Boolean tests on tooltip-data fields that may be secret, before they are screened

**File:** `Display.lua:429-430`
**Issue:**
- **The code.**
  ```lua
  local left = type(line) == "table" and line.leftText or nil
  local lineType = type(line) == "table" and line.type or nil
  ```
  In `A and B or nil`, the `or` tests `B` for truthiness. Boolean-testing a secret value throws ("attempt to perform boolean test on a secret value", per this project's own Phase 54 review and the Phase 40 trace).
- **Effect.** If `leftText` or `type` were ever secret, the error would fire inside OnEnter. The `issecretvalue(left)` and `issecretvalue(lineType)` screens on the next lines would never run, and the tooltip would be left half built.
- **History.** Line 430 is new in fix f3d21a7. Line 429 came from the original phase and was missed in iteration 1.
- **The comment overpromises.** The function comment promises "a line whose text is secret ... is skipped, never compared".
- **Likelihood.** Low for spell and item data, but CLAUDE.md requires fail-safe guards.

**Fix:** Read the fields without a truthiness test:
```lua
local left, lineType
if type(line) == "table" then
	left = line.leftText
	lineType = line.type
end
```

### WR-02: `AppendBlizzardBody` reports success when it appended nothing, so the WR-02 description fallback is skipped

**File:** `Display.lua:411-413, 427-451, 533-534`
**Issue:**
- **The contract.** The comment says the function returns false when "nothing was appended (... no lines)".
- **What the code does.** It returns `true` whenever `data.lines` is a table. That includes:
  - an empty table;
  - a table with only the name line (the loop starts at index 2);
  - a table where every body line was skipped (secret, non-string, or sell price).
- **Effect.** For a spell whose `C_TooltipInfo.GetSpellByID` comes back with only the header, for example data that is not loaded yet, line 533 sees `true` and never calls `AppendSpellDescription`. The tooltip shows no description: the exact case the WR-02 fix ("keep the spell description when C_TooltipInfo gives nothing") was meant to cover.

**Fix:** Count the lines actually added:
```lua
local appended = 0
for i = 2, #data.lines do
	...
		GameTooltip:AddLine(left, lr, lg, lb, wrap, offset) -- or AddDoubleLine
		appended = appended + 1
	...
end
return appended > 0
```

## Info

### IN-01: A re-hover never re-arms the pending refresh for an item already requested

**File:** `Display.lua:478-485`
**Issue:**
- **Cause.** `WaitForMetaItemData` returns early when `metaItemDataRequested[itemID]` is set, and only then does it record the frame. There is a single pending slot.
- **Scenario.** The user hovers uncached item A (pending = A). Then they either:
  - hover uncached item B (pending = B), or
  - hover a second tile for the same item A (for example the Suggested tile, then the placed tile).

  Then they come back to A before its data lands. The pending frame is never updated for that hover. When A's data arrives, the hook ignores it (B is pending) or checks the wrong frame. The tooltip stays at `Item 12345` until the user re-hovers.
- **Severity.** Rare, and self-correcting on the next hover.

**Fix:** Record the frame on every uncached show, and gate only the request:
```lua
local function WaitForMetaItemData(frame, itemID)
	pendingMetaItemFrame, pendingMetaItemID = frame, itemID
	if metaItemDataRequested[itemID] or not C_Item.RequestLoadItemDataByID then
		return
	end
	metaItemDataRequested[itemID] = true
	pcall(C_Item.RequestLoadItemDataByID, itemID)
end
```
This adds no loop: a load event still only comes from a request, and a request is still made once per item.

### IN-02: Stale doc comments around the tooltip helpers (carried from iteration 1, unfixed)

**File:** `Display.lua:326-330, 336-337`
**Issue:**
- The `ShowBuffTooltip` block comment still says CDMTab passes `extraLines`, and still says "Uniform: no type-discriminating branches (DISP-01)". The function now opens with a meta branch.
- The `ns:SetTooltipItem` comment still names "the CDM tab's item tiles" as callers. Those tiles go through `ShowMetaTrackerTooltip` now.

**Fix:** Update both comments to match the current routing.

### IN-03: Over-long comment lines (carried from iteration 1, plus one new)

**File:** `CDMTab.lua:321`, `scripts/meta-identity-check.js:11`
**Issue:**
- CDMTab.lua:321 is still about 125 columns.
- The R2 header comment rewritten in 1176e04 is about 140 columns.
- The neighbouring lines wrap near 100, and neither stylua nor any formatter reflows comments.

**Fix:** Re-wrap both by hand.

---

_Reviewed: 2026-12-01_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 2_
