# Phase 101: Cleanup - Research

**Researched:** 2026-12-01
**Scope:** `git diff a2cbd42..HEAD -- '*.lua' '*.xml' '*.toc' scripts .pkgmeta` (Phases 94-100)
**Rule set:** CLAUDE.md cleanup mandate (milestone-introduced only) + PROJECT.md "No refactors during
cleanup phases" (pre-existing code is never refactored) + orchestrator rule: no behaviour change
except dead code / duplication removal / hot-path waste. The user is AFK, so every open choice took
the most conservative option.

## 1. Carried review items

| Source | Item | Decision | Reason |
|---|---|---|---|
| 98 IN-03 (carried a) | Item-load and level events registered on retail | **Not moved. Stale comment fixed** | Since Phase 100, `ITEM_DATA_LOAD_RESULT`/`GET_ITEM_INFO_RECEIVED` also feed `ns:OnMetaTooltipItemData` (Display.lua) on **both** clients, so they must stay registered on retail. The level events fire once per level; gating them needs Core.lua to read Providers.lua state at file load (Core loads first), which is load-order coupling for no measurable gain. The Core.lua comment above the four registrations still says each branch is "a no-op on retail", which Phase 100 made false; it is rewritten (comment only). |
| 98 IN-04 (carried a) | Family Suggested tile loop copies `PlaceSuggestedKeyTile` | **Fix** | The loop (CDMTab.lua, `for _, familyKey in ipairs(ns.POTION_FAMILY_KEYS)`) is Phase 98 code re-implementing the pre-existing `PlaceSuggestedKeyTile` line for line. Calling the helper and then setting grey and count is the same result: a family key is `metaItem:pot*`, so `ns:OverlayKeySpellID` is nil and `ns:GetSpellIcon(nil)` returns 134400, the loop's own fallback. The helper is called, not changed. |
| 98 IN-04 (carried a) | Third copy of the guarded `GetItemCooldown` block (`ns:SeedPotionFamilyTracker`) | **Not fixed** | The other two copies (`ns:SeedItemTracker`, `ns:RefreshTrackedItemCooldowns`, commit c30084a) predate the milestone and differ in their failure rule. A shared helper means refactoring them (forbidden). Calling `ns:SeedItemTracker` instead is a behaviour change (it registers a use-spell and writes a count). |
| 99 IN-04 (carried b) | `duration.update` and `leadTime.update` repeat the suggestion bookkeeping | **Not fixed** | Blame shows `duration.update` is pre-milestone (9aa91d7, ADD-05). Unifying means refactoring it. The two copies also differ on purpose: duration drops text over 6 letters, leadTime raises `SetMaxLetters`. The shared part is four lines. |
| 100 IN-01 (carried c) | `WaitForMetaItemData` never re-arms the pending refresh on a re-hover | **Not fixed** | It is a behaviour change (statement reorder) rather than dead code, duplication or hot-path waste. It is rare and the next hover corrects it. It is left for the Phase 102 testing pass to observe. |
| 97 IN-01 (carried d) | A stack frame retired on a container change is never reused | **Not fixed** | The review shows the branch cannot be reached today (each item frame's viewer maps 1:1 to one container), so it leaks nothing. Reuse would need `SetParent`, which CLAUDE.md's MergeReanchor.lua description rules out. Removing the guard would leave a number on a wrong or hidden container if containers ever share a viewer. It stays as a defensive guard. |
| 94 IN-06 | `ns:IsOverlayArtShown` has no reader ("Phase 95 hook") | **Fix: remove** | Still zero readers in `*.lua`, `*.xml`, `tools/`, `scripts/` after Phases 95-100. |
| 94 IN-06 | `ns.OVERLAY_POSITIONS` had no reader | **No-op** | It is now read by CDMTab.lua's position dropdown. |
| 94 IN-06 | `PlaceOverlayTiles` runs for every container section under the Overlays tab | **Fix** | `ns:SetOverlaySection` only accepts `ns.OVERLAY_SECTION_KEY` or `"hidden"`, so every other section collects zero keys. Each pointless call still does a `pairs` pass over `ns.db.overlays` and a `table.sort`. Gating on those two section keys changes no output. |
| 95 IN-03 | Overlay colour validity duplicated in CDMTab.lua | **Fix** | `ValidOverlayColor` (CDMTab.lua) repeats the `ValidUnit` test inside `ns:OverlayColor` (ProcOverlays.lua). Both are Phase 95 code. The plan exposes one `ns:IsValidOverlayColor(c)` and uses it from both places. Both versions reject non-numbers and NaN in the same way. The `OverlayArtDefaultColor` half was already folded into `ns:OverlayDefaultColor`. The Clamp01 validator in `APPEARANCE_FIELDS.color` has different semantics (it clamps) and stays. |
| 94 IN-04 / 96 WR-01 residual | Overlay match winner depends on `pairs` order | Not fixed | Behaviour change. 96 WR-01 already blocks new duplicate pairs. |
| 95 IN-01, 02, 04, 05, 07, 08 | Preview/proc sound, texcoords, picker owner, Save-while-picker, secret refresh, secret 0 expiry | Not fixed | Behaviour changes or in-game checks. They belong to Phase 102. |
| 95 IN-06 | migrate-dryrun caseO reads the pre-migration map | Not fixed | A selftest-only assertion strength issue, not dead or duplicated code. |
| 96 IN-01, IN-02 | Meta overlay colour vs art; Clearcasting row keys on the talent | Not fixed | Behaviour or data choices. |
| 97 IN-02, IN-03, IN-04 | Layering fallbacks; one raise aborts the stack walk; raise leaves an active number | Not fixed | Behaviour/robustness changes, not cleanup. IN-03 was a plan-gate deferral. |
| 98 IN-01, IN-05 | Shared twin use-spell; event-order double decrement | Not fixed | Phase 102 in-game checks (98-REVIEW-FIX). |
| 98 IN-02 (iter 2) | Sticky level hint | Not fixed | Behaviour change, low impact. |
| 99 IN-01, 02, 03, 05, 06 | Lead default fixed at first Save; long lead not surfaced; float compare; chat format; dangling comment | Not fixed | Locked decision (IN-01), or behaviour/cosmetic. IN-06 is a comment wrap with no code effect. |

## 2. Unused code sweep

Every `local function`, `local X =`, `function ns:X` and `ns.X =` added in the milestone diff (339
symbols) was counted across `*.lua` + `*.xml`. One symbol has a single reference (its definition):
`ns:IsOverlayArtShown` (ProcOverlays.lua ~line 802). Every two-reference symbol was inspected; each
is a definition plus a real use. No other dead code was found.

## 3. Hot paths

| Path | Finding | Decision |
|---|---|---|
| `PollTick` (ProcOverlays.lua, 10 Hz) | `EnumerateActive` is `pairs`, and edges use wiped module tables. No allocation, no string building | No-op |
| `DrainTick` real path (25 Hz) | The range is dirty-checked through `rangeByKey[key] ~= cached`; only `SetValue(now)` runs per tick | No-op |
| `DrainTick` preview path (25 Hz while previewing) | Calls `shade:SetMinMaxValues(0, PREVIEW_LOOP)` every tick for a constant range | **Fix**: dirty-check through a `PREVIEW_RANGE` sentinel stored in `rangeByKey[key]`. Every range reset (`ApplyShade` via `ShowOverlayArt`, the presence edges, `RemoveOverlay`) already sets `rangeByKey[key] = nil`, and the real path's `~= cached` test treats the sentinel as "changed", so a real proc always re-applies its range. |
| `UpdateStack` / `ns:RefreshMergedStacks` (MergeReanchor.lua) | Reference compare on `auraDataCached`; `pcall(itemFrame.IsShown, itemFrame)` with no closure | No-op |
| `PlaceStack` | Runs only past PlaceItem's dirty check | No-op |
| Potion re-pick (`PickPotionFamily`, `ns:RefreshPotionFamilies`) | Event-driven, allocation-free, memoised | No-op |

## 4. Release scripts (run 2026-12-01, read-only)

- `TerribleBuffTracker.toc` load list includes `ProcOverlays.lua`; no `tools/` entry.
- `scripts/install.ps1` derives files from the TOC load list and ships every file under
  `Media/Textures` (the 12 `overlay_*.blp` included).
- `.pkgmeta` ignores `scripts`, `docs`, `tools`, `Media/Source`, `*.png`, `.planning`, `.github`.
- `node scripts/png2blp.js` regenerated every BLP; `git status --short Media/` was empty afterwards.
- `aura-read-gate.js` PASS (+ `--selftest` 30 cases); `meta-identity-check.js` OK (+ `--selftest`
  20 cases); `migrate-dryrun.js` exit 0 with no argument (+ `--selftest` 16 cases);
  `overlay-art-check.js` PASS (+ `--selftest` 23 cases); `reminders-doc-check.js` PASS (+
  `--selftest` 50 cases). The working tree was clean afterwards.
- Line endings before the phase: `ProcOverlays.lua`, `CDMTab.lua`, `Core.lua` are
  `i/lf w/crlf attr/text eol=crlf`.
