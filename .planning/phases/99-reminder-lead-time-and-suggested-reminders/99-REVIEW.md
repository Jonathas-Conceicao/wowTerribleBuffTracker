---
phase: 99-reminder-lead-time-and-suggested-reminders
reviewed: 2026-12-01T03:36:08Z
depth: standard
files_reviewed: 2
files_reviewed_list:
  - BuffEngine.lua
  - CDMTab.lua
findings:
  critical: 0
  warning: 2
  info: 6
  total: 8
status: issues_found
---

# Phase 99: Code Review Report

**Reviewed:** 2026-12-01T03:36:08Z
**Depth:** standard (with cross-file checks on the callers of changed functions)
**Files Reviewed:** 2
**Status:** issues_found

## Summary

Scope: `git diff 37c1106..HEAD -- '*.lua' '*.xml' '*.toc'` (BuffEngine.lua, CDMTab.lua). Cross-checked
against Core.lua (`REMINDER_KINDS`, `BUFF_LIKE_KINDS`, `IsOrphanMetaReminder`), Providers.lua
(`MetaReminderRow`, `ApplyMetaReminderDef`, `MetaReminderSuggestionKeys`), Display.lua (every
`ReminderGate` caller) and the pooled dialog's `RefreshState` / `ValidateAll` / confirm / `OpenForAdd`
/ `OpenForEdit` paths.

Clean on the things the brief asked to check:
- **Upvalue order:** `DurationFieldEnabled` (CDMTab.lua:2312), `BuildDurationRow`, `ResetDurationBox`,
  `PrefillDurationBox`, `ReadDurationBox`, `ValidateDurationBox`, `FormatDuration` are all declared above
  `TRACKER_FIELDS`; `DefaultReminderLead` is on `ns`. No nil upvalue.
- **Secret values:** `leadTime` comes only from saved data or the dialog; no new compare or concat of a
  runtime value.
- **Saved data from live reads:** no read path writes `leadTime`; `ApplyMetaReminderDef` leaves it alone;
  `ReminderInLead` never writes the entry.
- **Dialog state leaking between kinds:** `advancedSideTab:SetShown` is set on every open in all three
  open paths; `field.enabled` / `field.shown` / `field.relevant` are recomputed on every `RefreshState`;
  `ResetDurationBox` restores max letters 6; `leadTime.reset` clears its suggestion state. Duration's ADD-05
  `update` cannot overwrite a meta reminder's prefilled Duration (non-empty text, `suggestionText` nil).
- **Suggested tile after delete:** both Remove paths call `ns:RefreshTBTSections()`, and the loop guard
  reads `ns.db.trackedBuffs` live, so the tile returns.
- **Hot path:** one extra hash lookup and a `type()` check per running reminder timer; no allocation.
- **Every `ReminderGate` caller** (Display.lua:96, 1462, 1474, 1718, 1764; BuffEngine.lua:1940) passes
  the saved entry (or a merged record, which is not a reminder and returns nil), so `GetActiveTimers` and
  the gate read the same `leadTime` and cannot disagree.

Defects found are edge cases in the default pre-fill, where the dialog refuses its own suggestion and
disables Save on a field the user never touched.

## Warnings

### WR-01: Default lead longer than 6 letters is dropped, so an untouched edit cannot be saved

**File:** `CDMTab.lua:3128-3133`
**Issue:** `leadTime.update` drops a default that formats longer than 6 letters (`if #newText > 6 then newText = "" end`).
The box is then empty, `leadTime.validate` returns "Enter a lead time", and Save stays disabled, even when
the user opened Edit to change something else (Load, alternatives, Spell ID). The reason given for
Duration's identical guard (CDMTab.lua:3049-3053: a suggestion that is too long would be **truncated** by
`SetMaxLetters(6)` and saved as a different number) does not apply to text this field writes itself,
because the field can raise its own limit, as `PrefillDurationBox` already does.
Reachable cases:
- A user reminder whose saved Duration formats longer than 6 letters. `PrefillDurationBox` raises Duration's
  max letters for exactly this (legacy or hand-edited values, e.g. `1234.567` gives a lead of `123.4567`, 8
  letters).
- A typed 6-digit integer Duration, e.g. `123456` gives `12345.6` (7 letters).

Every built-in class-buff row (3/10/15/30/60/120 min) gives a lead of 4 letters or fewer, so meta
reminders are not affected today.
**Fix:** raise the box's own limit for its own suggestion instead of dropping it (`ResetDurationBox` restores 6 on the next open):
```lua
local newText = ""
if type(d) == "number" and d > 0 then
	newText = FormatDuration(ns:DefaultReminderLead(d))
end
-- Text this field writes itself is never truncated: the limit is raised to fit it, as
-- PrefillDurationBox does for a long saved value.
state.editBox:SetMaxLetters(math.max(6, #newText))
state.suggestionText = newText ~= "" and newText or nil
if newText ~= text then
	state.editBox:SetText(newText)
end
```

### WR-02: For a Duration under 1s, the dialog refuses its own default lead

