---
phase: 96-forever-suggested-procs
plan: 01
subsystem: proc-overlays
tags: [overlay, art, forever, procs, tooling]
requires: []
provides: [ns.OVERLAY_ART file rows, PROC_ROWS, PROC_ROW_BY_SPELLID, ProcRow, SOURCELESS_BLPS]
key-files:
  created: [Media/Textures/overlay_*.blp (12)]
  modified: [ProcOverlays.lua, scripts/png2blp.js, scripts/overlay-art-check.js]
metrics:
  completed: 2026-11-30
---

# Phase 96 Plan 01: Proc overlay art and Forever proc rows Summary

12 SpellActivationOverlay BLPs ship under `Media/Textures/overlay_*`, png2blp is silent about them and
refuses to overwrite them, ns.OVERLAY_ART lists them with the SAO credit, 14 Forever-only ProcRow
rows exist as data, and overlay-art-check.js proves rows, files, proc rows and the allowlist agree.

## Commits
- 5d1daf6: 12 BLPs + png2blp SOURCELESS_BLPS allowlist (Task 1)
- aa4ef59: art rows, SAO credit, ProcRow builder and 14 rows (Task 2)
- 36bace9: overlay-art-check.js proc-row / allowlist rules, 23 selftest cases (Task 3)

## Provenance (Task 1)
Source: `https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/<name>.blp`,
branch `main`, downloaded 2026-11-30 into a fresh empty scratchpad dir; header checker kept in a
separate dir; each copy `cmp`-identical; `git check-attr binary` = set.

| File | Header | sha256 |
|---|---|---|
| arcane_missiles | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | eba9cd45e948207be7b1442ae53cc42ddba402e04155bd637217524a78e8514a |
| daybreak | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | 932cc7e1fc3fbf6e984fe4a32c5cda70851d78836f2ede76d533404e4a3fe809 |
| frozen_fingers | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | d5a86c03f434978a8143cd9c18ce5ea9bceaf6df598649260fc47afbd5eb2388 |
| genericarc_05 | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | c19d9804db9806cced74798252f9fb94e2d435eff4d4c007d56181ef15f0c7f5 |
| hot_streak | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | 86a1b5605d839e6ae20e18eea006fbbb38803385326f7b3cd0f43a24239552b4 |
| impact | 256x128 compression=2 alphaDepth=8 alphaType=7 size=44900 | 19e36e95ecc7d19cf2df1e1a54071f46a037fc3547bc1f07cc227d8fd6155a44 |
| maelstrom_weapon | 256x128 compression=2 alphaDepth=8 alphaType=7 size=44900 | 33e60ec10dec33e3ceac9854238aab63745b84819db903bee1459826a999c013 |
| natures_grace | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | 2be9a2b8ae6e11e4d6752aabe59dad822efd25791a6cb290d9b938d90370f38d |
| nightfall | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | 28e8f85a6b0402351639e4e13987fcb2bf8601b32a3463ed5a2365b4997414a1 |
| raging_blow | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | dca057f578bc0a4f44e6bf609b5ac7bd5c2a31c65d638789ebde8f60110c502b |
| serendipity | 256x128 compression=2 alphaDepth=8 alphaType=7 size=44900 | b1ace9671cd783160a84b7187cefd7b01870abb3644be9a98e77bb70f11f0529 |
| white_tiger | 128x256 compression=2 alphaDepth=8 alphaType=7 size=44900 | 0111ebdcc789a8de4d683e4c97655e8cbb73d72160d9612bb4c9408de380bde3 |

impact, maelstrom_weapon and serendipity are 256x128 (the three "Top" textures), the rest 128x256;
all DXT (compression 2). Accepted as plausible sizes per the plan.

## Deviations from Plan
- **Clearcasting matches on 11213, not 12536 (orchestrator correction).** The mage probe
  (.planning/research/PROC-STACKS-PROBE.md) proved the CDM item for Clearcasting tracks 11213. The
  row is `ProcRow("MAGE", 11213, "genericarc_05", "LeftRight", 1, 255, 255, 255)`; its comment
  names the buff 12536. The row carries one ID only: nothing in TBT would read a separate buff/info
  ID, so adding a ninth argument would be dead data. The research note's wowhead.com/forever link
  stays on 12536. The plan's "known risk" (12536 vs linkedSpellIDs) is therefore moot; Phase 102
  confirms 11213 in game. Missile Barrage keeps 400589 (matches the 400588 item through cooldown info
  per the probe).
- png2blp's warning loop was restructured (`continue` on non-BLP, then `base` reused) rather than a
  bare extra condition; same behaviour.
- Selftest has 23 cases (plan asked for at least 20): extra cases for colour 300, unknown class and a
  missing allowlist.
- Plans were executed inline by the orchestrating agent (no per-plan executor subagents), sequentially.

## Self-Check: PASSED
- 12 overlay_*.blp, BLP2 magic, cmp-identical; `node scripts/png2blp.js` prints no WARNING and
  `git status --short Media/` is empty after commit.
- `OVERLAY-ART CHECK PASS (13 rows, 12 files, 14 proc rows, 12 sourceless)`; selftest PASS (23 cases).
- aura-read-gate PASS; ProcOverlays.lua w/crlf, no CRCRLF.
