# Phase 99: Reminder Lead Time and Suggested Reminders - Research

**Researched:** 2026-12-01
**Domain:** WoW addon Lua (TBT engine + CDM-tab add/edit dialog), no new libraries
**Confidence:** HIGH (codebase-only phase; every claim below was read in the current source)

## Summary

The lead window is one predicate, `ns:ReminderInLead(timer, now)` (`BuffEngine.lua:1824-1834`),
with two callers (`BuffEngine.lua:980` in `ns:GetActiveTimers`, `BuffEngine.lua:1844` in
`ns:ReminderGate`). It reads only `timer.duration`, never the saved entry, so adding a per-entry
`leadTime` means passing the entry in (both callers already have it or can get it with one hash
lookup on the reminder branch only). A never-edited reminder keeps `leadTime == nil` and the exact
current formula. `leadTime` is not in `ENGINE_OWNED` (`BuffEngine.lua:1135-1145`), so for user
kinds the dialog field persists through `ns:AddTrackedBuff` (`:1232-1238`) and
`ns:UpdateTrackedBuff` (`:1543-1551`) with no engine edit at all.

The meta-reminder edit has an exact precedent: Phase 76's bag-item "buff-only" edit
(`ns:IsEditableTracker` admits it, `ns:UpdateTrackedBuff` routes it at `:1479` to
`ns:UpdateTrackedItemBuff` `:1329`, which writes only the keys it owns). Copy that shape:
`ns:UpdateMetaReminderLead(key, fields, fieldKeys)` writes `entry.leadTime` only. LEAD-03 comes free:
every delete path calls `ns:RemoveTrackedBuff` (`BuffEngine.lua:1272`, sets the entry to nil at
`:1287`), and `AddSuggestedTracker` (`CDMTab.lua:169-240`) mints a fresh table with no `leadTime`.
`ns:ApplyMetaReminderDef` (`Providers.lua:1524-1553`) never touches unknown keys, so a saved
`leadTime` survives every rebuild.

SUG-03 is a one-line guard in the Reminders tab's Suggested loop (`CDMTab.lua:1336-1339`), copying
the item catalogue's `if not ns.db.trackedBuffs[itemKey] then` (`CDMTab.lua:1297-1298`).

**Primary recommendation:** Add `ns:DefaultReminderLead(duration)` + `entry.leadTime` to
`ns:ReminderInLead`; add one `leadTime` dialog field right after `duration` in `TRACKER_FIELDS`,
following the duration box like ADD-05's suggestion; open a metaReminder in a lead-only edit mode
modelled on Phase 76; hide tracked metaReminder keys in Suggested.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
#### Lead time field (LEAD-01, LEAD-02)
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

#### Reset (LEAD-03)
- A meta reminder deleted and dragged again from Suggested starts from the default lead time: the
  saved entry is removed on delete, so nothing carries over.

#### Suggested hides tracked (SUG-03)
- The Reminders tab's Suggested loop (`CDMTab.lua` ~1038-1048, `ns:MetaReminderSuggestionKeys()`)
  skips keys already tracked, as the Cooldowns tab's item catalogue does; deleting the reminder
  brings its tile back. This reverses the Phase 57.4 (MREM-02) choice that kept tiles so a re-drag
  moved the reminder — moving now happens through the placed tile.

