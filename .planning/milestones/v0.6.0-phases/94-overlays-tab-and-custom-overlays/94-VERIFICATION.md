---
phase: 94-overlays-tab-and-custom-overlays
verified: 2026-11-30T00:00:00Z
status: passed
score: 5/5 must-haves verified (code level); in-game behaviour pending human verification
overrides_applied: 0
deferred:
  - truth: "The user can place an overlay at Left, Right, Left + Right, Top, Bottom, Top + Bottom, Center or a corner from the UI"
    addressed_in: "Phase 95"
    evidence: "PROC-04 (Phase 95): 'the user can set the art ..., colour, size and position, and change them later'. Phase 94 ships the full geometry table; records default to Top until the Phase 95 editor writes entry.position/scale."
human_verification:
  - test: "Open the CDM settings window on Forever and on retail"
    expected: "Four TBT tabs in order Cooldowns, Buffs, Reminders, Overlays; the Overlays icon is the reminder bell upside down (also after selecting/deselecting the tab); under Overlays, Suggested shows only the + square"
    why_human: "Visual layout of side tabs and texcoord flip cannot be checked without the client"
  - test: "Click + under the Overlays tab, type a spell ID of a buff tracked in the CDM (e.g. Missile Barrage 400589 on Forever), Add"
    expected: "Dialog titled 'Add Overlay' shows only Spell ID box, preview and the Cooldown Manager note; no Advanced side tab; a tile appears in the Overlays section; reopening + on another tab restores the Advanced tab and normal fields"
    why_human: "Dialog layout and field visibility are runtime UI"
  - test: "Trigger the aura out of combat and in combat, on both clients"
    expected: "Placeholder art fades in at the Top position above screen centre with UI_POWER_AURA_GENERIC sound, pulses, fades out within ~0.1 s after the CDM drops the aura; no Lua error, no taint report (/console taintLog 1)"
    why_human: "Presence depends on live CDM item frames and secret auraInstanceID values in combat"
  - test: "Add an overlay for a spell not in the CDM"
    expected: "Tile tinted red; tooltip says 'Not tracked by the Cooldown Manager — add it there'; tint clears after adding the spell to the CDM (OnDataChanged)"
    why_human: "Depends on CDM data events and tooltip rendering"
  - test: "Drag an overlay tile to Not Displayed, back to Overlays, reorder within a section, drop on the delete zone; repeat via right-click menu"
    expected: "Not Displayed keeps the tile and stops drawing; Overlays draws again; delete removes it (gone after /reload); no overlay tile ever appears under the Cooldowns/Buffs/Reminders tabs and no tracker tile appears under Overlays"
    why_human: "Drag-and-drop and SavedVariables persistence need the client"
  - test: "Set spellActivationOverlayOpacity (Options > Combat > Spell Alert Opacity) and compare with a Blizzard proc; temporarily edit a record's position in SavedVariables to LeftRight / TopBottom / TopLeft"
    expected: "TBT art honours the opacity; positions, sizes and the mirrored second half match Blizzard's SpellActivationOverlayFrame"
    why_human: "Visual placement against Blizzard's frame; the UI position picker is Phase 95"
---

# Phase 94: Overlays Tab and Custom Overlays Verification Report

