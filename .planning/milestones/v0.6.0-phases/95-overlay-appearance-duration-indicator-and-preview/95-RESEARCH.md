# Phase 95: Overlay Appearance, Duration Indicator and Preview - Research

**Researched:** 2026-11-30
**Domain:** WoW addon Lua (Midnight retail + Forever), TBT's proc overlay frames, CDM tab dialog, Merge Mode
**Confidence:** MEDIUM-HIGH (drain mechanism and integration points verified in source and by the Forever probe; mirrored-half drain and PROC-11 are in-game-unverified)

<user_constraints>
## User Constraints (from 95-CONTEXT.md)

### Locked Decisions
- Appearance (PROC-04) is edited through the same edit flow trackers use (right-click -> Edit on the tile, the tracker dialog). Blizzard templates only: multi-choice via radio dropdown (WowStyle1DropdownTemplate), no custom widgets.
- Art: radio dropdown over the textures TBT ships (placeholder only until Phase 96); the picker must list whatever is in the shipped set without code changes per texture.
- Colour: Blizzard's ColorPickerFrame, with a reset to the default (white / the proc's default).
- Size: scale slider, 50%-200%, 100% = Blizzard's size.
- Position: radio dropdown of Blizzard's positions (Center, Left, Right, Top, Bottom, TopLeft, TopRight, Left + Right, Top + Bottom, and LeftOutside/RightOutside if Phase 94 supports them). Configured in TBT's CDM tab, never in Edit Mode.
- Values persist across logout/login; a typed/selected value is never rewritten from a read.
- Duration indicator (PROC-05): per overlay none / down / up / left / right. With none the art stays whole. Bright art drawn whole + a darkened copy of the same art as a StatusBar on top filling over the ELAPSED part. `StatusBar:SetMinMaxValues(t0, item.auraDataCached.expirationTime)` (secret accepted), `SetValue(GetTime())` each tick; t0 = the moment the overlay saw the aura appear. No arithmetic on a secret value anywhere.
- Direction = StatusBar orientation + fill style; the mirrored second texture of Left + Right / Top + Bottom must drain mirrored correctly.
- Refresh/re-proc: when the CDM replaces `auraDataCached` (plain table reference change) or the aura instance changes, restart t0. Blocked: `C_UnitAuras.GetAuraDuration`, `StatusBar:SetTimerDuration`, every `Cooldown:SetCooldown*`, `LuaCurveObject:Evaluate`.
- Cheap tick: one shared throttled OnUpdate (20-30 Hz) driving only visible overlays; no per-frame allocation.
- Preview (PROC-07): while the CDM settings window is open every overlay in the active section shows in its current look without the proc, with a looping fake drain; closing removes the previews. Follow the existing preview pattern. Overlapping previews are acceptable.
- PROC-11 (optional): per-overlay checkbox, off by default; while set, the matching CDM item is not shown in TBT's Merge Mode display. Only in Merge Mode, only via MergeReanchor's plain C setters / slot layout. Outside Merge Mode no effect and the tooltip says so. The CDM keeps tracking the buff. Drop with a recorded reason if it cannot be done cleanly.

### Claude's Discretion
- Exact slider step, dropdown labels, layout of the appearance controls in the dialog; preview loop length.

### Deferred Ideas (OUT OF SCOPE)
- None.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| PROC-04 | Per-overlay art, colour, size, position, editable later through the tracker edit flow | Sections "SavedVariables", "Art registry", "Dialog integration" |
| PROC-05 | Duration indicator none/down/up/left/right, secret-safe, in combat | Sections "Drain engine", "StatusBar direction mapping", "Refresh detection" |
| PROC-07 | Preview while the CDM settings window is open | Section "Preview integration" |
| PROC-11 | Optional hide of the buff's CDM item in Merge Mode | Section "PROC-11 verdict" |
</phase_requirements>

## Summary

All Phase 94 pieces this phase extends are in `ProcOverlays.lua` (754 lines) and `CDMTab.lua`. Overlay records live in `ns.db.overlays[key]` (`userOverlay:<spellID>`), shape `{ spellID, section, layoutOrder [, position, scale] }`; `ns:OverlayPosition` / `ns:OverlayScale` already resolve defaults at read time (Top, 1) and `ns:ShowOverlayArt` already re-applies geometry on every `ns:RefreshOverlays`. Phase 95 adds four more optional record fields (`art`, `color`, `indicator`, `hideBuff`), a drain engine in `ProcOverlays.lua`, an overlay mode of the edit dialog (`OpenForEdit` currently returns at once for an overlay key, CDMTab.lua:3357-3362; the tile menu has no Edit entry, CDMTab.lua:493-552), an art registry table, and a preview switch called from `StartPreview`/`StopPreview` (CDMTab.lua:40-58).

The drain is the probe's proven shape (`tools/TBTProbe/ProcProbe.lua` `EnsureProcFrame` 352-410, `SetArt` 442-480): art texture whole, a StatusBar child of the same art with a dark desaturated fill, `SetMinMaxValues(t0, expirationTime)` + `SetValue(GetTime())`. TBT's art frames inherit `SpellActivationOverlayTemplate`, whose animations (alpha fade, scale pulse) are frame-level, so a StatusBar child inherits both for free [VERIFIED: wow-ui-source Blizzard_FrameXML/SpellActivationOverlay.xml].

