# Requirements — v0.6.0 Proc Overlay and Meta Tracker improvements

**Defined:** 2026-11-30, at kickoff, with the user. Groundwork measured before kickoff, on Forever,
with the single probe (`tools/TBTProbe/ProcProbe.lua`): `.planning/research/PROC-STACKS-PROBE.md`.
Which procs exist on Forever and how retail presents them is researched **inside the overlay phase**
(user decision), not at kickoff.

**Core value:** Players can see countdown timers for buffs/cooldowns that the game no longer surfaces
automatically.

**Scope rule (user, carried from v0.5.6):** nothing works differently from today except what these
requirements name.

**Meta tracker (definition used throughout):** any tracker placed from a Suggested section (Lust,
Trinket, Pot, the new potions, bag-item trackers, class-buff reminders, suggested overlays). A
tracker made from typed input is always a user tracker, never a meta tracker.

## v0.6.0 Requirements

### Proc Overlays (999.30)

- [ ] **PROC-01**: A new TBT tab, **Overlays**, sits in the CDM settings window beside TBT Cooldowns,
  Buffs and Reminders, on both clients. Its icon is the reminder bell turned upside down until the
  user's own icon replaces it (ART-01).
- [ ] **PROC-02**: The user can create a custom overlay from the Overlays tab by typing a spell/aura
  ID, as with buff trackers. It shows while the CDM has that aura up and hides when it goes,
  in and out of combat, with no Lua error and no taint. The dialog says the buff must be tracked in
  the CDM.
- [ ] **PROC-03**: An overlay draws its art around the screen centre with the geometry of Blizzard's
  `SpellActivationOverlayFrame`: the same positions (Left, Right, Left + Right mirrored, Top,
  Bottom, Top + Bottom, Center, corners), sizes and mirroring.
- [ ] **PROC-04**: For every overlay, suggested or custom, the user can set the art (a picker over the
  textures TBT ships), colour, size and position, and change them later through the same edit flow
  trackers use.
- [ ] **PROC-05**: Each overlay has a duration indicator: none, down, up, left or right. With one set,
  the art drains in that direction over the aura's real remaining time, in combat included, read
  without arithmetic on a secret value.
- [ ] **PROC-06**: Overlays follow the tab's section model like other trackers: an active section
  draws them, Not Displayed keeps them without drawing, and the delete zone removes them.
- [ ] **PROC-07**: While the CDM settings window is open, every active overlay shows a preview, so
  art, colour, size and position can be judged without a proc.
- [ ] **PROC-08**: On Forever, the Overlays tab's Suggested section lists the known class procs that
  exist on Forever for the player's class. A placed suggested overlay looks exactly like Blizzard's
  retail version of that proc (texture, position, size, colour), e.g. Mage Clearcasting and Druid
  Omen of Clarity. The proc list and each proc's presentation are researched in the phase (Forever
  spell data, Blizzard's retail source, the SpellActivationOverlay addon) and recorded in
  `.planning/research/`.
- [ ] **PROC-09**: Overlay art ships only for the procs PROC-08 lists, as BLPs taken from the
  SpellActivationOverlay addon, credited in a code comment and the research note.
  `scripts/png2blp.js` and `scripts/install.ps1` handle these source-less BLPs without a false
  warning.
- [ ] **PROC-10**: On retail, the Overlays tab works the same with no Suggested procs; custom overlays
  behave exactly as on Forever.
- [ ] **PROC-11** (optional, user 2026-11-30): an overlay can be set to hide its buff's own icon/bar
  from TBT's CDM display while the overlay is in use, so the proc shows only as art. Only where TBT
  already places the CDM's frames (Merge Mode) and only with the plain C setters Merge Mode already
  uses; the CDM must keep tracking the buff, since the overlay reads it. If it cannot be done without
  taint or Lua errors, it is dropped and recorded as such.

### Forever stack counter (999.27, reframed)

- [ ] **STACK-01**: On Forever, in Merge Mode, every CDM buff icon TBT shows carries a stack number
  drawn over Blizzard's icon, fed from the CDM's own cached aura data, in and out of combat, with no
  Lua error, no taint and nothing written to a CDM frame.
- [ ] **STACK-02**: A stacking buff shows its count (1 or more) and follows it as stacks change. A
  non-stacking buff showing "0" is acceptable for this milestone; presentation is refined at the
  user's review.
- [ ] **STACK-03**: Retail is unchanged: no TBT stack number; the CDM's own stack text stays.

### Meta tracker identity (999.33)

- [ ] **MTRK-01**: In TBT's CDM tabs, the TBT banner is drawn on the tiles of meta trackers only,
  Suggested and placed, and never on a user-created tracker or on the on-screen display. It replaces
  today's all-tiles preview.
