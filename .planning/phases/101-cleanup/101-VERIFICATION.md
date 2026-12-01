---
phase: 101-cleanup
verified: 2026-12-01T12:00:00Z
status: passed
score: 5/5 must-haves verified
overrides_applied: 0
deferred:
  - truth: "In-game behaviour is unchanged (preview drain loop, potion Suggested tiles, Overlays tab tiles, overlay colours)"
    addressed_in: "Phase 102"
    evidence: "Phase 102 SC1: 'suggested and custom overlays at every position and with every duration indicator, their preview'; SC3: 'the three potion trackers and the Suggested reminders behave as their requirements say'"
---

# Phase 101: Cleanup Verification Report

**Phase Goal:** The milestone's own code is clean, its hot paths are lean and the release scripts still work
**Verified:** 2026-12-01
**Status:** passed
**Re-verification:** No, initial verification

Evidence base: `git diff febb789..HEAD` (code commits 3a4590e, 4f485c1; f666f2e is SUMMARY only), read directly; every plan gate and check re-run by the verifier.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | No unused code or duplication the milestone introduced remains; pre-existing code is not refactored (SC1) | VERIFIED | `ns:IsOverlayArtShown` deleted; zero references remain in `*.lua`/`*.xml` (tools included). `ValidOverlayColor` deleted from CDMTab.lua; its one caller (CDMTab.lua:2575) and `ns:OverlayColor` (ProcOverlays.lua:281) both use `ns:IsValidOverlayColor` (ProcOverlays.lua:258, declared below `ValidUnit`). The potion family loop (CDMTab.lua:1268) now calls `PlaceSuggestedKeyTile`; that helper (CDMTab.lua:1146) is unchanged in the diff. Independent sweep of all 417 symbols added since a2cbd42: every zero/one-reference symbol lives in `tools/TBTProbe/ProcProbe.lua` (the probe), none in shipped files. Diff touches only Phase 94-100 code, plus one comment in Core.lua. |
| 2 | Overlay drain tick, stack counter update and CDM item walk allocate nothing per frame and do no redundant work (SC2) | VERIFIED | DrainTick's preview branch now calls `SetMinMaxValues(0, PREVIEW_LOOP)` only when `rangeByKey[key] ~= PREVIEW_RANGE`. `PREVIEW_RANGE` is one module-level table, declared at ProcOverlays.lua:511, above DrainTick. Sentinel safety: the only other shade `SetMinMaxValues` is in `ApplyShade`, called only from `ns:ShowOverlayArt` (line 748), which clears `rangeByKey[key]` at line 777. Presence edges (1078, 1090) and RemoveOverlay (1331) also clear it. The real path tests `rangeByKey[key] ~= cached` (line 651), so a real proc after a preview still applies its range. The real path, UpdateStack/RefreshMergedStacks/PlaceStack and PollTick are unchanged; research confirms they were already dirty-checked and allocation-free. |
| 3 | `stylua .` leaves no diff, line endings intact, release scripts checked (SC3) | VERIFIED | `stylua --check .` exit 0. `git ls-files --eol`: CDMTab.lua, Core.lua and ProcOverlays.lua are all `i/lf w/crlf attr/text eol=crlf`. numstat shows no binary marker, and no `\r\r` appears in any of the three files. All node checks and selftests pass (table below). `png2blp.js` exit 0, and `git status --short` is empty afterwards (Media/ and the whole tree). install.ps1 derives its file set from the TOC and ships Media\Textures. release.bat still has its branch guard. |
| 4 | `tools/TBTProbe/` in neither the TOC load list nor the packaged file set (SC4) | VERIFIED | `grep -i tools TerribleBuffTracker.toc` finds nothing (exit 1). `.pkgmeta` ignore list contains `- tools`. `tools/TBTProbe` still exists in the repo, as CONTEXT allows. |
| 5 | No behaviour change beyond what SUMMARY records | VERIFIED (static) | Colour check: the old and new rules are equivalent (table, numeric, 0..1; NaN fails both). Family tiles: family keys are `ns.META_KEY.POT_*`, so `ns:OverlayKeySpellID` returns nil and `ns:GetSpellIcon(nil)` returns 134400, identical to the old fallback. The helper's Desaturated(false)/Hide are then overwritten. `item:Show()` now runs before the count is set, which is the same final frame state. PlaceOverlayTiles gate: `ns:AddOverlay` (ProcOverlays.lua:1296) and `ns:SetOverlaySection` (1346) accept only `overlays`/`hidden`, so the only edge case is a hand-edited SavedVariables record, which SUMMARY Deviation 2 records. Core.lua change is comment-only. In-game confirmation is deferred to Phase 102. |

