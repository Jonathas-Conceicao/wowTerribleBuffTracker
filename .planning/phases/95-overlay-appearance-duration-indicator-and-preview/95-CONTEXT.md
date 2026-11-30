# Phase 95: Overlay Appearance, Duration Indicator and Preview - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; grey areas answered by the user up front (2026-11-30).

<domain>
## Phase Boundary

Every overlay (custom now, suggested from Phase 96) gets editable appearance — art, colour, size,
position — a duration indicator (none/down/up/left/right) that drains over the aura's real remaining
time, in combat included, and a preview while the CDM settings window is open. Requirements:
PROC-04, PROC-05, PROC-07. Builds on Phase 94's overlay frames and tab.

</domain>

<decisions>
## Implementation Decisions

### Appearance editing (PROC-04)
- Edited through the same edit flow trackers use (right-click → Edit on the tile, the tracker dialog).
  Blizzard templates only: multi-choice via radio dropdown (WowStyle1DropdownTemplate), no custom widgets.
- **Art:** a radio dropdown over the textures TBT ships (placeholder only until Phase 96 adds the proc
  art; the picker must list whatever is in the shipped set without code changes per texture).
- **Colour:** Blizzard's ColorPickerFrame, with a reset to the default (white / the proc's default).
- **Size:** a **scale slider, 50%-200%, 100% = Blizzard's size** (user).
- **Position:** a radio dropdown of Blizzard's positions (Center, Left, Right, Top, Bottom, TopLeft,
  TopRight, Left + Right, Top + Bottom, and LeftOutside/RightOutside if Phase 94 supports them).
  Configured here in TBT's CDM tab, never in Edit Mode (user).
- Values persist across logout/login; a typed/selected value is never rewritten from a read.

### Duration indicator (PROC-05)
- Per overlay: **none, down, up, left, right** (user chose all five). With none the art stays whole.
- Mechanism proved in combat on Forever (`.planning/research/PROC-STACKS-PROBE.md`): the bright art
  drawn whole, and a darkened copy of the same art as a StatusBar on top that fills over the ELAPSED
  part. `StatusBar:SetMinMaxValues(t0, item.auraDataCached.expirationTime)` accepts the secret
  expiration from addon code; `SetValue(GetTime())` each tick. `t0` = the moment the overlay saw the
  aura appear. No arithmetic on a secret value anywhere. Out of combat, when the values are
  readable, the same path works unchanged.
- Direction = StatusBar orientation + fill style: down = vertical, fills from the top (the probe used
  `SetFillStyle(Reverse)` for this; verify which fill style grows from the top), up = vertical from
  the bottom, left/right = horizontal. For the mirrored second texture of Left + Right / Top + Bottom
  the drain must mirror correctly too.
- Refresh/re-proc while up: when the CDM replaces `auraDataCached` (a plain table reference change is
  observable) or the aura instance changes, restart `t0`. Blocked APIs: `C_UnitAuras.GetAuraDuration`,
  `StatusBar:SetTimerDuration`, every `Cooldown:SetCooldown*` reject secrets from addon code; curves
  (`LuaCurveObject:Evaluate`) too.
- Cheap tick: one shared throttled OnUpdate (e.g. 20-30 Hz) driving only visible overlays; no
  per-frame allocation.

### Preview (PROC-07)
- While the CDM settings window is open, every overlay in the active section shows in its current
  look without the proc being up, using a looping fake drain so the indicator can be judged; closing
  the window removes the previews. Follow the existing preview pattern (`ns.previewTimers`, CDM
  settings open/close hooks) rather than inventing a second one.
- Previews of several overlays at the same position overlap like the real thing; acceptable.

### Hide the buff's CDM icon (PROC-11, optional — user message mid-run, 2026-11-30)
- User: "if possible Proc Overlay should have an option to hide the buff from bars, i.e., if user wanna
  see proc, they might not care for the icon showing as well on the CDM, if we can't control this
  (might cause taint/lua errors) we can drop this option."
- A per-overlay checkbox, off by default: while set, the matching CDM item (icon or bar) is not shown
  in TBT's Merge Mode display. Only in Merge Mode, through MergeReanchor's existing plain C setters /
  slot layout (e.g. treat the slot as not drawn, or alpha 0 on TBT's cell), never a mixin call, field
  write or SetParent on a CDM frame. Outside Merge Mode the option has no effect (Blizzard's own
  viewer shows it) and the tooltip says so. The buff must stay tracked by the CDM — the overlay reads it.
- If it cannot be done cleanly (taint, Lua errors, layout gaps that break the CDM's own layout), drop
  it and record the reason in the SUMMARY; that is an accepted outcome.

### Claude's Discretion
- Exact slider step, dropdown labels, layout of the appearance controls in the dialog.
- Preview loop length.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `CDMTab.lua`: tracker dialog (side tabs `ns:CreateDialogSideTab`, `ns:CreatePanelDialog`,
  WowStyle1DropdownTemplate dropdowns, UICheckButtonTemplate rows), `ParseDuration`/`FormatDuration`.
- `tools/TBTProbe/ProcProbe.lua`: `EnsureProcFrame`/`SetArt`/drain tick — working reference.
- Display.lua's preview timers and the CDM-settings open/close detection.

### Established Patterns
- Settings snapshot on load/layout/EditMode.Exit, not read per frame.
- Reusable module-level tables wiped with `wipe()` in hot paths.

### Integration Points
- Phase 94's overlay frame and SavedVariables shape.

</code_context>

<specifics>
## Specific Ideas

- The drain look the user asked for originally: "the art 'loading' down with a shaded version behind
  it in full size". The probe's reversed layering (bright behind, shade growing over the elapsed part)
  is the secret-safe equivalent and the user saw it work.
- Same project rules as Phase 94 (stylua ., CRLF, no sed on .md, install.bat, no CHANGELOG edits).

</specifics>

<deferred>
## Deferred Ideas

None.

</deferred>
