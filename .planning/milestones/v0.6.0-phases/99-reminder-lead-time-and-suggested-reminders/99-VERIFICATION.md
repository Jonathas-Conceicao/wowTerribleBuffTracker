---
phase: 99-reminder-lead-time-and-suggested-reminders
verified: 2026-12-01T00:00:00Z
status: passed
score: 13/13 must-haves verified (code level); in-game behaviour deferred to Phase 102
overrides_applied: 0
human_verification:
  - test: "Reminders tab > + : type a spell and Duration 30. Change Duration to 60, then type 12 in Lead time, then change Duration again."
    expected: "A 'Lead time (30, 45s, 2m):' box sits directly under Duration on General; it shows 3, then 6, and once typed keeps 12. Not shown in the Buffs, Cooldowns or Overlays add dialogs. A lead longer than Duration, empty or unparsable disables Add with a message."
    why_human: "Dialog layout and live field-following need the game client"
  - test: "A never-edited reminder and one with a typed lead time (e.g. 2m on a 1h buff): let each run down."
    expected: "Never-edited: appears at 10% of duration (min 1s), as before. Typed: appears at exactly the typed lead."
    why_human: "Timer and lead-window display are runtime behaviour"
  - test: "Save a lead time such as 45s or 1.5m, /logout, log back in, reopen Edit."
    expected: "The box reads back exactly the value saved (45, 1.5m formatted as before) and is never replaced by the default."
    why_human: "SavedVariables round-trip needs a real login"
  - test: "Right-click a placed class-buff reminder (e.g. Arcane Intellect on retail, a Forever blessing with many alternatives) > Edit."
    expected: "Title 'Edit Reminder'; only the spell preview, a greyed Duration and Lead time are shown; no Advanced tab; Save changes only the lead (chat line 'reminder, lead Ns'); duration/alternatives untouched; the 18-alternative Forever blessing saves without a cast-rule error."
    why_human: "Dialog layout and the Forever 18-ID case need the client"
  - test: "Edit a class-buff reminder's lead, Remove it, then drag it again from Suggested and open Edit."
    expected: "The Lead time box shows the default (10% of duration), not the earlier value (LEAD-03)."
    why_human: "Drag/drop and dialog in game"
  - test: "Reminders tab: drag a class-buff tile from Suggested into a section, then move it to Not Displayed, then Remove it (menu and delete-zone drop)."
    expected: "The tile leaves Suggested as soon as it is placed and stays gone while in any section including Not Displayed; the remaining tiles stay contiguous; removing it brings the tile back. Cooldowns-tab Lust/Trinket/Pot tiles still stay offered once tracked; a Suggested drag onto the delete zone removes nothing."
    why_human: "CDM tab rendering and drag/drop in game"
  - test: "Repeat the above on both Forever and retail."
    expected: "Identical behaviour on both clients."
    why_human: "Two clients"
---

# Phase 99: Reminder Lead Time and Suggested Reminders Verification Report

**Phase Goal:** Each reminder warns at the lead time the player chooses, and Suggested stops offering reminders already placed
**Verified:** 2026-12-01
**Status:** human_needed (all code-level checks pass; in-game items deferred to Phase 102 Testing Pass)
**Re-verification:** No, initial verification

