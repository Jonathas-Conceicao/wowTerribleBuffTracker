# Forever suggested procs: auras and retail overlay presentation

**Date:** 2026-11-30 (Phase 96, PROC-08)

**Sources**
- SpellActivationOverlay (SAO), `main` branch, `classes/*.lua` and `textures/texname.lua`. SAO carries an
  explicit `SAO.FOREVER` project flag; every row below is taken from an effect whose project mask
  includes `SAO.FOREVER`, with the Forever-specific spell ID SAO picks for that flavour.
- Blizzard retail UI source, `live` branch: `Interface/AddOns/Blizzard_FrameXML/SpellActivationOverlay.lua`
  (the `forever` branch has no SpellActivationOverlay addon folder).
- Wowhead Forever spell pages (`wowhead.com/forever/` only).

Overlay textures are Blizzard's retail BLPs as redistributed by SpellActivationOverlay (MIT),
https://github.com/ennvina/spellactivationoverlay

## Geometry (Blizzard retail)

From `git show live:Interface/AddOns/Blizzard_FrameXML/SpellActivationOverlay.lua`:

- `sizeScale = 0.8`, `longSide = 256 * sizeScale`, `shortSide = 128 * sizeScale`; the parent frame is a
  `longSide` square at screen centre. TBT mirrors this as `LONG_SIDE` / `SHORT_SIDE` in `ProcOverlays.lua`.