PROC-11 verdict: KEEP, implemented as "do not publish/attach the entry", not as alpha. One predicate on ns read by `ns:RefreshMergeShownSlots`; the existing flush then returns Blizzard's frame to its parked viewer with no new setter. It stays in the CDM pool, so the overlay's field reads keep working. Details and the fallback under "PROC-11 verdict".

**Primary recommendation:** Extend `ProcOverlays.lua` in place (no new Lua file, no TOC change), keep every new function on `ns`, store only user-selected values (all new fields nil until set), and add overlay branches to the existing dialog contract (`NotOverlayField` mirror: `OverlayOnlyField`) rather than a second dialog.

## Project Constraints (from CLAUDE.md)
- No CLEU; no mixin method call / field write / SetParent on a CDM frame; `issecretvalue()` before compare/concat; no arithmetic on secrets.
- One TOC, no flavour-forked file; capability checks, not client checks (`ns.CLIENT_IS_FOREVER` only sanctioned test). Adding a Lua file means a TOC edit and a full client restart: avoid by editing `ProcOverlays.lua`.
- `stylua .` after tasks; CRLF files; never `sed -i` or shell redirect on `.md`/`.planning`; do not touch CHANGELOG.md/README.md; deploy with `./scripts/install.bat`.
- Cross-file or called-before-defined functions go on `ns` (file-local upvalue order trap).
- Blizzard templates only for UI; typed/selected user values never rewritten from a read.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Appearance data + defaults | `ProcOverlays.lua` (data API) | Core.lua seed (unchanged) | Defaults resolved at read time, never stamped |
| Art/colour/scale/position/indicator editing | `CDMTab.lua` dialog (TRACKER_FIELDS) | ProcOverlays.lua `ns:SetOverlayField`-style writer | Dialog contract drives all fields; engine owns validation |
| Drawing + drain | `ProcOverlays.lua` | Blizzard `SpellActivationOverlayTemplate` | TBT-owned frames only; template gives fade/pulse |
| Drain input (expiration) | CDM item frame field read (`auraDataCached`) | — | Only secret-safe route; read-only |
| Preview | CDMTab `StartPreview`/`StopPreview` -> `ns:SetOverlayPreview` | ProcOverlays tick | Reuses `ns.configOpen` open/close detection |
| PROC-11 hide | `MergeMode.lua` publish pass | `MergeReanchor.lua` flush (existing) | Slot not published -> frame released by existing flush |

## Standard Stack

No new libraries. Everything is Blizzard API/templates already used in the repo.

| Piece | Source | Evidence |
|-------|--------|----------|
| Radio dropdown | `WowStyle1DropdownTemplate` + `SetupMenu` + `CreateRadio`; reuse file-local `SetupRadioMenu(dropdown, choices, isSelected, setSelected)` CDMTab.lua:1601 | used by `load` field CDMTab.lua:2818 |
| Slider | `MinimalSliderWithSteppersTemplate` via `Init(value, min, max, steps, formatters)` (Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua:126); TBT precedent `AddSlider` EditModeFrames.lua:405-434 with `ShowAsPercentage` :347 and the `tbtInitializing` guard | [VERIFIED: source] |
| Colour | `ColorPickerFrame:SetupColorPickerAndShow(info)`; info = `{ r, g, b, swatchFunc, cancelFunc, hasOpacity=false }`; read `ColorPickerFrame:GetColorRGB()` in swatchFunc and `GetPreviousValues()` in cancelFunc | [VERIFIED: Blizzard_SettingControls.lua:1070-1095, ChatConfigFrame.lua:1535-1550] |
| Drain | `CreateFrame("StatusBar")`, `SetOrientation`, `SetFillStyle`/`SetReverseFill`, `SetStatusBarTexture`, `SetMinMaxValues`, `SetValue` | probe, in combat on Forever |

### Package Legitimacy Audit
No external packages are installed in this phase. Packages removed: none. Packages flagged: none.

## Architecture Patterns

### System architecture (data flow)

```
CDM item frame (pool of 4 viewers) --field reads--> PollTick (10 Hz, existing)
   item.cooldownID / auraInstanceID / auraDataCached
        | presence + item ref per key
        v
 ns:ShowOverlayArt(key)  -- applies art, colour, scale, position, indicator
        |                       ^ ns:RefreshOverlays() after any edit / Save
        v
 art frame(s) [1 or 2]  = SpellActivationOverlayTemplate frame
    |-- .texture   bright art (whole)
    '-- .shade     StatusBar child, same art, dark, fills over ELAPSED
        ^
 DrainTick (one shared OnUpdate, 25 Hz, only while a drain list is non-empty)
    per key: exp = item.auraDataCached.expirationTime (secret ok)
             shade:SetMinMaxValues(t0, exp); shade:SetValue(GetTime())
 Preview: CDMTab StartPreview/StopPreview -> ns:SetOverlayPreview(bool)
    -> same frames, fake range (0..LOOP), value = elapsed mod LOOP
```

### Recommended structure
Keep everything in the existing files: `ProcOverlays.lua` (registry, accessors, drain, preview, setters), `CDMTab.lua` (fields + menu Edit entry + confirm branch + 2 calls in Start/StopPreview), `MergeMode.lua` (one predicate call in `RefreshMergeShownSlots`), `scripts/` (one node check). No new TOC entry.

### SavedVariables: what Phase 94 uses and what to add
Phase 94: `ns.db.overlays[key] = { spellID, section, layoutOrder, position?, scale? }` (seeded idempotently in Core.lua ADDON_LOADED; no schema bump). `ns.OVERLAY_SECTION_KEY = "overlays"`, other section `"hidden"`.

