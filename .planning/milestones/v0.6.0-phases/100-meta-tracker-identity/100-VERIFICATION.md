---
phase: 100-meta-tracker-identity
verified: 2026-12-01T00:00:00Z
status: passed
score: 4/4 roadmap criteria verified statically (in-game confirmation deferred)
overrides_applied: 0
human_verification:
  - test: "CDM tabs: open Suggested and placed sections on retail and Forever"
    expected: "Banner on Lust/Trinket/Pot/potion/bag-item/class-buff/overlay meta tiles only; none on user tiles; none left after a pooled tile is reused for a user tracker"
    why_human: "Visual rendering and frame pooling behaviour"
  - test: "On-screen bars, icons and reminder click overlays"
    expected: "No banner anywhere on the on-screen display"
    why_human: "Visual"
  - test: "Hover every meta kind (Lust retail, Trinket, Pot, Health/Mana/Rejuv, bag item, class-buff reminder, suggested overlay) in the CDM tab and on screen"
    expected: "White 'TBT Meta Tracker: <name>', one grey line, Blizzard body, then ID/secrecy/duration lines with no duplicated ID line"
    why_human: "Needs the live client's tooltip data; item cache and secret values"
  - test: "Hover user tiles and the Add/Edit dialog previews"
    expected: "Tooltip identical to before the phase"
    why_human: "Regression check needs the live client"
  - test: "Hover a meta tracker in combat"
    expected: "No Lua error from secret values"
    why_human: "Needs combat secrecy"
---

# Phase 100: Meta Tracker Identity Verification Report

**Phase Goal:** A player can tell TBT's meta trackers from their own at a glance, and every meta tracker says what it tracks.
**Status:** human_needed (all static checks pass; in-game checks deferred to Phase 102)
**Re-verification:** No, initial verification

## Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Banner on meta tiles only in CDM tabs, all-tiles preview gone | VERIFIED (static) | CDMTab.lua: banner created hidden (`banner:Hide()`), `ApplyTileBanner` = `item.Banner:SetShown(ns:IsMetaKey(item.spellID))`, called after each of the six `itemPool:Acquire()` sites; pool reset calls `frame.Banner:Hide()` |
| 2 | On-screen display shows no banner | VERIFIED | `tbt_icon_banner` and `.Banner` appear only in CDMTab.lua; Display.lua has neither |
| 3 | Every meta tooltip opens with `TBT Meta Tracker: <name>` + one line, then today's info | VERIFIED (static) | Display.lua `ns:ShowMetaTrackerTooltip` (header string appears once); META_TRACKER_TEXT for the six fixed keys, META_KIND_LINE by kind for the rest; routed from `ns:ShowBuffTooltip` top via `opts.metaKey or proc.key`; CDM tab OnEnter passes `metaKey` or calls the helper directly for item keys; on-screen bar, icon and ReminderClick go through ShowBuffTooltip with `proc.key` set (Display.lua 1731, 2067, 1616) |
| 4 | User tracker tooltip unchanged | VERIFIED (static) | Non-meta keys and dialog previews (no key) fall through to the original code; `META_DESCRIPTIONS` and `extraLines` removal only affect meta tiles |

## Requirements Coverage

| Requirement | Plans | Status | Evidence |
|-------------|-------|--------|----------|
| MTRK-01 | 100-01, 100-02 | SATISFIED statically | Truths 1, 2 |
| MTRK-02 | 100-01, 100-02 | SATISFIED statically | Truth 3 |

Both IDs are in REQUIREMENTS.md (lines 72, 75, table 162-163) and in both PLAN frontmatters. No orphaned requirements. The REQUIREMENTS.md checkboxes are still unticked (Pending), which is a bookkeeping step.

## Specific Checks

| Check | Result |
|-------|--------|
| Meta by kind, no key list | PASS: `ns.META_KINDS` set of four kinds and `ns:IsMetaKey` via `ns:KeyKind`; user kinds are never members. The key-keyed tables are labels only. |
| issecretvalue before compare/concat | PASS: every `proc.*`, item name and tooltip line is screened in Display.lua; `ns:AddSpellIDLines` keeps the original guards, moved verbatim |
| No duplicated ID lines | PASS: the Core.lua post-call now calls `ns:AddSpellIDLines`; the meta helper calls it once, and only where the Blizzard post-call is not run |
| Cross-file functions on ns | PASS: `ns:IsMetaKey`, `ns:AddSpellIDLines`, `ns:ShowMetaTrackerTooltip`. `ApplyTileBanner` is file-local but defined before every use (CDMTab only) |
| `node scripts/meta-identity-check.js` | PASS ("OK") |
| `--selftest` | PASS (18 cases) |
| `scripts/aura-read-gate.js` and `--selftest` | PASS (1 read in 1 allowlisted reader; 30 cases) |
| `stylua --check .` | PASS (exit 0) |
| `git ls-files --eol` on touched files | PASS: the five Lua files are `attr/text eol=crlf`, w/crlf. `CLAUDE.md` and `scripts/meta-identity-check.js` are `text=auto`, i/lf w/crlf, no mixed endings |

## Anti-Patterns

| File | Line | Pattern | Severity |
|------|------|---------|----------|
| CDMTab.lua | 1135-1141 | `ApplyTileBanner` was inserted in the middle of the "One tile per Suggested key..." comment block, so that comment now sits above the wrong function (the banner helper) and its tail is split off | Info (comment only) |
| CDMTab.lua | 321 | Comment line over 100 characters (stylua passes) | Info |

No TBD/FIXME/XXX markers were added.

## Gaps

None blocking. The comment split above is cosmetic and could be tidied in the cleanup phase.

## Deferred (human, Phase 102)

See `human_verification` in the frontmatter: banner placement in CDM tabs on retail and Forever, no banner on screen, tooltips for each meta kind, user tooltips unchanged, and in-combat safety.

_Verifier: Claude (gsd-verifier)_

## Resolution (Phase 102, 2026-12-01)

The deferred in-game checks were run by the user in the Phase 102 testing pass. Results, changes made during testing and the items that ship untested are in `phases/102-testing-pass/102-VERIFICATION.md`.
