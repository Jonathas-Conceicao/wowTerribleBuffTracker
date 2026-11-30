# Proc overlay and stack count probe (Forever)

Probe: `tools/TBTProbe/ProcProbe.lua` (`/tbtproc`), builds run1 to run4, 2026-11-30. Client: WoW
Forever 1.60.1 (build 71139, interface 16001), arcane mage, dungeon runs. Feeds backlog 999.30
(proc overlay), 999.19 (custom tracker stacks) and 999.27 as the user reframed it (stacks the CDM
does not show). Retail not tested.

All results below are **in combat**, read by addon (tainted) code, unless marked otherwise.

## What works

- **Proc presence from the CDM.** The CDM keeps the live aura in plain fields on its item frames:
  `auraInstanceID`, `auraSpellID`, `auraDataUnit`, `auraDataCached`
  (`CooldownViewerItemData.lua` `SetAuraInstanceInfo`). Walking
  `viewer.itemFramePool:EnumerateActive()` and treating "`auraInstanceID` is non-nil or secret"
  as present gave correct up/down edges for Clearcasting (11213), Missile Barrage (400589) and
  Arcane Blast (400574), with no errors. Field reads only, no mixin calls (MergeMode.lua's rule).
  Matching an item to a spell uses `C_CooldownViewer.GetCooldownViewerCooldownInfo(cooldownID)`
  (`spellID`, `overrideSpellID`, `linkedSpellIDs`), which stays readable; `auraSpellID` is secret.
- **Missile Barrage IDs.** The CDM lists it under the talent, 400588; the buff is 400589. A watch
  on 400589 matches the 400588 item through its cooldown info.
- **Drain bar.** `StatusBar:SetMinMaxValues(t0, auraDataCached.expirationTime)` accepts the secret
  expiration time (`AllowedWhenTainted`), with `t0` = the moment the aura was seen and
  `SetValue(GetTime())` each tick. That bar shows the elapsed fraction without arithmetic on a
  secret, so the design draws the bright art behind and a darkened copy as the bar
  (`SetFillStyle(Reverse)`, top-down). The user saw two independent bars drain correctly.
- **Stack count.** `auraDataCached.applications` is secret, but `FontString:SetText(applications)`
  on a TBT-owned font string succeeds and showed the right count (user, run 4).

## What does not work

- `C_UnitAuras.GetAuraDuration`, `GetAuraApplicationDisplayCount`: refused in combat, "Auras
  cannot be accessed when secret while tainted". Out of combat they answer.
- `StatusBar:SetTimerDuration`, every `Cooldown:SetCooldown*`: reject secret arguments from
  addon code (`AllowedWhenUntainted`, API docs).
- **Blizzard proc art.** Forever ships no `Interface\SpellActivationOverlay\` textures: 0 of 16
  candidates resolve (`SetTexture` returns true, `GetTexture` nil). TBT must ship its own art.
- **Blizzard overlay events.** On Forever `SPELL_ACTIVATION_OVERLAY_SHOW` never fired for these
  procs; `SPELL_ACTIVATION_OVERLAY_HIDE` fires with a nil spellID in constant bursts. Not usable
  as a trigger.

## Open

- **Stack count of 1.** A raw `SetText(applications)` shows "1"; the CDM leaves single stacks
  blank. A secret cannot be compared, so hiding it needs another route, e.g. a curve mapped to
  alpha (`Frame:SetAlpha(curve result)` was accepted in an earlier probe). Untested.
- **Aura tooltip ID.** One out-of-combat aura tooltip returned a secret id about 3s after combat,
  while a proc gained in combat was still up. One data point, which aura it was is unknown, and
  the user does not accept it as a finding without a labelled test.
- Retail: none of the above has been run there.
