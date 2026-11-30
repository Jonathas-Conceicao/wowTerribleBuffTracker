---
phase: 94-overlays-tab-and-custom-overlays
plan: 02
subsystem: proc-overlays
tags: [overlays, cdm, presence, secret-values, poll]
requires:
  - 94-01 (ProcOverlays.lua data API and drawing, ns.db.overlays)
provides:
  - ns:ResolveOverlayCooldownIDs (spell -> cooldownID cache, fills overlayCDMTracked)
  - ns:MarkOverlayResolveDirty (marks the cache stale; next tick re-resolves)
  - ns:IsOverlayTrackedByCDM(key) now answers from live CDM data
  - ns:RefreshOverlays extended (marks dirty, hides non-active art, starts/stops the poll)
affects: [94-03, 94-04, 95, 96]
tech-stack:
  added: []
  patterns:
    - "CDM presence from item-frame field reads only (cooldownID, auraInstanceID); secret auraInstanceID counts as present"
    - "cooldownID-keyed cache re-resolved lazily on the next tick after an event marks it dirty"
    - "Throttled 10 Hz OnUpdate set only while an overlay is in the active section"
key-files:
  created: []
  modified:
    - ProcOverlays.lua
decisions:
  - "Presence is a 10 Hz poll: the CDM writes auraInstanceID in its own UNIT_AURA handler and TBT cannot order itself after it"
  - "A cooldownID the last resolve never saw appearing in a pool marks the cache dirty (self-healing on pool change, no per-tick allocation)"
  - "When two overlays match the same CDM item, the first match wins; the other reads as not tracked on its tile"
  - "The CDM tab is refreshed after a resolve only when the tracked set changed, the Overlays category is showing, and no drag is in progress"
  - "PLAYER_ENTERING_WORLD calls ns:RefreshOverlays so the poll starts at login"
metrics:
  duration: ~25 min
  completed: 2026-11-30
  tasks: 2
  files: 1
---

# Phase 94 Plan 02: Overlay Presence Engine Summary

Overlays now follow the Cooldown Manager. An overlay in the active section shows while a CDM item frame for its spell holds an aura instance, and hides when the aura drops. The match runs through `C_CooldownViewer.GetCooldownViewerCooldownInfo` (spellID, overrideSpellID, overrideTooltipSpellID, linkedSpellIDs), so Missile Barrage 400589 matches the CDM's 400588 item. Presence comes from two field reads per item frame, `item.cooldownID` and `item.auraInstanceID`.

## What was built

- **Resolve** (`ns:ResolveOverlayCooldownIDs`): walks the four viewers' `itemFramePool:EnumerateActive()` (the walk MergeMode.lua already admits), looks up each readable cooldownID's info, and matches it against every overlay in both sections. It fills `cooldownIDToKey`, `seenCooldownIDs` and `overlayCDMTracked`. Every spell field goes through `issecretvalue()` first, and a secret never matches.
- **Dirty triggers:** PLAYER_ENTERING_WORLD (through `ns:RefreshOverlays`), COOLDOWN_VIEWER_DATA_LOADED, COOLDOWN_VIEWER_TABLE_HOTFIXED, COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED, PLAYER_SPECIALIZATION_CHANGED, TRAIT_CONFIG_UPDATED and SPELLS_CHANGED, each registered through pcall. Also EventRegistry `CooldownViewerSettings.OnDataChanged` and `.OnHide` (owner: overlayEventFrame), any `ns:RefreshOverlays()` call, and an unseen cooldownID showing up during a tick. The resolve itself always runs at the start of the next tick, never inside a handler.
- **Poll:** `PollTick` runs at 10 Hz on a TBT-owned frame. Per tick it does one wipe of `presentNow`, a numeric loop over the viewer names, `pairs` over each pool, and `pairs` over `ns.db.overlays`. It creates no tables, closures or strings. The OnUpdate is set only while an overlay is in the active section. It is also set for one extra tick when the cache is dirty and Not Displayed overlays exist, so their tile status still resolves.
- **PROC-06:** an overlay draws only when its section is `ns.OVERLAY_SECTION_KEY` and it is present. `ns:RefreshOverlays` hides the art of anything outside the active section at once.

## Verification

- Plan gates: Task 1 grep gate passed. Task 2 gate passed: `stylua .`, CRLF check, aura-read gate (`AURA-READ GATE PASS`, no allowlist change), `migrate-dryrun --selftest` (14 cases) and install.
- `git ls-files --eol ProcOverlays.lua`: `i/lf w/crlf attr/text eol=crlf`.
- Hot-path review: wow-ui-source's `CooldownViewer.lua:1648` builds `itemFramePool` with `CreateFramePool`. That makes it an `ObjectPoolMixin`, whose `EnumerateActive` is `pairs(self.activeObjects)`, so the walk allocates nothing. No dead plan-01 stub text remains ("Plan 94-02 fills..." comments were rewritten).
- Deployed as v0.5.8-13-g5ea9700-dev to every client folder.

## In-game checks for the testing phase

1. Forever, Arcane/Frost mage with Missile Barrage (overlay 400589; the CDM lists 400588) in the CDM: the overlay appears on the proc and drops when it is consumed, both in and out of combat.
2. Forever, Clearcasting (11213) tracked in the CDM: same check.
3. Retail: any CDM-tracked proc, in and out of combat.
4. An overlay whose spell is not in the CDM shows nothing, and `ns:IsOverlayTrackedByCDM(key)` is false for it.
5. Moving an overlay to Not Displayed hides it immediately, and it never draws there.
6. No Lua error and no taint report (`/console taintLog 1`) after a combat session with an overlay showing.

## Deviations from Plan

**1. [Rule 2 - Correctness] Self-healing resolve on pool change.** The plan's event list cannot see every pool change: a CDM layout pass can add an item with no data event. So the tick marks the cache dirty when a readable cooldownID it has never seen appears in a pool. This is one table lookup and allocates nothing. Commit 5ea9700.

**2. [Rule 2 - Correctness] Resolve also runs with no active overlay.** The plan stops the poll whenever no overlay is in the active section. That would leave `overlayCDMTracked` empty for a player whose overlays are all Not Displayed, and the tile warning would be wrong for them. Instead, the OnUpdate also runs while the cache is dirty and overlays exist, and clears itself after that one resolve. Commit 5ea9700.

**3. [Rule 1 - Bug avoidance] Tab refresh guarded.** The plan calls `ns:RefreshTBTSections()` after every resolve while the Overlays tab shows. That would release the tile pool on every self-healing resolve, including in the middle of a drag. It now runs only when the tracked set changed and the panel has no drag OnUpdate set. CDMTab's EndDrag refreshes the sections itself. Commit 5ea9700.

**4. First-match-wins tracked status.** When two overlays match one CDM item, only the winning overlay is marked tracked, as the plan specifies. The other overlay's tile will show the "not tracked" warning. Recorded for plan 03, which may want different tile wording for that case.

Task 2 produced no code change and so has no commit of its own.

## Known Stubs

None added. The placeholder art from 94-01 stays until Phase 96.

## Threat Flags

None. No new surface beyond the plan's threat model: field reads only on CDM item frames, no method calls, no field writes, no SetParent, and no aura API.

## Self-Check: PASSED

- ProcOverlays.lua: FOUND
- Commit 5ea9700: FOUND
