# Phase 96: Forever Suggested Procs - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; grey areas answered by the user up front (2026-11-30).

<domain>
## Phase Boundary

On Forever, the Overlays tab's Suggested section lists the player's class procs that exist on
Forever; a placed one looks exactly like Blizzard's retail version (texture, position, size, colour)
and takes the same edits and duration indicator as a custom overlay. Overlay art ships only for
those procs. Requirements: PROC-08, PROC-09. **The phase opens with the research the user moved into
development** (no separate research phase).

</domain>

<decisions>
## Implementation Decisions

### Research first (in-phase, PROC-08)
- Produce `.planning/research/FOREVER-PROCS.md`: per class, the proc auras that exist on WoW Forever
  (Forever spell IDs, `wowhead.com/forever/` links only, never Classic's), and for each its retail-style
  presentation: texture name, screen position, scale, colour (and any variants, e.g. Clearcasting's
  `genericarc_05` / stronger `genericarc_02`).
- Sources, in order: Blizzard's retail source (`C:\Users\jonat\Repositories\wow-ui-source`, read the
  `live` branch with `git show live:<path>`, never check out a branch — the user works in it); the
  SpellActivationOverlay addon (MIT, `https://github.com/ennvina/spellactivationoverlay`, `main`
  branch; `classes/*.lua` hold the per-proc texture/position/scale/colour mirroring Blizzard's data,
  `textures/` holds the BLPs); Wowhead Forever spell pages. wago.tools refuses automated fetches (403).
- Known so far (pre-milestone, `.planning/research/PROC-STACKS-PROBE.md` and SAO's mage.lua):
  Clearcasting → `genericarc_05` (SAO's weak variant; `genericarc_02` strong); Missile Barrage (buff
  400589, talent 400588) → `arcane_missiles`, Left + Right mirrored; Arcane Blast stacks use
  `arcane_missiles_1/_2/_3` in SAO (not a proc overlay here). Druid Omen of Clarity must look exactly
  like retail (user).
- Only procs that exist on Forever are brought in (user). Verifying a proc in game is not required
  to list it (the user tests a mage; other classes ship on community feedback, project precedent).

### Suggested list
- Forever only, and only the player's class procs. Gate on `ns.CLIENT_IS_FOREVER` (the one
  sanctioned client check) plus data presence (the spell resolving), like the class-buff reminder rows.
- Placing a suggested proc creates a META overlay (only Suggested creates meta kinds) carrying the
  researched default art/position/scale/colour; the user can still edit everything (Phase 95 flow).
  Deleting and re-dragging restores the defaults.
- Suggested hides a proc already placed (consistent with SUG-03 and the item catalogue).

### Shipped art (PROC-09)
- Download exactly the BLPs the listed procs need from SAO's `textures/` into `Media/Textures/`
  (they are Blizzard's retail BLPs: BLP2, DXT5, 128x256, verified 2026-11-30 for arcane_missiles,
  genericarc_05, genericarc_02). They ship as-is (no PNG source); credit SAO in a code comment and in
  the research note.
- `scripts/png2blp.js` must not warn about these source-less BLPs (e.g. an explicit allowlist or a
  provenance marker), and `scripts/install.ps1` deploys them (it ships every `.blp` under
  `Media/Textures`). Regenerating must still leave `git status --short Media/` empty.
- The art picker (Phase 95) lists them automatically; the Phase 94/95 placeholder can stay as an
  option or be dropped.

### Claude's Discretion
- Data layout of the proc table (one row per proc, like `MetaReminderRow`), naming of meta keys.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `Providers.lua` `MetaReminderRow` / `ns:MetaReminderSuggestionKeys()` — the per-client,
  per-class built-in row pattern to copy for procs.
- `CDMTab.lua` `PlaceSuggestedKeyTile` and the Suggested section build loop.

### Established Patterns
- Built-in rows tagged per client (`client = "retail"` / Forever); untested rows keep
  "(unverified in game)" in their comment.

### Integration Points
- Phase 94/95 overlay kinds, frame, appearance fields.

</code_context>

<specifics>
## Specific Ideas

- "I want procs like Mage Clearcasting and Druid's Omen of Clarity that exist in both Retail and
  Forever to look exactly the same on the suggested version" (user).
- Same project rules as Phase 94.

</specifics>

<deferred>
## Deferred Ideas

- Suggested procs on retail (future requirement).

</deferred>
