---
phase: 96-forever-suggested-procs
verified: 2026-11-30
status: passed
score: 4/4 roadmap success criteria verified in code (6/6 incl. PROC-08, PROC-09); in-game behaviour pending
overrides_applied: 0
human_verification:
  - test: "Forever mage: open CDM settings > TBT > Overlays tab, look at Suggested"
    expected: "After the + and settings squares: Clearcasting, Missile Barrage, Fingers of Frost, Hot Streak tiles with the spells' icons; no other class's procs"
    why_human: "Needs the Forever client (UnitClass, spell resolution, tile render)"
  - test: "Drag Clearcasting onto Overlays (and separately right-click > Add to Overlays); trigger or preview the proc"
    expected: "Art is genericarc_05, Left + Right (Right mirrored), white, at retail size (scale 1); the tile leaves Suggested"
    why_human: "Visual match with Blizzard's retail overlay"
  - test: "Right-click the placed Clearcasting > Edit"
    expected: "Title 'Edit Overlay'; Art = Generic Arc, Position = Left + Right, Scale = 1, colour swatch white, Indicator None; Save with nothing touched writes nothing"
    why_human: "Dialog render and prefill"
  - test: "Change colour, Save; reopen Edit, press Reset, Save"
    expected: "Colour change shows on the overlay; after Reset it returns to white (the proc row default), not the placeholder gold"
    why_human: "Runtime dialog and draw"
  - test: "Remove the placed Clearcasting (menu Remove or delete zone), then place it again from Suggested"
    expected: "Tile returns to Suggested on Remove; re-placed overlay shows the retail defaults again, not the earlier edits"
    why_human: "Runtime SavedVariables and render"
  - test: "Confirm the Clearcasting row's 11213 match in game"
    expected: "Placed Clearcasting overlay shows when Clearcasting procs and hides when it ends (tile not flagged 'Not tracked by the Cooldown Manager')"
    why_human: "CDM item matching needs the live client"
  - test: "Retail: Overlays tab Suggested section"
    expected: "Only the + square (and settings square); no proc tiles; typed Spell ID still creates a custom overlay"
    why_human: "Retail client render"
  - test: "Other classes on Forever (druid Omen of Clarity / Nature's Grace, hunter, paladin, priest, rogue, shaman, warlock)"
    expected: "Each lists only its own procs; placed ones draw with the row's art/position/scale/colour"
    why_human: "Needs those classes in game; rows are '(unverified in game)' by design"
---

# Phase 96: Forever Suggested Procs Verification Report

**Phase Goal:** A Forever player can place their class's known procs from Suggested and see each one exactly as retail shows it
**Verified:** 2026-11-30
**Status:** human_needed (no code gaps; all remaining items need the game, deferred to Phase 102 testing)
**Re-verification:** No, initial verification

## Goal Achievement

