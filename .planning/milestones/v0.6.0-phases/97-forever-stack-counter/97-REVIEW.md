---
phase: 97-forever-stack-counter
reviewed: 2026-12-01T02:00:54Z
depth: standard
files_reviewed: 2
files_reviewed_list:
  - MergeReanchor.lua
  - MergeMode.lua
findings:
  critical: 1
  warning: 3
  info: 3
  total: 7
status: clean
---

# Phase 97: Code Review Report

**Reviewed:** 2026-12-01T02:00:54Z
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

Reviewed commits 2026bbf and da9e346 (`git diff 5b47911 a1b77e1 -- MergeReanchor.lua MergeMode.lua`).
Scope note: the range given to the reviewer, `a1b77e1~3..a1b77e1`, starts at 2026bbf and so leaves out
2026bbf's own changes (the whole stack-frame lifecycle). Only da9e346's 19 lines fall inside it. This
review used `a1b77e1~4` (5b47911) as the base instead.

Most project rules hold. There is no SetParent anywhere, and no field write, mixin call or anchor
touches a CDM frame. `applications` only ever reaches `SetText`. Every getter read is guarded by
`issecretvalue`. Both entry points are gated on `ns.CLIENT_IS_FOREVER`. Upvalue order is correct:
`UpdateStack` (104) and `PlaceStack` (134) come before `ReleaseItem` (459), `PlaceItem` (486) and
`ns:RefreshMergedStacks` (694), and the cross-file caller goes through `ns`. The steady state
allocates nothing.

The main defect is that the refresh walk cannot tell "hidden on purpose" from "hidden because no
aura". It brings back a number that `PlaceStack` deliberately hid, which breaks the "name-only bars
show no number" rule. Smaller gaps: opacity, release ordering, and the number not following the
item frame's own visibility.

## Critical Issues

### CR-01: RefreshMergedStacks re-shows a stack frame PlaceStack deliberately hid (name-only bars, invalid scale)

**File:** `MergeReanchor.lua:144-150`, `MergeReanchor.lua:177-182`, `MergeReanchor.lua:698-703`
**Issue:** `PlaceStack` hides the frame and returns early in two cases:
- the item no longer qualifies (`stackKind == nil`, e.g. a bar container switched to Name Only, `barContent == 2`)
- the cell scale is unusable

It leaves `stackFrameOf[itemFrame]` set, though. `PlaceItem` then stamps `placedOn[itemFrame] = cell` (line 572), so the item frame stays in `placedOn`. On the next deferred shown-slot pass (any player/target UNIT_AURA), `ns:RefreshMergedStacks` finds `stackFrameOf[itemFrame]` and calls `UpdateStack`. `stackSeen` was cleared, so it runs `f.text:SetText(apps)` and `f:Show()`. The number comes back on a name-only bar, over a bar whose icon is hidden. In the invalid-scale case it comes back at the stale scale and position. This breaks the phase rule that name-only bars carry no counter. It is reachable by changing Bar Content to Name Only on a Forever bar container that already shows a stack, then gaining or losing any aura.
**Fix:** Record on TBT's own frame whether it is active. Make the refresh walk honour that flag, and make every hide path in PlaceStack clear it.
```lua
-- PlaceStack, not-stackKind path
if not stackKind then
	if f then
		f.active = false
		f:Hide()
	end
	stackSeen[itemFrame] = nil
	return
end
...
-- invalid cellScale path
	f.active = false
	f:Hide()
	stackSeen[itemFrame] = nil
	return
...
-- just before the final UpdateStack in PlaceStack
f.active = true

-- ReleaseItem
local sf = stackFrameOf[itemFrame]
if sf then
	sf.active = false
	sf:Hide()
end

-- ns:RefreshMergedStacks
local f = stackFrameOf[itemFrame]
if f and f.active then
	UpdateStack(itemFrame, f)
end
```
(`f` is TBT-owned, so the field write is allowed.)

## Warnings

### WR-01: Stack number ignores the container's Opacity setting

**File:** `MergeReanchor.lua:158`, cf. `MergeReanchor.lua:344-345`, `Display.lua:663,692`
**Issue:** The moved item frame is set to `SetIgnoreParentAlpha(true)` + `SetAlpha(settings.alpha)`. The container's opacity lives on the cells (`ApplyBarStyle`/`ApplyIconStyle` call `SetAlpha(settings.alpha)` on the cell), not on the container. The stack frame is a sibling of the cell under the container, so it never gets that alpha. With Opacity at 50%, the icon draws at 50% but its number draws fully opaque. The number does not match the icon it labels.
**Fix:** In `PlaceStack`, after layering, apply the same alpha the item frame gets. `settings` is already a parameter:
```lua
f:SetAlpha(settings and settings.alpha or 1)
```
PlaceStack re-runs on every placement-generation bump, which a settings change causes, so the alpha stays current.

