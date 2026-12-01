---
gsd_state_version: 1.0
milestone: v0.6.0
milestone_name: "Proc Overlay and Meta Tracker improvements"
status: executing
last_updated: "2026-12-01"
last_activity: 2026-12-01 — Phase 101 Cleanup executed (1/1 plan), verification passed, code review 2 info (IN-01 fixed, IN-02 skipped)
progress:
  total_phases: 10
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-11-30)

**Core value:** Players can see countdown timers for buffs/cooldowns that the game no longer surfaces automatically.
**Current focus:** v0.6.0 Proc Overlay and Meta Tracker improvements, started 2026-11-30 on branch
`milestone/v0.6.0-proc-overlay-meta-trackers` (cut from `topic/dev`). Phases start at 94.

## Current Position

Phase: 101 of 94-103 (Cleanup) — executed, verification passed
Plan: 1 of 1 done (101-01: unused ns:IsOverlayArtShown removed, overlay colour check unified as ns:IsValidOverlayColor, potion family tiles use PlaceSuggestedKeyTile, preview drain sets its range once, PlaceOverlayTiles gated to the overlay sections, stale Core.lua comment fixed)
Status: Phases 94-100 human_needed (in-game checks deferred to Phase 102); Phase 101 passed; next is Phase 102 Testing Pass
Phase 101 note: planned and executed autonomously with the user AFK. Carried items not fixed, with reasons in 101-RESEARCH.md: potion item-data events stay registered on retail (Phase 100 meta tooltips need them); Phase 99 repeated Suggested code predates the milestone; WaitForMetaItemData re-hover reset (Phase 100 IN-01) is a behaviour change, check in Phase 102; Phase 97 stack frame reuse after a container move is unreachable and would need SetParent. Review IN-02 (shared overlay-section predicate) skipped as a new abstraction
Phase 100 review: clean at iteration 3; IN-01 (a re-hover does not reset a pending uncached-item refresh, Display.lua WaitForMetaItemData) left open as info for Phase 101
Phase 100 planning note: planned autonomously with the user AFK. Decision taken on the user's behalf: meta tooltips are built by hand (header, one-liner, Blizzard's body appended from C_TooltipInfo fail-safe, then TBT's ID lines via a shared ns:AddSpellIDLines), since no API places a header above a SetSpellByID/SetItemByID body. UI-SPEC gate skipped (CONTEXT fixes the look; earlier UI phases had none)
Phase 99 note: planned and executed autonomously with the user AFK. Decisions taken on the user's behalf: a lead time longer than Duration disables Save (not clamped; limit is lead > duration); permanent (duration 0) class-buff reminders get no Edit entry; "already tracked" for Suggested includes Not Displayed; a pre-phase user reminder edited and saved stores the shown default. 7 in-game checks deferred to Phase 102 (99-VERIFICATION.md)
Last activity: 2026-12-01 — Phase 98 executed: potion family pick/count/cooldown (Providers), Suggested tiles and grey-at-0 (CDMTab/Display); 11 in-game checks deferred to Phase 102 (98-VERIFICATION.md). Review IN-01 (Discolored potion shown over the plain one at levels 5-11 and 60) needs a user decision at Release Review. Planning: Phase 98 planned autonomously: 20 Forever potion IDs verified on Wowhead Forever (tooltip endpoint). The Discolored Healing line is included per CONTEXT's "Forever additions are included", decided by the orchestrator with the user AFK; raise it at Release Review

