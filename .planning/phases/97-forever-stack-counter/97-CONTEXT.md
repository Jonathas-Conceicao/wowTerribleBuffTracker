# Phase 97: Forever Stack Counter - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; grey areas answered by the user up front (2026-11-30).

<domain>
## Phase Boundary

On Forever, in Merge Mode, the CDM buff icons and buff bars TBT shows carry a stack number, because
Forever's CDM does not draw one (the user believes it is a Blizzard bug that will be fixed). Retail
is unchanged. Requirements: STACK-01, STACK-02, STACK-03.

</domain>

<decisions>
## Implementation Decisions

### Where
- **Icons and bars** (user): buff icons, and the icon of buff bars, placed where the CDM puts its own
  stack text (`CooldownViewer.xml`: buff icon `Applications` frame/font string; bar
  `Icon.Applications`, NumberFontNormalSmall, right-justified). Match the CDM's font and anchor.
- Forever only: gate on `ns.CLIENT_IS_FOREVER` (the one sanctioned client check). Retail: no TBT
  number at all (STACK-03).
- Merge Mode only (the feature draws over Blizzard's frames that Merge Mode moves onto TBT's cells).

### How (proved in combat on Forever, `.planning/research/PROC-STACKS-PROBE.md`)
- The number is a **TBT-owned FontString** on TBT's own cell/frame layered above the moved Blizzard
  item frame — never created on, parented into, or written to a CDM frame (MergeReanchor.lua rules).
- Text = `FontString:SetText(item.auraDataCached.applications)`: the value is secret in combat and
  `SetText` accepts it from addon code. Never compare it, never format it.
- Show only while the item holds an aura instance (`auraInstanceID` non-nil or secret); hide otherwise.
- Update when the CDM's cached aura table is replaced (plain reference compare) and on the CDM's own
  refresh/UNIT_AURA for the player; never per-frame string building. Open question carried from the
  probe: does the CDM replace `auraDataCached` when the count changes? If not, re-read on UNIT_AURA.
- **"0" on a non-stacking buff is acceptable** for this milestone (user); a single stack of a
  stacking buff shows "1" (fine, user). Presentation is refined at the user's review. Do not try a
  curve to hide 0/1: `LuaCurveObject:Evaluate` refuses secrets from addon code.

### Claude's Discretion
- Exact layering (frame level/strata) as long as the number is readable over Blizzard's icon art.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `MergeReanchor.lua`: places Blizzard's item frames onto TBT's hidden cells (plain C setters, one
  `Layout` post-hook per viewer); the natural owner of a per-cell stack FontString.
- `MergeMode.lua`: the shown-slot mirror and item walk.
- `tools/TBTProbe/ProcProbe.lua` `UpdateStacks`: working reference.

### Established Patterns
- Merge Mode reads no auras through the aura APIs; it reads the CDM frame's own fields only.

### Integration Points
- Merge Mode on/off: the number must go away with Merge Mode and with the moved frame.

</code_context>

<specifics>
## Specific Ideas

- User, 2026-11-30: "Stacks will be added on top of blizzard icons on Merge Mode on Forever only
  because blizzard does not add them, prob a bug that will be fixed at some point, but until then we
  can have our CDM addon fix it."
- Same project rules as Phase 94.

</specifics>

<deferred>
## Deferred Ideas

- Hiding "0"/"1" on non-stacking buffs (future requirement).
- 999.27's original charge-count bug stays in the backlog.

</deferred>