Add (all absent until the user sets them; accessors resolve defaults; never stamp on login, never written from a read):

| Field | Type | Meaning | Default when nil |
|-------|------|---------|------------------|
| `position` | string key of `ns.OVERLAY_POSITIONS` | exists already | `ns.OVERLAY_DEFAULT_POSITION` ("Top") |
| `scale` | number, FRACTION (0.5-2.0) | exists already; slider shows 50-200 % and stores value/100 so `ns:OverlayScale` (ProcOverlays.lua:99) stays unchanged | 1 |
| `art` | string registry id | picker choice | registry default (placeholder row) |
| `color` | `{ r, g, b }` numbers 0-1 | ColorPicker result | art row's `defaultColor`, else white |
| `indicator` | `"down"\|"up"\|"left"\|"right"` | absent = none | none |
| `hideBuff` | `true` | PROC-11 | off |

Rules: a Reset-colour action sets `color = nil` (an explicit user action, allowed). Do not store `"none"`/`1`/white to mean default (the `load` field precedent stores nil for default, CDMTab.lua:2859). Validate on read: wrong type or unknown id falls back to default, never rewritten. Add a case to `scripts/migrate-dryrun.js --selftest` proving a record with each new field survives two logins deep-equal and a record without them gains none.

New accessors (all `function ns:...`, ProcOverlays.lua, beside `ns:OverlayPosition`): `ns:OverlayArt(entry)` (returns the registry row), `ns:OverlayColor(entry)` -> r,g,b, `ns:OverlayIndicator(entry)` -> string|nil, plus one writer `ns:SetOverlayAppearance(key, fields)` that assigns only the keys passed, then `ns:RefreshOverlays()`. Validation of an unknown art id/position/indicator in the writer (refuse, do not coerce).

### Art registry (picker without per-texture code)
WoW addons cannot list a folder at runtime. Installer and packager already ship every `.blp/.tga` under `Media/Textures` with no list (`scripts/install.ps1` 63-90, INST-10; `.pkgmeta` ignores only `Media/Source`; TOC lists Lua/XML only). So the only data-driven lever is ONE table:

```lua
-- ProcOverlays.lua, above PlaceArt. One row per shipped overlay texture; the picker, the
-- renderer and scripts/overlay-art-check.js all read this and nothing else.
ns.OVERLAY_ART = {
  { id = "placeholder", label = "Placeholder (solid)", path = "Interface\\Buttons\\WHITE8X8",
    defaultColor = { 1, 0.82, 0 }, defaultAlpha = 0.35 },
  -- Phase 96 adds rows here: { id = "arcane_missiles", label = "Arcane Missiles",
  --   file = "overlay_arcane_missiles" }  -> Interface\AddOns\TerribleBuffTracker\Media\Textures\overlay_arcane_missiles
}
```

- Texture path built from `file` with the same helper CDMTab uses for tab icons (`TabIcon`, CDMTab.lua:15; reuse via a shared `ns:MediaTexturePath(name)`, or duplicate the one concatenation, do not invent a second root).
- Naming convention `Media/Textures/overlay_*.blp` so a checker can tell overlay art from tab icons (`icon_*`, `tbt_icon_banner`).
- Add `scripts/overlay-art-check.js` (model: `scripts/reminders-doc-check.js` with `--selftest`): every `overlay_*.blp` in `Media/Textures` has exactly one `file =` row, every row's file exists. Phase 96 then adds "a file + a row" and the check proves both. The current repo has zero overlay_* files, so the check passes with only the placeholder row.
- Placeholder row replaces the hard-coded gold tint in `PlaceArt` (ProcOverlays.lua:197-199): `defaultColor`/`defaultAlpha` live on the row so the user's colour overrides RGB while alpha stays the row's.
- Forever does not error on a missing texture: `SetTexture` returns true and `GetTexture()` is nil (probe: `SetArt` "Resolved", ProcProbe.lua:432-441). After `SetTexture`, if `GetTexture()` is nil/secret-free-nil, fall back to the placeholder row so a typo/missing file draws something visible.

### Drain engine (PROC-05)

Per art slot (frame `slots[i]` from `SlotsFor(key)`), created lazily only when the indicator is not none:

```lua
-- Source: probe EnsureProcFrame/SetArt (user-verified on Forever, in combat) + Blizzard StatusBar API
local function EnsureShade(frame)
  local bar = frame.shade
  if not bar then
    bar = CreateFrame("StatusBar", nil, frame)   -- child: inherits the template's alpha fade and pulse scale
    bar:SetAllPoints(frame)
    bar:SetFrameLevel(frame:GetFrameLevel() + 1)
    frame.shade = bar
  end
  return bar
end
-- art apply (once per ShowOverlayArt, not per tick):
bar:SetStatusBarTexture(path)             -- same file as frame.texture
local fill = bar:GetStatusBarTexture()
fill:SetDesaturated(true)
fill:SetVertexColor(SHADE, SHADE, SHADE, 1)   -- SHADE = 0.22 (probe constant)
bar:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
```

Tick (per visible drain key, per slot; module tables, no closures, no allocation):