Evidence base: `git diff 37c1106..HEAD -- '*.lua'` (BuffEngine.lua and CDMTab.lua), read directly; SUMMARY claims were not used as evidence.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| SC1 | Every reminder, user or meta, has a lead time typed like durations; left at default it enters the lead window at 10% of duration, as today | VERIFIED | CDMTab.lua `leadTime` TRACKER_FIELDS def (visible for `ns.REMINDER_KINDS`, `metaReminder = true`), uses `BuildDurationRow`/`ReadDurationBox`/`ParseDuration`. BuffEngine.lua `ns:ReminderInLead(timer, now, entry)` falls back to `ns:DefaultReminderLead(duration)` = `max(duration*0.1, 1)` when `entry.leadTime` is not a positive number: identical to the removed inline code |
| SC2 | With a lead time set, the reminder enters its window at that time; typed value reads back exactly after relog, never rewritten from a read | VERIFIED (code) | `ReminderInLead` uses `entry.leadTime` read per call; both callers pass the saved entry (GetActiveTimers line 982, ReminderGate line 1926). No engine read path writes `leadTime` (only `UpdateMetaReminderLead` and the existing Add/Update fieldKeys copy loops; `leadTime` not in ENGINE_OWNED). Prefill uses `PrefillDurationBox` so `ReadDurationBox` returns the saved number while text is unchanged; `suggestionText = nil` on prefill so `update` never overwrites a saved value. `ApplyMetaReminderDef` (Providers.lua 1524) does not touch `leadTime` |
| SC3 | A meta reminder deleted and dragged again from Suggested starts from the default lead time | VERIFIED | `ns:RemoveTrackedBuff` sets `ns.db.trackedBuffs[key] = nil` (whole entry); `AddSuggestedTracker` (CDMTab.lua 169) builds a fresh table with no `leadTime` |
| SC4 | Reminders-tab Suggested hides an already-tracked class-buff reminder; deleting it brings the tile back | VERIFIED (code) | CDMTab.lua Suggested loop: `if not ns.db.trackedBuffs[reminderKey] then` around slot advance + `PlaceSuggestedKeyTile`; both Remove paths (menu line ~598, delete-zone drop ~987) call `ns:RefreshTBTSections()` after `RemoveTrackedBuff` |
| P1 | Class-buff reminder edit writes only `entry.leadTime` | VERIFIED | `ns:UpdateMetaReminderLead` writes one field; refuses non-positive and > duration; routed from `UpdateTrackedBuff` before the spell-ID check |
| P2 | Only non-orphan class-buff reminders with duration > 0 are editable | VERIFIED | `ns:IsEditableTracker` META_REMINDER clause |
| P3 | Lead-only dialog: only `metaReminder = true` fields relevant (spellPreview, greyed duration, leadTime); Advanced tab hidden; title "Edit Reminder" | VERIFIED (code) | RefreshState relevance rule; `DurationFieldEnabled` greys duration (not validated, still read for the bound); `advancedSideTab:SetShown(ctx.kind ~= META_REMINDER)`; `EDIT_TITLE_BY_KIND[META_REMINDER]`. 18 Forever alternatives are prefilled into an irrelevant field and never validated/read; `UpdateSpellListIcons` tolerates a >8 list (ParseSpellIDList returns false, icons hidden) |
| P4 | Default pre-fill follows Duration until typed and is saved like a typed value | VERIFIED (code) | `leadTime.update` keyed on Duration value, overwrites only empty text or its own last suggestion |
| P5 | Empty/unparsable/too-long lead disables Save with a message | VERIFIED | `leadTime.validate`: "Enter a lead time", DURATION_HINT, "Lead time cannot be longer than Duration" |
| P6 | Lead box absent for buff/cooldown/overlay dialogs | VERIFIED | `visible` = `ns.REMINDER_KINDS[ctx.kind]` |
| P7 | Suggested drag to delete zone still cancels | VERIFIED | `if not tbtDragState.isFromSuggested then` retained |
| P8 | Cooldowns-tab Lust/Trinket/Pot tiles and AddSuggestedTracker move branch unchanged | VERIFIED | diff touches only the Reminders-tab loop and comments |
| P9 | No duplicated default-lead constant in CDMTab.lua | VERIFIED | plan 99-03 gate 1 (count 0) |

**Score:** 13/13 verified at code level

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `BuffEngine.lua` | DefaultReminderLead, ReminderInLead(entry), IsEditableTracker widening, UpdateMetaReminderLead, UpdateTrackedBuff route | VERIFIED | All present, substantive, called |
| `CDMTab.lua` | leadTime field, BuildDurationRow labelText, DurationFieldEnabled, metaReminder relevance, edit title, Advanced hidden, SUG-03 guard | VERIFIED | All present and wired into RefreshState / confirm / OpenForEdit |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| GetActiveTimers / ReminderGate | `entry.leadTime` | `ns:ReminderInLead(..., entry)` | WIRED |
| leadTime field | `ns:DefaultReminderLead` | update pre-fill | WIRED |
| Dialog confirm (edit, META_REMINDER) | `ns:UpdateMetaReminderLead` | `ns:UpdateTrackedBuff` route | WIRED |
| Dialog confirm (add/edit, userReminder) | `entry.leadTime` | AddTrackedBuff / UpdateTrackedBuff fieldKeys copy (leadTime not ENGINE_OWNED) | WIRED |
| Right-click Edit | OpenForEdit | `ns:IsEditableTracker(entry)` | WIRED |
| Reminders Suggested loop | `ns.db.trackedBuffs` | tracked-key guard | WIRED |

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Real data | Status |
|----------|------|--------|-----------|--------|
| ReminderInLead | lead | `ns.db.trackedBuffs[key].leadTime` (saved by dialog) or default | Yes | FLOWING |
| leadTime box | default text | `ReadDurationBox(durationState)` -> `DefaultReminderLead` | Yes | FLOWING |

