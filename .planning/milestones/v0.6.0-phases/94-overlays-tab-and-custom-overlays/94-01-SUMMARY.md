---
phase: 94-overlays-tab-and-custom-overlays
plan: 01
subsystem: proc-overlays
tags: [overlays, savedvariables, geometry, spell-activation-overlay]
requires: []
provides:
  - ns.KIND.USER_OVERLAY ("userOverlay"), ns.OVERLAY_SECTION_KEY ("overlays"), ns:IsOverlayKey, ns:OverlayKeySpellID
  - ns.db.overlays seed (ADDON_LOADED, idempotent, no schema bump)
  - ProcOverlays.lua data API, geometry, TBT-owned overlay frame
affects: [94-02, 94-03, 94-04, 95, 96]
tech-stack:
  added: []
  patterns:
    - "Overlay records in their own saved table, keyed through ns.KIND, invisible to every trackedBuffs path"
    - "TBT-owned frames inherit Blizzard's SpellActivationOverlayTemplate; the parent supplies ReleaseOverlay"
key-files:
  created:
    - ProcOverlays.lua
  modified:
    - Core.lua
    - scripts/migrate-dryrun.js
    - TerribleBuffTracker.toc
    - CLAUDE.md
decisions:
  - "Default overlay position is Top and default scale 1, resolved at read time and never written to a record"
  - "Placeholder art is WHITE8X8 tinted (1, 0.82, 0, 0.35) until Phase 96 ships proc art"
  - "displaySpellActivationOverlays is not honoured; spellActivationOverlayOpacity is"
  - "Art frames are kept per key (release = hide), not pooled"
metrics:
  duration: ~35 min
  completed: 2026-11-30
  tasks: 3
  files: 5
---

# Phase 94 Plan 01: Overlay Foundation Summary

This plan adds the userOverlay kind and its own `ns.db.overlays` table, plus a new `ProcOverlays.lua` holding three things: the overlay data API, Blizzard's twelve-position SpellActivationOverlayFrame geometry, and a TBT-owned centre frame. That frame draws each overlay through Blizzard's own SpellActivationOverlayTemplate, which gives the fade in, pulse, fade out and UI_POWER_AURA_GENERIC sound. No CDM frame is touched yet.

## Tasks

| # | Task | Commit |
|---|------|--------|
| 1 | User overlay kind, saved table seed, dry-run mirror | 527272f |
| 2 | ProcOverlays.lua: data API, geometry, overlay frame | f924a07 |
| 3 | TOC + CLAUDE.md, gates, deploy | 5bb0a65 |

## Interface for later plans (all on `ns`)

Core.lua:
- `ns.KIND.USER_OVERLAY = "userOverlay"`; keys come from `ns:TrackerKey(ns.KIND.USER_OVERLAY, spellID)`
- `ns.OVERLAY_SECTION_KEY = "overlays"` (active section and tab category); the other section is `"hidden"`
- `ns:IsOverlayKey(key)` -> boolean; `ns:OverlayKeySpellID(key)` -> number|nil
- Record: `ns.db.overlays[key] = { spellID, section, layoutOrder [, position, scale] }`

