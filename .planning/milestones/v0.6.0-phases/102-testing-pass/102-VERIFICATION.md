---
phase: 102-testing-pass
status: passed_with_untested
verified: 2026-12-01
requirements: [VER-18]
---

# Phase 102: Testing Pass — Verification

Testing pass on Forever and retail by the user, 2026-12-01, with fixes made live between rounds
(commits `fix(102)` / `feat(102)` on the milestone branch). This file records what the user
confirmed, what changed during testing, and what ships untested.

## Confirmed in game by the user

- Overlays on retail: work in raids, no Lua error on raid bosses (M+ not tested; assumed the same).
- Overlays on Forever: Suggested procs, placement, art, size, position, rotation, preview, duration
  drain ("overlay effects all look great"); mage procs; Druid overlays and Clearcasting (Omen of
  Clarity) fully functional; other-class procs no longer preview on a druid.
- Fingers of Frost: left side from one charge, right side only at two (working as wanted).
- Missile Barrage uses the Overpowered Missiles art at Top (fills the gap; not on retail).
- Stack numbers in combat on Forever: only stacking buffs show numbers.
- Potion families: Health, Mana, Rejuvenation, Discolored, Healthstone, Mana Gem all work; Mana
  Ruby and lower ranks keep the last rank used at 0; the highest usable rank when nothing is held
  is approved.
- Dark Rune and Demonic Rune show in Suggested items.
- Meta tracker banners (user art), Overlays tab icon (user art) and tooltips.
- Edit windows open beside the CDM settings window, clear of its tabs.
- Headmaster's Charge unknown while the staff is not equipped.

## Changed during testing (user requests)

- Overlay defaults: Missile Barrage at Top; duration indicator off; "Hide the buff's icon or bar"
  off (absent = off, a tick saves true).
- Unlearned overlays follow the CDM's Show Unlearned look (grey/hidden, no red tint) and are never
  drawn; Forever proc rows of another class count as unlearned.
- Meta overlay one-liner says it only works while the buff is tracked in the CDM.
- Discolored Healing Potion split into its own family (resolves Phase 98 review IN-01); new
  Healthstone and Mana Gem (mage only) families; potion tooltips show the shown item's tooltip;
  an empty family shows the highest rank usable at the player's level.
- Duration indicator redrawn as liquid running out (grey background, coloured art clipped by a
  StatusBar fill); a draining art does not pulse.
- Overlay rotation (None/90/180/270).
- Fingers of Frost stack split (StatusBar-driven clipping gate, secret-safe).
- Stacks learned out of combat per cooldownID (`auraStacks` in SavedVariables).
- Item tracker one-liner: "of this particular item".
- Suggested items admit Trade Goods with a use-spell (Forever runes are Trade Goods / Other).
- Druid Clearcasting / Nature's Grace tooltips describe their talents (16864 / 16880).
- Headmaster's Charge loads only while equipped (replaces HCHG-03's load-everywhere).
- TBTProbe removed from every installed client.

## Ships untested (user decision: ship unchecked)

- Forever procs of hunter, paladin, priest, rogue, shaman and warlock (no characters to test).
- Nature's Grace proc and its talent tooltip (16880 is from Classic data).
- Phase 99 reminder lead time and Suggested reminders (99-VERIFICATION.md items).
- Retail regression sweep for stacks and potion tiles (no TBT stack numbers, no potion tiles).