### Claude's Discretion
- Exact validation messages; whether a lead time longer than the duration is clamped or rejected
  (reject with a disabled Save, like ParseDuration's other failures, is the house style).

### Deferred Ideas (OUT OF SCOPE)
None.

### Specifics
- User: "seconds, or minutes like we have for durations in general. The default shows 10% of buff
  duration like we have right now, even for meta trackers user can just setup custom reminder times;
  if a meta reminder is then deleted and re-dragged from suggested it now has default values".
- Same project rules as Phase 94.
</user_constraints>

**Stale line refs in CONTEXT.md (verified 2026-12-01):** the "class-buff reminders do not" comment
is `CDMTab.lua:584-593` (not ~434); the Suggested loop is `CDMTab.lua:1329-1339` (not ~1038); the
duration row is `BuildDurationRow` `CDMTab.lua:2223-2235` plus the `duration` field def
`CDMTab.lua:2954-3043` (not ~1922). `BuffEngine.lua:1811-1834` is accurate.

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| LEAD-01 | Every reminder, user or meta, has a typed lead time; default shows 10% | `leadTime` field after `duration` in `TRACKER_FIELDS`; visible for `ns.REMINDER_KINDS`; meta edit mode (Pattern 3) |
| LEAD-02 | Enters lead window at configured time; saved as typed, never rewritten from a read | `ns:ReminderInLead(timer, now, entry)` reads `entry.leadTime`; `ReadDurationBox` returns the saved number untouched when text unchanged (`CDMTab.lua:2254-2260`) |
| LEAD-03 | Meta reminder deleted + re-dragged starts at default | Free: `ns:RemoveTrackedBuff` nils the entry; `AddSuggestedTracker` mints a fresh table; `ApplyMetaReminderDef` must keep not touching `leadTime` (guard gate) |
| SUG-03 | Suggested hides tracked class-buff reminders; delete restores | Guard in `CDMTab.lua:1336` loop; `RefreshTBTSections` already runs after every delete (`CDMTab.lua:597`, `:985`) |
</phase_requirements>

## Project Constraints (from CLAUDE.md and memory)

- Run `stylua .` from repo root after each task; never `sed -i` or shell redirects on `.md`/`.planning` files; check `git ls-files --eol` after editing.
- No flavour-forked files; one TOC. Code must work on Forever (16001) and retail (120100).
- Never overwrite `CHANGELOG.md`; agents do not touch README/CHANGELOG mid-milestone.
- Reminders are buffs: any field rule applies to both reminder kinds unless the user says otherwise (memory `project_reminders_are_buffs`).
- Never write `ns.db` from a read; the running timer may follow live data, the saved value never does (memory `feedback_never_overwrite_user_settings`).
- Typed input is always a user kind; only Suggested makes built-ins (memory `feedback_typed_input_is_user_kind`). The meta edit must not convert a metaReminder into a userReminder.
- Blizzard templates only (`InputBoxTemplate` box as the duration row already uses).
- Upvalue order trap (memory): helpers used by `TRACKER_FIELDS` (`CDMTab.lua:2687`) must be declared above it (hazard comment `CDMTab.lua:2213-2220`); cross-file / before-definition functions go on `ns`.
- Cleanup-phase rule: Phase 101 cleans only this milestone's duplication.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary | Rationale |
|---|---|---|---|
| Lead window predicate | `BuffEngine.lua` (`ns:ReminderInLead`) | Display.lua via `ns:ReminderGate` | One definition both callers share (comment `:1821-1823`) |
| Default lead formula | `BuffEngine.lua` (`ns:DefaultReminderLead`, new) | CDMTab dialog | Constants are file-local in BuffEngine; dialog must not re-derive 0.1/1 |
| Lead time persistence (user kinds) | existing `AddTrackedBuff`/`UpdateTrackedBuff` copy loops | — | `leadTime` not in `ENGINE_OWNED` |
| Lead time persistence (meta) | `ns:UpdateMetaReminderLead` (new, BuffEngine) | routed from `UpdateTrackedBuff` | Phase 76 bag-item precedent |
| Lead field UI | `CDMTab.lua` `TRACKER_FIELDS` | `CreateAddDialog` relevance loop | Field-definition contract |
| Suggested filter | `CDMTab.lua` `ns:RefreshTBTSections` | — | Render-time only |

## Standard Stack

No external packages. WoW API in use is unchanged: `EditBox` via `InputBoxTemplate`
(already used by `BuildDurationRow`, `CDMTab.lua:2229`), `GetTime()`. Tooling: node (present at
`/c/Program Files/nodejs/node`), stylua (`~/.cargo/bin/stylua`). No Lua interpreter on the machine,
so verification is static gates + node scripts + in-game.

## Package Legitimacy Audit

Not applicable: this phase installs no packages.

## Current State Map

### (1) Lead time computation and consumers
- `BuffEngine.lua:1818-1819` `REMINDER_LEAD_FRACTION = 0.1`, `REMINDER_LEAD_MIN = 1` (file-locals).
- `BuffEngine.lua:1824-1834` `ns:ReminderInLead(timer, now)`: false for nil/<=0 `timer.duration`; else
  `expiresAt - now <= max(duration * 0.1, 1)`.
- Caller A, `BuffEngine.lua:978-982` (`ns:GetActiveTimers` loop `for key, proc in pairs(ns.activeTimers)`):
  `ns.reminderAuraID[key] == nil or (proc.section ~= "hidden" and (ns.configOpen or ns.editModeActive or ns:ReminderInLead(proc, now)))`. Hot path; entry is not in hand but `ns.db.trackedBuffs[key]` is one lookup reached only for reminder keys outside config/edit mode (short-circuit).
- Caller B, `BuffEngine.lua:1836-1845` `ns:ReminderGate(key, entry)`: has `entry`.
- `ns:ReminderGate` consumers (unchanged API): `Display.lua:96, 1462, 1474, 1718, 1764`, `BuffEngine.lua:1858` (`ns:ReminderShowsIn`).
- `timer.duration` is the aura's real duration when `ns:RefreshAuraStates` read it readably (`SyncProcToAura`, `BuffEngine.lua:2060-2077`), else the typed one. So today's default is 10% of the *live* duration.

### (2) Add/edit dialog (`CDMTab.lua`)
- `DURATION_UNITS` `:1450`, `DURATION_HINT` `:1454`, `ParseDuration` `:1463-1489`, `FormatDuration` `:1504-1521` (6-char rule, never exponent).
- `BuildDurationRow(row, y, onChange, x)` `:2223-2235` hardcodes the label text "Duration (30, 45s, 2m):"; `ResetDurationBox` `:2237`, `PrefillDurationBox` `:2244`, `ReadDurationBox` `:2254` (returns saved number untouched when text equals prefilled text), `ValidateDurationBox` `:2262`.
- Hooks above `TRACKER_FIELDS`: `CarriesCooldownBuff` `:2280`, `NotItemField` `:2294`, `NotItemOrOverlayEditField` `:2317`, `NotOverlayField`, `OverlayEditField`.
- `TRACKER_FIELDS` `:2687`. General: `overlayScale`, `spellPreview` `:2689`, `spellID` `:2839`, `secrecyBadge` `:2898`, `duration` `:2954-3043` (ADD-05 suggestion pattern in `update`, `:2984-3036`), `overlayNote` `:3050` (comment requires it to stay after `duration`), `overlayHideBuff`, `coverAllRanks` `:3159`. Advanced: `auraID` `:3202`, `keepOnAuraLoss` `:3211`, `endOnCast` `:3252`, `alternatives` `:3284` (visible for `ns.REMINDER_KINDS`, includes META_REMINDER), `castID` `:3307`, `buffEnabled/buffAuraID/buffDuration` `:3319-3390`, `load` `:3394`.
- `EDIT_TITLE_BY_KIND` `:3461-3468` (no META_REMINDER).
- `ValidateAll` `:3702-3718`: validates `field.relevant and field.enabled ~= false`.
- `RefreshState` relevance `:3738-3758`: `relevant = not def.visible or def.visible(state, ctx)`.
- Confirm `:3829-3912`: reads every relevant field with an `entryKey` into `values` + `readKeys`; add -> `ns:AddTrackedBuff(..., {trackerType = ctx.kind, section = "hidden", fields = values})` `:3886`; edit -> `ns:UpdateTrackedBuff(ctx.editingKey, values.spellID, values.duration, values, readKeys)` `:3903`.
- `OpenForAdd` `:3914` (kind from active tab: Reminders tab -> `USER_REMINDER`). `OpenForEdit` `:3956-4020`: overlay branch first; trackers need `ns:IsEditableTracker(entry)` `:3986`; `ctx.kind = entry.trackerType`; `advancedSideTab:Show()`; every field `reset` + `prefill`; META_ITEM opens on Advanced.
- Right-click menu `CDMTab.lua:584-598`: Edit only when `ns:IsEditableTracker(entry)`; Remove calls `ns:RemoveTrackedBuff`.

### (3) Meta (class-buff) reminders
- Kind `metaReminder` (`Core.lua:512`), in `ns.REMINDER_KINDS` (`Core.lua:680`), so buff-like.
- Definitions: `META_REMINDER_DEFS` via `MetaReminderRow` (`Providers.lua:1131-1181`); some rows have `minutes = 0` (e.g. Devotion Aura `Providers.lua:1277`: "no duration ... no lead window").
- Saved entry (minted by `AddSuggestedTracker`, `CDMTab.lua:216-237`): `key, label, duration, section, layoutOrder, trackerType, spellID`. `ns:ApplyMetaReminderDef` (`Providers.lua:1524-1553`) rewrites `duration, coverAllRanks, auraID, keepOnAuraLoss, endOnCast, castID, alternatives` from the def at every rebuild and touches nothing else.
- No edit path: `ns:IsEditableTracker` `BuffEngine.lua:1043-1052` returns false (USER_BUFF/USER_CD/USER_REMINDER/bag item only); comment `:1028-1042` warns that a built-in's 18 Forever alternatives exceed `MAX_CAST_RULE_IDS` (8, `CDMTab.lua:1650`), so the `alternatives` field must be neither validated nor read in a meta edit.
- Orphans: `ns:IsOrphanMetaReminder` `Core.lua:755` (def removed) — exclude from Edit.
- Delete: tile Remove (`CDMTab.lua:596`) and drop on the delete zone (`CDMTab.lua:975-987`, Suggested-origin drags cancel) both call `ns:RemoveTrackedBuff`. "Hide" (`:584-588`) only moves the entry to `hidden`, keeping it (and its `leadTime`).

### (4) Suggested on the Reminders tab
- `CDMTab.lua:1329-1339`: `for _, reminderKey in ipairs(ns:MetaReminderSuggestionKeys()) do suggestedSlot = suggestedSlot + 1; PlaceSuggestedKeyTile(...)`, with no tracked check; comment `:1331-1334` documents the MREM-02 "tile stays ... dragging it again moves" behaviour (origin: `.planning/milestones/v0.5.0-phases/57.4-class-buff-meta-reminders/57.4-02-PLAN.md`).
- `ns:MetaReminderSuggestionKeys` `Providers.lua:1555+` (render time, module array, never per frame).
- Item catalogue precedent `CDMTab.lua:1296-1298` (`if not ns.db.trackedBuffs[itemKey] then`), comment "Once tracked ... drop out of this loop (ITEM-02)".
- Related comment that becomes stale: `CDMTab.lua:976-979` (WR-03: "A class-buff tile stays offered once tracked"). The guard itself stays (it is still correct for Cooldowns-tab meta keys, which keep their tiles by D-07).
- `AddSuggestedTracker`'s "already tracked -> move" branch `CDMTab.lua:173-176` stays: Cooldowns-tab Lust/Trinket/Pot tiles still use it.
- "Tracked" means the entry exists in any section, `hidden` included (same rule as items). A hidden reminder is still draggable from the Not Displayed section.

### (5) SavedVariables and scripts
- No migration needed: `leadTime` is an optional per-entry number, nil = default. No schema-version mechanism is in play (Core.lua `:2074-2103` comments: new optional keys need "no schemaVersion bump").
- `scripts/migrate-dryrun.js`: mirrors migrations; it names Advanced keys (`:305`) but has no whitelist that strips unknown keys. No edit needed; run against the real SavedVariables file as a regression check, plus `--selftest`.
- `scripts/reminders-doc-check.js`: parses `MetaReminderRow` args (`:12-19`); unaffected (no row changes). Run as regression.
- `scripts/aura-read-gate.js`: no aura API is added; must still PASS.
- `docs/REMINDERS.md`: unaffected.

## Architecture Patterns

### Pattern 1: Engine (BuffEngine.lua)
```lua
-- Replace the body at BuffEngine.lua:1824. Both on ns: CDMTab (another file) calls the default.
function ns:DefaultReminderLead(duration)
	local lead = duration * REMINDER_LEAD_FRACTION
	if lead < REMINDER_LEAD_MIN then
		lead = REMINDER_LEAD_MIN
	end
	return lead
end

function ns:ReminderInLead(timer, now, entry)
	local duration = timer.duration
	if not duration or duration <= 0 then
		return false
	end
	local lead = entry and entry.leadTime
	if type(lead) ~= "number" or lead <= 0 then
		lead = ns:DefaultReminderLead(duration)
	end
	return timer.expiresAt - now <= lead
end
-- callers: ns:ReminderInLead(proc, now, ns.db.trackedBuffs[key])   (GetActiveTimers, :980)
--          ns:ReminderInLead(timer, GetTime(), entry)               (ReminderGate, :1844)
```
`ns:DefaultReminderLead` must sit after the two `local` constants (`:1818-1819`). A duration-less
timer still never leads (Devotion Aura behaviour unchanged).

### Pattern 2: `leadTime` dialog field (CDMTab.lua)
- Give `BuildDurationRow` an optional `labelText` 5th argument (default the current text), so the
  lead row is a copy of the duration row: `BuildDurationRow(row, y, onChange, 16, "Lead time (30, 45s, 2m):")`. Keep it above `TRACKER_FIELDS`.
- Insert the def directly after `duration` (`:3043`), before `overlayNote`: `id = "leadTime"`, `entryKey = "leadTime"`, `tab = "general"`, `visible = function(_, ctx) return ns.REMINDER_KINDS[ctx.kind] == true end`, `metaReminder = true` (Pattern 3).
- `build`: capture `dialog.GetFieldState("duration")` as `state.durationState`.
- `reset`: `ResetDurationBox(state)`; `state.suggestionText = nil`; `state.suggestedFor = nil`.
- `prefill(state, entry)`: if `type(entry.leadTime) == "number"` then `PrefillDurationBox(state, entry.leadTime)` (suggestion cleared, so `update` never overwrites it); else leave empty so `update` fills the default.
- `update(state, ctx)`: the ADD-05 pattern (`:3011-3035`): `local d = ReadDurationBox(state.durationState)`; return if `d == state.suggestedFor`; record it; if the box text is `""` or equals `state.suggestionText`, write `FormatDuration(ns:DefaultReminderLead(d))` (or `""` when `d` is nil / `<= 0`), dropping a suggestion longer than 6 letters. The lead box follows the Duration box until the user types in it.
- `read = ReadDurationBox` (exact saved number when untouched: LEAD-02).
- `validate`: `ValidateDurationBox(state, "Enter a lead time")`, then reject `lead >= d` when the duration reads a positive number ("Lead time must be shorter than Duration"). Disabled Save is the house style (discretion item settled: reject, do not clamp).
- Result for user kinds: `values.leadTime` flows through `fields` into the entry on Add and through `readKeys` on Edit, no engine edit.

### Pattern 3: Meta-reminder lead-only edit (Phase 76 shape)
- `BuffEngine.lua` `ns:IsEditableTracker`: also true for `kind == ns.KIND.META_REMINDER and not ns:IsOrphanMetaReminder(entry) and (entry.duration or 0) > 0` (a permanent aura has no lead window, so no Edit). Update the comments at `:1028-1042` and `CDMTab.lua:584-588`.
- `BuffEngine.lua` `ns:UpdateMetaReminderLead(key, fields, fieldKeys)` on `ns`, modelled on `ns:UpdateTrackedItemBuff` (`:1329`): re-check entry/kind; write only when `"leadTime"` is in `fieldKeys`; accept a positive number below `entry.duration`, else return `false, reason` writing nothing; never re-key, never touch duration/alternatives/castID; `ns:MarkTrackersDirty()` / `ns:UpdateDisplay()` nil-guarded like its siblings. Route it in `ns:UpdateTrackedBuff` beside the bag-item route at `:1479`, before the spell-ID/duration checks.
- `CDMTab.lua` relevance (`:3740`): `relevant = (not def.visible or def.visible(state, ctx)) and (ctx.kind ~= ns.KIND.META_REMINDER or def.metaReminder == true)`. Flag `metaReminder = true` on `spellPreview` (display), `duration` (shown greyed for context and the default) and `leadTime`. Everything else (spellID, coverAllRanks, alternatives, castID, auraID, load ...) is not relevant: not shown, not validated, not read, so the 18-ID alternatives never hit `MAX_CAST_RULE_IDS`.
- Grey `duration` for a metaReminder: extend its `enabled` hook (`NotItemField` is shared with `coverAllRanks`/`load`; either widen it to `NotBuiltInField` returning false for META_ITEM and META_REMINDER, or give `duration` its own hook). A greyed field is still read but not validated (`:3706`).
- `spellPreview` reads the `spellID` state's box, which `OpenForEdit` prefills for every field even when not relevant (`:3998-4004`), so the portrait/name still show. Verify in game.
- `OpenForEdit`: `advancedSideTab:SetShown(ctx.kind ~= ns.KIND.META_REMINDER)`; `EDIT_TITLE_BY_KIND[ns.KIND.META_REMINDER] = "Edit Reminder"`; stays on General.
- The confirm handler needs no branch: edit already calls `ns:UpdateTrackedBuff`, which routes.

### Pattern 4: SUG-03 (CDMTab.lua:1336)
```lua
for _, reminderKey in ipairs(ns:MetaReminderSuggestionKeys()) do
	if not ns.db.trackedBuffs[reminderKey] then
		suggestedSlot = suggestedSlot + 1
		PlaceSuggestedKeyTile(section, reminderKey, suggestedSlot)
	end
end
```
Rewrite the comment at `:1331-1334` (SUG-03 reverses MREM-02; moving is done with the placed tile)
and the WR-03 comment at `:976-979`.

### Anti-Patterns to Avoid
- Saving the 10% default into existing entries at load or migration: forbidden (never write `ns.db` from a read; never-edited reminders keep today's behaviour).
- Re-deriving `0.1` / `1` in CDMTab: use `ns:DefaultReminderLead`.
- Caching the lead on the proc: an edit would leave running timers stale; read `entry.leadTime` per call (one field read).
- Making the meta edit call `ns:AddTrackedBuff` or change `trackerType`.
- A file-local helper declared below `TRACKER_FIELDS` or below a caller (upvalue trap).

## Don't Hand-Roll

| Problem | Don't Build | Use Instead |
|---|---|---|
| Parse/format durations | new parser | `ParseDuration` / `FormatDuration` / `Read/Validate/Prefill/ResetDurationBox` |
| Suggest-until-typed behaviour | new state machine | `duration` field's ADD-05 `suggestionText` pattern |
| Built-in partial edit | new dialog | Phase 76 route (`IsEditableTracker` + `UpdateTrackedBuff` routing + dedicated writer) |
| Hide tracked tiles | new tracked index | `ns.db.trackedBuffs[key]` check, as items do |

## Runtime State Inventory

Not a rename phase. Stored data: new optional `leadTime` on `TerribleBuffTrackerDB.trackedBuffs[key]`, no migration (nil = default). Live service config, OS-registered state, secrets: none. Build artifacts: none (Lua loads from source; no TOC change, so `/reload` suffices).

## Common Pitfalls

1. **Default no longer "exactly as today" if saved eagerly.** Today's default uses the aura-synced `timer.duration`; a saved default uses the typed duration. Locked decision saves it on confirm, so this only differs for a reminder the user opened and saved whose live aura length differs from the typed Duration. Never-edited entries stay nil. Document, do not work around.
2. **Alternatives cap.** A meta reminder's 18 alternatives fail `ValidateSpellList` (cap 8). The central relevance rule must exclude `alternatives` for META_REMINDER (gate below).
3. **Upvalue order.** `BuildDurationRow` change and any new hook must stay above `CDMTab.lua:2687`; `ns:UpdateMetaReminderLead` must be on `ns` (called from `UpdateTrackedBuff` at `:1468`, likely declared elsewhere).
4. **Secret values.** No new secret reads: `timer.duration` is only ever set from readable reads (`ns:ReadableAuraExpiry`) or the typed value, and `leadTime` comes from an EditBox. Keep the `type(lead) == "number"` guard; never compare an aura field directly.
5. **Hot path.** The `GetActiveTimers` lookup must stay inside the short-circuited reminder branch; no table allocation, no string work.
6. **`ApplyMetaReminderDef` regressions.** A future "reset unknown keys" there would silently wipe `leadTime`; gate it.
7. **Forever vs retail.** Pure Lua plus `InputBoxTemplate`; both clients. Retail metaReminder rows exist (e.g. `Providers.lua:1277`, duration 0 so no Edit). Test the meta edit on Forever (class buffs) and the user reminder lead on both.
8. **FormatDuration readback.** A typed `1.5m` reads back as `90` (same as Duration today). "Reads back exactly as typed" is satisfied as a value; flag to the user if they expect the unit preserved.
9. **CRLF / stylua.** `stylua .`; do not place comments inside multi-line expressions (CRCRLF trap); check `git ls-files --eol CDMTab.lua BuffEngine.lua`.

## Recommended Plan Split

- **Wave 1, Plan 99-01 (BuffEngine.lua only; LEAD-01/02/03 engine):** `ns:DefaultReminderLead`, `ns:ReminderInLead(timer, now, entry)` + both callers, `ns:IsEditableTracker` admits non-orphan META_REMINDER with duration > 0, `ns:UpdateMetaReminderLead` + route in `ns:UpdateTrackedBuff`, comments.
- **Wave 1, Plan 99-02 (CDMTab.lua Suggested only; SUG-03):** tracked guard + the two comments. Parallel-safe with 01 (different file) but must merge before 03 edits CDMTab.
- **Wave 2, Plan 99-03 (CDMTab.lua dialog; LEAD-01/02/03 UI):** `BuildDurationRow` label arg, `leadTime` field, `metaReminder` relevance rule + flags, duration greyed for META_REMINDER, edit title, Advanced tab hidden, right-click comment. Ends with an in-game checkpoint (user is AFK: record as a Phase 102 testing item rather than blocking).

## Verify Gates (each FAILS against current source; run from repo root in Git Bash)

```bash
grep -q "function ns:DefaultReminderLead" BuffEngine.lua                                  # 01
grep -q "entry.leadTime" BuffEngine.lua                                                    # 01
grep -q "ReminderInLead(proc, now, ns.db.trackedBuffs\[key\])" BuffEngine.lua              # 01
grep -q "ReminderInLead(timer, GetTime(), entry)" BuffEngine.lua                           # 01
grep -q "function ns:UpdateMetaReminderLead" BuffEngine.lua                                # 01
test "$(awk '/^function ns:IsEditableTracker/,/^end/' BuffEngine.lua | grep -c META_REMINDER)" -ge 1   # 01
test "$(awk '/^function ns:UpdateTrackedBuff/,/^end/' BuffEngine.lua | grep -c UpdateMetaReminderLead)" -ge 1  # 01
awk '/MetaReminderSuggestionKeys\(\)\) do/,/PlaceSuggestedKeyTile\(section, reminderKey/' CDMTab.lua | grep -q "trackedBuffs\[reminderKey\]"  # 02
! grep -q "A tile stays after its reminder exists" CDMTab.lua                              # 02
grep -q 'id = "leadTime"' CDMTab.lua && grep -q 'entryKey = "leadTime"' CDMTab.lua        # 03
grep -q "ns:DefaultReminderLead(" CDMTab.lua                                               # 03
grep -q "def.metaReminder" CDMTab.lua                                                      # 03
grep -q '\[ns.KIND.META_REMINDER\] = "Edit Reminder"' CDMTab.lua                           # 03
test "$(grep -n 'id = "leadTime"' CDMTab.lua | cut -d: -f1)" -gt "$(grep -n 'id = "duration"' CDMTab.lua | cut -d: -f1)" -a \
     "$(grep -n 'id = "leadTime"' CDMTab.lua | cut -d: -f1)" -lt "$(grep -n 'id = "overlayNote"' CDMTab.lua | cut -d: -f1)"  # 03 placement
```
Guard gates (pass now and must still pass after):
```bash
test "$(awk '/^function ns:ApplyMetaReminderDef/,/^end/' Providers.lua | grep -c leadTime)" -eq 0
! grep -n "REMINDER_LEAD_FRACTION\|0\.1 \*\|\* 0\.1" CDMTab.lua
node scripts/aura-read-gate.js && node scripts/aura-read-gate.js --selftest
node scripts/reminders-doc-check.js && node scripts/reminders-doc-check.js --selftest
node scripts/migrate-dryrun.js --selftest
stylua --check . && git ls-files --eol BuffEngine.lua CDMTab.lua   # expect i/crlf w/crlf
```
Before executing, run every gate against current source: the "fails now" set must fail, for the
right reason (memory `gsd_planner_html_entities_in_verify`); use literal `&&`, never `&amp;&amp;`.

## Environment Availability

| Dependency | Required By | Available | Fallback |
|---|---|---|---|
| node | gate scripts | yes | — |
| stylua | formatting | yes (`~/.cargo/bin`) | — |
| Lua interpreter | unit tests | no | static gates + in game (Phase 102) |
| WoW clients | behaviour checks | user's machine, user AFK | defer to Phase 102 testing pass |

Validation Architecture: skipped (`workflow.nyquist_validation: false` in `.planning/config.json`).

## Security Domain

Input validation (ASVS V5) is the only applicable area: the lead box accepts only what
`ParseDuration` parses, max 6 letters, positive, below Duration; the engine writer re-validates
(`ns:UpdateMetaReminderLead` refuses non-numbers). No auth, sessions, crypto or network.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | Rejecting `lead >= duration` (not clamping) is acceptable | Pattern 2 | User may prefer clamp; message-only change |
| A2 | Meta edit shows the greyed Duration and spell preview beside the lead box | Pattern 3 | Cosmetic; CONTEXT allows either form |
| A3 | Permanent (duration 0) meta reminders get no Edit | Pattern 3 | They have no lead window today, so no behaviour lost |
| A4 | "Tracked" includes the `hidden` section, matching items | (4) | A hidden reminder's tile would not appear in Suggested; it stays draggable from Not Displayed |
| A5 | `spellPreview` renders from the prefilled but non-relevant `spellID` box | Pattern 3 | If not, also flag `spellID` `metaReminder = true` and grey it |

## Open Questions (RESOLVED)

1. Should the lead box keep following Duration after an edit of a reminder that had a saved
   `leadTime`? Recommendation: no; a saved value is the user's (prefill clears the suggestion).
   RESOLVED: no; prefill clears the suggestion (99-03).

## Sources

### Primary (HIGH confidence)
- `BuffEngine.lua` 963-982, 1028-1052, 1101-1145, 1232-1238, 1272-1312, 1329-1380, 1468-1556, 1805-1858, 2050-2077
- `CDMTab.lua` 169-240, 575-598, 960-1000, 1149-1160, 1280-1339, 1450-1521, 2213-2330, 2687-3400, 3457-3468, 3698-3760, 3829-3912, 3956-4020
- `Providers.lua` 1116-1181, 1277, 1524-1569; `Core.lua` 512, 652-700, 755-760
- `scripts/migrate-dryrun.js`, `scripts/reminders-doc-check.js`, `scripts/aura-read-gate.js` headers
- `.planning/milestones/v0.5.0-phases/57.4-class-buff-meta-reminders/57.4-02-PLAN.md` (MREM-02 origin)

## Metadata

**Confidence breakdown:** stack HIGH (no new deps); architecture HIGH (precedents in-tree); pitfalls HIGH except A5 (MEDIUM, needs in-game).
**Research date:** 2026-12-01. **Valid until:** next edit to CDMTab.lua/BuffEngine.lua (line numbers drift).