- Simple positions (`Enum.ScreenLocationType`): Center (long x long), Left / Right (short x long, outside
  the centre square's edge), LeftOutside / RightOutside (offset one more `shortSide`), Top / Bottom
  (long x short), TopLeft / TopRight (short x short).
- Complex positions draw two textures: LeftRight = Left + Right, TopBottom = Top + Bottom,
  LeftRightOutside = LeftOutside + RightOutside. Right, RightOutside are mirrored horizontally, Bottom
  vertically (SAO calls this "Left + Right (Flipped)").
- `overlay:SetSize(width * scale, height * scale)`; colour is `SetVertexColor(r/255, g/255, b/255)`.
  Scale 1 and colour 255,255,255 (white) are the defaults when SAO gives none.
- SAO-only positions with rotation ("Top (CW)", "Left (CCW)") have no Blizzard equivalent and no TBT
  position key; rows using them are excluded below.
- SAO's `outer`, `level`, `pulse`, `alpha` are SAO features (glow ring, draw order, pulse anim, alpha),
  not Blizzard overlay arguments. `alpha` is noted where SAO sets it.

TBT position keys (`ns.OVERLAY_POSITIONS`): Center, Left, Right, Top, Bottom, TopLeft, TopRight,
LeftOutside, RightOutside, LeftRight, TopBottom, LeftRightOutside. All rows below fit those keys.

## Per class

Status: **verified** = the `wowhead.com/forever/spell=<id>` page exists and shows a buff (fetched
2026-11-30). In-game behaviour is not verified for any row except mage (probe, `PROC-STACKS-PROBE.md`).

### Mage

| Proc | Buff ID (talent) | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Clearcasting | 12536 (CDM lists talent 11213) | [12536](https://www.wowhead.com/forever/spell=12536) | genericarc_05 | LeftRight | 1 | white | SAO option: `genericarc_05` (weak, default) or `genericarc_02` (strong) | verified |
| Missile Barrage | 400589 (talent 400588) | [400589](https://www.wowhead.com/forever/spell=400589) | arcane_missiles | LeftRight | 1 | white | none | verified |
| Fingers of Frost | 400670 | [400670](https://www.wowhead.com/forever/spell=400670) | frozen_fingers | 1 stack: Left; 2 stacks: Left + Right | 1 | white | per stack (TBT has no per-stack art: use LeftRight) | verified |
| Heating Up / Hot Streak | 400625 | [400625](https://www.wowhead.com/forever/spell=400625) | hot_streak | LeftRight | 1 st: 0.5, 2 st: 0.7, 3 st: 0.9 | 1 st: 200,200,200; 2 st: 222,222,222; 3 st: white | per stack (pick 3-stack look, 0.9 white, as the single default) | verified |

Retail's Clearcasting (276743) uses the same `genericarc_05` LeftRight in SAO, so Forever and retail look
the same, as the user asked.

### Druid

| Proc | Buff ID (talent) | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Omen of Clarity (Clearcasting) | 16870 (talent 16864) | [16870](https://www.wowhead.com/forever/spell=16870) | feral_omenofclarity in Cat/Bear; natures_grace otherwise | LeftRight | 1 | white | by stance (retail: feral spec 135700 uses feral_omenofclarity, resto 16870 uses natures_grace) | verified |
| Nature's Grace | 16886 (talent 16880) | [16886](https://www.wowhead.com/forever/spell=16886) | serendipity | Top | 0.7 | white | none | verified |
| Eclipse | 408255 (SAO fallback 441260; SAO marks the ID "@todo check") | [408255](https://www.wowhead.com/forever/spell=408255) | eclipse_moon | 1-2 stacks: Left; 3-4: Right | 0.8 / 1.1 by stack | white, alpha 192/255 | per stack | verified (page exists; stack semantics unverified on Forever) |

Omen of Clarity default for a single TBT row: `natures_grace` LeftRight (caster/resto look). The
Cat/Bear look needs a stance-aware variant or a second row; 135700 has no Forever page (404), so the
feral split is by stance, not by spell ID.

### Hunter

| Proc | Buff ID | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Rapid Killing | 415407 | [415407](https://www.wowhead.com/forever/spell=415407) | raging_blow | LeftRight | 1.2 | white, alpha 222 | none | verified |

### Paladin

| Proc | Buff ID | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Infusion of Light | 53672 (SAO fallback 437063; "@todo check") | [53672](https://www.wowhead.com/forever/spell=53672) | daybreak | LeftRight | 1 | white | none | verified |

### Priest

| Proc | Buff ID (talent) | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Martyrdom (Focused Casting) | 27828 (talent 14531) | [27828](https://www.wowhead.com/forever/spell=27828) | white_tiger | LeftRight | 1.25 | 32,192,255 | none | verified |

### Rogue

| Proc | Buff ID (talent) | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Remorseless Attacks | 14143 (talent 14144) | [14143](https://www.wowhead.com/forever/spell=14143) | raging_blow | LeftRight | 1.2 | white, alpha 222 | none | verified |

### Shaman

| Proc | Buff ID (talent) | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Elemental Focus (Clearcasting) | 16246 (talent 16164) | [16246](https://www.wowhead.com/forever/spell=16246) | genericarc_05 | LeftRight | 1 | white | `genericarc_05` weak / `genericarc_02` strong, as mage | verified |
| Maelstrom Weapon | 408505 (talent 408498) | [408505](https://www.wowhead.com/forever/spell=408505) | maelstrom_weapon_1..4, maelstrom_weapon (5) | Top | 1 | Forever ramp: 128 / 160 / 192 / 224 / 255 grey per stack 1-5 | per stack (single default: `maelstrom_weapon`, white) | verified |

### Warlock

| Proc | Buff ID (talent) | Link | Texture | Position | Scale | Colour | Variants | Status |
|---|---|---|---|---|---|---|---|---|
| Nightfall (Shadow Trance) | 17941 (talent 18094) | [17941](https://www.wowhead.com/forever/spell=17941) | nightfall | LeftRight | 1 | white | none | verified |
| Decimation | 440873 (talent 440870) | [440873](https://www.wowhead.com/forever/spell=440873) | impact | Top | 0.8 | white | none | verified |

### Warrior

None as auras. SAO's Forever warrior effects (Overpower, Victory Rush, Revenge, Execute) are
"counter" effects, i.e. usable-ability glows, not buffs. See Excluded.

## Textures to ship

Base URL: `https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/` (Blizzard
fileDataID from SAO's `texname.lua` in brackets).

| File | For | URL |
|---|---|---|
| genericarc_05.blp [450921] | Mage Clearcasting, Shaman Elemental Focus | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/genericarc_05.blp |
| genericarc_02.blp [450918] | strong variant of the above | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/genericarc_02.blp |
| arcane_missiles.blp [449486] | Missile Barrage | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/arcane_missiles.blp |
| frozen_fingers.blp [449489] | Fingers of Frost | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/frozen_fingers.blp |
| hot_streak.blp [449490] | Heating Up / Hot Streak | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/hot_streak.blp |
| natures_grace.blp [450929] | Omen of Clarity (caster) | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/natures_grace.blp |
| feral_omenofclarity.blp [510823] | Omen of Clarity (Cat/Bear) | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/feral_omenofclarity.blp |
| serendipity.blp [469752] | Nature's Grace | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/serendipity.blp |
| eclipse_moon.blp [450914] | Eclipse | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/eclipse_moon.blp |
| raging_blow.blp [962497] | Rapid Killing, Remorseless Attacks | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/raging_blow.blp |
| daybreak.blp [459313] | Infusion of Light | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/daybreak.blp |
| white_tiger.blp [603339] | Martyrdom | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/white_tiger.blp |
| maelstrom_weapon.blp [450927] | Maelstrom Weapon (5) | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/maelstrom_weapon.blp |
| nightfall.blp [449492] | Nightfall | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/nightfall.blp |
| impact.blp [457658] | Decimation | https://raw.githubusercontent.com/ennvina/spellactivationoverlay/main/textures/impact.blp |

Optional, only if per-stack art is built: `maelstrom_weapon_1.blp` .. `maelstrom_weapon_4.blp`
[1028136-1028139], same base URL. All file names are lower case in SAO's repo.

## Excluded

- Warrior Overpower, Revenge, Execute, Victory Rush; Hunter Counterattack, Mongoose Bite; Paladin Holy
  Shock, Exorcism; Shaman Stormstrike; Mage Ice Barrier; Rogue Shank: SAO "counter" effects (usable
  ability glows), not auras.
- Mage Freeze (Frost Nova etc. on the target): a target debuff, and SAO draws it "Top (CW)", a rotated
  position Blizzard does not have.
- Shaman Stormstrike debuff (27775 alias): target debuff.
- Mage Brain Freeze (57761): SAO registers it for MoP only, no Forever entry.
- Warlock Eye of Kilrogg (126): a utility buff, not a proc.
- Priest Searing Light / Holy Purpose (1284536, texture `hand_of_light` [459314]) and Paladin Unsealed
  Wrath / Echo of Command and siblings (1311703..., texture `denounce` [511469]): SAO uses retail files
  it does not ship, and Forever has none (probe: 0 of 16 overlay textures resolve). No art source;
  also unverified on Forever Wowhead.
- Priest Surge of Light, Serendipity; Paladin Art of War; Hunter Lock and Load: SAO has no Forever
  entry for them (Art of War is Wrath/MoP; Shadowform is masked `ALL_PROJECTS - FOREVER`).
- Druid feral Clearcasting 135700: no Forever page (404); Forever uses 16870 in every form.

## Decisions (Phase 96 planning, autonomous)

Taken on the user's behalf on 2026-11-30 while they were away; each picks the conservative option.

- **Rows (Forever only, player's class only, one row per proc, one texture per row, no per-stack art):**
  - Mage: Clearcasting 12536 `genericarc_05` LeftRight (the shipped row matches on 11213, the ID the
    probe saw the CDM item track; 12536 stays the buff and the Wowhead link, execution correction
    2026-11-30); Missile Barrage 400589 `arcane_missiles`
    LeftRight; Fingers of Frost 400670 `frozen_fingers` LeftRight; Hot Streak 400625 `hot_streak`
    LeftRight scale 0.9 white (SAO's top-stack look).
  - Druid: Omen of Clarity 16870 `natures_grace` LeftRight (the art retail uses for 16870; no form
    check, the user can change the art); Nature's Grace 16886 `serendipity` Top scale 0.7.
  - Hunter: Rapid Killing 415407 `raging_blow` LeftRight scale 1.2.
  - Paladin: Infusion of Light 53672 `daybreak` LeftRight (ID unverified, SAO "@todo check").
  - Priest: Martyrdom 27828 `white_tiger` LeftRight scale 1.25 colour 32,192,255.
  - Rogue: Remorseless Attacks 14143 `raging_blow` LeftRight scale 1.2.
  - Shaman: Elemental Focus 16246 `genericarc_05` LeftRight; Maelstrom Weapon 408505
    `maelstrom_weapon` Top white.
  - Warlock: Nightfall 17941 `nightfall` LeftRight; Decimation 440873 `impact` Top scale 0.8.
  - Warrior: none.
- **SAO alpha 222 (Rapid Killing, Remorseless Attacks):** TBT records carry no per-overlay alpha
  (only an art row's `defaultAlpha`), so the row's default colour is 222/255 grey instead.
- **Excluded:** Druid Eclipse (ID flagged "@todo check" by SAO, stack-dependent art) and the
  `feral_omenofclarity`, `maelstrom_weapon_1..4`, `eclipse_moon` textures. `genericarc_02` (the strong
  Clearcasting variant) is not shipped: no row uses it.
- **Shipped art:** exactly the 12 BLPs the rows use: genericarc_05, arcane_missiles, frozen_fingers,
  hot_streak, natures_grace, serendipity, raging_blow, daybreak, white_tiger, maelstrom_weapon,
  nightfall, impact. Byte-identical to SAO's files, stored as `Media/Textures/overlay_<name>.blp` to
  keep Phase 95's `overlay_` naming rule that `scripts/overlay-art-check.js` enforces. Each download
  goes into a fresh empty scratch directory first and its header is checked (magic `BLP2`, sane
  dimensions and size) before the copy. SAO (MIT) is credited in a code comment next to the art
  registry. The Phase 94/95 placeholder art stays as an option.
- **Behaviour:** gated on `ns.CLIENT_IS_FOREVER` plus the spell resolving; class from
  `UnitClass("player")`'s file token. Placing a suggested proc creates a meta overlay kind (only
  Suggested creates meta kinds; typed input stays `userOverlay`). Its defaults are resolved at read
  time from the row, never stamped into saved data. Edits work as for a custom overlay; delete and
  re-drag restores the defaults; a placed proc is hidden from Suggested.
- **Verification status:** every row's code comment says "(unverified in game)" except where the mage
  probe (`PROC-STACKS-PROBE.md`) proved the aura present (Clearcasting, Missile Barrage).
- **Tooling:** `scripts/png2blp.js` skips its "no matching PNG" warning for an explicit list of the
  SAO files; `node scripts/png2blp.js` must leave `git status --short Media/` empty.
  `scripts/install.ps1` already ships every `.blp` under `Media/Textures`. `scripts/overlay-art-check.js`
  is extended to prove every proc row's art names a shipped file and every shipped SAO file is used by
  a proc row.
- **No UI-SPEC:** the UI reuses the Phase 94/95 Overlays tab and the existing Suggested section.
