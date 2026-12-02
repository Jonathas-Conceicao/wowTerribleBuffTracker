---
phase: 94-overlays-tab-and-custom-overlays
plan: 04
subsystem: cdm-tab
tags: [overlays, add-dialog, cdm-tab]
requires:
  - 94-01 (ns.KIND.USER_OVERLAY, ns:AddOverlay, ns.OVERLAY_SECTION_KEY, ns:IsOverlayKey)
  - 94-03 (TBT Overlays tab, its + square, ns:RefreshTBTSections overlay listing)
provides:
  - Overlay mode of TBT's add dialog ("Add Overlay"), the creation path for user overlays (PROC-02)
affects: [95, 96]
tech-stack:
  added: []
  patterns:
    - "A non-tracker kind hides tracker fields through one visible() hook (NotOverlayField), never by hand-built widgets"
key-files:
  created: []
  modified:
    - CDMTab.lua
decisions:
  - "Duplicate overlay refused live in the Spell ID field's validate (overlay namespace only), with ns:AddOverlay as the second check; ns:FindTrackerConflict is never asked for an overlay, since it would test the cooldown slot"
  - "The secrecy badge is hidden for an overlay: the Cooldown Manager reads the aura, not TBT"
  - "The CDM note is a display-only TRACKER_FIELDS entry (overlayNote) placed after duration, so the load-bearing spellPreview/spellID/secrecyBadge/duration order is untouched"
metrics:
  duration: ~25 min
  completed: 2026-12-01
  tasks: 2
  files: 1
---

# Phase 94 Plan 04: Overlay Add Dialog Summary

Under the TBT Overlays tab, the + square now opens TBT's own add dialog titled **Add Overlay** (the + square's hover tooltip says the same). The dialog shows only the Spell ID box, its icon/name preview, and the line "The buff must be tracked in Blizzard's Cooldown Manager. The overlay shows while the Cooldown Manager has the aura up." Add calls `ns:AddOverlay` with the number exactly as typed, so typed input always creates a `userOverlay:<id>` record in the Overlays section, and then refreshes the tab.

## Tasks

| # | Task | Commit |
|---|------|--------|
| 1 | Overlay mode of the add dialog | 247d3e0 |
| 2 | Format, EOL, gates, deploy, phase review | no code change (gates only) |

## What was built (CDMTab.lua)

- **OpenForAdd:** a branch before the buff fallback: `ns.tbtActiveCategory == ns.OVERLAY_SECTION_KEY` gives `ctx.kind = ns.KIND.USER_OVERLAY`. `ADD_TITLE_BY_CATEGORY[ns.OVERLAY_SECTION_KEY] = "Add Overlay"`. The Advanced side tab is hidden for this kind and shown for every other kind, set on every open because the dialog is one pooled frame. OpenForEdit shows it again too.
- **Field set, through the field contract:** `NotOverlayField` (declared above TRACKER_FIELDS) is the visible() hook of duration, coverAllRanks (Forever) and load. auraID and endOnCast got `and ctx.kind ~= ns.KIND.USER_OVERLAY` in their existing hooks, and secrecyBadge returns false for an overlay. keepOnAuraLoss, alternatives, castID and the three buff fields were already hidden by their own kind tests. A hidden field is not read, so only `spellID` reaches `values`.
- **overlayNote:** a display-only entry (no entryKey, no editBox), GameFontHighlightSmall, 228 wide with a fixed 52 px height, left/top justified and wrapped, visible only for an overlay. It sits after duration, so the load-bearing order is unchanged.
- **Validation:** for an overlay the Spell ID field checks only `ns.db.overlays[ns:TrackerKey(USER_OVERLAY, id)]` and shows "Already an overlay for this spell". An empty or zero box disables Add as before, and "Spell ID is too large" still applies.
- **Confirm:** an `add` with `USER_OVERLAY` runs `ns:AddOverlay(values.spellID)`. On failure it calls ShowError(reason) and the dialog stays open. On success it calls `ns:RefreshTBTSections()` and hides the dialog. It never calls `ns:AddTrackedBuff` or `ns:StartAllPreviewTimers`.
- **OpenForEdit:** returns at once for an overlay key.
- Buff, cooldown, reminder and bag-item add and edit behave as before. Every new hook returns the same answer as before for those kinds.

## Deviations from Plan

1. **[Rule 1] Conflict check.** For a non-reminder, non-buff kind, `ns:FindTrackerConflict` falls through to the user-cooldown slot. Reached with USER_OVERLAY, it would have refused an overlay for any spell already tracked as a cooldown, with "Already tracked as a cooldown". The Spell ID validate now branches on the overlay kind before that call and checks the overlay namespace only. BuffEngine.lua is unchanged.
2. **Secrecy badge hidden for overlays.** The plan listed fields to hide but did not name the badge. Its warning is about TBT reading the aura, and an overlay's presence comes from the CDM item frame, so the badge would mislead. Its comment, "never branches on the tracker kind", was updated.
3. **General side tab kept visible** alone (the plan said to hide every tab other than General). Hiding it as well would have been a further change, so it stays.

## Verification

- Task 1 gate passed, and it failed before the change: CDMTab.lua had no `ns:AddOverlay(` call before.
- Task 2 gate passed in full. `stylua .` is clean. CDMTab.lua, ProcOverlays.lua and Core.lua are CRLF with no doubled CR, and `git ls-files --eol CDMTab.lua` reads `i/lf w/crlf`. AURA-READ GATE PASS. migrate-dryrun selftest passed 14 cases. CHANGELOG.md and README.md are untouched.
- Deployed with install.bat (v0.5.8-19-g247d3e0-dev) to retail, ptr, beta, forever and classic_era.
- No Lua interpreter is available here, so stylua's parse is the only syntax check. Behaviour in game is unverified.

