# Phase 100: Meta Tracker Identity - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; decisions taken with the user at kickoff (2026-11-30).

<domain>
## Phase Boundary

Meta trackers become recognisable: the TBT banner on their tiles in TBT's CDM tabs (only theirs),
and a standard tooltip opening on every meta tracker. Requirements: MTRK-01, MTRK-02. Runs after
Phases 96, 98 and 99 so suggested overlays, the potion trackers and meta reminders are covered.

</domain>

<decisions>
## Implementation Decisions

### What is a meta tracker
- Anything placed from a Suggested section: Lust (retail), Trinket, Pot, the new potion trackers,
  bag-item trackers (`metaItem:<itemID>`), class-buff reminders (`metaReminder:<id>`), suggested
  overlays (Phase 96's meta overlay kind). Typed input is never meta. Decide from the tracker's kind
  (`ns.KIND`, key prefix), never from a hardcoded list of keys.

### Banner (MTRK-01)
- Drawn on meta trackers' tiles in TBT's CDM tabs only — Suggested tiles and placed tiles — and never
  on a user-created tracker or on the on-screen display (user: "EVERY ICON in our tab is an icon from
  the addon, no point in adding the same banner to every one").
- Replaces today's temporary all-tiles preview in `CreateIconFrame` (`CDMTab.lua`, the
  `tbt_icon_banner` texture with `SetTexCoord(0, 0.875, 0, 0.875)`): the texture stays, it is shown
  or hidden per tile when the tile is (re)assigned, since tiles are pooled/reused.
- Art stays as is; the user redraws it before the milestone closes (ART-01, Phase 103).

### Tooltip (MTRK-02)
- Every meta tracker tooltip opens with `TBT Meta Tracker: <name>` and ONE short line saying what it
  tracks, then whatever info it shows today (IDs, secrecy line, etc.). User's example: "TBT Meta
  Tracker: Health Potion" / "Tracks quantity and cooldown of your best Healing Potion". **Short and
  direct** (user).
- Covers tiles in the CDM tab and the on-screen tooltip where TBT shows one today (the "show full
  tooltip" options), consistently through one shared helper.
- Existing descriptions (`META_DESCRIPTIONS` in CDMTab.lua: trinket, pot, lust) are folded into the
  new one-line format. A user tracker's tooltip is unchanged.

### Claude's Discretion
- Wording of each one-liner, as long as it is one short line; colours (follow existing tooltip
  colours: title white/normal, the description line in the existing secondary colour).

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `CDMTab.lua`: `CreateIconFrame` (banner texture already created), OnEnter tooltip branches,
  `META_DESCRIPTIONS`; `ns:ShowBuffTooltip`.
- `Core.lua` tooltip post-call (spell/aura ID lines) — must not duplicate lines.

### Established Patterns
- Tiles are reused; per-assignment state must be reset on every assignment.

### Integration Points
- Phase 96 meta overlay kind, Phase 98 potion keys, Phase 99 meta reminder edit path.

</code_context>

<specifics>
## Specific Ideas

- "TBT banner ONLY on meta trackers, not on user created ones" (user, emphatic).
- Same project rules as Phase 94.

</specifics>

<deferred>
## Deferred Ideas

None.

</deferred>
