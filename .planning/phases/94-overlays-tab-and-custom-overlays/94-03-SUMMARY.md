---
phase: 94-overlays-tab-and-custom-overlays
plan: 03
subsystem: cdm-tab
tags: [overlays, cdm-tab, sections, drag-drop]
requires:
  - 94-01 (ns.OVERLAY_SECTION_KEY, ns:IsOverlayKey, ns:OverlayKeySpellID, the overlay data API)
  - 94-02 (ns:IsOverlayTrackedByCDM from live CDM data, the guarded tab refresh on a tracked-set change)
provides:
  - TBTOverlaysTab (fourth TBT tab, flipped reminder bell), category "overlays"
  - Overlays section in SECTION_DEFS / VALID_DROP_SECTIONS (no ns.CONTAINERS entry)
  - Overlay tiles in Overlays and Not Displayed, drag/drop, reorder, delete zone, right-click menu
  - Not-in-CDM tile warning (tint + tooltip line)
affects: [94-04, 95, 96]
tech-stack:
  added: []
  patterns:
    - "Every overlay branch in CDMTab.lua keys on ns:IsOverlayKey and returns before any tracker path"
    - "Overlay listing and renumber share one wiped scratch list and one file-scope comparator"
key-files:
  created: []
  modified:
    - CDMTab.xml
    - CDMTab.lua
decisions:
  - "The not-in-CDM tint is SetVertexColor(1, 0.35, 0.35), cleared in the tile pool's reset function"
  - "The untracked tooltip carries a grey second line for the first-match-wins case from 94-02"
  - "An overlay drop renumbers the target section to 1..N before applying the fractional drop order"
  - "Under a non-overlay tab the hidden Overlays section is released and left empty, so those tabs allocate exactly what they did before"
metrics:
  duration: ~30 min
  completed: 2026-11-30
  tasks: 2
  files: 2
---

# Phase 94 Plan 03: Overlays Tab Summary

The CDM settings window now has a fourth TBT tab, **TBT Overlays**, under TBT Reminders. Its icon is the reminder bell turned upside down. The tab shows Overlays, Not Displayed and Suggested, and Suggested holds only the + square on both clients. Overlay tiles come from `ns.db.overlays`. They move between Overlays and Not Displayed by drag or right-click, reorder within a section, and are removed through the delete zone or the menu. A tile whose spell has no CDM item frame is tinted red and its tooltip says "Not tracked by the Cooldown Manager — add it there".

## Tasks

| # | Task | Commit |
|---|------|--------|
| 1 | Tab button, flipped bell icon, category and sections | 682693f |
| 2 | Overlay tiles: listing, drag/drop, reorder, delete, menu, CDM warning | 6053920 |
| - | Post-commit review: no extra allocation on the other tabs | bf328b2 |

## What was built

- **CDMTab.xml:** `TBTOverlaysTab` has the same shape as TBTRemindersTab (LargeSideTabButtonTemplate, 43x55, no parentArray) and is anchored under it.
- **SetUpTBTTab** takes an optional `flipVertical`. It applies `SetTexCoord(0, 1, 1, 0)` after the initial SetTexture and again inside the SetChecked override, so the flip survives every check and uncheck. The other three tabs pass nothing.
- **Category:** `ns:SelectTBTCategory` accepts `ns.OVERLAY_SECTION_KEY`. All three SetChecked sites and `AnchorTabBelowCDMTabs` include the new tab, and `ns:InitCDMTab` shows it.
- **Sections:** `{ key = ns.OVERLAY_SECTION_KEY, title = "Overlays", category = ns.OVERLAY_SECTION_KEY }` sits after the container loop and before Not Displayed, and it is also in VALID_DROP_SECTIONS. Every SECTION_DEFS consumer was checked: UpdateScrollChildHeight, RelayoutTBTSections, BuildAllSections, RefreshTBTSections, Add/RemoveContainerSection and both menus. None of them indexes ns.CONTAINERS by a section key. The menus loop ns.CONTAINERS, which never holds "overlays". No guard was needed.
- **Suggested under Overlays:** the branch comes first in RefreshTBTSections and is empty, so the Reminders branch (`~= "buffs"`) can never fill it with class buffs.
- **Listing:** `PlaceOverlayTiles` fills Overlays and Not Displayed from `ns.db.overlays`. It runs only while the Overlays tab is active, and the trackedBuffs loop never runs under that tab. Under any other tab the Overlays section is released and left empty.
- **Tile warning:** red tint when `not ns:IsOverlayTrackedByCDM(key)`. The pool's reset function sets `Icon:SetVertexColor(1, 1, 1)`, so a recycled tile never carries the tint to a buff tile.
- **Tooltip:** the spell through `ns:ShowBuffTooltip` with `showSpellID` (name and ID). When untracked it adds the red line, then a grey wrapped line: "Or another overlay already uses its Cooldown Manager entry" (the 94-02 first-match-wins case).
- **Drag:** EndDrag hands an overlay key to `CommitOverlayDrop` before any tracker logic. A drop on the delete zone calls `ns:RemoveOverlay`. A drop on Overlays or Not Displayed calls `ns:SetOverlaySection` and renumbers through `ns:SetOverlayLayoutOrder`. Any other target cancels. The ghost icon resolves an overlay's spell icon.
- **Menu:** "Move to Overlays" or "Move to Not Displayed" (whichever is not the current section), then a divider and "Remove". There is no Edit entry yet (Phase 95). Each button acts on the key the menu was opened for.
- After any overlay change: `ns:RefreshTBTSections()` then `ns:RefreshOverlays()`. No extra buff preview-timer call is made.