**Phase Goal:** A player on either client can turn any aura the CDM tracks into a screen overlay, drawn where Blizzard draws proc art
**Verified:** 2026-11-30
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | CDM settings window shows an Overlays tab beside TBT Cooldowns/Buffs/Reminders on both clients, upside-down bell icon; retail Suggested empty | VERIFIED (code) | `CDMTab.xml` TBTOverlaysTab anchored under TBTRemindersTab; `CDMTab.lua` `SetUpTBTTab(TBTOverlaysTab, "TBT Overlays", "overlays", TabIcon("icon_reminder"), true)` applies `SetTexCoord(0,1,1,0)` at setup and in the SetChecked override; re-anchored in AnchorTabBelowCDMTabs, shown in InitCDMTab, checked in SelectTBTCategory/ShowTBTPanel/HideTBTPanel. Suggested branch for `overlays` is first and places no tiles on either client (+ square only; settings square no longer exists). No client branch. |
| 2 | Typed ID in the add dialog (with CDM note) creates a custom overlay that shows while the CDM has the aura and hides when it drops, no error/taint | VERIFIED (code), in-game pending | OpenForAdd maps category `overlays` to `ns.KIND.USER_OVERLAY` (user kind only); `overlayNote` field reads "The buff must be tracked in Blizzard's Cooldown Manager..."; all tracker-only fields hidden via NotOverlayField / kind checks; confirm calls `ns:AddOverlay(values.spellID)` storing the typed number unchanged under `userOverlay:<id>` in `ns.db.overlays`. ProcOverlays.lua presence: walks `viewer.itemFramePool:EnumerateActive()` of the four viewers, reads only `item.cooldownID` and `item.auraInstanceID`, matches via `C_CooldownViewer.GetCooldownViewerCooldownInfo` (spellID/overrideSpellID/overrideTooltipSpellID/linkedSpellIDs) with `issecretvalue` before every compare; present = `issecretvalue(instance) or instance ~= nil`; `auraSpellID` never referenced. 10 Hz poll, no per-tick allocation (pool EnumerateActive is `pairs`), cache re-resolved lazily on CDM events/OnDataChanged/unknown cooldownID. |
| 3 | Overlay at each position lands at Blizzard's SpellActivationOverlayFrame position, size and mirroring | VERIFIED (code) | `SIMPLE`/`COMPLEX`/`H_FLIPPED`/`V_FLIPPED` in ProcOverlays.lua compared line-by-line with `git show live:Interface/AddOns/Blizzard_FrameXML/SpellActivationOverlay.lua`: longSide 204.8, shortSide 102.4, centre frame 204.8 square at UIParent CENTER, every anchor/offset and texcoord flip identical; size multiplied by scale. Uses Blizzard's SpellActivationOverlayTemplate (fade in/pulse/fade out) with a TBT parent providing ReleaseOverlay; UI_POWER_AURA_GENERIC on first show. Position picker deferred to Phase 95 (records default to Top). |
| 4 | Active section draws; Not Displayed keeps but does not draw; delete zone removes | VERIFIED (code) | PollTick draws only `entry.section == ns.OVERLAY_SECTION_KEY`; `ns:SetOverlaySection` accepts only `overlays`/`hidden` and hides art on hide; `CommitOverlayDrop` handles `delete` via `ns:RemoveOverlay` (hides art, nils record); EndDrag routes overlay keys before any tracker path; right-click menu offers Move to Overlays / Move to Not Displayed / Remove; Overlays section hidden under other tabs so tracker drags cannot hit it. |
| 5 | Custom overlays behave the same on retail as on Forever | VERIFIED (code) | No `CLIENT_IS_FOREVER`/build check in ProcOverlays.lua or the overlay paths of CDMTab.lua; capability checks only (template presence, pcall'd event registration). |

**Score:** 5/5 truths verified at code level

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | User-facing position/scale selection for overlays | Phase 95 | PROC-04: user sets art, colour, size and position |

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `ProcOverlays.lua` | Data API, geometry, drawing, presence | VERIFIED | 651 lines, loaded by TOC, called from CDMTab.lua (AddOverlay, RemoveOverlay, SetOverlaySection, SetOverlayLayoutOrder, IsOverlayTrackedByCDM, RefreshOverlays) |
| `CDMTab.xml` | TBTOverlaysTab | VERIFIED | LargeSideTabButtonTemplate, no parentArray |
| `CDMTab.lua` | Tab, section, tiles, drag, menu, add-dialog overlay mode | VERIFIED | See truths 1, 2, 4 |
| `Core.lua` | `ns.KIND.USER_OVERLAY`, `ns.OVERLAY_SECTION_KEY`, `ns.db.overlays` seed | VERIFIED | Idempotent seed in ADDON_LOADED, no schema bump; USER_OVERLAY kept out of SpellKeySpellID/REMINDER_KINDS/BUFF_LIKE_KINDS |
| `TerribleBuffTracker.toc` | ProcOverlays.lua in load list | VERIFIED | After ReminderClick.lua, before CDMTab.xml; Core.lua loads first so `ns.OVERLAY_SECTION_KEY` exists for CDMTab.lua's load-time tables |
| `scripts/migrate-dryrun.js` | overlays seed modelled | VERIFIED | Case "overlays: seeded when absent, untouched when present" |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| Add dialog confirm | `ns:AddOverlay` | ctx.kind == USER_OVERLAY branch | WIRED |
| `ns.db.overlays` | Overlay tiles | `PlaceOverlayTiles` / `CollectOverlayKeys` in RefreshTBTSections | WIRED |
| Tile drag / menu | `ns:SetOverlaySection` / `ns:RemoveOverlay` | CommitOverlayDrop, context menu | WIRED |
| CDM item frames | Overlay art | PollTick -> `cooldownIDToKey` -> `ns:ShowOverlayArt`/`HideOverlayArt` | WIRED |
| Overlay changes | Poll start/stop | `ns:RefreshOverlays` -> UpdatePoll; PLAYER_ENTERING_WORLD at login | WIRED |
| Resolve result | Tile warning | `ns:IsOverlayTrackedByCDM`, refresh on change | WIRED |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| Overlay tiles | `ns.db.overlays` | AddOverlay from typed ID | Yes | FLOWING |
| Overlay art | `presentNow` | CDM item frames' auraInstanceID | Yes (runtime) | FLOWING (in-game confirmation pending) |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Aura reads only in allowlisted readers | `node scripts/aura-read-gate.js` | AURA-READ GATE PASS, exit 0 | PASS |
| Gate fixtures | `node scripts/aura-read-gate.js --selftest` | exit 0 | PASS |
| SavedVariables defaults incl. overlays | `node scripts/migrate-dryrun.js --selftest` | SELFTEST PASS (14 cases), exit 0 | PASS |
| Formatting | `stylua --check .` | exit 0 | PASS |
| Reminder docs parity | `node scripts/reminders-doc-check.js` | exit 0 | PASS |
| Line endings | `git ls-files --eol` on CDMTab.lua/.xml, Core.lua, ProcOverlays.lua, TOC | i/lf w/crlf attr eol=crlf | PASS |

### Probe Execution

Not applicable: no probe declared by the phase; `tools/TBTProbe/ProcProbe.lua` is an in-game reference, not a shell probe.

### Requirements Coverage

| Requirement | Source Plan | Status | Evidence |
|-------------|-------------|--------|----------|
| PROC-01 | 94-03 | SATISFIED (code) | Truth 1 |
| PROC-02 | 94-01/02/04 | SATISFIED (code), in-game pending | Truth 2 |
| PROC-03 | 94-01 | SATISFIED (code) | Truth 3 |
| PROC-06 | 94-03 | SATISFIED (code) | Truth 4 |
| PROC-10 | 94-02/03 | SATISFIED (code) | Truth 5 |

No orphaned requirements: REQUIREMENTS.md maps exactly PROC-01/02/03/06/10 to Phase 94.

### Locked-Decision Checks (94-CONTEXT)

- CDM frames: field reads only (`item.cooldownID`, `item.auraInstanceID`, `viewer.itemFramePool`); no SetParent, no field write, no mixin call on a CDM frame. Only method call is the admitted pool `EnumerateActive`. Pass.
- `issecretvalue()` precedes every compare (cooldownID, spell fields, linkedSpellIDs, CVar value, CVAR_UPDATE name). Pass.
- Typed input is always USER kind. Pass.
- Positioned from TBT config, never Edit Mode; anchored at UIParent CENTER. Pass.
- Blizzard animation and sound via SpellActivationOverlayTemplate, ReleaseOverlay provided. Pass.
- File-local upvalue order: every local in ProcOverlays.lua and the new CDMTab.lua locals (overlayKeyScratch, OverlayLayoutOrderLess, CollectOverlayKeys, RenumberOverlaySection, RefreshAfterOverlayChange, CommitOverlayDrop, PlaceOverlayTiles, NotOverlayField) is declared above every caller; UpdatePoll is below PollTick but PollTick never calls it. Pass.
- No README/CHANGELOG edits in the phase range. Pass.

### Anti-Patterns Found

None. No TBD/FIXME/XXX/TODO/HACK added in d5f35fb..HEAD. Placeholder art (translucent gold block) is the user-approved stand-in until Phase 96.

### Human Verification Required

1. **Tab placement and icon** — Open the CDM settings window on both clients. Expect four TBT tabs ending in TBT Overlays with an upside-down bell, and Suggested holding only the + square under Overlays.
2. **Add dialog overlay mode** — + under Overlays, type a CDM-tracked aura ID. Expect "Add Overlay", Spell ID + preview + CDM note only, no Advanced tab; other tabs' dialogs unchanged afterwards.
3. **Show/hide with the aura, in and out of combat, both clients** — Expect fade in with sound at Top, pulse, fade out on drop; no Lua error, no taint.
4. **Untracked warning** — Overlay for a spell not in the CDM shows red tint and tooltip line; clears once added to the CDM.
5. **Section model** — Drag/menu to Not Displayed, back, reorder, delete zone; persistence across /reload; no cross-tab tile leakage.
6. **Geometry and opacity vs Blizzard** — Compare against a Blizzard proc; positions via SavedVariables until the Phase 95 picker.

### Gaps Summary

No code gaps found. Every success criterion is implemented and wired; the remaining uncertainty is in-game behaviour (live CDM presence with secret values in combat, taint, visual placement), which only a human session can confirm. User-facing position choice is deferred to Phase 95 by design.

---

_Verified: 2026-11-30_
_Verifier: Claude (gsd-verifier)_

## Resolution (Phase 102, 2026-12-01)

The deferred in-game checks were run by the user in the Phase 102 testing pass. Results, changes made during testing and the items that ship untested are in `phases/102-testing-pass/102-VERIFICATION.md`.