**File:** `BuffEngine.lua:1892-1898`, `CDMTab.lua:3128` and `CDMTab.lua:3154-3155`
**Issue:** `ns:DefaultReminderLead` clamps to `REMINDER_LEAD_MIN = 1` but never to the duration. For any
Duration under 1s (`ParseDuration` accepts `.5`, `0.25s`, `.001m`), the pre-filled default is `1`.
`leadTime.validate` then rejects it with "Lead time cannot be longer than Duration", and
`ns:UpdateMetaReminderLead` would reject it too (`lead > entry.duration`). Save is disabled on a field
the user never typed in, with a message that blames the user for the dialog's own value. Editing an
existing sub-second user reminder is blocked the same way until a lead is typed.
**Fix:** cap the default at the duration. This changes nothing in the engine, because a running timer's
remaining time (`expiresAt - now`) is never more than its duration, so a lead of `1` and a lead of
`duration` both mean "always in the window":
```lua
function ns:DefaultReminderLead(duration)
	local lead = duration * REMINDER_LEAD_FRACTION
	if lead < REMINDER_LEAD_MIN then
		lead = REMINDER_LEAD_MIN
	end
	if lead > duration then
		lead = duration
	end
	return lead
end
```

## Info

### IN-01: The default is fixed at the first Save, so a later Duration edit can block Save (consequence of a locked decision)

**File:** `CDMTab.lua:3094-3101`, `CDMTab.lua:3119-3123`
**Issue:** The locked decision (99-CONTEXT, LEAD-02) saves the shown default "like a typed one" on confirm.
So every newly **added** user reminder, and every reminder (meta included) whose Edit is saved once, has
`leadTime` written as a fixed number, e.g. `6m` for a 60m buff. From then on the box is prefilled as a
user value and no longer follows Duration. Shortening Duration to 5m disables Save with "Lead time cannot
be longer than Duration" until the lead is retyped. Lengthening it keeps the old short lead, where before
Phase 99 the lead scaled. "A reminder never edited keeps today's behaviour" therefore holds only until its
first Save, including a Save the user made without touching Lead time.
**Fix:** not a code change on its own authority (the decision is locked). Raise it with the user for the
Phase 102 testing pass. If they want the old scaling back for untouched values, one option is to save
`leadTime` only when the box text differs from `state.suggestionText` at confirm (an untouched default
reads as nil), so the field stays nil and keeps following Duration.

### IN-02: A saved lead longer than the effective duration is never surfaced at runtime

**File:** `BuffEngine.lua:1906-1916`; `Providers.lua:1529-1531`
**Issue:** `ns:ApplyMetaReminderDef` rewrites `entry.duration` from the table on every rebuild. If a future
table change shortens a class buff, a saved `leadTime` can exceed it. The same happens for a user
reminder whose timer is synced to a shorter real aura. In both cases the reminder shows for the whole
buff. The dialog then opens with the "longer than Duration" error already showing. This is not wrong
(the saved value must not be rewritten), but nothing tells the user why the reminder now never hides.
**Fix:** optional. The tile tooltip could note "Lead time exceeds Duration" when
`entry.leadTime > entry.duration`, which is a read-only check with no write.

### IN-03: The lead-vs-Duration bound is an exact float compare across notations

**File:** `CDMTab.lua:3153-3155`; `BuffEngine.lua:1450-1451`
**Issue:** `lead > d` on values parsed from different notations: Duration `66` and Lead `1.1m`
(`1.1 * 60 = 66.00000000000001`) is refused as "longer than Duration" although the two are equal as typed.
**Fix:** compare with a small tolerance in both places, e.g. `lead > d + 1e-6`.

### IN-04: Duplicate suggestion logic introduced by this milestone

**File:** `CDMTab.lua:3014-3061` (duration.update) and `CDMTab.lua:3108-3139` (leadTime.update)
**Issue:** The two hooks repeat the same compare-before-write, the "untouched or own suggestion" test,
the 6-letter guard, the `suggestionText` bookkeeping, and the reset/prefill clearing of the suggestion
state. CLAUDE.md's cleanup mandate covers duplication the milestone introduces, and WR-01 would have to
be fixed in both copies.
**Fix:** for the cleanup phase, extract one `ApplyDurationSuggestion(state, text, newText)` helper
(6-letter handling, `suggestionText`, `SetText`) that both hooks call after their own keyed early-return.

### IN-05: Chat line formats the lead differently from the dialog

**File:** `BuffEngine.lua:1456-1459`
**Issue:** `"reminder, lead " .. tostring(entry.leadTime) .. "s"` prints `360s` for a lead the dialog
shows as `6m`, and prints raw `%.14g` digits for fractional values. `tostring` on a saved number is
safe, so this is cosmetic only.
**Fix:** move `FormatDuration` onto `ns` (as `DefaultReminderLead` was, to avoid the upvalue trap) and
use it here, or print integers via `("%.0f")`.

### IN-06: Comment reflow leaves a dangling short line

**File:** `CDMTab.lua:3162-3166`
**Issue:** The `overlayNote` comment edit leaves "...under the ID box. No entryKey" on its own short line,
followed by a full-width line. Cosmetic.
**Fix:** reflow the comment block to the 100-column width the file uses elsewhere.

---

_Reviewed: 2026-12-01T03:36:08Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
