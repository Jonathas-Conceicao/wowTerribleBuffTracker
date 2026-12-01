---
phase: 100-meta-tracker-identity
plan: 02
subsystem: CDM tab banner and tooltip routing
tags: [meta-tracker, banner, tooltip, MTRK-01, MTRK-02]
requires: [100-01]
provides:
  - ApplyTileBanner in CDMTab.lua (banner only on meta tiles)
  - CDM tile tooltips route meta keys through ns:ShowMetaTrackerTooltip
key-files:
  modified: [CDMTab.lua, BuffEngine.lua]
decisions:
  - "Autonomous run: conservative option throughout, no questions needed"
metrics:
  tasks: 2
  completed: 2026-12-01
---

# Phase 100 Plan 02: CDM tab banner and meta tooltip routing Summary

The meta banner now shows only on meta tracker tiles in TBT's CDM tabs, set on every pooled-tile assignment and cleared in the pool reset. Every meta tile tooltip opens with the `TBT Meta Tracker:` header through the shared helper.

## Commits
- 069e090 feat(100-02): banner on meta tracker tiles only (CDMTab.lua)
- 81aef3e feat(100-02): route CDM tile tooltips for meta keys to the shared helper (CDMTab.lua, BuffEngine.lua)

## Pre-edit gates
Run against unmodified source, each failed for the right reason: no `ApplyTileBanner`, no `frame.Banner:Hide()`, no `ns:ShowMetaTrackerTooltip(self, self.spellID)` (grep exit 1), and `meta-identity-check.js` reported R2 (six Acquire sites without ApplyTileBanner), R3 (no SetShown, no hide in create/reset) and R5 (META_DESCRIPTIONS and descriptionLines still present).

## Post-edit verification
- `meta-identity-check.js` OK, `--selftest` 18 cases pass; `aura-read-gate.js`, `reminders-doc-check.js`, `migrate-dryrun.js --selftest`, `overlay-art-check.js` all pass.
- `stylua .` clean; CDMTab/BuffEngine/Core/Display `i/lf w/crlf`, no CRCRLF.
- `META_DESCRIPTIONS`/`descriptionLines` gone from all Lua; `metaKey = self.spellID` appears twice; dialog preview procs untouched.
- install.bat output read in full: 37 files, installed to retail, ptr, beta, forever, classic_era, no errors.

## Deviations from Plan
None. The ApplyTileBanner comment sits above the existing "Forever proc tiles" comment block rather than between that block and PlaceSuggestedKeyTile, to keep the existing block attached to its function. Edits to the CRLF files used a node script (LF round trip restored to CRLF) because Python is absent; `git ls-files --eol` confirmed it.

## Known Stubs
None.

## Deferred in-game checks (Phase 102, human only)
- Banner on Suggested and placed Lust (retail), Trinket, Pot, Forever potion families, a bag item, a class-buff reminder and a suggested overlay.
- No banner on user buff/cooldown/reminder/overlay tiles, including after dragging tiles around (pool reuse), and none on the on-screen display.
- Each meta tile tooltip opens with "TBT Meta Tracker: <name>", a grey line, the body, then today's lines (IDs, In bags, load reason, Not tracked by the Cooldown Manager).
- A user tile tooltip identical to before; hovering in combat raises no Lua error.
- Plan 01's deferred checks (Blizzard body present on Forever via C_TooltipInfo, no duplicated ID lines).

## Self-Check: PASSED
Commits 069e090 and 81aef3e exist; CDMTab.lua and BuffEngine.lua changes present.