- [ ] **MTRK-02**: Every meta tracker's tooltip opens with `TBT Meta Tracker: <name>` and one short
  line saying what it tracks (e.g. "Tracks quantity and cooldown of your best Healing Potion"),
  followed by any further info it shows today (IDs and the like). This covers Lust on retail,
  Trinket, Pot, the new potions, bag-item trackers, class-buff reminders and suggested overlays.
  Lines are short and direct.

### Reminder lead time (999.31)

- [ ] **LEAD-01**: Every reminder, user or meta, has a lead time typed like durations (`30`, `45s`,
  `2m`). Left at its default it shows 10% of the buff's duration, exactly as today.
- [ ] **LEAD-02**: A reminder enters its lead window at its configured lead time. The typed value is
  saved as typed and never rewritten from a read.
- [ ] **LEAD-03**: A meta reminder that is deleted and dragged again from Suggested starts from the
  default lead time.

### Forever potion meta-trackers (999.32)

- [ ] **FPOT-01**: On Forever, the Cooldowns tab's Suggested section offers three meta-trackers:
  Health Potion, Mana Potion and Rejuvenation Potion. Each shows the highest rank of its family in
  the bags that the player can use, with that rank's count.
- [ ] **FPOT-02**: Each shows the shared potion cooldown (every Forever potion shares one 120s
  cooldown, measured in 999.6), readable in combat.
- [ ] **FPOT-03**: With no potion of its family in the bags, the tile stays, desaturated, with a count
  of 0.
- [ ] **FPOT-04**: None of the three is offered on retail.

### Suggested reminders (999.34)

- [ ] **SUG-03**: The Reminders tab's Suggested section hides a class-buff reminder that is already
  tracked, as the item catalogue does; deleting the reminder brings its tile back.

### Art, cleanup, verification and release review

- [ ] **ART-01**: The user's own Overlays tab icon and redrawn banner art are converted and shipped
  before the milestone closes, replacing the placeholders.
- [ ] **CLEAN-04**: Cleanup per CLAUDE.md: unused code and duplication this milestone introduced, hot
  paths it touches (the overlay drain tick, the stack counter update, the CDM item walk), `stylua .`,
  and the release scripts. The temporary probe stays out of the shipped file set.
- [ ] **VER-18**: The user checks in game: overlays (suggested and custom, every position and
  indicator) and the stack counter on Forever, custom overlays on retail, the banner and tooltips,
  reminder lead times, the potion trackers and the Suggested reminders.
- [ ] **REL-03**: Release Review per PROJECT.md → Milestone Close-out: in-milestone bugs stripped,
  screenshots listed, `README.md` updated, the `## v0.6.0 — Proc Overlay and Meta Tracker
  improvements` section drafted at the top of `CHANGELOG.md`, and the user's review of both files
  closes the phase.

## Future Requirements

- Suggested procs on retail (999.30's retail half).
- Hiding the stack number on non-stacking buffs, if review asks for it (a curve cannot help:
  `LuaCurveObject:Evaluate` refuses secret values from addon code).
- 999.27's original bug: custom cooldown trackers keeping a stale charge count after a spec change.

## Out of Scope

- **Cast-driven overlays.** Overlays are CDM-driven only (user, 2026-11-30); procs are not casts.
- **Blizzard's own overlay events** as a trigger: Forever never fires `SPELL_ACTIVATION_OVERLAY_SHOW`
  for these procs (probe, 2026-11-30).
- **A stack number on retail.** Retail's CDM draws its own.
- **The banner on the on-screen display.** CDM tab tiles only (user, 2026-11-30).

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROC-01 | Phase 94 | Pending |
| PROC-02 | Phase 94 | Pending |
| PROC-03 | Phase 94 | Pending |
| PROC-06 | Phase 94 | Pending |
| PROC-10 | Phase 94 | Pending |
| PROC-04 | Phase 95 | Pending |
| PROC-05 | Phase 95 | Pending |
| PROC-07 | Phase 95 | Pending |
| PROC-11 | Phase 95 | Pending (optional) |
| PROC-08 | Phase 96 | Pending |
| PROC-09 | Phase 96 | Pending |
| STACK-01 | Phase 97 | Pending |
| STACK-02 | Phase 97 | Pending |
| STACK-03 | Phase 97 | Pending |
| FPOT-01 | Phase 98 | Pending |
| FPOT-02 | Phase 98 | Pending |
| FPOT-03 | Phase 98 | Pending |
| FPOT-04 | Phase 98 | Pending |
| LEAD-01 | Phase 99 | Pending |
| LEAD-02 | Phase 99 | Pending |
| LEAD-03 | Phase 99 | Pending |
| SUG-03 | Phase 99 | Pending |
| MTRK-01 | Phase 100 | Pending |
| MTRK-02 | Phase 100 | Pending |
| CLEAN-04 | Phase 101 | Pending |
| VER-18 | Phase 102 | Pending |
| ART-01 | Phase 103 | Pending |
| REL-03 | Phase 103 | Pending |

**Coverage:** 27/27 v0.6.0 requirements mapped, none orphaned or duplicated.