**Score:** 5/5 truths verified

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | In-game check that the preview drain, potion Suggested tiles, Overlays tab tiles and colours behave as before | Phase 102 | SC1 (overlays, every indicator, their preview) and SC3 (potion trackers, Suggested) |

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `ProcOverlays.lua` | `ns:IsValidOverlayColor`, PREVIEW_RANGE dirty check, IsOverlayArtShown removed | VERIFIED | Lines 258, 511, 680-692; deletion confirmed |
| `CDMTab.lua` | Family tiles via PlaceSuggestedKeyTile; PlaceOverlayTiles gated | VERIFIED | Lines 1250-1252, 1268 |
| `Core.lua` | Accurate event-registration comment | VERIFIED | Lines 2035-2041 name Phase 100 / `ns:OnMetaTooltipItemData`; "no-op on retail" gone; TryRegisterEvent calls untouched |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| CDMTab.lua Colour prefill | `ns:IsValidOverlayColor` | `if ns:IsValidOverlayColor(saved) then` | WIRED (ProcOverlays.lua loads before CDMTab; call runs at dialog time) |
| DrainTick preview branch | `PREVIEW_RANGE` sentinel | `rangeByKey[key] = PREVIEW_RANGE` + `previewApply` guard | WIRED |

### Behavioral Spot-Checks / Probe Execution

| Check | Result | Status |
|-------|--------|--------|
| Plan Task 1 gate | `T1 PASS` | PASS |
| Plan Task 2 gate (awk window non-empty, 13 lines) | `T2 PASS` | PASS |
| `stylua --check .` | exit 0 | PASS |
| `aura-read-gate.js` / `--selftest` | PASS (1 read in 1 reader) / 30 cases | PASS |
| `meta-identity-check.js` / `--selftest` | OK / 20 cases | PASS |
| `migrate-dryrun.js` / `--selftest` | exit 0 / 16 cases | PASS |
| `overlay-art-check.js` / `--selftest` | PASS (13 rows, 12 files) / 23 cases | PASS |
| `reminders-doc-check.js` / `--selftest` | PASS (144 Forever, 15 retail IDs) / 50 cases | PASS |
| `png2blp.js` then `git status --short Media/` | exit 0, empty | PASS |

No `scripts/*/tests/probe-*.sh` exist; `tools/TBTProbe` is an in-game addon probe, not a runnable probe. The deploy (install.bat) was not re-run by the verifier, because it writes outside the repo.

### Requirements Coverage

| Requirement | Source Plan | Status | Evidence |
|-------------|------------|--------|----------|
| CLEAN-04 | 101-01 | SATISFIED | Truths 1-4 |

No orphaned requirements: REQUIREMENTS.md maps only CLEAN-04 to Phase 101.

### Anti-Patterns Found

None. The diff has no TBD/FIXME/XXX/TODO markers, no comment inside an expression, no per-tick allocation, and no mixin call, field write or SetParent on any CDM frame. The diff touches no CDM item frame at all.

### Human Verification Required

None for this phase. The in-game behaviour check is owned by Phase 102 (see Deferred Items).

### Gaps Summary

No gaps. All four ROADMAP success criteria and the plan's no-behaviour-change truth hold in the code. The only behavioural delta is the unreachable hand-edited-SavedVariables edge case, which the SUMMARY already records.

---

_Verified: 2026-12-01_
_Verifier: Claude (gsd-verifier)_