### Behavioral Spot-Checks / Gates (re-run by verifier)

| Check | Result | Status |
|-------|--------|--------|
| 99-01 Task 1 `<automated>` gate | exit 0 | PASS |
| 99-01 Task 2 `<automated>` gate | exit 0 | PASS |
| 99-02 `<automated>` gate | exit 0 | PASS |
| 99-03 Task 1 `<automated>` gate | exit 0 | PASS |
| 99-03 Task 2 `<automated>` gate | exit 0 | PASS |
| Gates contain no HTML-entity `&amp;` | 0 occurrences | PASS |
| `node scripts/migrate-dryrun.js --selftest` | SELFTEST PASS (16 cases) | PASS |
| `node scripts/reminders-doc-check.js` | PASS (144 Forever, 15 retail IDs) | PASS |
| `node scripts/aura-read-gate.js` | PASS (1 read in 1 allowlisted reader) | PASS |
| `stylua --check .` | exit 0 | PASS |
| `git ls-files --eol BuffEngine.lua CDMTab.lua` | both `i/lf w/crlf attr/text eol=crlf` | PASS |

### Probe Execution

None declared for this phase. SKIPPED.

### Requirements Coverage

| Requirement | Source Plan | Status | Evidence |
|-------------|-------------|--------|----------|
| LEAD-01 | 99-01, 99-03 | SATISFIED (code) | leadTime field for user + meta reminders; default unchanged |
| LEAD-02 | 99-01, 99-03 | SATISFIED (code) | per-entry lead in ReminderInLead; no write from reads |
| LEAD-03 | 99-01, 99-03 | SATISFIED | whole entry removed; fresh entry on re-add |
| SUG-03 | 99-02 | SATISFIED (code) | tracked-key guard in Suggested loop |

No orphaned requirements: REQUIREMENTS.md maps exactly LEAD-01..03 and SUG-03 to Phase 99.

### Lua Pitfall Review

- Upvalue order: `DurationFieldEnabled`, `BuildDurationRow`, `ResetDurationBox`, `PrefillDurationBox`, `ReadDurationBox`, `ValidateDurationBox`, `FormatDuration` are all declared above `TRACKER_FIELDS`; `DefaultReminderLead` is on `ns`. No nil-upvalue risk found.
- Secret values: `leadTime` comes only from saved data (never secret); the only new compares on runtime values (`timer.duration`, `timer.expiresAt`) are pre-existing and unchanged. No new concat of a runtime value (the `tostring(entry.leadTime)` concat is on a saved number, edit-time only).
- Hot path: `GetActiveTimers`/`ReminderGate` gain one hash lookup and a `type()` check, no allocation. `UpdateMetaReminderLead` is edit-time only.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| BuffEngine.lua, CDMTab.lua | - | TBD/FIXME/XXX | none found | - |
| CDMTab.lua | leadTime update | default suggestion longer than 6 letters is dropped, leaving the box empty and Save disabled until typed | Info | Only for odd durations (e.g. 3333.3s); house behaviour shared with Duration's ADD-05 |
| BuffEngine.lua | UpdateMetaReminderLead | lead bounded by the table duration, not the live aura's real duration | Info | A lead >= the real aura length simply shows the reminder for the whole buff; harmless |

### Human Verification Required

All deferred to Phase 102 (Testing Pass); see frontmatter `human_verification` for the seven items: user-reminder dialog Lead time box, lead window timing (default and typed), relog read-back, class-buff reminder lead-only edit (incl. Forever 18-alternative blessing), delete + re-drag default, Suggested hide/restore, both clients.

### Gaps Summary

No code-level gaps. Every roadmap success criterion and plan must-have is backed by wired, substantive code, and every plan gate and project check passes when re-run. Remaining verification is in-game behaviour only, scheduled for Phase 102.

---

_Verified: 2026-12-01_
_Verifier: Claude (gsd-verifier)_

## Resolution (Phase 102, 2026-12-01)

The in-game checks above were not run. The user chose to ship them untested ("let's ship unchecked"); recorded in `phases/102-testing-pass/102-VERIFICATION.md`.