### WR-02: ReleaseItem hides the stack frame only after RestoreBlizzardStyle, which can raise

**File:** `MergeReanchor.lua:475-479`
**Issue:** The stack hide sits after `RestoreBlizzardStyle(itemFrame, viewer)`. That function makes a dozen C calls on a Blizzard frame, and the file's own comment (447-452) says the release must tolerate a raise and retry. If it raises, `PlaceAllMergedItems`'s per-frame `pcall` swallows the error. The TBT-owned number stays visible on the container after Merge Mode is turned off. `RefreshMergeShownSlots` returns early with Merge Mode off, so nothing ever hides it. The stack hide is TBT-only and cannot raise, so it should not depend on Blizzard restyling.
**Fix:** Hide the stack first, before `CaptureBlizzardAnchor`:
```lua
local function ReleaseItem(itemFrame)
	if not placedOn[itemFrame] then
		return
	end
	local sf = stackFrameOf[itemFrame]
	if sf then
		sf:Hide()
	end
	stackSeen[itemFrame] = nil
	CaptureBlizzardAnchor(itemFrame)
	...
```

### WR-03: The number does not follow the item frame's own visibility (pool release leaves it floating)

**File:** `MergeReanchor.lua:104-128`, `MergeReanchor.lua:698-703`
**Issue:** The stack frame is a child of the TBT container, not of the item frame. Nothing hides it when Blizzard hides the item frame. `CooldownViewerMixin:RefreshLayout` calls `itemFramePool:ReleaseAll()`, whose resetter runs `Pool_HideAndClearAnchors`. A frame that is not re-acquired (the configured list shrank) is hidden and unanchored, but it stays in `placedOn`. `PlaceViewer` walks `EnumerateActive()` only, so `ReleaseItem` never runs for it. Its stack frame stays shown with the last count over an empty cell until a later shown-slot pass happens to see `auraInstanceID == nil`. The same applies to any other Blizzard-side hide that leaves the aura fields set. This breaks the rule that the counter is hidden for frames not in the shown set.
**Fix:** Also gate visibility on the item frame's own shown state, read with the plain C getter (read-only, as `RegionHidden` already does for the bar strings):
```lua
-- at the top of UpdateStack
local shown = itemFrame:IsShown()
if not issecretvalue(shown) and shown == false then
	f:Hide()
	stackSeen[itemFrame] = nil
	return
end
```
Optionally, `ns:RefreshMergedStacks` can also release placedOn frames that are no longer active in their pool.

## Info

### IN-01: Container-change branch can only leak frames, and in practice it cannot be reached

**File:** `MergeReanchor.lua:151-163`
**Issue:** SUMMARY deviation 1 retires the stack frame and creates a new one whenever `f:GetParent() ~= cell:GetParent()`, and the old frame is never reused. WoW frames are never freed, so each retirement leaks one frame for the session. It is bounded today:
- Each item frame belongs to one CDM viewer.
- `PlaceItem`'s `viewerByID` check keeps it on that viewer's container (Core.lua defines four viewer-backed containers, 1:1).
- Cells are created under `ns.containers[key]` (Display.lua:619/629) and are reparented only by `ReleaseContainerRuntime` for deleted user containers, which never host merged items.

So the branch is effectively dead and the leak bound is zero. It is still the wrong shape if containers ever start sharing a viewer. The header's "Never: SetParent" rule covers Blizzard frames. A `SetParent` on TBT's own stack frame is not a taint risk, and the plan gate that forbade it was broader than the rule.
**Fix:** Either drop the branch and add a comment saying an item frame's container is fixed by its viewer, or reuse the frame with `f:SetParent(cell:GetParent())` and narrow the gate to calls whose receiver is an item frame.

### IN-02: Layering fallbacks can put the number under the icon or above unrelated UI

**File:** `MergeReanchor.lua:201-210`
**Issue:** When `GetFrameLevel` is unreadable, the frame keeps its default level (container + 1, or the level a previous placement set), which may be below the item frame in the same strata. The number would then draw under the icon art. The `"HIGH"` strata fallback lifts the number above MEDIUM-strata panels such as the bags and the character frame. The research itself rated this as A2/MEDIUM.
**Fix:** When the level is unreadable, use a fixed high level, e.g. `f:SetFrameLevel(math.min(f:GetParent():GetFrameLevel() + 50, 9000))`. Use the container's strata, not `"HIGH"`, as the strata fallback.