ProcOverlays.lua:
- `ns:AddOverlay(spellID)` -> `ok, reason`. The reason is "Enter a spell ID" (not a positive integer up to 2^31-1), "Already an overlay for this spell", or "TerribleBuffTracker is not loaded yet"
- `ns:RemoveOverlay(key)`, `ns:SetOverlaySection(key, section)` (only "overlays"/"hidden" accepted), `ns:SetOverlayLayoutOrder(key, order)`, `ns:NextOverlayLayoutOrder(section)` -> number
- `ns:IsOverlayTrackedByCDM(key)` -> `overlayCDMTracked[key] == true` (file-local `overlayCDMTracked`, declared at the top of ProcOverlays.lua; plan 02 fills it)
- `ns:RefreshOverlays()`: for every key currently shown, it hides the art if the record is gone or not in the active section, and otherwise re-applies the geometry. It returns early when ns.db or ns.db.overlays is missing. Plan 02 extends it with presence.
- `ns:ShowOverlayArt(key)`, `ns:HideOverlayArt(key)`, `ns:IsOverlayArtShown(key)`
- `ns:OverlayPosition(entry)` -> position key (default "Top"); `ns:OverlayScale(entry)` -> number (default 1)
- `ns.OVERLAY_POSITIONS` = ordered `{ key = "...", label = "..." }` list (12 entries); `ns.OVERLAY_DEFAULT_POSITION`, `ns.OVERLAY_DEFAULT_SCALE`
- Event frame: a file-local `overlayEventFrame` registers CVAR_UPDATE through pcall. Plan 02 can add its presence events to the same frame and its `OnEvent` branch.
- Global frame `TBTProcOverlayFrame` (created lazily on the first draw)

## Deviations from Plan

1. **No `SIZE_SCALE` local.** The plan asked for `local SIZE_SCALE = 0.8` alongside `256 * 0.8` written literally. Both together would leave SIZE_SCALE unused, which is dead code. The comment above the constants records Blizzard's `sizeScale = 0.8` instead.
2. **[Rule 2] Pulse resume on re-show during fade-out.** Blizzard's ShowOverlay stops animOut but leaves the pulse paused when the overlay is re-shown mid-fade. TBT resumes the pulse in that case (`IsPaused` guarded), so an overlay that comes back during its fade does not freeze.
3. **[Rule 2] Stricter spell ID validation.** AddOverlay also rejects non-integers, IDs above 2^31-1 and secret values, because those would mint a key that `ns:KeyNumericID` cannot parse. It also refuses with a plain reason when ns.db is not loaded.
4. **Additions.** The plan did not ask for `ns:IsOverlayArtShown`, `ns.OVERLAY_DEFAULT_POSITION` or `ns.OVERLAY_DEFAULT_SCALE`. They exist so plans 02/03 and Phase 95 do not have to re-derive these values.
5. **Case-tolerant CVAR_UPDATE match.** The CVar name is compared both as written and lowercased, because the casing of the event payload is not proven on both clients.
6. **RefreshOverlays re-applies geometry** for overlays that are still shown. This is cheap, makes no sound, and allocates nothing, and it means a later position or scale edit takes effect immediately.

## Verification

- All three task gates pass. Every gate failed before execution because its target did not exist yet.
- `node scripts/aura-read-gate.js` passes with ProcOverlays.lua in the scanned TOC list and no change to the allowlist. Its `--selftest` passes 30 cases.
- `node scripts/migrate-dryrun.js --selftest` passes 14 cases. The new case N checks that `overlays` is seeded when it is absent, and that a present record comes out deep-equal with the same identity after two logins, with no migration log line about it.
- `stylua .` is clean, and `git ls-files --eol` shows i/lf w/crlf on every touched file with no doubled CR.
- The addon was deployed with install.bat to every client folder.
- No Lua interpreter is installed on this machine, so stylua's parse was the only syntax check. A load in game is still unverified.
- **Because the TOC changed, the game client needs a full restart before ProcOverlays.lua loads. /reload is not enough.**

## Known Stubs

- The placeholder art (gold WHITE8X8 block) in `PlaceArt` is intentional and replaced in Phase 96.
- `overlayCDMTracked` is never filled until plan 94-02, so `ns:IsOverlayTrackedByCDM` answers false and nothing calls ShowOverlayArt yet. This is intentional, interface-first.

## Self-Check: PASSED

- ProcOverlays.lua, Core.lua, scripts/migrate-dryrun.js, TerribleBuffTracker.toc and CLAUDE.md are all present.
- Commits 527272f, f924a07 and 5bb0a65 are on milestone/v0.6.0-proc-overlay-meta-trackers.
