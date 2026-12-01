---
phase: 100-meta-tracker-identity
fixed_at: 2026-12-01T00:00:00Z
review_path: .planning/phases/100-meta-tracker-identity/100-REVIEW.md
iteration: 1
findings_in_scope: 5
fixed: 5
skipped: 0
status: all_fixed
---

# Phase 100: Code Review Fix Report

**Fixed at:** 2026-12-01
**Source review:** .planning/phases/100-meta-tracker-identity/100-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 5 (Critical + Warning; IN-01 and IN-02 are out of scope)
- Fixed: 5
- Skipped: 0

The hand-built meta tooltip design was kept, as locked. The header comes first, then the one-liner, then the Blizzard body, then the TBT ID lines. The reviewer suggested a setter-plus-header-rewrite alternative, and it was not adopted: it would put the one-liner after the body.

Gates after every fix: `stylua .`, `git ls-files --eol` (crlf, no CRCR), `node scripts/meta-identity-check.js` and `--selftest`, and `node scripts/aura-read-gate.js`. All pass. Deployed with `scripts/install.bat` (v0.5.8-130-g1176e04-dev) to every client folder.

## Fixed Issues

### WR-01: Uncached-item fallback is gone, and the comment claims it is shared

**Files modified:** `Display.lua`, `Core.lua`, `CDMTab.lua`
**Commit:** eabb2f7
**Status:** fixed: requires human verification (in-game, with an uncached item)
**Applied fix:**
- **Load request.** When `ShowMetaTrackerTooltip` shows an item whose name is not readable yet, it calls `C_Item.RequestLoadItemDataByID`. This happens once per item per session, the same pattern as the Phase 98 potion minLevel request. It also remembers the hovered frame.
- **Rebuild on load.** Core.lua's existing `ITEM_DATA_LOAD_RESULT` / `GET_ITEM_INFO_RECEIVED` branch now calls `ns:OnMetaTooltipItemData`. If the load succeeded and `GameTooltip:IsOwned(frame)` is still true, that function re-runs the frame's own OnEnter, so caller-added lines are rebuilt too (for example the CDM tile's "In bags" count).
- **No loop and no polling.** The request fires once per item, and the pending slot is cleared before the re-show.
- **Comment.** The false "shares the uncached fallback" comment in CDMTab.lua is corrected.

### WR-02: Meta tooltips silently lose the whole Blizzard body where `C_TooltipInfo` is absent

**Files modified:** `Display.lua`
**Commit:** 2cefc04
**Status:** fixed (conservative)
**Applied fix:**
- **Forever has the API.** Checked against BigWigsMods/WoWUI `forever-beta`: `TooltipInfoDocumentation.lua` lists both `GetItemByID` and `GetSpellByID`, so this path is a fail-safe and not the normal Forever path.
- **Return value.** `AppendBlizzardBody` now returns whether it appended anything.
- **Spell fallback.** For a spell, a failed or missing fetch falls back to `C_Spell.GetSpellDescription`. That API is listed in Forever's SpellDocumentation. The fallback is pcall'd and screened with issecretvalue.
- **Item fallback.** None exists, by design (conservative choice; the user was away). The body is omitted, and the header, one-liner and TBT lines still show. The comments now state this accurately.
- **Rejected alternative.** The reviewer's `SetItemByID` + line-1 rewrite was not used, because it would reorder the locked tooltip layout.

### WR-03: `AppendBlizzardBody` renders lines differently from Blizzard

**Files modified:** `Display.lua`
**Commit:** f3d21a7
**Status:** fixed: requires human verification (partial fidelity by design)
**Applied fix:**
- **Line flags.** Each copied line now passes its own `wrapText` (default false, as in `TooltipDataHandlerMixin:AddLineDataText`) and `leftOffset` to `AddLine` / `AddDoubleLine`. Both are screened with issecretvalue.
- **Sell price.** The SellPrice line type (`Enum.TooltipDataLineType.SellPrice`, guarded) is dropped. Without its money frame it would show as a bare label.
- **Not replicated.** The other line processors (socket textures, recolouring rules) are not replayed. Doing that would mean re-implementing TooltipDataRules, which is a design change and out of scope. This is documented in the code comment.

### WR-04: `ApplyTileBanner` sits inside the `PlaceSuggestedKeyTile` doc comment

**Files modified:** `CDMTab.lua`
**Commit:** 46323a6
**Applied fix:** `ApplyTileBanner` and its one-line comment moved above the `PlaceSuggestedKeyTile` doc block, so that block is contiguous again. No code change.

### WR-05: `meta-identity-check.js` does not prove the ordering that matters, and `funcBody` does not do what its comment says

**Files modified:** `scripts/meta-identity-check.js`
**Commit:** 1176e04
**Applied fix:**
- **R2 ordering.** After each `Acquire()`, R2 now requires `item.spellID =` before `ApplyTileBanner(item)`. The header comment is updated to match.
- **funcBody.** It now stops only at a column-0 `end`.
- **Selftest.** Two new cases: banner applied before spellID (must fail), and an indented `end` before `banner:Hide()` in CreateIconFrame (must pass). The selftest now runs 20 cases, all passing. The real repo check still passes.

---

_Fixed: 2026-12-01_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