### IN-03: One raise aborts the whole RefreshMergedStacks walk

**File:** `MergeMode.lua:704`, `MergeReanchor.lua:698-703`
**Issue:** The walk is wrapped in a single `pcall`. A raise inside `UpdateStack` for one frame (for example `ns:CanReadTable` on an unexpected restricted value, or `SetText` refusing a value) skips every frame after it in `pairs` order, so their counts stay stale. `PlaceAllMergedItems` uses a per-frame `pcall` for exactly this reason (comment at 596-598).
**Fix:** `pcall(UpdateStack, itemFrame, f)` inside the loop. This does not allocate (no closure).

---

_Reviewed: 2026-12-01T02:00:54Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

## Iteration 2

**Reviewed:** 2026-11-30
**Depth:** standard
**Scope:** `git diff 5b47911 HEAD -- MergeReanchor.lua MergeMode.lua` (HEAD 2a82569). Fix commits: b568ee3, d6e87cb, 80d443d, 17c75f9.
**Status:** clean. No Critical or Warning findings remain. Iteration 1's counts in the frontmatter are left as they were. Only `status` was changed.

### Prior findings

| ID | Status | Evidence |
|----|--------|----------|
| CR-01 | Resolved | `f.active = false` is set on both PlaceStack hide paths (MergeReanchor.lua:156, 190) and in ReleaseItem (485). It is set to true only just before the final UpdateStack (230). `ns:RefreshMergedStacks` refreshes only frames where `f.active` is true (722). A frame retired by the container-change branch drops out of `stackFrameOf`, so the walk cannot reach it again. |
| WR-01 | Resolved | `f:SetAlpha(settings and settings.alpha or 1)` (225) matches ApplyMergedStyle's `itemFrame:SetAlpha(settings.alpha)` (363). Re-placement on a generation bump keeps it current. |
| WR-02 | Resolved | The stack hide and the `stackSeen` clear now run right after the `placedOn` guard, before `CaptureBlizzardAnchor` (481-488). |
| WR-03 | Resolved | UpdateStack calls `pcall(itemFrame.IsShown, itemFrame)` first (no closure). It hides only when the read succeeds, is not secret and is `false`. `active` is kept, so the next shown-slot pass brings the number back. Using IsShown rather than IsVisible matches the shown-slot pass's own non-preview read (MergeMode.lua:545-565), and the parked viewer is never hidden (MergeMode.lua:831). The early `return` exits before any `applications` read. |

### Rule check on the fix commits

- No SetParent, field write or mixin call on a CDM frame. `itemFrame.IsShown` is a method lookup passed to pcall and called as a read-only C getter. `active` is written only on TBT's own stack frame.
- `applications` still reaches only `f.text:SetText(apps)`. Every compare of a possibly secret value (`shown`, `inst`, `cached`, `cellScale`, `w`, `strata`, `level`) has an `issecretvalue` guard first.
- Forever gating is unchanged (PlaceItem at 590 and `ns:RefreshMergedStacks` at 717).
- No closures or tables are created in the walk or in UpdateStack.
- Upvalue order holds: UpdateStack and PlaceStack (stack block 96-233) come before ReleaseItem (477) and PlaceItem. The cross-file caller goes through `ns`.

### New findings

#### IN-04: A placement that raises partway through can leave an active number on the old cell

**File:** `MergeReanchor.lua:571-594`
**Issue:** This is not new with the fixes, but CR-01's `active` flag now decides what the refresh walk touches, so it is worth recording. PlaceItem re-stamps `placedOn[itemFrame] = cell` (the new cell) before its setters run. If `SetScale`, `SetPoint` or `ApplyMergedStyle` raises, the per-frame pcall swallows the error. PlaceStack never runs, so the stack frame keeps `active = true` and stays anchored to the previous cell. `ns:RefreshMergedStacks` keeps updating and showing it there, possibly over a cell that now belongs to another id, until a retry succeeds. Reaching this needs a raise in plain C setters, so the risk is low.
**Fix:** In PlaceItem, right after the "Tracked BEFORE the first setter" stamp, deactivate the frame. PlaceStack then reactivates it on success:
```lua
local sf = stackFrameOf[itemFrame]
if sf then
	sf.active = false
	sf:Hide()
end
```

IN-01, IN-02 and IN-03 are unchanged. 97-REVIEW-FIX.md explains why IN-03 was deferred (a plan-gate literal).

_Iteration 2 reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer)_
