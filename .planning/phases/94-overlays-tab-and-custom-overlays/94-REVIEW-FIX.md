---
phase: 94-overlays-tab-and-custom-overlays
fixed_at: 2026-12-01T00:20:20Z
review_path: .planning/phases/94-overlays-tab-and-custom-overlays/94-REVIEW.md
iteration: 1
findings_in_scope: 9
fixed: 7
skipped: 2
status: partial
---

# Phase 94: Code Review Fix Report

**Fixed at:** 2026-12-01T00:20:20Z
**Source review:** .planning/phases/94-overlays-tab-and-custom-overlays/94-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 9 (WR-01..03 and IN-01..06; scope set by the orchestrator)
- Fixed: 7
- Skipped: 2 (IN-04, IN-06, deferred by the orchestrator's instruction)

Checks after the fixes: `stylua .` (no changes), `git ls-files --eol` on ProcOverlays.lua and
CDMTab.lua (i/lf w/crlf), `node scripts/aura-read-gate.js` PASS, `node scripts/migrate-dryrun.js
--selftest` PASS (14 cases). None of this was run in game. WR-02, IN-01 and IN-02 change presence
and refresh logic and need in-game verification on both clients.

## Fixed Issues

### WR-01: Cooldown info is indexed without the codebase's `canaccesstable` guard

**Files modified:** `ProcOverlays.lua`
**Commit:** 7ad92cb
**Applied fix:** The resolve accepts a `GetCooldownViewerCooldownInfo` result only through
`ns:CanReadTable(info)`, as MergeMode.lua does. `InfoMatches` reads `linkedSpellIDs` only when it
is not secret and `ns:CanReadTable` passes. Every spell field is still checked with
`issecretvalue()` before the compare.

### WR-02: A resolve in combat can destroy a good mapping and never heal

**Files modified:** `ProcOverlays.lua`
**Commit:** 9055f25
**Status:** fixed: requires human verification (logic change)
**Applied fix:** Two changes.
- In combat (`InCombatLockdown()`), a resolve keeps a non-empty mapping and returns with
  `resolveDirty` still set. `PLAYER_REGEN_ENABLED` (newly registered) calls
  `ns:MarkOverlayResolveDirty()` when a resolve is pending. An empty mapping has nothing to lose,
  so a login or reload in combat still resolves at once.
- If a resolve leaves a cooldownID unmatched while its info table was unreadable, or a spell field
  or `linkedSpellIDs` was secret, it sets `resolveRetry`. While the poll runs, that is retried once
  a second out of combat, and again at combat end.

The steady-state tick allocates nothing; the retry only adds two number/boolean checks.
Remaining risk: if a CDM entry with no matching overlay keeps a secret field outside combat, the
retry resolves once a second (one info table per cooldownID) for as long as that lasts.

### WR-03: The opacity CVar makes overlays invisible when a retail player turned Blizzard's alerts off

**Files modified:** `ProcOverlays.lua`
**Commit:** 4c23770
**Applied fix:** This was decided for the user: TBT overlays are user-created, so a
`spellActivationOverlayOpacity` of 0 now draws at full opacity. A non-zero value in (0, 1] is
still followed. The comment explains why: retail's slider uses 0 to mean "off", and honouring it
would hide the art while the proc sound still plays.

### IN-01: Removed CDM entries leave a stale "tracked" tile until the next dirty event

**Files modified:** `ProcOverlays.lua`
**Commit:** a3583e1
**Status:** fixed: requires human verification
**Applied fix:** This is the reviewer's second option, chosen because it is small and local. The
`CooldownViewerSettings.OnShow` EventRegistry callback (owner `overlayEventFrame`) marks the
resolve dirty, so the Overlays tab starts from the CDM's current entries whenever the window
opens. The count-based detection in the presence walk was not added. It would assume the pools
never release an item while its aura is down, and that has not been verified.

### IN-02: A tile refresh skipped mid-drag is lost when the drop is cancelled

**Files modified:** `ProcOverlays.lua`
**Commit:** 10e716a
**Status:** fixed: requires human verification
**Applied fix:** The new file-local `RefreshOverlayTiles()` refreshes only when the Overlays tab is
on screen. While a drag owns the panel's OnUpdate, it sets `tileRefreshPending`, and the poll
retries it every tick until the drag ends. The poll keeps running while a refresh is pending, and
`UpdatePoll` counts the flag. A tab that is not on screen clears the flag, because the panel's
OnShow and the tab switch already refresh the sections.

### IN-03: The comment "Never the buff preview timers" is false

**Files modified:** `CDMTab.lua`, `ProcOverlays.lua`
**Commit:** d14983d
**Applied fix:** Both comments now say that `ns:RefreshTBTSections` restarts every buff preview
timer while the CDM window is open, and that this is cosmetic only. No code changed.

### IN-05: The untracked tooltip always shows the "another overlay" line

**Files modified:** `ProcOverlays.lua`, `CDMTab.lua`
**Commit:** d4d89f3
**Applied fix:** The resolve now evaluates every overlay against each CDM item. An overlay that
matches an item another overlay claimed first goes into `overlayCDMShadowed` (wiped with the rest
of the cache, cleared on remove). `ns:IsOverlayShadowedInCDM(key)` exposes it, and the tile
tooltip adds the grey "Or another overlay already uses its Cooldown Manager entry" line only when
that returns true. The second half of the finding is not addressed: the aura-secrecy line that
`ns:ShowBuffTooltip` can add for overlays was outside the requested scope.

## Skipped Issues

### IN-04: First-match-wins depends on `pairs` order

**File:** `ProcOverlays.lua:374-380`
**Reason:** Deferred by the orchestrator's instruction (left for a later pass or the milestone
cleanup phase).
**Original issue:** When two overlays match one CDM item, the winner is whichever
`pairs(overlays)` yields first, so the drawn overlay and the warned tile can swap after an add or
remove.

### IN-06: Wasted work and unread code

**File:** `CDMTab.lua:1157-1164`; `ProcOverlays.lua:32-45, 268-270`
**Reason:** Deferred by the orchestrator's instruction. `ns.OVERLAY_POSITIONS` and
`ns:IsOverlayArtShown` are Phase 95 hooks; the milestone cleanup phase should check them together
with the `PlaceOverlayTiles` gating.
**Original issue:** Hidden container sections run `PlaceOverlayTiles` under the Overlays tab for
zero tiles, and two Phase 95 hooks have no reader yet.

---

_Fixed: 2026-12-01T00:20:20Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
