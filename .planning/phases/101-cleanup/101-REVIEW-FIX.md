---
phase: 101-cleanup
fixed_at: 2026-12-01T00:00:00Z
review_path: .planning/phases/101-cleanup/101-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 1
skipped: 1
status: partial
---

# Phase 101: Code Review Fix Report

**Fixed at:** 2026-12-01
**Source review:** .planning/phases/101-cleanup/101-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 2 (fix scope: all; both are Info)
- Fixed: 1
- Skipped: 1

## Fixed Issues

### IN-01: PlaceSuggestedKeyTile header comment no longer lists all its callers

**Files modified:** `CDMTab.lua`
**Commit:** 529691c
**Applied fix:** This is a comment-only change. The header now names the Forever potion family tiles (Cooldowns tab, Phase 98) as the third caller. It also says those tiles rely on the helper clearing grey and count first, because they set their own grey and count after it returns. The comment lines stay at the file's width (97 characters at most) and sit on their own lines, not inside an expression.
**Verification:** `stylua .` ran, and `stylua --check .` passes with no changes. `git ls-files --eol CDMTab.lua` shows `i/lf w/crlf attr/text eol=crlf`, and the file contains no `\r\r`. Deployed with `scripts/install.bat` to every client folder.

## Skipped Issues

### IN-02: The overlay section set is now duplicated as literals in CDMTab's gate

**File:** `CDMTab.lua:1250` (and `ProcOverlays.lua:1151`, `:1346`)
**Reason:** Skipped on purpose (the conservative choice). The review marks this fix as optional. Adding a shared `ns:IsOverlaySection` would put a new abstraction into a cleanup phase. The gate behaves correctly as it is, and its comment already records the coupling. The review itself lists "leave as is" as an acceptable option.
**Original issue:** `overlayTileSection = def.key == ns.OVERLAY_SECTION_KEY or def.key == "hidden"` duplicates the rule that `ns:SetOverlaySection` / `ns:AddSuggestedOverlay` enforce through `HIDDEN_SECTION`. If a third overlay section were ever allowed, its tiles would silently never draw. This does not affect behaviour today.

---

_Fixed: 2026-12-01_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