## For plan 94-04

- The + square is unchanged. Under the Overlays tab, clicking it calls `ns.tbtAddDialog.OpenForAdd()`, and `ns.tbtActiveCategory == ns.OVERLAY_SECTION_KEY` at that moment. Until 94-04 lands, OpenForAdd falls through to `ctx.kind = ns.KIND.USER_BUFF` and the "Add Buff Tracker" title. 94-04 adds the overlay branch in OpenForAdd and an `overlays` entry in `ADD_TITLE_BY_CATEGORY`. That table drives the + square's hover tooltip as well as the dialog title, so the tooltip is covered too.
- `ns:SelectTBTCategory` already calls `ns:DismissTBTDialogs()` before every tab switch, so an overlay-mode dialog can never carry over into another tab.
- After `ns:AddOverlay` succeeds, `ns:RefreshTBTSections()` is enough to show the new tile, because AddOverlay already calls `ns:RefreshOverlays()`. The tile reads as untracked (tinted) until the next poll tick resolves it, and 94-02's guarded refresh then redraws the tab.
- The tile menu has no Edit for overlays, so `OpenForEdit` is never handed an overlay key from this tab.

## Deviations from Plan

1. **No settings square to hide.** The plan asked to hide the reserved settings (container dialog) square while the Overlays tab is active. That square no longer exists in CDMTab.lua: the container dialog moved to Config.lua (`ns:OpenContainerDialog`), and `ns:BuildAllSections` builds only the + square. Nothing needed hiding.
2. **Icon lookup.** The plan named `C_Spell.GetSpellTexture`. The tiles and the drag ghost use `ns:GetSpellIcon` instead, which is the buff tiles' own lookup with the question-mark fallback the plan asked for. It is already proven on both clients.
3. **GetDropLayoutOrder unchanged.** It computes the drop slot from the section's tile pool and never reads saved data, so it already works for overlay tiles without change. **[Rule 1]** The overlay drop renumbers the target section 1..N in tile order before applying the fractional drop order, while the section still holds exactly the tiles the index counted. This prevents a gap left by an earlier section move from misplacing the drop. The tracker path keeps its original logic.
4. **Helper placement (upvalue-order trap).** The overlay helpers (scratch list, comparator, CollectOverlayKeys, RenumberOverlaySection, RefreshAfterOverlayChange) are declared above CreateIconFrame, because the right-click menu inside it calls them. CommitOverlayDrop sits after GetDropLayoutOrder and before EndDrag, and PlaceOverlayTiles sits before ns:RefreshTBTSections. Every call site is below its definition.
5. **Post-commit perf (bf328b2).** As first committed, the hidden Overlays section went through the trackedBuffs loop under the other tabs, which cost one extra table per refresh. It is now released and left empty there.
6. **Untracked tooltip second line.** This is an addition: a grey line covering the first-match-wins case, as the orchestrator asked.

## Verification

- Task 1 and Task 2 gates passed. `stylua .` is clean. CDMTab.lua and CDMTab.xml are `i/lf w/crlf` with no doubled CR. `node scripts/aura-read-gate.js` passes. `node scripts/migrate-dryrun.js --selftest` passes 14 cases.
- Deployed with install.bat to every client folder. **The new XML frame (TBTOverlaysTab) needs a full client restart to be safe; /reload may not create it.**
- No Lua interpreter is available here, so stylua's parse is the only syntax check. Behaviour in game is unverified.

## In-game checks for the testing phase

1. Both clients: four TBT tabs stack under Blizzard's. The fourth has an upside-down bell that stays flipped through check and uncheck.
2. Overlays tab: the sections are Overlays, Not Displayed (with the delete zone) and Suggested (only the + square). No buff, cooldown or reminder tile appears, and no overlay tile appears under another tab.
3. Drag an overlay between Overlays and Not Displayed, reorder within each, and drop on the delete zone. Then use right-click Move and Remove.
4. An overlay for a spell absent from the CDM shows a red-tinted tile with the warning line. After that tile is recycled (switch tabs), a buff tile is not tinted.

## Known Stubs

None. The + square under Overlays opens the buff add dialog until plan 94-04 adds overlay mode. That is intentional sequencing within this phase.

## Threat Flags

None. TBTOverlaysTab follows the shipped tabs' taint pattern: no parentArray, SetChecked overridden without SetAtlas, and never added to CDM's TabButtons (T-94-07). Overlay keys reach only ns:RemoveOverlay, ns:SetOverlaySection and ns:SetOverlayLayoutOrder, never a tracker function (T-94-08).

## Self-Check: PASSED

- CDMTab.xml, CDMTab.lua: FOUND
- Commits 682693f, 6053920, bf328b2: FOUND on milestone/v0.6.0-proc-overlay-meta-trackers
