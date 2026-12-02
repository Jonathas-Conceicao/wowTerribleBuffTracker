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
  candidates resolve (`SetTexture` returns true, `GetTexture` nil). Control test by the user on
  Forever, 2026-11-30: `Interface\SpellActivationOverlay\IconAlert` resolves to 457293 and
  `IconAlertAnts` to 457294 (the folder exists and the method works), while `Arcane_Missiles` and
  `GenericArc_05` stay nil. Retail's screen-edge art is texture files picked by the server's
  `overlayFileDataID`, not atlases. The art is taken from retail and shipped (user decision).
- **Blizzard overlay events.** On Forever `SPELL_ACTIVATION_OVERLAY_SHOW` never fired for these
  procs; `SPELL_ACTIVATION_OVERLAY_HIDE` fires with a nil spellID in constant bursts. Not usable
  as a trigger.

## Open

- **Stack count of 0 and 1.** A raw `SetText(applications)` shows the number as is. A single stack
  of a stacking buff showing "1" is fine (user, 2026-11-30). A non-stacking buff likely reports
  `applications = 0` (WoW convention, unverified on Forever) and would show "0", which must be
  hidden. A curve cannot help: `LuaCurveObject:Evaluate` is `AllowedWhenUntainted`. Lead: learn
  per spell, out of combat, whether its aura stacks. Run 5 checks the 0 convention and whether the
  CDM replaces `auraDataCached` when the count changes.
- **Scope (user, 2026-11-30):** stacks are drawn on top of Blizzard's icons in Merge Mode, on
  **Forever only**, because Forever's CDM does not draw them (likely a Blizzard bug). Retail keeps
  the CDM's own stack text.
- **Aura tooltip ID.** One out-of-combat aura tooltip returned a secret id about 3s after combat,
  while a proc gained in combat was still up. One data point, which aura it was is unknown, and
  the user does not accept it as a finding without a labelled test.
- Retail: none of the above has been run there.
