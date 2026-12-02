---
phase: 101-cleanup
plan: 01
subsystem: cleanup
tags: [cleanup, hot-path, dead-code, duplication, release-scripts]
requires: []
provides:
  - "ns:IsValidOverlayColor (one colour validity rule for ns:OverlayColor and the CDMTab Colour prefill)"
  - "PREVIEW_RANGE dirty check in DrainTick's preview branch"
  - "Potion family Suggested tiles placed through PlaceSuggestedKeyTile"
  - "PlaceOverlayTiles gated to the Overlays and Not Displayed sections"
affects: [ProcOverlays.lua, CDMTab.lua, Core.lua]
tech-stack:
  added: []
  patterns: ["sentinel table in a dirty-check map for a constant range"]
key-files:
  created: []
  modified: [ProcOverlays.lua, CDMTab.lua, Core.lua]
decisions:
  - "Phase 98 IN-03: potion/item event registrations stay put on retail; only the stale Core.lua comment was rewritten"
  - "Phase 98 IN-04: family tile loop unified onto PlaceSuggestedKeyTile; the third guarded GetItemCooldown copy is left (its siblings predate the milestone)"
  - "Phase 99 IN-04, Phase 100 IN-01, Phase 97 IN-01: not fixed (pre-milestone code, behaviour change, or defensive guard)"
requirements: [CLEAN-04]
metrics:
  duration: "~15 min"
  completed: 2026-12-01
  tasks: 3
  files: 3
---

# Phase 101 Plan 01: Milestone v0.6.0 Cleanup Summary

The milestone's one dead overlay helper is gone. The overlay colour check and the potion family tile placement now go through one shared function each. The preview drain sets its constant range once per show instead of 25 times a second, and PlaceOverlayTiles skips sections that can never hold an overlay. A Core.lua comment that Phase 100 made false is corrected. No behaviour change.

## Tasks

| # | Task | Commit | Files |
|---|------|--------|-------|
| 1 | Remove ns:IsOverlayArtShown, add ns:IsValidOverlayColor (used by ns:OverlayColor and the CDMTab Colour prefill, ValidOverlayColor deleted), PREVIEW_RANGE dirty check in DrainTick's preview branch | 3a4590e | ProcOverlays.lua, CDMTab.lua |
| 2 | Potion family Suggested loop calls PlaceSuggestedKeyTile and then sets grey/count; PlaceOverlayTiles gated on `overlayTileSection`; Core.lua event comment rewritten | 4f485c1 | CDMTab.lua, Core.lua |
| 3 | Check-only: stylua, line endings, node checks, Media regeneration, release-script review, deploy | (none, no source change) | - |

## Verification

- Task 1 gate: PASS. Task 2 gate: PASS. Task 3 gate: PASS.
- `stylua .` and `stylua --check .`: clean, no diff.
- `git ls-files --eol`: ProcOverlays.lua, CDMTab.lua and Core.lua all `i/lf w/crlf attr/text eol=crlf`. No `-text`, no binary numstat, and no `\r\r` in any of the three files.
- aura-read-gate.js PASS (+ selftest 30 cases); meta-identity-check.js OK (+ selftest 20); migrate-dryrun.js exit 0 (+ selftest 16); overlay-art-check.js PASS (+ selftest 23); reminders-doc-check.js PASS (+ selftest 50).
- `node scripts/png2blp.js`: `git status --short Media/` empty afterwards. No `git checkout -- Media/` was needed.
- Sentinel safety check: `ApplyShade` (the only other `SetMinMaxValues` caller on the shade) is called only from ShowOverlayArt, which clears `rangeByKey[key]` right after. PollTick's presence edges and RemoveOverlay clear it too. The real-presence path compares against an aura table, which never equals the sentinel.
- Icon equivalence for family tiles: `ns:OverlayKeySpellID` returns nil for a metaItem key, and `ns:GetSpellIcon(nil)` returns 134400, the old loop's own fallback.

## Release-script review

- `TerribleBuffTracker.toc` loads ProcOverlays.lua (line 22). No `tools/` entry.
- `scripts/install.ps1` derives its file set from the TOC load list and ships every file under `Media/Textures`, including the 12 `overlay_*.blp`.
- `.pkgmeta` still ignores `scripts`, `docs`, `tools`, `Media/Source`, `*.png`, `.planning`, `.github`. `tools/TBTProbe/` is in neither the TOC nor the package.

## Deploy

`powershell -NoProfile -Command "& .\scripts\install.bat"` deployed 37 files with no error or warning. Version: `v0.5.8-142-g4f485c1-dev`. Targets: `_retail_`, `_ptr_`, `_beta_`, `_forever_`, `_classic_era_` (each `Interface\AddOns\TerribleBuffTracker`).

## Carried review items

| Item | Decision |
|------|----------|
| 98 IN-03 potion/item events on retail | Not moved. The item events also feed the Phase 100 meta tooltip on both clients. Only the comment was fixed. |
| 98 IN-04 duplicated Suggested tile loop | Unified (Task 2). The third guarded GetItemCooldown copy was not fixed, because its siblings predate the milestone. |
| 99 IN-04 repeated Suggested-duration code | Not fixed. `duration.update` predates the milestone. |
| 100 IN-01 WaitForMetaItemData re-hover | Not fixed. It is a behaviour change. Left for Phase 102 testing. |
| 97 IN-01 stack frame retired on a container move | Not fixed. The branch is unreachable today, and reuse would need SetParent. Kept as a defensive guard. |
| 94 IN-06 ns:IsOverlayArtShown, PlaceOverlayTiles per section | Fixed (Tasks 1 and 2). |
| 95 IN-03 duplicated colour validity | Fixed (Task 1). |
| Stack counter, CDM item walk, potion re-pick hot paths | Already allocation-free and dirty-checked. No-op. |

## Post-commit performance and cleanup review

I re-read both diffs. Nothing is allocated per tick: `PREVIEW_RANGE` is one module-level table, and `previewApply` / `overlayTileSection` are locals. PREVIEW_RANGE (around line 511) is declared above DrainTick, and ns:IsValidOverlayColor is reached through `ns`, so the upvalue-order trap does not apply. PlaceSuggestedKeyTile (CDMTab.lua line 1146) is above its new caller and was not edited. No pre-milestone function body changed. No CDM frame gets a mixin call, a field write or a SetParent.

## Deviations from Plan

**1. [Cosmetic] Re-wrapped the runtime-tables comment in ProcOverlays.lua.** Adding the PREVIEW_RANGE text moved the `shadeFailed` description onto its own line, so that line was joined with its continuation to keep the paragraph tidy. Comment only.

**2. [Note, not a code deviation] Edge case of the PlaceOverlayTiles gate.** The output differs only for a SavedVariables overlay record hand-edited to a section other than `overlays`/`hidden`, which no TBT code path can write: ns:AddOverlay and ns:SetOverlaySection both reject any other value. Before, such a record drew a tile in that section under the Overlays tab. Now it draws none. I accepted this, as the research did.

Apart from these, the plan was executed as written.

## Known Stubs

None.

## Self-Check: PASSED

- FOUND: ProcOverlays.lua, CDMTab.lua, Core.lua modified as described
- FOUND: 3a4590e, 4f485c1 in git log