```lua
local cached = item.auraDataCached
if not issecretvalue(cached) and type(cached) == "table"
   and (not canaccesstable or canaccesstable(cached)) then
  local exp = cached.expirationTime       -- may be secret: only passed to the C setter
  if exp ~= nil then                      -- ~= nil on a secret is allowed? NO: guard first
```
Use `if issecretvalue(exp) or exp ~= nil then` (the same shape Phase 94 uses for `instance`, ProcOverlays.lua:520) and then `bar:SetMinMaxValues(t0, exp); bar:SetValue(now)`. Never `exp > x`, `exp - t0` or `tostring(exp)`. For a readable exp (out of combat) also skip when `exp <= t0` or `exp == 0` (no-duration aura): hide the shade so a permanent buff is not drawn fully dark. For a secret exp that case cannot be told apart (see Pitfall 5).

Throttle: one `drainFrame` (module-level `CreateFrame("Frame")`) with `OnUpdate` at 0.04 s (25 Hz), set only while `drainCount > 0` (preview or any shown key with an indicator), cleared otherwise, exactly like `UpdatePoll` (ProcOverlays.lua:547). Iterate a module-level array of drain keys (wiped/rebuilt on show/hide/refresh edges, never per tick); `GetTime()` called once per tick.

### StatusBar direction mapping
"down" means the dark shade's front moves downward, starting at the top edge (it covers the ELAPSED part, then the art above it is gone first, matching "the art loading down").

| Indicator | Orientation | Fill style | Shade starts at | Evidence |
|-----------|-------------|------------|-----------------|----------|
| down | VERTICAL | `Enum.StatusBarFillStyle.Reverse` | top | probe default `fill = "Reverse"`, comment "must grow from the top"; user saw it drain correctly [probe doc, PROC-STACKS-PROBE.md:22-26] |
| up | VERTICAL | `Standard` | bottom | inferred opposite of the verified case |
| right | HORIZONTAL | `Standard` | left | API docs: Standard = left-to-right [CITED: SimpleStatusBarConstantsDocumentation.lua:13] |
| left | HORIZONTAL | `Reverse` | right | docs: Reverse = right-to-left [CITED: same :16] |

Caveats: the generated docs text calls vertical Standard "top-to-bottom", which contradicts the probe author's note and the user-observed Reverse = top-down; trust the in-game result for "down" = Reverse and treat "up" = Standard as ASSUMED until the Phase 102 pass. Capability fallback when `SetFillStyle`/`Enum.StatusBarFillStyle` is missing: `bar:SetReverseFill(true/false)` (documented, `AllowedWhenUntainted`, SimpleStatusBarAPIDocumentation.lua:262). Put the mapping in ONE table `DRAIN = { down = { vertical = true, reverse = true }, ... }` so a wrong guess is a one-line flip.

### Mirrored second texture (Left + Right, Top + Bottom, LeftRightOutside)
`PlaceArt` flips the bright texture via `SetTexCoord` for `H_FLIPPED` (Right, RightOutside) and `V_FLIPPED` (Bottom) (ProcOverlays.lua:188-196). Two separate problems:

1. Direction. Define the indicator in ART space (the unflipped picture). For a flipped half invert the flipped axis so the pair drains as one mirrored picture: horizontal flip swaps left<->right, vertical flip swaps up<->down. Vertical indicators on an H-flipped half and horizontal ones on a V-flipped half are unchanged. Keep this as `frame.flipH/flipV` booleans set in `PlaceArt`, read when choosing fill style. (Conservative choice, see A3.)
2. Texture. The shade's fill texture must carry the same mirrored coordinates. A StatusBar's fill texture normally has its own texcoords cropped by the bar, so `SetTexCoord` on `bar:GetStatusBarTexture()` may be overwritten on each value change (no Blizzard source sets texcoords on a status bar fill; I found none in wow-ui-source). Plan: apply the flip with `SetTexCoord` right after `SetStatusBarTexture` and re-apply on show; verify in game (Phase 102) that the mirrored half's shade grows over the matching part of the mirrored art. Documented fallback if it does not hold: for a flipped half with an indicator, draw the shade for that half by inverting only the fill direction on an UNflipped-art shade is wrong visually, so instead hide that half's shade and drain only the unflipped half (records the limitation in the SUMMARY). This is the single largest verification risk of the phase [ASSUMED]; do not claim it works until seen.

### Refresh / re-proc detection
- The drain tick re-reads `item.auraDataCached` each tick anyway; compare the table REFERENCE with the one stored for the key: `if cached ~= lastCached[key] then lastCached[key] = cached; t0[key] = now end` (reference compare of two non-secret tables; guard `issecretvalue(cached)` first). Cost: one table lookup per slot per tick, no allocation.
- Also `item.auraInstanceID`: compare only when both old and new are non-secret (`not issecretvalue(a) and not issecretvalue(b) and a ~= b`); a secret instance cannot be compared, so reference change is the primary signal.
- t0 also resets on the presence edge (not shown -> shown) in `PollTick`.
- UNKNOWN: whether the CDM actually replaces `auraDataCached` on a refresh (probe run 5 was meant to learn it; no result is recorded in PROC-STACKS-PROBE.md). If it mutates in place, a refresh keeps the old t0 but `SetMinMaxValues(t0, newExp)` is re-read every tick, so the bar's right edge is still correct; only the elapsed origin is stale (the shade jumps further than it should). Acceptable degradation; record it.
- Keep the item reference per key: `PollTick` already walks `item` objects with `cooldownIDToKey` (ProcOverlays.lua:514-529); add `itemByKey[key] = item` there (a TBT table holding a reference; no field written on the item). Before using it in the drain tick verify `item.cooldownID == cooldownIDByKey[key]` (a recycled pool frame must not drive the wrong overlay) and clear the entry when presence ends.

