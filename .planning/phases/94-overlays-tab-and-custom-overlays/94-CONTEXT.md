# Phase 94: Overlays Tab and Custom Overlays - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; every grey area was answered by the user up front (2026-11-30), the user is AFK until the end of Phase 101.

<domain>
## Phase Boundary

A new TBT tab, **Overlays**, in the CDM settings window on both clients. The user types a spell/aura
ID to create a custom overlay; it is drawn around the screen centre as proc-overlay art while the
CDM has that aura up, and hidden when it goes. Overlays follow the tab section model (an active
section, Not Displayed, delete zone). Requirements: PROC-01, PROC-02, PROC-03, PROC-06, PROC-10.

Not in this phase: the appearance editor (art/colour/size/position pickers), duration indicator and
preview (Phase 95); Forever Suggested procs and shipped proc art (Phase 96); banner/meta tooltips
(Phase 100). Until Phase 96 ships art, overlays draw with a placeholder (user approved: no early art).

</domain>

<decisions>
## Implementation Decisions

### Tab
- Fourth TBT tab, **"TBT Overlays"**, stacked under TBT Reminders the same way the Reminders tab sits
  under Buffs (`CDMTab.xml`, `SetUpTBTTab`, `ns.tbtActiveCategory`). New category, e.g. `"overlays"`.
- Icon: the reminder bell (`TabIcon("icon_reminder")`) turned upside down with
  `SetTexCoord(0, 1, 1, 0)`, until the user's own icon replaces it (ART-01, Phase 103).
- Sections: one active section (e.g. "Overlays"), **Not Displayed**, **Suggested**. On retail, and on
  Forever until Phase 96, Suggested is empty apart from the `+` square that opens the add dialog.

### Creating a custom overlay
- Typed input is always a USER kind (project rule): a typed ID creates a user overlay; only Suggested
  ever creates a meta overlay (Phase 96). New kind(s) go through `ns.KIND` / the Phase 53 naming
  scheme (e.g. `userOverlay:<spellID>`), with whatever SavedVariables default/migration that needs.
- The add dialog reuses TBT's existing add/edit dialog machinery (ID box with preview, Blizzard
  templates only: tabs via TabSystemTemplate, multi-choice via radio dropdown). It says plainly that
  the buff must be tracked in Blizzard's Cooldown Manager.
- **CDM-driven only** (user, 2026-11-30): an overlay shows while a CDM item frame for that aura holds
  an aura instance. No cast-driven overlays.

### Presence (proved in combat on Forever, `.planning/research/PROC-STACKS-PROBE.md`)
- Walk `viewer.itemFramePool:EnumerateActive()` for the four viewers (the walk MergeMode.lua already
  admits), match an item to the overlay's spell through
  `C_CooldownViewer.GetCooldownViewerCooldownInfo(item.cooldownID)` (`spellID`, `overrideSpellID`,
  `overrideTooltipSpellID`, `linkedSpellIDs`; these stay readable), and treat
  "`item.auraInstanceID` is non-nil OR secret" as present. `auraSpellID` is secret in combat and
  must never be compared. Missile Barrage is the worked example: the CDM lists talent 400588, the
  buff is 400589, and the match goes through `linkedSpellIDs`.
- Field reads only. Never call a Blizzard mixin method on a CDM frame, never write a field on one,
  never parent into one (MergeMode.lua rules 1-4, PROJECT.md Key Decisions). `issecretvalue()`
  first, before any compare or concat.
- Not hot-path wasteful: event-driven or a cheap throttled poll; no per-frame table allocation; the
  item-for-spell lookup is cached and re-resolved when the CDM's layout/pool changes.
- **Not in the CDM → warn on the tile** (user): the overlay's tile gets a warning tint and a tooltip
  line like "Not tracked by the Cooldown Manager — add it there".

### Drawing (PROC-03)
- Anchored at **screen centre, like Blizzard** (user). Position is set in TBT's CDM tab config, never
  in Edit Mode (user: "its position will be controlled by CDM config not by edit mode").