Next: Phase 94, Overlays Tab and Custom Overlays (`/gsd-plan-phase 94`). 10 phases: 94-100 features,
101 Cleanup, 102 Testing Pass, 103 Release Review (ART-01 ships the user's art there).

Progress: [░░░░░░░░░░] 0%

- v0.6.0 (started 2026-11-30): branch `milestone/v0.6.0-proc-overlay-meta-trackers`, cut from
  `topic/dev` (`acde475`), which carries the pre-milestone backlog intake, banner art and probe.
  Proc research (which procs exist on Forever, retail-style presentation) runs inside the overlay
  phase, by user decision. Probe findings: `.planning/research/PROC-STACKS-PROBE.md`.
- v0.5.8 (shipped 2026-11-26): branch `milestone/v0.5.8-headmasters-charge`, phases 90-93.
- Phases started at **90**; the next milestone starts at **94** (numbering never restarts).
- v0.5.8's phase directories are archived at `.planning/milestones/v0.5.8-phases/`.
- Every milestone ends with a **Release Review** phase: README + CHANGELOG drafted by agents, the
  user reviews them as the last step (PROJECT.md → Milestone Close-out). No CHANGELOG edits before
  it. CHANGELOG bullets fill up to 70 columns.
- v0.5.7 (shipped 2026-11-10): branch `milestone/v0.5.7-sleeping-bag-and-more`, phases 86-89.
- v0.5.7's phase directories are archived at `.planning/milestones/v0.5.7-phases/`.
- Forever IDs and `wowhead.com/forever/` links only — never Classic's (user, 2026-11-09).
- Paladin aura IDs: Forever and retail rows never share an ID (user, 2026-11-10); every row is
  tagged with its client.
- v0.5.6's phase directories are archived at `.planning/milestones/v0.5.6-phases/`; open questions
  on the untested rows are in `.planning/research/REMINDERS-NOT-INCLUDED.md`.
- v0.5.4's phase directory is archived at `.planning/milestones/v0.5.4-phases/`. v0.5.3's phase directories are archived at `.planning/milestones/v0.5.3-phases/`; its review notes
  are in `.planning/milestones/v0.5.3-ROADMAP.md` and `.planning/v0.5.3-MILESTONE-AUDIT.md`.
- v0.5.2's phase log is archived at `.planning/milestones/v0.5.2-STATE-phase-log.md` and its phase
  directories at `.planning/milestones/v0.5.2-phases/`.
- Still open from earlier milestones: 61-HUMAN-UAT #2 (waits on 999.19); Divine Spirit (27841) ships
  unverified in game.

## Last Milestone at a Glance

v0.5.8 Headmaster's Charge reminder: a Forever reminder for the staff's party Intellect buff,
offered while the staff is equipped, loaded on every character, whose click uses main-hand slot 16
only while the staff is there (verified in game). 8 of 8 requirements. Full record:
`.planning/MILESTONES.md` (v0.5.8 entry), `.planning/milestones/v0.5.8-ROADMAP.md`,
`.planning/v0.5.8-MILESTONE-AUDIT.md`.

**Before:** v0.5.7 Sleeping bag and some more: a Forever Well-Rested reminder offered while the Cozy Sleeping
Bag is in the bags, loaded on every character, whose click uses the bag (verified in game); one
reminder per paladin aura on Forever and retail and one per Forever hunter aspect, each grouped so
any one up hides the rest. 13 of 13 requirements. Full record: `.planning/MILESTONES.md` (v0.5.7
entry), `.planning/milestones/v0.5.7-ROADMAP.md`, `.planning/v0.5.7-MILESTONE-AUDIT.md`.

**Before:** v0.5.6 More Forever Reminders: more Forever class-buff reminders with exclusive groups, group buffs
and other players' ranks counting as the buff, a familiar reminder whose click uses the best scroll
in the bags, and `docs/REMINDERS.md` kept in step by `scripts/reminders-doc-check.js`. 21 of 21
requirements (MREM-17 dropped). Full record: `.planning/MILESTONES.md` (v0.5.6 entry),
`.planning/milestones/v0.5.6-ROADMAP.md`, `.planning/v0.5.6-MILESTONE-AUDIT.md`.

**Before:** v0.5.3 Display buff duration alongside cooldowns: any cooldown, spell or bag item, can carry its
buff (Advanced-tab checkbox, Aura ID, typed Duration, off by default). The cast or use starts it,
the icon shows the CDM's yellow aura look while it runs, and the timer follows the live aura's
expiry without ever rewriting the typed Duration. Install goes to `_forever_`. 15 of 15
requirements, verified in game on Midnight retail, 2026-10-23 (Forever not tested, servers down).

Full record: `.planning/MILESTONES.md` (v0.5.3 entry), `.planning/milestones/v0.5.3-ROADMAP.md`,
`.planning/milestones/v0.5.3-REQUIREMENTS.md`, `.planning/v0.5.3-MILESTONE-AUDIT.md`,
`.planning/phases/78-human-testing/78-TEST-CHECKLIST.md`.

**Before:** v0.5.2 Improved Merge Mode and small fixes: Merge Mode moves Blizzard's own CDM item frames onto
TBT's cells with plain C setters and one `Layout` post-hook per viewer, driven by TBT's container
settings; the redraw path is deleted, closing 999.21-999.25, and Merge Mode reads no auras; racials
are removed with a silent schema v12 migration. 18 of 18 requirements, verified in game on Midnight
retail (incl. raid and M+) and the Forever beta, 2026-10-10.

Full record: `.planning/MILESTONES.md` (v0.5.2 entry), `.planning/milestones/v0.5.2-ROADMAP.md`,
`.planning/milestones/v0.5.2-REQUIREMENTS.md`, the 67-70 `HUMAN-UAT.md` files.

## Deferred Items

Acknowledged and deferred at v0.3.0 close, 2026-09-19. **Re-read 2026-09-20 at v0.4.0 kickoff — the
table below is no longer current, see the note under it.**

| Category | Item | Status |
|----------|------|--------|
| requirement | `DIST-03` — one tag produces two distinctly-named zips | open — needs a real tag push |
| requirement | `DIST-04` — each zip contains only its own flavour's TOC | open — needs a real tag push |
| requirement | `DIST-05` — both matrix jobs publish to one release without clobbering | open — needs a real tag push |
| requirement | `DIST-06` — each job's game-version tag is correct | open — needs a real tag push |
| requirement | `DIST-07` — `RELEASE_NOTES.md` correct when run once per matrix job | open — needs a real tag push |
| verification | Phase 29 `29-VERIFICATION.md` | `human_needed` — the five rows above are its open half |
| todo | `2026-09-18-install-bat-does-not-prune-stale-files.md` | pending — pruning is new behaviour outside `INST-01`…`04` |
| todo | `2026-09-18-pkgmeta-shared-ignore-list-can-drift.md` | pending — shared nine-line ignore block has no drift guard |
| todo | `2026-09-18-runtime-file-set-enumerated-three-places.md` | pending — `install.bat` `FILES` + both TOCs enumerate independently |
| todo | `2026-09-18-release-bat-pushes-main-with-no-branch-guard.md` | done — release.bat has the branch guard (todo is in `todos/done/`) |

### What changed at v0.4.0 kickoff (2026-09-20)

- **`DIST-03`…`DIST-07` are superseded, not deferred.** Every one of them describes two distinctly-named
  zips, per-flavour game-version tags, or a two-job matrix. v0.4.0 moves to **one TOC and one zip**, so
  the mechanism they were written against no longer exists. v0.4.0 must restate the distribution
  requirements in single-zip terms rather than carry these forward verbatim. The Phase 29 Deferred
  Verification checklist is likewise obsolete in its two-zip specifics.
- **All four tooling todos are now in scope.** `install.bat` pruning and the three-place file-set
  enumeration are both touched directly by 999.4 and the single-TOC migration; the `.pkgmeta` drift guard
  becomes moot once there is only one `.pkgmeta`; and the `release.bat` branch guard belongs with the
  release-script pass. Reconcile them inside this milestone rather than leaving them pending.

**Original v0.3.0 note, kept for the record —** `DIST-03`…`DIST-07` were deferred by explicit user
decision, 2026-09-18: *"do the impl and we will
test once we close the milestone and add any hotfix straight to main later if needed."* The checklist to
run at that time is the Deferred Verification table in
`.planning/phases/29-packaging-distribution/29-01-SUMMARY.md`.

**Two things to watch at that first release.** Read **both** matrix jobs' full CI logs rather than the
green check — the packager silently omits a game-version tag if a store's version list lacks it. And
check the two asset names: a trailing dash, or two identically-named zips, means `game_type` came out
empty and `-g` did not take.

## Accumulated Context

### Decisions

Full decision log lives in `.planning/PROJECT.md` (Key Decisions) and the v0.3.0 archive. Only the
constraints that outlive the milestone are repeated here:

- **One shared source set, no flavour fork.** No flavour-forked Lua or XML file may exist — still
  binding. **Changed 2026-09-20:** the two-TOC half is retired. v0.4.0 moves to a single
  `TerribleBuffTracker_Mainline.toc` declaring all interface versions, which also retires
  `scripts/check-toc.ps1` and both `.pkgmeta-*` files.
- **Runtime flavour detection: one sanctioned exception, otherwise still banned.** Forever differences
  are handled as data-absence conditions with nil checks — the default, and it held end to end through
  v0.3. **Narrowed 2026-09-20 by user decision:** the add panel's "cover all ranks" checkbox is present
  on Forever and absent on retail by an explicit version check. The user was offered the data-driven
  alternative (show it only when the spell resolves to a multi-rank family, needing no flavour check)
  and declined it — they want the control unconditionally present on one flavour and unconditionally
  absent on the other, not appearing dynamically and not disabled-but-visible. **This licenses exactly
  one flavour check, not a pattern.**
- **`_Camelot` is case-sensitive** — relevant only until the single-TOC migration deletes that file.
  Capitalisation is verified through `git ls-files`, never a Windows file browser; the same rule applies
  to any TOC rename this milestone performs.
- **Capability checks, not client-identity checks.** Guard on the API symbol existing, so a client
  lacking it degrades to a silent no-op rather than a load error.
- **`issecretvalue()` comes first**, before any comparison or concatenation — including on values
  returned from an API that already succeeded. `type()` reports `"number"` for a secret number, so a
  type check alone passes and gives false confidence.
- **Cleanup-phase scope:** `CLAUDE.md`'s "unify repeated behaviour" mandate covers duplication the
  milestone itself introduced; `PROJECT.md`'s "No refactors during cleanup phases" protects everything
  pre-existing. Settled by user decision 2026-09-18.
- **v0.4.1 closing order (2026-09-24):** Racials (49) → Cleanup (50) → Forever full review (51) →
  Retail full review (52, the literal last phase). Racials sit late because a game update landing
  that day may make the feature obsolete. Cleanup follows all feature work rather than preceding it,
  so nothing ships without a cleanup pass — the roadmapper's first draft put Cleanup at 49 and the
  user rejected it on review.

### Pending Todos

**None.** All four were resolved in Phases 32-33 and moved to `.planning/todos/done/` on 2026-09-20.

### Blockers/Concerns

- **A confident comment is not a verified fact, and this milestone paid for that twice.**
  `StartRacialProc` carried a comment asserting that a racial's cooldown tile *"reads the live game
  handle, which already knows the longer in-combat cooldown without being told."* It does not:
  `ApplyCooldownSlot` calls `ApplyUserCooldown` first, and a tracker carrying a duration never
  reaches the engine handle at all — the deliberate CD-02 reversal of 2026-09-20. Shadowmeld's
  in-combat cooldown therefore ran 10s instead of 2 minutes, **and the first investigation of the
  bug repeated the comment's claim and closed it as cosmetic**, because the comment made the claim
  look already-checked. The same shape appears in `FOREVER-RACIALS.md`'s open question 1, which told
  a later reader that racials are never aura-cancelled and to revisit only if that changed — it
  changed the same day. Both are corrected in place. **When a comment asserts what another file
  does, go read that file.**

- **The TOC filename carries the game type — never re-suffix it.** `TerribleBuffTracker.toc` must stay
  unsuffixed. The BigWigs packager derives the game type from the filename suffix and then hard-fails any
  `## Interface:` value that disagrees, so `_Mainline.toc` can never declare `16001`. Resolved 2026-09-20;
  do not reopen. Any TOC change needs a **full client restart** to test — `/reload` never re-reads the
  AddOns folder.
- **Never inject into Blizzard's CDM containers.** Measured 2026-09-20: five injection variants — up to
  one using zero Blizzard Lua, C-level `GetChildren()` and deferred writes only — all tainted the CDM
  with `CooldownViewerItemData.lua:782 hasTotem` errors. Calling any Blizzard CDM mixin method leaves the
  frame tainted afterwards, and the taint is **sticky**: it survives leaving combat and clears only on
  `/reload`. A combat guard is preventive, never curative. This is why v0.4.0 mirrors into TBT's own
  containers instead. **Narrowed 2026-10-10, not reversed:** *moving* Blizzard's own item frames out
  onto TBT's cells (`SetPoint`/`SetScale` only, never `SetParent`, one `Layout` post-hook per viewer)
  passed a retail raid boss with no taint — `.planning/research/MERGE-REANCHOR-POC.md`. Joining their
  container is still forbidden.
- **Direct aura APIs hard-error for tainted callers under restriction.** Both enumeration and ID-based
  calls, and a cached instance ID does not help. Curve evaluation results are secret even from an
  addon-built curve. Both closed, not deferred — see
  `.planning/research/EXPERIMENTS-BUFF-API-AND-CDM.md`.
- **The cast-driven stack model can never self-verify in combat.** The nominal duration timer must always
  run as a backstop. `C_Spell.IsSpellHarmful` means "can target an enemy", not "deals damage", so it
  over-fires — Frost Nova consumed a Eureka! stack the game did not. Accepted by the user 2026-09-20:
  over-consuming is preferred to under-consuming, since the failure mode is a tracker ending early rather
  than showing a buff the player no longer has. Recorded so it is not re-opened as a bug.
- **Ranked spell IDs on Forever disagree with the CDM.** Vanilla ships rank variants with distinct IDs
  (Frostbolt `116` vs the CDM's `205`; Fireball `133`/`143` vs `145`). TBT keys everything by spellID, so
  a user adding the rank they cast silently disagrees with the CDM. `GetBaseSpell` / `GetOverrideSpell`
  are readable in combat and are the bridge. This is what the "cover all ranks" checkbox exists to solve.
- **`.planning/` records no retail probing for any of this.** Every measurement behind v0.4.0's feature
  design was taken on Forever build `1.60.1.69913` / interface `16001`. Retail M+/raid validation was
  deliberately skipped to save time and is the milestone's second-to-last phase.

- **Superseded 2026-09-28 — the user reports SavedVariables have persisted on Forever for a while now.** Original note: settings did not persist between sessions on the Forever beta. A client-side bug, not TBT's: the
  file is written correctly on logout and is byte-identical to its `.bak`, but never read back on login.
  Other addons are affected identically. Nothing to fix or adapt to on the addon side —
  `Blizzard_ClientSavedVariables` exists on both flavours and no new TOC directive governs addon
  storage. Documented as a known issue in `CHANGELOG.md` and `README.md`. Retail is unaffected.
- **`/reload` does not test SavedVariables persistence** — the data survives in memory, so such a test
  cannot fail. Only logout→login exercises the load path. A v0.3 verification record asserting
  persistence was withdrawn for this reason; do not repeat the test design.
- **An engine-side global present on Midnight is not guaranteed on Forever.**
  `GetScaledCursorPositionForFrame` was absent and threw 53 errors in one drag session, from code that
  had shipped since v0.2.0. Worth a scan before assuming any engine global is safe cross-flavour.
- `install.bat` copies but never prunes, so a deployed folder still holds every file ever deleted from
  the repo — `ConfigUI.lua`, removed in v0.2.0, is still sitting in `_retail_`. Harmless today because
  nothing loads it, but it means a deployed folder is not a clean picture of the current source.