### Preview integration (PROC-07)
- Pattern to follow: `ns.configOpen` is set by `StartPreview` (CDMTab.lua:40-53) and cleared by `StopPreview` (:55-58), driven by the 0.5 s `cdmWatcher` (CDMTab.lua ~3970-3991) that sees `CooldownViewerSettings:IsVisible()`. `ns.previewTimers` is the BUFF timer table (BuffEngine.lua:14, :1659): do NOT put overlay keys in it (Display and `ns:GetActiveTimers` expect tracker keys and durations). "Follow the pattern" = hook the same two functions.
- Add `ns:SetOverlayPreview(on)` (ProcOverlays.lua) and call it from `StartPreview` after `ns.configOpen = true` and from `StopPreview`. It sets a module `previewing` flag, resets `previewStart = GetTime()`, calls `ns:RefreshOverlays()`.
- PollTick change (ProcOverlays.lua:532-542): `wanted = entry.section == active and (presentNow[key] or previewing)`. The hide branch (`elseif shownKeys[key]`) naturally hides previews at close, with Blizzard's fade-out.
- `ns:ShowOverlayArt(key, silent)`: skip `PlaySound` while previewing and no real presence (sound is played only on the not-shown -> shown edge, ProcOverlays.lua:242-247). Compute `silent = previewing and not presentNow[key]` at the call site.
- Real beats preview: while `presentNow[key]` the drain uses the real item; otherwise the fake range `SetMinMaxValues(0, LOOP)`, `SetValue((now - previewStart) % LOOP)` with `LOOP` ~ 6 s (discretion). Modulo on `GetTime()` is plain-number arithmetic, never a secret.
- Must run with `pollActive` true: an overlay in the active section already starts the poll (`ns:RefreshOverlays`, ProcOverlays.lua:594-602). `RefreshOverlays` also needs to run when the first overlay is added while previewing (AddOverlay already calls it).
- Edit/Save while previewing: `ns:RefreshOverlays()` re-applies geometry/art/colour for every shown key (ProcOverlays.lua:585-592), so a saved change shows live. Extend that path (not a new one) to re-apply art, colour and indicator.
- Safety nets: `StopPreview` can be skipped if the watcher misses a close; also clear `previewing` from the existing `CooldownViewerSettings.OnHide` EventRegistry callback (ProcOverlays.lua:751, owner `overlayEventFrame`) as an idempotent backstop.

