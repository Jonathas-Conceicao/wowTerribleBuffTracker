# Phase 99: Reminder Lead Time and Suggested Reminders - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run; grey areas answered by the user up front (2026-11-30).

<domain>
## Phase Boundary

Every reminder, user or meta, gets a configurable lead time; and the Reminders tab's Suggested
section stops offering class-buff reminders that are already tracked. Requirements: LEAD-01..03,
SUG-03.

</domain>

<decisions>
## Implementation Decisions

### Lead time field (LEAD-01, LEAD-02)
- **On the main page of the tracker dialog, right under Duration** (user).
- Typed like durations: `ParseDuration` / `FormatDuration` (`30`, `45s`, `2m`, `1.5m`).
- **Pre-filled with the computed default** (user): when a reminder has no saved lead time, the field
  shows `FormatDuration(max(duration * 0.1, 1))` (today's `REMINDER_LEAD_FRACTION` = 0.1 and
  `REMINDER_LEAD_MIN` = 1, `BuffEngine.lua` ~1811-1831) and that value is saved like a typed one when
  the dialog is confirmed. A reminder never edited keeps today's behaviour exactly.
- `ns:ReminderInLead` uses the reminder's saved lead time when present, else the 10% default. The
  saved value is never rewritten from a read (project rule).
- Meta reminders (class-buff reminders from Suggested) get an edit path for this field. Today only
  user trackers get Edit (`CDMTab.lua` ~434: "Lust, trinket, pot and class-buff reminders do not");
  open the dialog for a meta reminder with only the fields a meta reminder may change, or add a
  minimal lead-time edit — Claude's discretion, Blizzard templates only.

### Reset (LEAD-03)
- A meta reminder deleted and dragged again from Suggested starts from the default lead time: the
  saved entry is removed on delete, so nothing carries over.

### Suggested hides tracked (SUG-03)
- The Reminders tab's Suggested loop (`CDMTab.lua` ~1038-1048, `ns:MetaReminderSuggestionKeys()`)
  skips keys already tracked, as the Cooldowns tab's item catalogue does; deleting the reminder
  brings its tile back. This reverses the Phase 57.4 (MREM-02) choice that kept tiles so a re-drag
  moved the reminder — moving now happens through the placed tile.

### Claude's Discretion
- Exact validation messages; whether a lead time longer than the duration is clamped or rejected
  (reject with a disabled Save, like ParseDuration's other failures, is the house style).

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `CDMTab.lua`: `ParseDuration`, `FormatDuration`, the duration row builder (~1922-1980) — copy its
  row for the lead time; `PlaceSuggestedKeyTile`.
- `BuffEngine.lua`: `REMINDER_LEAD_FRACTION`, `REMINDER_LEAD_MIN`, `ns:ReminderInLead`.

### Established Patterns
- Reminders are buffs (project memory): same fields/timer/aura rules; only category and
  show-while-missing differ — any buff-field change applies to reminders consistently.
- New saved fields need defaults/migration checked with `scripts/migrate-dryrun.js`.

### Integration Points
- Display.lua reminder lead window rendering (it reads `ns:ReminderInLead`).

</code_context>

<specifics>
## Specific Ideas

- User: "seconds, or minutes like we have for durations in general. The default shows 10% of buff
  duration like we have right now, even for meta trackers user can just setup custom reminder times;
  if a meta reminder is then deleted and re-dragged from suggested it now has default values".
- Same project rules as Phase 94.

</specifics>

<deferred>
## Deferred Ideas

None.

</deferred>
