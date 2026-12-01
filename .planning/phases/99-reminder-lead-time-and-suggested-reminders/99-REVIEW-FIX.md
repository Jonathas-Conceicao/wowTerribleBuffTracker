---
phase: 99-reminder-lead-time-and-suggested-reminders
fixed_at: 2026-12-01T00:00:00Z
review_path: .planning/phases/99-reminder-lead-time-and-suggested-reminders/99-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 3
skipped: 5
status: all_fixed
---

# Phase 99: Code Review Fix Report

**Fixed at:** 2026-12-01
**Source review:** .planning/phases/99-reminder-lead-time-and-suggested-reminders/99-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 2 (WR-01, WR-02), plus IN-03 fixed on request
- Fixed: 3 (WR-01, WR-02, IN-03)
- Skipped: 5 (IN-01, IN-02, IN-04, IN-05, IN-06; Info, out of scope)

## Fixed Issues

### WR-01: Default lead longer than 6 letters is dropped, so an untouched edit cannot be saved

**Files modified:** `CDMTab.lua`
**Commit:** 8cb6b99
**Applied fix:** `leadTime.update` no longer blanks a default longer than 6 letters. It raises the
box's own max letters to fit its own suggestion (`SetMaxLetters(math.max(6, #newText))`), as
`PrefillDurationBox` does; `ResetDurationBox` restores 6 on the next open.

### WR-02: For a Duration under 1s, the dialog refuses its own default lead

**Files modified:** `BuffEngine.lua`
**Commit:** 1c8b0e6
**Applied fix:** `ns:DefaultReminderLead` now caps the lead at the duration after the 1s minimum
clamp. The gate behaves the same, because a running timer's remaining time never exceeds its
duration.

### IN-03: The lead-vs-Duration bound is an exact float compare across notations

**Files modified:** `CDMTab.lua`, `BuffEngine.lua`
**Commit:** 2180e82
**Applied fix:** both the dialog's `leadTime.validate` and the engine's `ns:UpdateMetaReminderLead`
check now compare `lead > d + 1e-6`. Each is a one-line change. Duration 66 with Lead 1.1m is now
accepted.

## Skipped Issues

### IN-01: The default is fixed at the first Save, so a later Duration edit can block Save

**File:** `CDMTab.lua:3094-3101`
**Reason:** Info finding, out of scope. It follows from a locked decision (LEAD-02), so the user
should decide it during the Phase 102 testing pass.
**Original issue:** saving the shown default as a typed value stops it following later Duration edits.

### IN-02: A saved lead longer than the effective duration is never surfaced at runtime

**File:** `BuffEngine.lua:1906-1916`
**Reason:** Info finding, out of scope (optional tooltip note).
**Original issue:** a reminder whose saved lead exceeds a shortened duration shows for the whole buff, and nothing explains why.

### IN-04: Duplicate suggestion logic introduced by this milestone

**File:** `CDMTab.lua:3014-3061`, `CDMTab.lua:3108-3139`
**Reason:** Info finding, out of scope. Deferred to the milestone cleanup phase.
**Original issue:** duration.update and leadTime.update repeat the same suggestion bookkeeping.

### IN-05: Chat line formats the lead differently from the dialog

**File:** `BuffEngine.lua:1456-1459`
**Reason:** Info finding, out of scope (cosmetic).
**Original issue:** the chat line prints `360s` where the dialog shows `6m`.

### IN-06: Comment reflow leaves a dangling short line

**File:** `CDMTab.lua:3162-3166`
**Reason:** Info finding, out of scope (cosmetic).
**Original issue:** the overlayNote comment has a short dangling line.

## Verification

- `stylua .` clean; `git ls-files --eol BuffEngine.lua CDMTab.lua` reads `i/lf w/crlf` for both
- `node scripts/migrate-dryrun.js --selftest` PASS (16 cases); `reminders-doc-check.js` PASS; `aura-read-gate.js` PASS
- All five `<automated>` gates in 99-01/02/03-PLAN.md still pass
- Deployed via `scripts/install.bat` (v0.5.8-111-g2180e82-dev) to every client folder, no errors

## Iteration 2 fixes

**Source review:** 99-REVIEW.md, "## Iteration 2" section
**In scope:** WR-03, IN-07. **Fixed:** 2. **Skipped:** 0.

### WR-03: A sub-second Duration whose default lead rounds up is still refused

**Files modified:** `BuffEngine.lua`, `CDMTab.lua`
**Commit:** ad1b070
**Status:** fixed: requires human verification (validation logic)
**Applied fix:** the reviewer's simpler alternative. `ns.REMINDER_LEAD_EPSILON = 5e-5` (half of
FormatDuration's last `%.4f` digit) is defined once in BuffEngine.lua and used by both
`ns:UpdateMetaReminderLead` and the dialog's `leadTime.validate` (read through `ns` at call time,
clear of the upvalue-order trap), replacing the two bare `1e-6` literals. `.99999` now shows `1` and
reads back within bounds. A reminder Duration under 0.0001s (whose default would show as `0`) is
refused in `leadTime.validate` with "Duration must be at least 0.0001s for a reminder"; other kinds'
Duration validation is unchanged. A brute-force check of 2M random durations in [0.0001, 1.0001)
plus every 5th-decimal midpoint found no `%.4f` round-up beyond 5e-5.

### IN-07: Stale comments and a duplicated tolerance after the fixes

**Files modified:** `BuffEngine.lua`, `CDMTab.lua`
**Commit:** dddfbbd
**Applied fix:** the three comments now describe the duration cap and the shared tolerance
(`ns:UpdateMetaReminderLead` header, the `ns:ReminderGate` header, the leadTime field comment). The
duplicated tolerance was removed by WR-03.

### Iteration 2 verification

- `stylua .` clean; `git ls-files --eol BuffEngine.lua CDMTab.lua` reads `i/lf w/crlf` for both
- `node scripts/migrate-dryrun.js --selftest` PASS (16 cases); `reminders-doc-check.js` PASS; `aura-read-gate.js` PASS
- All five `<automated>` gates in 99-01/02/03-PLAN.md pass
- Deployed via `scripts/install.bat` (v0.5.8-115-gdddfbbd-dev) to every client folder, no errors

---

_Fixed: 2026-12-01_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 2_