### Observable Truths (ROADMAP success criteria)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Research note in `.planning/research/` lists per-class Forever procs with retail presentation, from Forever spell data, Blizzard retail source, SAO | VERIFIED | `.planning/research/FOREVER-PROCS.md`: sources section (SAO `classes/*.lua`, `live:Interface/AddOns/Blizzard_FrameXML/SpellActivationOverlay.lua`, wowhead.com/forever links), Geometry section, per-class tables (texture, position, scale, colour, variants, status), Excluded, binding Decisions. SAO credit present. |
| 2 | On Forever, Suggested lists the player's class procs only; a placed one matches retail look; takes the same art/colour/size/position/indicator edits | VERIFIED (code) / human for visual | `ProcOverlays.lua` `ns:ProcSuggestionKeys()` (Forever gate, `UnitClass` token with `issecretvalue` guard, class filter, spell-resolves filter, placed filter). `CDMTab.lua` `RefreshTBTSections` Suggested/Overlays branch places tiles via `PlaceSuggestedKeyTile`. Drag: `BeginDrag` sets `isFromSuggested`, `EndDrag` routes to `CommitSuggestedOverlayDrop` (Overlays/Not Displayed only, else cancel). Right-click: "Add to Overlays" calls `ns:AddSuggestedOverlay`. Look: accessors `OverlayArt/Position/Scale/Color(entry, key)` fall back to the ProcRow via `ProcRowForKey`; `ShowOverlayArt` passes `key`. Edits: all dialog predicates use `ns:IsOverlayKind(ctx.kind)`, `OpenForEdit` sets `ctx.kind = ns:KeyKind(key)`, prefill passes `ctx.editingKey`, swatch uses `ns:OverlayDefaultColor`. 14 rows match the binding Decisions (Clearcasting on 11213 is the accepted correction). |
| 3 | Shipped overlay art is exactly the BLPs those procs need, from SAO, credited in code comment and research note, in the art picker | VERIFIED | 12 `Media/Textures/overlay_*.blp`, each `BLP2` header and byte-identical to SAO `main/textures/<name>.blp` (fetched and `cmp`'d, 12/12 IDENTICAL). Every one is used by a ProcRow; `overlay-art-check.js` PASS (13 rows, 12 files, 14 proc rows, 12 sourceless). SAO credit comment above `ns.OVERLAY_ART`. `OVERLAY_ART_CHOICES` is built from `ns.OVERLAY_ART`, so all 12 are in the picker. |
| 4 | png2blp.js and install.ps1 handle source-less BLPs with no false warning; install deploys them to every client folder | VERIFIED | `png2blp.js` `SOURCELESS_BLPS` explicit list (12 names, warning skipped, PNG overwrite refused); run printed 0 WARNING lines, `git status --short Media/` empty. `install.ps1` ships every `.blp` under `Media\Textures`. install.bat run by orchestrator: 37 files incl. the 12 overlay BLPs deployed to `_retail_`, `_ptr_`, `_beta_`, `_forever_`, `_classic_era_`, no untracked warning (recorded as evidence, not re-run). |

**Score:** 4/4 roadmap truths verified in code.

### Plan must-haves (merged)

| Plan | Must-have | Status |
|------|-----------|--------|
| 96-01 | 12 BLPs byte-identical, art rows, SAO credit, 14 ProcRows Forever-only, SOURCELESS_BLPS, overlay-art-check rules + selftest | VERIFIED (artifact pattern `ProcRow("MAGE", 12536` no longer literal: accepted 11213 correction, comment names buff 12536) |
| 96-02 | `META_OVERLAY = "metaOverlay"`, `IsOverlayKind`, `IsOverlayKey` via `IsOverlayKind(ns:KeyKind(key))`, `IsMetaOverlayKey`, `OverlayKeySpellID` both kinds; kept out of SpellKeySpellID / REMINDER_KINDS / BUFF_LIKE_KINDS; migrate-dryrun mirror + case | VERIFIED |
| 96-03 | Read-time defaults record > row > global; user field wins, nil returns to row; userOverlay never gets row defaults (`ProcRowForKey` parses META_OVERLAY only); ProcSuggestionKeys; AddSuggestedOverlay writes bare `{spellID, section, layoutOrder}`, refuses non-meta / unregistered / bad section | VERIFIED |
| 96-04 | Suggested tiles, drag/right-click placement, removed proc returns, placed proc behaves as custom overlay (tooltip/menu/drag/delete all via `IsOverlayKey`), dialog overlay-kind-aware, typed input still userOverlay, retail Suggested + only | VERIFIED (code); runtime in human items |

### Required Artifacts

| Artifact | Status | Details |
|----------|--------|---------|
| `ProcOverlays.lua` | VERIFIED | PROC_ROWS / PROC_ROW_BY_SPELLID declared at file top; `ProcRowForKey` local above all accessors; `ProcRow` registers only when `ns.CLIENT_IS_FOREVER == true`; key minted at load (Core.lua loads first per TOC) |
| `Core.lua` | VERIFIED | Kind + helpers; overlays seed comment updated; no migration touches overlays |
| `CDMTab.lua` | VERIFIED | `CommitSuggestedOverlayDrop` declared above `EndDrag`; `GetDropLayoutOrder`, `RenumberOverlaySection`, `RefreshAfterOverlayChange` declared above their callers; local `OverlayArtDefaultColor` replaced by `ns:OverlayDefaultColor` |
| `scripts/png2blp.js` | VERIFIED | SOURCELESS_BLPS |
| `scripts/overlay-art-check.js` | VERIFIED | PASS + 23-case selftest PASS |
| `scripts/migrate-dryrun.js` | VERIFIED | "meta overlay records survive two logins, none stamped" PASS |
| `Media/Textures/overlay_*.blp` (12) | VERIFIED | BLP2, byte-identical to SAO |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| RefreshTBTSections Suggested/Overlays | `ns:ProcSuggestionKeys()` | PlaceSuggestedKeyTile loop | WIRED |
| EndDrag / Suggested right-click | `ns:AddSuggestedOverlay` | CommitSuggestedOverlayDrop / menu button | WIRED |
| Dialog predicates | `ns:IsOverlayKind(ctx.kind)` | NotOverlayField, OverlayEditField, NotItemOrOverlayEditField, overlayNote, auraID, cast rule, secrecy badge, save branch | WIRED |
| Colour swatch | `ns:OverlayDefaultColor(state.editingKey, art)` | ShownRGB | WIRED |
| `ShowOverlayArt(key)` | accessors `(entry, key)` | direct calls | WIRED |
| Presence engine | meta records | `InfoMatches(info, entry.spellID)` over all `ns.db.overlays` (kind-agnostic) | WIRED |
| ProcRow art ids | `ns.OVERLAY_ART` | art id string, proven by overlay-art-check | WIRED |
| overlay-art-check | png2blp `SOURCELESS_BLPS` | static parse | WIRED |

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Real data | Status |
|----------|------|--------|-----------|--------|
| Suggested proc tiles | `ns:ProcSuggestionKeys()` list | PROC_ROWS (load-time literals) filtered by class, `ns.db.overlays`, `ns:SpellPreview` | Yes | FLOWING |
| Drawn meta overlay | art/position/scale/colour | record field else ProcRow else global | Yes | FLOWING |
| Edit dialog defaults | displayOf(entry, editingKey) | same accessors | Yes | FLOWING |

### Behavioral Spot-Checks / Probes

| Check | Command | Result | Status |
|-------|---------|--------|--------|
| Aura read gate | `node scripts/aura-read-gate.js` | AURA-READ GATE PASS (1 reads in 1 allowlisted readers) | PASS |
| Overlay art check | `node scripts/overlay-art-check.js` | PASS (13 rows, 12 files, 14 proc rows, 12 sourceless) | PASS |
| Overlay art selftest | `node scripts/overlay-art-check.js --selftest` | SELFTEST PASS (23 cases) | PASS |
| Migration dry-run | `node scripts/migrate-dryrun.js --selftest` | SELFTEST PASS (16 cases) incl. meta overlay case | PASS |
| Reminders doc | `node scripts/reminders-doc-check.js` | PASS (144 Forever IDs, 15 retail IDs, 52 rows) | PASS |
| png2blp | `node scripts/png2blp.js` | 11 PNG conversions, 0 WARNING lines, exit 0 | PASS |
| Media unchanged | `git status --short Media/` | empty | PASS |
| SAO byte identity | curl SAO raw + `cmp` x12 | 12/12 IDENTICAL | PASS |
| Install | `scripts/install.bat` (run by orchestrator) | 37 files incl. 12 overlay BLPs to `_retail_`, `_ptr_`, `_beta_`, `_forever_`, `_classic_era_`, no untracked warning | PASS (recorded) |

`git ls-files --eol`: `.lua` files `i/lf w/crlf attr/text eol=crlf`; `.js` and `CLAUDE.md` `i/lf w/crlf`; phase `.md` and `FOREVER-PROCS.md` `i/lf w/lf`, the same as Phase 95's planning files (no reflow introduced).

### Requirements Coverage

| Requirement | Source Plan | Status | Evidence |
|-------------|-------------|--------|----------|
| PROC-08 | 96-01..04 | SATISFIED in code (in-game look pending) | Truths 1-2 |
| PROC-09 | 96-01 | SATISFIED | Truths 3-4 |

No orphaned requirements: REQUIREMENTS.md maps only PROC-08 and PROC-09 to Phase 96.

### Hard-rule checks (static)

- CDM frames: the phase adds no SetParent, field write or mixin call on a CDM frame. The new `item.` writes in CDMTab.lua are on TBT's own pooled tiles. The presence engine is unchanged and only reads fields.
- Secret values: `UnitClass` token goes through `issecretvalue` before the compare; ProcRow arguments are load-time literals; `SetOverlayAppearance` already guards with `issecretvalue`.
- Upvalue order: PROC_ROWS, PROC_ROW_BY_SPELLID, ProcRowForKey, procSuggestionKeys, procSpellResolves, HIDDEN_SECTION and CommitSuggestedOverlayDrop are all declared above their readers. Cross-file entry points are on `ns`.
- Defaults are never stamped. `AddSuggestedOverlay` writes `{spellID, section, layoutOrder}` only, and every accessor returns a value without writing the record. Colour Reset stores nil, and the `color` validator accepts nil. The migrate-dryrun case proves this.
- Typed input: `OpenForAdd` under Overlays sets `USER_OVERLAY`, and `ns:AddOverlay` mints `ns.KIND.USER_OVERLAY`. Only `AddSuggestedOverlay` accepts meta keys.
- Retail: `ProcRow` returns early unless `ns.CLIENT_IS_FOREVER == true`, so retail has no rows. `ProcSuggestionKeys` returns an empty list there, so Suggested under Overlays shows only the + square. `AddSuggestedOverlay` refuses any key without a row.
- Meta edit with a coexisting userOverlay for the same spell: the Spell ID box is greyed in overlay edit (`NotItemOrOverlayEditField`), and `ValidateAll` skips greyed fields, so the "Already an overlay" check cannot block a meta edit.

### Anti-Patterns Found

None blocking. The touched files have no TBD, FIXME or XXX markers.

| File | Note | Severity |
|------|------|----------|
| 96-01-PLAN.md | The artifact `contains: "ProcRow(\"MAGE\", 12536"` no longer matches literally because the row is on 11213 (accepted orchestrator correction) | Info |
| ROADMAP.md | Phase 96 plan checkboxes are still unticked (orchestrator bookkeeping) | Info |

### Human Verification Required (deferred to Phase 102 in-game testing; not blocking)

1. **Forever mage Suggested:** Clearcasting, Missile Barrage, Fingers of Frost and Hot Streak tiles appear, and only those.
2. **Placing Clearcasting:** drag and right-click both place it. It draws genericarc_05 Left+Right in white at retail size, and the tile leaves Suggested.
3. **Edit shows the defaults:** Generic Arc / Left + Right / 1 / white / None. An untouched Save writes nothing.
4. **Colour change and Reset:** the change applies, and Reset returns the colour to white (the row default).
5. **Remove and re-place:** the tile comes back on Remove, and re-placing restores the retail defaults.
6. **11213 match:** the Clearcasting overlay follows the proc in game.
7. **Retail:** Suggested under Overlays shows only the + square, and typed input still makes a custom overlay.
8. **Other Forever classes:** each lists only its own procs and draws its row's look. All of these rows are marked "(unverified in game)".

### Gaps Summary

None. Every roadmap criterion and plan must-have is backed by code, and every gate script passes. The 12 shipped BLPs are byte-identical to SpellActivationOverlay's. What is left needs the game client and goes to Phase 102.

---

_Verified: 2026-11-30_
_Verifier: Claude (gsd-verifier)_

## Resolution (Phase 102, 2026-12-01)

The deferred in-game checks were run by the user in the Phase 102 testing pass. Results, changes made during testing and the items that ship untested are in `phases/102-testing-pass/102-VERIFICATION.md`.