- Same geometry as Blizzard's `SpellActivationOverlayFrame` (`Blizzard_FrameXML/SpellActivationOverlay.lua`,
  identical on retail `live` and `forever` in the local wow-ui-source; read with `git show <branch>:path`,
  never check out a branch): a 256*0.8 square centre frame; long side 204.8, short side 102.4, times
  the overlay's scale; positions Center, Left, Right, Top, Bottom, TopLeft, TopRight, LeftOutside,
  RightOutside, and the complex ones Left + Right, Top + Bottom (two textures, the second mirrored:
  `hFlippedPositions` Right/RightOutside, `vFlippedPositions` Bottom).
- **Match Blizzard's animation and sound** (user): fade in, pulse while up, fade out, and
  `SOUNDKIT.UI_POWER_AURA_GENERIC` on show — preferably by inheriting Blizzard's own
  `SpellActivationOverlayTemplate` (present on both clients). Caution: its fade-out OnFinished calls
  `overlay:GetParent():ReleaseOverlay(overlay)`, so a TBT parent frame must provide `ReleaseOverlay`
  (or the animations are replicated instead). The frame is TBT-owned, so no taint.
- Respect the player's Blizzard settings the way Blizzard's frame does where it is cheap
  (`spellActivationOverlayOpacity`); Claude's discretion.

### Section model (PROC-06)
- Active section draws; Not Displayed keeps the overlay saved without drawing; the delete zone
  removes it — the same drag/right-click behaviour as other trackers.

### Retail (PROC-10)
- Same tab and behaviour; no Suggested procs.

### Claude's Discretion
- Placeholder art until Phase 96 (a TBT-owned texture or a solid colour block).
- Exact SavedVariables shape for overlays, provided it follows `ns.KIND` and never rewrites a value
  the user typed.
- Event wiring for presence (UNIT_AURA player + the CDM's own refresh vs. a light poll).

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `CDMTab.lua`: `SetUpTBTTab`, `SECTION_DEFS` (rebuilt from `ns.CONTAINERS`), `CreateIconFrame`,
  drag/drop (`BeginDrag`, delete zone), `AddSuggestedTracker`, the add/edit dialog
  (`ParseDuration`, `FormatDuration`, ID preview), `TabIcon`.
- `CDMTab.xml`: the three TBT tab buttons; a fourth goes under `TBTRemindersTab`.
- `MergeMode.lua`: the admitted `itemFramePool:EnumerateActive` walk and cooldownID → info lookup.
- `tools/TBTProbe/ProcProbe.lua`: working reference for presence detection, geometry and the drain
  (never shipped; do not load it from the addon).

### Established Patterns
- Namespace `local addonName, ns = ...`; functions called across files go on `ns` (a file-local
  called from a function declared above it is nil at runtime — hit five times).
- Categories (`spells`, `buffs`, `reminders`) drive sections and Suggested.
- Capability checks, not client checks; `ns.CLIENT_IS_FOREVER` is the one sanctioned client test.

### Integration Points
- New file(s) must be added to `TerribleBuffTracker.toc` (load list = shipped file set) — a TOC
  change needs a full client restart, `install.ps1` deploys from the TOC.
- `Core.lua` event routing; `ns.KIND`; SavedVariables defaults/migrations (`scripts/migrate-dryrun.js`).

</code_context>

<specifics>
## Specific Ideas

- The user wants overlays to feel like Blizzard's own proc art; suggested procs (Phase 96) must look
  exactly like retail. Get the geometry right here so Phase 96 only supplies data and art.
- Project rules that apply to every phase of this run: `stylua .` after work (never a bare
  `stylua`); never `sed -i` or a redirect on `.md`/`.planning` files (CRLF stripped invisibly; check
  with `git ls-files --eol`); stylua doubles CR on a comment inside an expression — keep comments
  out of expressions; deploy with `./scripts/install.bat` after changes; no CHANGELOG/README edits
  during the milestone.

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope.

</deferred>
