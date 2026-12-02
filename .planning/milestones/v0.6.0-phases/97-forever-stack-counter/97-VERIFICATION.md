---
phase: 97-forever-stack-counter
verified: 2026-11-30T00:00:00Z
status: passed
score: 8/8 must-haves verified (code level); in-game behaviour deferred to Phase 102
overrides_applied: 0
human_verification:
  - test: "Forever, Merge Mode, stacking buff gained and lost in and out of combat"
    expected: "Number shows over Blizzard's icon and follows every gain/loss with no lag, no Lua error"
    why_human: "Whether the CDM replaces auraDataCached on a count-only change is the probe's open question; the throttled-poll fallback (research Pitfall 6) is not built"
  - test: "Readability and anchor on buff icons and on buff bar icons"
    expected: "Number readable over the art (strata/level +20), at the CDM's BOTTOMRIGHT anchor (-2,2 icon; -5,5 bar icon)"
    why_human: "Visual"
  - test: "Turn Merge Mode off"
    expected: "Every TBT number disappears"
    why_human: "Runtime toggle path"
  - test: "A buff hidden by a PROC-11 overlay"
    expected: "No number for it"
    why_human: "Runtime overlay matching"
  - test: "A buff bar set to name-only content"
    expected: "No number"
    why_human: "Visual"
  - test: "Retail, Merge Mode on and off"
    expected: "No TBT number; the CDM's own stack text unchanged"
    why_human: "Client-specific runtime"
  - test: "/console taintLog 1 during combat with stacking buffs on Forever"
    expected: "No taint attributed to TerribleBuffTracker, no Lua error"
    why_human: "Taint only observable in game"
---

# Phase 97: Forever Stack Counter Verification Report

**Phase Goal:** Forever players in Merge Mode see the stack counts Forever's CDM leaves off its buff icons
**Verified:** 2026-11-30
**Status:** human_needed (all in-game items deferred to Phase 102 Testing Pass)
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1/STACK-01: on Forever in Merge Mode every placed CDM buff icon (and buff bar icon) carries a TBT stack number | VERIFIED (code) | `PlaceItem` calls `PlaceStack(itemFrame, cell, kind, settingsByID[id], height, cellHeight)` after `ApplyMergedStyle`, gated `ns.CLIENT_IS_FOREVER == true` (MergeReanchor.lua:568-570). `PlaceStack` gives icons with `itemFrame.Applications` (buff icons) and bars with `Icon` and `barContent ~= 2` a number; cooldown icons get none. Fonts/anchors match CooldownViewer.xml (NumberFontNormal -2,2; NumberFontNormalSmall RIGHT -5,5). In-game rendering: human |
| 2 | SC2/STACK-02: number follows stacks gained and lost | VERIFIED (code) / lag: human | `UpdateStack` re-sets text when `auraDataCached` reference differs from `stackSeen`; `ns:RefreshMergedStacks` runs from the end of `ns:RefreshMergeShownSlots` (MergeMode.lua:704), which is queued on UNIT_AURA player/target (MergeMode.lua:1262). Count-only updates without a table swap are the open risk |
| 3 | SC3: TBT-owned font string fed from the CDM's cached aura data; nothing written to a CDM frame | VERIFIED | `CreateFrame("Frame", nil, cell:GetParent())` (line 158) is the only new CreateFrame; state lives in weak tables `stackFrameOf`/`stackSeen`; `f.text`/`f.kind` are fields on TBT's own frame. Gates: no `SetParent(` in code lines, no `itemFrame.X =` write, no hook added. New calls on itemFrame are C getters only (GetWidth, GetFrameStrata, GetFrameLevel) |
| 4 | SC4/STACK-03: on retail no TBT number, CDM stack text unchanged | VERIFIED (code) | Both entry points gated: PlaceItem `== true` check, `RefreshMergedStacks` first line `if ns.CLIENT_IS_FOREVER ~= true then return end`. Nothing touches `itemFrame.Applications` beyond the existing truthiness read. In-game: human |
| 5 | Number hides with no aura instance, on frame release and when Merge Mode is off | VERIFIED | `UpdateStack` hides when `auraInstanceID` is non-secret nil; `ReleaseItem` hides `stackFrameOf[itemFrame]` and clears `stackSeen` before bookkeeping clear (lines 476-479); ReleaseItem covers the Merge-Mode-off walk in `PlaceAllMergedItems`, the no-cell path and the unplaceable path |
| 6 | Counter follows Merge Mode's shown set incl. PROC-11 hidden buffs | VERIFIED (code) | PROC-11 hidden entries are not published (MergeMode.lua:666-680) -> no cell -> `PlaceItem` -> `ReleaseItem` -> stack frame hidden. `RefreshMergedStacks` walks `placedOn` only; it runs after `PlaceAllMergedItems` in the same pass |
| 7 | applications never compared, concatenated or formatted; no curve | VERIFIED | Only use: `local apps = cached.applications`; `if issecretvalue(apps) or type(apps) == "number" then f.text:SetText(apps)`. Operator gate exits 0; no Curve reference |
| 8 | No per-frame allocation / no OnUpdate | VERIFIED | No OnUpdate added; `UpdateStack` and `RefreshMergedStacks` allocate nothing; frame/font string created once per item frame (re-created only on a container move, documented deviation); `PlaceStack` runs only past PlaceItem's dirty check |