### Dialog integration (edit flow)
Overlay add mode exists (`OpenForAdd`, CDMTab.lua ~3320-3337; confirm branch :3278). Phase 95 adds edit mode:
1. Tile menu: add an `Edit` button in the overlay menu (CDMTab.lua:493-552) calling `ns.tbtAddDialog.OpenForEdit(overlayKey)`.
2. `OpenForEdit` (CDMTab.lua:3357): replace the early return with an overlay branch: `ctx.mode="edit"; ctx.kind=ns.KIND.USER_OVERLAY; ctx.editingKey=key`, title "Edit Overlay" (add to `EDIT_TITLE_BY_KIND`), entry = `ns.db.overlays[key]`, hide the Advanced side tab (already done for add: `advancedSideTab:SetShown(ctx.kind ~= USER_OVERLAY)`; OpenForEdit currently re-shows it unconditionally at :3370, make it conditional).
3. Fields: new TRACKER_FIELDS entries after `overlayNote`, each `visible = OverlayOnlyField` (`ctx.kind == USER_OVERLAY and ctx.mode == "edit"`; hide in add mode: "add" creates with defaults, as 94 decided), `entryKey` = `art|color|scale|position|indicator|hideBuff`, built with `SetupRadioMenu` (art, position, indicator), `MinimalSliderWithSteppersTemplate` (scale: 50-200 step 5, formatter `ShowAsPercentage`-like, stored fraction), a swatch button + "Reset" for colour, a `UICheckButtonTemplate` row for hideBuff (tooltip: "Merge Mode only: hides this buff's icon or bar from TBT's display; Blizzard's own viewer still shows it when Merge Mode is off."). Declare helpers ABOVE `TRACKER_FIELDS` (the hazard paragraph CDMTab.lua:~2103). `spellID` field must be greyed/readonly in edit mode for overlays (an overlay's key embeds the spell; do not rewrite it): use `enabled` hook returning false.
4. "Not read means not written" (WR-02): `read` returns the value only if the user changed it or the entry already had one; otherwise nil (store nothing). Prefill from the saved entry or the default for display only. Do not follow the `load` pattern of normalising to nil on every Save if that could erase a value the user typed identical to the default; for overlays prefer `state.touched`.
5. Confirm (CDMTab.lua ~3300 `elseif ctx.mode == "edit"`): add an overlay branch first: `ns:SetOverlayAppearance(ctx.editingKey, values)` (assigning only keys present in `readKeys`, assigning nil for a touched reset), then `ns:RefreshTBTSections()` and `dialog:Hide()`. Never call `ns:UpdateTrackedBuff` for an overlay key.
6. ColorPicker: capture `key` and the dialog state in the closures; `swatchFunc` writes the new rgb into the dialog state and calls `onChange`; `cancelFunc` restores `ColorPickerFrame:GetPreviousValues()` into state. Save is still the commit. Dismiss the picker when the dialog hides (`ColorPickerFrame:Hide()` in the dialog's OnHide) so a late swatchFunc cannot write to a closed dialog. Optional live preview of the edited look is not required; Save re-applies via `ns:RefreshOverlays()`.

### Anti-patterns to avoid
- Writing the default into a record "to make it explicit"; nil means default.
- Calling any method on a CDM item frame (including `GetAuraDuration`-style helpers); only field reads (`cooldownID`, `auraInstanceID`, `auraDataCached`).
- A second per-overlay OnUpdate, closures or `pcall(function() ... end)` inside the tick (the probe's `CachedField` allocates a closure per call; do not copy that into the hot path, use `canaccesstable` + direct index).
- `ns.CLIENT_IS_FOREVER` in overlay code; use `if frame.SetFillStyle and Enum and Enum.StatusBarFillStyle`.
- Putting overlay keys into `ns.previewTimers`.
- Defining a file-local helper below a caller (every cross-function must be on `ns` or declared above its first reader).

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Colour selection | custom RGB widget | `ColorPickerFrame:SetupColorPickerAndShow` | Blizzard template rule; handles cancel/previous values |
| Percent slider | custom slider | `MinimalSliderWithSteppersTemplate` (`Init`, `Event.OnValueChanged`) | EditModeFrames.lua:405 precedent |
| Multi-choice | custom menu | `WowStyle1DropdownTemplate` + `SetupRadioMenu` | CDMTab.lua:1601 |
| Remaining-time math | `expiration - GetTime()` | `SetMinMaxValues(t0, expiration)` + `SetValue(GetTime())` | arithmetic on a secret errors |
| Fade in/pulse/fade out | own animations | `SpellActivationOverlayTemplate` (already used) | child StatusBar rides the frame's alpha/scale |
| Texture folder listing | runtime directory scan | `ns.OVERLAY_ART` + node check script | the API does not exist |

## Common Pitfalls

### 1: Secret handling in the drain tick
`exp` may be secret. Allowed: `issecretvalue(exp)`, `exp ~= nil` only after the secret test (follow ProcOverlays.lua:520 shape), passing it as an argument to `SetMinMaxValues`. Forbidden: `<`, `>`, `-`, `..`, `tostring`, table key. The "readable exp <= t0 or == 0" skip must be inside `if not issecretvalue(exp)`.

### 2: Reverse/Standard guess for up
Only "down = Reverse" is user-verified. Single mapping table; check "up", "left", "right" in the Phase 102 pass.

### 3: Mirrored shade texcoords
See "Mirrored second texture". A StatusBar may reset fill texcoords on value change. Plan the verification and the documented degradation; do not hide the risk.

### 4: Pulse and shade
The template pulse scales the frame 1.08/0.9259; the shade child scales with it (verified XML). But `HideOverlayArt` pauses the pulse and fades; a shade left running behind a hidden frame costs nothing visible but keeps the drain list non-empty: remove the key from the drain array on hide AND when presence ends, clear `frame.shade:SetValue(0)` on show so a recycled art frame never flashes a stale full shade.

### 5: Permanent or no-duration auras
`expirationTime` 0 for a no-duration aura with a SECRET value cannot be detected (value > max renders fully dark). Mitigation: out of combat the value is readable, skip the shade when `exp == 0`; otherwise accept and note in the dialog tooltip ("needs a timed aura"). t0 set at first sight means a proc already half over at login drains from "bright" over its remaining time (spec-locked behaviour).

### 6: Pool recycling
The `item` frame the key points at can be re-pointed to another cooldownID by the CDM. Check `item.cooldownID` against the cached id every tick before using `auraDataCached` (one field read).

### 7: Scale and offsets
`PlaceArt` multiplies size by scale but not the Outside offsets (`geo.x`); this equals Blizzard (`SetPoint(..., -shortSide, 0)`, only `SetSize(width * scale, ...)` is scaled; SpellActivationOverlay.lua:101-127). Keep it; do not "fix" it.

### 8: Dialog hazards (known from the file)
New helpers above `TRACKER_FIELDS`; every new field's `visible()` returns the same answer as before for existing kinds (the Phase 94 review checked this); slider Init must set `tbtInitializing` so Init's own SetValue does not write state; the one pooled dialog frame needs ColorPicker callbacks guarded by a generation or key check.

### 9: stylua / EOL
Run `stylua .`, then `git ls-files --eol` on touched Lua files (CRLF); never `sed -i` on `.md`. New node script is LF-or-CRLF per `.gitattributes` (`*.js` falls under `text=auto`; match the existing scripts).

## Code Examples

### ColorPicker (verified shape)
```lua
-- Source: Blizzard_Settings_Shared/Blizzard_SettingControls.lua:1076-1094
local info = { r = r, g = g, b = b, hasOpacity = false }
info.swatchFunc = function() local nr, ng, nb = ColorPickerFrame:GetColorRGB(); state.color = { nr, ng, nb }; onChange() end
info.cancelFunc = function() local pr, pg, pb = ColorPickerFrame:GetPreviousValues(); state.color = { pr, pg, pb }; onChange() end
ColorPickerFrame:SetupColorPickerAndShow(info)
```
(Allocating a table per swatch tick is fine: it is UI code, not the game loop. Reuse one table per dialog if preferred.)

### Slider (TBT precedent)
```lua
-- Source: EditModeFrames.lua:405-434
frame.Slider.tbtInitializing = true
frame.Slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
  if frame.Slider.tbtInitializing then return end
  state.scale = math.floor(value + 0.5) / 100 ; onChange()
end, frame)
frame.Slider:Init(current * 100, 50, 200, (200 - 50) / 5, formatters)  -- steps = 30
frame.Slider.tbtInitializing = false
```

### Position picker choices
`ns.OVERLAY_POSITIONS` (ProcOverlays.lua:35-48) already has all 12 keys including LeftOutside/RightOutside/LeftRightOutside, with `key`/`label`; build the `SetupRadioMenu` choices as `{ text = label, value = key }` from it (one loop at build, no per-position code).

## PROC-11 verdict: KEEP

Mechanism (no new setter, no mixin call, no field write, no SetParent):
1. Add `function ns:IsCooldownIDHiddenByOverlay(cooldownID)` in ProcOverlays.lua: `local key = cooldownIDToKey[cooldownID]` (the file-local map built by `ns:ResolveOverlayCooldownIDs`, ProcOverlays.lua:412-474), `entry = ns.db.overlays[key]`, true iff `entry.hideBuff == true and entry.section == ns.OVERLAY_SECTION_KEY`. Returns false when the map is empty (before the first resolve; the resolve runs at the first poll tick, so the hide starts one tick late: acceptable).
2. In `ns:RefreshMergeShownSlots` (MergeMode.lua:582-715; per-entry loop :648-666) skip publishing, and force `entry.cdmShown = false`, when `not previewing and ns.IsCooldownIDHiddenByOverlay and ns:IsCooldownIDHiddenByOverlay(entry.cooldownID)`. For Tracked Buffs (`publishWhole`) the entry is still published (container sizing) but `cdmShown=false` makes `SlotDraws` (Display.lua:88-93) false, so a Centered run closes the gap and no cell is attached.
3. Because `AttachMergedItem` (MergeReanchor.lua:482) is no longer called for that cooldownID, `ns:FlushMergedPlacement`/`PlaceItem` (MergeReanchor.lua:358-440) takes the existing `not cell` -> `ReleaseItem` path: the frame returns to its parked, off-screen viewer. Same mechanism as STEAL-15's container-hidden case, already shipped and verified. Not `SetAlpha(0)` (the file's own comment rejects it: invisible hoverable frames).
4. The frame stays in `viewer.itemFramePool`, still active, still getting aura data from the CDM, so Phase 94's presence/drain reads keep working. This is the same state the frame is in with Merge Mode off.
5. Trigger a re-publish when the checkbox, the section, or the resolve result changes: call `ns:QueueMergeShownSlots()` (MergeMode.lua:781, deferred, event-safe) from `ns:SetOverlayAppearance`, `ns:SetOverlaySection`, `ns:RemoveOverlay`, and from `ns:ResolveOverlayCooldownIDs` when the tracked set changed. All via `ns.QueueMergeShownSlots and ...`.
6. While `ns:IsMergePreviewState()` is true (CDM settings window or Edit Mode open) do NOT hide: the user must see the buff to configure it and the preview publishes everything by design.
7. Merge Mode off: `ns.db.mergeMode ~= true` returns at the top of `RefreshMergeShownSlots`, so the option has no effect; the checkbox tooltip says so. No client check anywhere.

Risks: the cooldownID resolve is skipped in combat (a mapping that exists is kept), so toggling in combat only takes effect at the next resolve: acceptable. A hidden `Layout` post-hook placement: `PlaceItem` is also reached from the Layout hook with the existing map; since the cell is no longer mapped it releases, same as any unmapped id. If in-game the released frame flickers on layout (a one-frame show at the parked anchor is off-screen, so none expected), the recorded fallback is to drop the option and write the reason in the SUMMARY.

## State of the Art

| Old approach | Current | Impact |
|--------------|---------|--------|
| Cooldown swipe from aura duration | `SetMinMaxValues(t0, secretExp)` + `SetValue(GetTime())` | only secret-safe drain; probe-proven |
| `C_UnitAuras.GetAuraDuration`, `SetTimerDuration`, `SetCooldown*` | blocked for tainted code with secrets | do not use |
| CLEU | disabled in Midnight | n/a |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `Standard` on a VERTICAL bar fills from the bottom ("up") | Direction mapping | up/down swapped; one-line flip in `DRAIN` table |
| A2 | `SetTexCoord` on the StatusBar fill texture survives value updates, so the mirrored half's shade matches mirrored art | Mirrored texture | mirrored half drains over the wrong region; fallback: no shade on the flipped half |
| A3 | Indicator is defined in art space; flipped half inverts its flipped axis | Mirrored texture | user may expect absolute screen direction; trivially switchable |
| A4 | The CDM replaces `auraDataCached` on refresh (unknown; probe run 5 result not recorded) | Refresh detection | re-proc keeps old t0; drain right edge still correct |
| A5 | Frames released to the parked viewer keep receiving aura data (same state as Merge Mode off) | PROC-11 | overlay would stop; drop PROC-11 |
| A6 | `canaccesstable` exists on both clients (probe uses it as optional) | Drain engine | guarded by `canaccesstable and` |
| A7 | Hiding is suppressed during CDM preview (conservative user-facing choice) | PROC-11 | user may prefer it hidden in preview too |
| A8 | Edit-only appearance fields (add mode creates with defaults) | Dialog integration | add dialog could expose them too; cheap to enable |

## Open Questions

1. Does the mirrored half's shade need the texcoord workaround (A2)? Answer only in game; plan a labelled Phase 102 check ("Left + Right, indicator down/left: both halves drain symmetrically").
2. Do pooled frames keep `auraDataCached` identity stable between refreshes (A4)? Not needed for correctness of the right edge.
3. Preview loop length (discretion): recommend 6 s with a 0.5 s hold at full art before the loop restarts is not needed; plain modulo is enough.

## Environment Availability

| Dependency | Required By | Available | Fallback |
|------------|------------|-----------|----------|
| Node.js | `scripts/*.js` checks | yes (existing scripts run) | none needed |
| Lua interpreter | syntax check | no (Phase 94 SUMMARY: only stylua parses) | stylua parse + in-game |
| stylua | formatting | yes | — |
| WoW client | behaviour | user only | Phase 102 |

## Validation Architecture

There is no Lua test harness (no busted/luaunit; no interpreter on the machine). Verification is:

| Layer | Tool | Covers |
|-------|------|--------|
| Syntax | `stylua .` (parses) | all Lua |
| Static gates | `node scripts/aura-read-gate.js` (+`--selftest`) | no aura API outside allowlisted readers; extend the allowlist ONLY if the drain reads go through a new named reader (prefer reading `item.auraDataCached` in a function already allowlisted or add that one reader and its fixture) |
| Data | `node scripts/migrate-dryrun.js --selftest` + a new case for the new fields (survive 2 logins, none stamped) | PROC-04 persistence |
| Registry | new `node scripts/overlay-art-check.js [--selftest]` | PROC-04 picker data ↔ shipped files |
| Greps in plan gates | `grep` for forbidden patterns | no `CLIENT_IS_FOREVER` in ProcOverlays.lua; no `SetTimerDuration|GetAuraDuration|SetCooldown` references; no arithmetic on `expirationTime` (`expirationTime\s*[-+<>]`); no `previewTimers` write from overlay code; every cross-file function is `function ns:` |
| EOL | `git ls-files --eol <touched>` | CRLF intact; no doubled CR |
| In-game (Phase 102) | user | everything behavioural |

Planner note from memory: run every verify gate against the CURRENT source first; each must fail for the right reason before execution (HTML-entity `&&` and whole-file greps break gates).

### Phase Requirements -> Test Map
| Req | Behaviour | Type | Command | Exists |
|-----|-----------|------|---------|--------|
| PROC-04 | art/colour/scale/position persist, defaults not stamped | node dry-run | `node scripts/migrate-dryrun.js --selftest` | extend (Wave 0) |
| PROC-04 | art rows == shipped overlay_* files | node | `node scripts/overlay-art-check.js --selftest` | Wave 0 gap |
| PROC-05 | no arithmetic/blocked API on secrets | grep + aura gate | `node scripts/aura-read-gate.js` | yes |
| PROC-05 | drain directions, mirrored halves, re-proc restart | manual in game | Phase 102 | deferred |
| PROC-07 | preview shows/removes with the CDM window | manual in game | Phase 102 | deferred |
| PROC-11 | hidden in Merge Mode, no taint/error | manual in game | Phase 102 (`/console taintLog 1`) | deferred |

Sampling: per task `stylua .` + the plan's greps; per wave all node scripts; phase gate all node scripts + install.bat deploy.

### In-game checklist to hand Phase 102
(a) each indicator on a single-texture position out of combat and in combat; (b) Left + Right and Top + Bottom with each indicator, both halves symmetric; (c) re-proc while up restarts the drain; (d) preview loops while the CDM window is open and disappears on close, a real proc overrides it; (e) colour, scale 50/100/200, every position, art picker, values after /reload and relogin; (f) Merge Mode on: hideBuff removes the icon/bar and closes the gap, off restores it, overlay still fires, no taint; Merge Mode off: no effect.

## Security Domain

Local single-player addon; no network, no auth. Applicable ASVS: V5 input validation only. Mitigations: art id / position / indicator validated against registry/table membership in the writer (unknown value refused, never stored); scale clamped to 0.5-2.0 and finite; colour channels clamped 0-1 numbers; `issecretvalue` before every compare; no `loadstring`; texture path built only from registry rows, never from saved text. Threat: a hand-edited SavedVariables value with a wrong type: accessors fall back to defaults and never crash the draw path.

## Sources

### Primary (HIGH)
- Local: ProcOverlays.lua, CDMTab.lua, MergeMode.lua, MergeReanchor.lua, BuffEngine.lua, Display.lua, EditModeFrames.lua, tools/TBTProbe/ProcProbe.lua, scripts/install.ps1, Phase 94 SUMMARY/VERIFICATION/REVIEW files, `.planning/research/PROC-STACKS-PROBE.md`.
- wow-ui-source (live, read-only): Blizzard_FrameXML/SpellActivationOverlay.xml and .lua (animations, positions, offsets, scale); Blizzard_APIDocumentationGenerated SimpleStatusBar docs (fill styles, SetReverseFill); Blizzard_Settings_Shared/Blizzard_SettingControls.lua (ColorPicker); Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua (Init).

### Tertiary (LOW)
- Behaviour of StatusBar fill texcoords under `SetTexCoord` (no source or docs checked); to be settled in game.

## Metadata
**Confidence:** stack HIGH (all Blizzard templates already used in repo); drain HIGH for "down" (user-verified), MEDIUM for other directions; mirrored half LOW; PROC-11 MEDIUM (mechanism reuses shipped STEAL-15 path).
**Research date:** 2026-11-30. **Valid until:** the next Midnight patch touching CooldownViewer item frames (re-check field names `auraDataCached`, `auraInstanceID`, `cooldownID`).
