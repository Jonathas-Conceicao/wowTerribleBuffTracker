---
phase: 100-meta-tracker-identity
plan: 01
subsystem: tooltips / meta tracker classification
tags: [meta-tracker, tooltip, MTRK-01, MTRK-02]
requires: []
provides:
  - ns.META_KINDS and ns:IsMetaKey(key) (kind-based classification)
  - ns:ShowMetaTrackerTooltip (shared meta tooltip helper)
  - ns:AddSpellIDLines (ID/secrecy/Base/Override lines shared with the TOOL-01 post-call)
  - scripts/meta-identity-check.js (+ --selftest, 18 cases)
affects: [Core.lua, Display.lua, CLAUDE.md]
key-files:
  created: [scripts/meta-identity-check.js]
  modified: [Core.lua, Display.lua, CLAUDE.md]
decisions:
  - "Meta tooltips are built by hand: header, grey one-liner, Blizzard body from C_TooltipInfo (fail-safe), then TBT lines (orchestrator decision, user AFK)"
  - "Fixed keys use stable names: Lust, Trinket, Damage Potion, Health Potion, Mana Potion, Rejuvenation Potion"
metrics:
  tasks: 2
  completed: 2026-12-01
---

# Phase 100 Plan 01: Meta tracker predicate and shared meta tooltip Summary

Kind-based `ns:IsMetaKey`, one shared `ns:ShowMetaTrackerTooltip` that every on-screen meta tooltip routes through, and a static check script for the MTRK-01/02 invariants.

## Commits
- acd1b00 feat(100-01): ns:IsMetaKey kind predicate and meta-identity check (Core.lua, CLAUDE.md, scripts/meta-identity-check.js)
- d78b752 feat(100-01): shared meta tracker tooltip and ns:AddSpellIDLines (Core.lua, Display.lua)

## Pre-edit gates
Each task's verify gate was run against the unmodified source and failed for the right reason: `scripts/meta-identity-check.js` did not exist (MODULE_NOT_FOUND), and `ns:IsMetaKey`, `ns:ShowMetaTrackerTooltip`, `ns:AddSpellIDLines` and the CLAUDE.md entry were absent (grep exit 1).

## Post-edit verification
- `node scripts/meta-identity-check.js --selftest`: 18 cases pass; `--bogus` exits 2. Main mode is expected to fail on the CDMTab rules until Plan 02.
- `stylua --check .` clean; `node scripts/aura-read-gate.js` passes; Core.lua/Display.lua `i/lf w/crlf`, no CRCRLF; the new script is CRLF.
- `Base spell ID: ` / `Override spell ID: ` each appear once in Core.lua (moved, not copied) and nowhere in Display.lua; `TBT Meta Tracker: ` is one code line in Display.lua.
- Deployed with install.bat (output read in full: 37 files, installed to retail, ptr, beta, forever, classic_era).

## Decisions made
- Tooltip body (orchestrator, autonomous): header and one-liner are `SetText`/`AddLine`, then Blizzard's body from `C_TooltipInfo.GetSpellByID`/`GetItemByID` minus its name line (existence check, pcall, secret or non-string text skipped), then TBT's lines. An item meta key shows no Spell ID block (it has no spell).
- Wordings: Lust "Tracks every Heroism and Bloodlust effect"; Trinket "Tracks all current season's on-use trinkets"; Damage Potion "Tracks all current season's damage potions"; Health/Mana/Rejuvenation Potion "Tracks quantity and cooldown of your best <X> Potion". Kind lines: item "Tracks quantity and cooldown of this item", reminder "Reminds you when this class buff is missing", overlay "Shows a screen overlay while this proc is active", skill "Tracks this ability".
- The ID block shows when `opts.showSpellID`, or with opts nil when the spell resolves (mirrors today's on-screen post-call).

## Deviations from Plan
None. The Core.lua extraction was done by a throwaway script on the file in memory (CRLF restored, comments kept with their code); `git diff` confirmed a pure move.

## Known Stubs
None.

## Deferred in-game checks (Phase 102, human only)
- Hover a placed Trinket, a Forever potion family, a bag item and a class-buff reminder with "show full tooltip" on: header, grey line, Blizzard body, then ID lines, none duplicated.
- Hover a user buff, cooldown and reminder: tooltip identical to before.
- Hover a meta tooltip in combat: no Lua error from secret values.
- Check that `C_TooltipInfo` is present on Forever (body omitted silently if not).

## Self-Check: PASSED
Files and both commits exist (acd1b00, d78b752).