**Score:** 8/8 truths verified at code level

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `MergeReanchor.lua` | stackFrameOf/stackSeen, UpdateStack, PlaceStack above ReleaseItem, ns:RefreshMergedStacks, header | VERIFIED | Order UpdateStack < PlaceStack < ReleaseItem < PlaceItem confirmed; header mentions auraDataCached, GetFrameStrata/GetFrameLevel and the TBT-owned stack frame |
| `MergeMode.lua` | call from deferred shown-slot pass | VERIFIED | `pcall(ns.RefreshMergedStacks, ns)` once, directly after `pcall(ns.ReassertMergedSwipe, ns)` |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| MergeMode `ns:RefreshMergeShownSlots` | `ns:RefreshMergedStacks` | pcall after ReassertMergedSwipe | WIRED |
| `PlaceItem` | `PlaceStack` | Forever-gated call after ApplyMergedStyle | WIRED |
| `ReleaseItem` | `stackFrameOf[itemFrame]:Hide()` | before bookkeeping clear | WIRED |
| UNIT_AURA (player, target) | `RefreshMergeShownSlots` | `QueueMergeShownSlots` -> C_Timer.After(0) | WIRED (pre-existing) |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| stack FontString | `apps` | `itemFrame.auraDataCached.applications` (CDM's own cache, proved in combat in PROC-STACKS-PROBE.md) | Yes, per probe; live confirmation human | FLOWING (code) |

### Behavioral Spot-Checks / Gates

| Check | Result | Status |
|-------|--------|--------|
| Task 1 gates (counts 1 / 5, order, strings, header) | T1-OK | PASS |
| Task 2 gates (body, no SetParent, no apps operators, no itemFrame write, no CRCRLF, eol) | T2-OK | PASS |
| `node scripts/aura-read-gate.js` | AURA-READ GATE PASS | PASS |
| `node scripts/aura-read-gate.js --selftest` | 30 cases PASS; script unchanged since 5b47911 | PASS |
| `git ls-files --eol` both files | i/lf w/crlf attr eol=crlf | PASS |
| `stylua --check MergeReanchor.lua MergeMode.lua` | clean | PASS |

### Probe Execution

No probe scripts declared for this phase. SKIPPED.

### Requirements Coverage

| Requirement | Source Plan | Status | Evidence |
|-------------|-------------|--------|----------|
| STACK-01 | 97-01 | SATISFIED (code) / NEEDS HUMAN (in game) | Truths 1, 3, 7 |
| STACK-02 | 97-01 | SATISFIED (code) / NEEDS HUMAN (lag) | Truth 2 |
| STACK-03 | 97-01 | SATISFIED (code) / NEEDS HUMAN (in game) | Truth 4 |

No orphaned requirements: REQUIREMENTS.md maps only STACK-01..03 to Phase 97.

### Locked Decisions

D-01 icons and bar icons, CDM font/anchor: honored. D-02 Forever-only via `ns.CLIENT_IS_FOREVER`: honored at both entry points. D-03 Merge Mode only: rides on placement, release hides. D-04 TBT-owned frame, child of the TBT container: honored. D-05 SetText only: honored. D-06 show only with aura instance: honored. D-07 reference-change update from deferred pass, no OnUpdate: honored. D-08 no curve, 0/1 accepted: honored. Deferred items (hiding 0/1, charge counts) not implemented: correct.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| MergeReanchor.lua | 152-155 | Retired stack frame on container move stays allocated (hidden) | Info | Frames cannot be freed in WoW; only on a container move, rare. Documented deviation |

No TBD/FIXME/XXX or placeholder markers in the phase diff.

### Human Verification Required (deferred to Phase 102)

1. **Live stack tracking** — Forever, Merge Mode, stacking buff in and out of combat; number follows gains/losses without lag. If it lags, build the throttled 0.1 s poll (Pitfall 6).
2. **Readability and anchor** — icons and bar icons, number over the art at the CDM's anchor.
3. **Merge Mode off** — every number disappears.
4. **PROC-11 hidden buff** — no number.
5. **Name-only bar** — no number.
6. **Retail** — no TBT number; CDM's own stack text unchanged.
7. **Taint / errors** — `/console taintLog 1`, no taint or Lua error.

### Gaps Summary

No code gaps. All plan gates, aura-read gate and formatting checks pass when run independently; every hard rule holds in the diff (5b47911..HEAD). What remains is in-game behaviour, deferred to Phase 102. The main runtime risk is item 1: if the CDM mutates `applications` in place without swapping `auraDataCached`, the reference compare would skip the update.

---

_Verified: 2026-11-30_
_Verifier: Claude (gsd-verifier)_

## Resolution (Phase 102, 2026-12-01)

The deferred in-game checks were run by the user in the Phase 102 testing pass. Results, changes made during testing and the items that ship untested are in `phases/102-testing-pass/102-VERIFICATION.md`.