## Phase-wide review (CDMTab.lua, ProcOverlays.lua, Core.lua)

- **Hot paths:** ProcOverlays' PollTick runs at 10 Hz and only while an overlay sits in the active section. It allocates nothing: module-level tables are wiped, `pool:EnumerateActive()` is the pool's own iterator, and the comparator is at file scope. `ResolveOverlayCooldownIDs` gets one info table per cooldownID, but only after something marks it dirty. `ns:RefreshTBTSections` under the Overlays tab reuses one wiped scratch list and one file-scope comparator. Under the other tabs the overlay section is released and left empty (bf328b2). The right-click menu closures are built per right-click only, like the existing tracker menu.
- **Upvalue order:** ProcOverlays' locals (overlayCDMTracked, shownKeys, parentFrame, TrackedSetChanged, UpdatePoll, HIDDEN_SECTION, MAX_SPELL_ID) are all declared above their callers. Every cross-file function is on ns. In CDMTab.lua the overlay helpers sit above CreateIconFrame, CommitOverlayDrop above EndDrag and PlaceOverlayTiles above ns:RefreshTBTSections. This plan's NotOverlayField sits above TRACKER_FIELDS. The note's width is a literal 228 rather than ADD_DIALOG_WIDTH, which is declared below TRACKER_FIELDS and would be nil there.
- **CDM frames:** the only accesses are the `viewer.itemFramePool` field read, the pool iterator (the walk MergeMode.lua admits), and the `item.cooldownID` / `item.auraInstanceID` field reads, each passed through `issecretvalue()` before any compare. Nothing calls a method on a CDM frame, writes a field on one or reparents into one. The overlay art parent, the poll frame and the event frame are TBT-owned. `ns.tbtPanel` is TBT's own panel (CDMTab.lua).
- **Dead code:** `ns:IsOverlayArtShown` and `ns.OVERLAY_POSITIONS` have no reader yet. 94-01 provides both deliberately for Phase 95 (preview and position picker), so they stay. If either is still unread when the milestone cleanup phase runs, that phase should flag it.
- **Issues found:** none beyond deviation 1 above, which is fixed in 247d3e0.

## In-game checklist for the testing phase

Do a **full client restart** first: TBTOverlaysTab is a new XML frame and ProcOverlays.lua is a new TOC entry, and /reload re-reads neither.

1. **SC1, tab (both clients):** four TBT tabs stack under Blizzard's. The fourth shows the reminder bell upside down, and it stays flipped through check and uncheck. The Overlays tab shows Overlays, Not Displayed (with the delete zone) and Suggested. On retail, and on Forever until Phase 96, Suggested holds only the + square.
2. **SC2, create (both clients):** hovering + under Overlays shows "Add Overlay". Clicking it opens "Add Overlay" with only the Spell ID box, the preview and the Cooldown Manager note: no Duration, no Cover all ranks (Forever), no secrecy badge, and no Advanced side tab. Add is disabled while the box is empty. Typing an existing overlay's ID shows "Already an overlay for this spell". Afterwards, + under Buffs, Cooldowns and Reminders still opens their usual dialogs with every field and the Advanced tab, and right-click Edit on a buff still works.
3. **SC2/SC3, presence:** on Forever, add **400589** (Missile Barrage; the CDM lists talent 400588 and the match goes through linkedSpellIDs). On retail, add a proc the CDM tracks. The overlay shows (fade in, pulse, sound) while the aura is up and fades out when it goes, in and out of combat. No Lua error and no taint (`/console taintLog 1`, check after combat).
4. **SC3, positions:** while logged out, set `position` on the overlay's record in `TerribleBuffTrackerDB.overlays["userOverlay:<id>"]` (WTF SavedVariables) to each of the 12 keys: Center, Left, Right, Top, Bottom, TopLeft, TopRight, LeftOutside, RightOutside, LeftRight, TopBottom, LeftRightOutside. Each should land where Blizzard's SpellActivationOverlayFrame puts that position. Right, RightOutside and Bottom are mirrored. The position picker is Phase 95's.
5. **SC4, section model:** an overlay moved to Not Displayed (by drag or right-click) stays saved and never draws. Moving it back draws it again on the next proc. A drop on the delete zone, or right-click Remove, deletes it.
6. **SC5, not in CDM:** add a spell the CDM does not track. Its tile is red-tinted and the tooltip says "Not tracked by the Cooldown Manager — add it there". After a tab switch recycles that tile, no buff tile is tinted.

## Known Stubs

None. Placeholder art (a translucent gold block) is intentional until Phase 96 (94-CONTEXT).

## Threat Flags

None. T-94-09: the key is minted by `ns:TrackerKey` in both CDMTab.lua (the duplicate lookup) and ns:AddOverlay, never concatenated, and ns:AddOverlay rejects non-numeric, non-positive, too-large and non-integer IDs. T-94-10: typed input maps only to `ns.KIND.USER_OVERLAY`, and nothing promotes it.

## Self-Check: PASSED

- CDMTab.lua: FOUND
- Commit 247d3e0: FOUND on milestone/v0.6.0-proc-overlay-meta-trackers
