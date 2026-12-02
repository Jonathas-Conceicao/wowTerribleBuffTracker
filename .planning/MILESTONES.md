# Milestones

## v0.6.0 Proc Overlay and Meta Tracker improvements (Shipped: 2026-12-01)

**Scope:** Blizzard-style proc overlays for any CDM-tracked buff on both clients (Suggested class procs on Forever), Forever stack numbers and potion-family trackers, per-reminder lead time, and recognisable meta trackers (banner and tooltip). A minor version: a major feature ships.
**Phases:** 10 (94-103), 21 plans; Phase 102 was the user's in-game pass (with live fixes), Phase 103 the Release Review.
**Timeline:** 2 days (2026-11-30 to 2026-12-01), 172 commits before the close, on a branch cut from `topic/dev`. Outside `.planning/`, `tools/` and `Media/`: 16 files, +5169 / -316; 17 new shipped textures.
**Verified on:** WoW Forever and retail, by the user: overlays (retail raids; Forever mage and druid, every position, rotation, drain, preview), Fingers of Frost's stack split, stacks in combat, the six potion families, runes in Suggested, banners and tooltips, Headmaster's Charge unknown while unequipped.
**Requirements:** 28 / 28 closed.
**Known deferred items at close:** reminder lead time (Phase 99) and the hunter, paladin, priest, rogue, shaman and warlock procs (and Nature's Grace) ship untested by user decision; README and screenshots deferred to backlog 999.35. See `milestones/v0.6.0-ROADMAP.md` and `milestones/v0.6.0-MILESTONE-AUDIT.md`.

### Key accomplishments

- **Overlays tab (both clients).** Any CDM-tracked buff becomes a screen overlay drawn with Blizzard's SpellActivationOverlay geometry and template; art, colour, size, position and rotation per overlay; a duration drain like liquid running out; a preview while the CDM settings are open; an optional hide-the-buff in Merge Mode. Unknown overlays never draw.
- **Forever Suggested procs.** Each class's Forever procs with retail-style art shipped from SpellActivationOverlay (MIT) plus retail's Overpowered Missiles art for Missile Barrage; Fingers of Frost shows its second side only at two charges.
- **Secret-safe geometry.** The drain and the stack split feed the secret expiration or count straight to a StatusBar and clip art against its fill; nothing secret is ever compared.
- **Forever stacks and potions.** Stack numbers over Merge Mode buff icons, with non-stacking auras learned out of combat; Health, Mana, Rejuvenation, Discolored, Healthstone and Mana Gem trackers showing the best usable rank, its count and the shared cooldown.
- **Meta tracker identity and reminders.** User-drawn banners (meta and item variants) on built-in tiles, `TBT Meta Tracker:` tooltips, per-reminder lead time, Suggested hiding what is already tracked, and TBT tabs following Show Unlearned.

## v0.5.8 Headmaster's Charge reminder (Shipped: 2026-11-26)

**Scope:** A Forever reminder for Headmaster's Charge's party Intellect buff, offered while the staff is equipped, whose click uses the equipped staff. A patch. The first milestone closing with a Release Review (README and CHANGELOG drafted by agents, reviewed by the user).
**Phases:** 4 (90-93), 1 plan; Phase 92 was the user's in-game pass, Phase 93 the Release Review.
**Timeline:** 1 day (2026-11-26), 19 commits before the close. Outside `.planning/`: 7 files, +167 / -11.
**Verified on:** WoW Forever, by the user: every check (offer, reminder, click with and without the staff).
**Requirements:** 8 / 8 closed.
**Known deferred items at close:** none. See `milestones/v0.5.8-ROADMAP.md`.

### Key accomplishments

- **Headmaster's Charge reminder (Forever).** Buff 18264 (15 min), offered in Suggested only while the staff (13937) is in the main hand (`offerSlot`, an equipped-item check); loaded on every Forever character once placed.
- **Equipped-slot click.** A click uses slot `"16"` only while the staff is there, so it can never equip the staff from the bags; the overlay and offer follow PLAYER_EQUIPMENT_CHANGED for that slot. Checked against both retail and WoWUI `forever-beta` secure templates.
- **Doc check.** `scripts/reminders-doc-check.js` collects `offerItem` IDs and validates `offerSlot`.
- **Release Review setup.** CLAUDE.md and PROJECT.md (Milestone Close-out) adopt TerribleGroupFinder's setup: agents draft README and CHANGELOG, the user reviews them last.

## v0.5.7 Sleeping bag and some more (Shipped: 2026-11-10)

**Scope:** A Forever Well-Rested reminder whose click uses the Cozy Sleeping Bag, one reminder per paladin aura on Forever and retail, and (added mid-milestone by the user) one reminder per Forever hunter aspect. A patch: no major feature.
**Phases:** 5 (86, 87, 87.1 inserted, 88, 89), 4 plans; Phase 89 was the user's in-game pass.
**Timeline:** 1 day (2026-11-10), 16 commits before the close. Outside `.planning/`: 4 files, +153 / -35.
**Verified on:** WoW Forever, by the user: the Well-Rested reminder with the sleeping bag. The paladin aura rows (both clients) and the hunter aspect rows ship untested on community feedback (user decision).
**Requirements:** 13 / 13 closed (HASP-01/02 added mid-milestone).
**Known deferred items at close:** the untested aura and aspect rows keep "(unverified in game)"; Viper and Falcon are left out of the aspect group on research only. Tracked in `research/REMINDERS-NOT-INCLUDED.md`. See `milestones/v0.5.7-ROADMAP.md`.

### Key accomplishments

- **Sleeping bag reminder (Forever).** Well-Rested (429959, 2 h) is offered in Suggested only while the Cozy Sleeping Bag (211527) is in the bags (`offerItem`, an item-count check), loads on every Forever character once placed, and a click uses the bag; without the bag the click does nothing, with no error. The aura, not the click, hides it.
- **Paladin auras on both clients.** Six Forever aura rows (top ranks) and three retail rows (Devotion, Concentration, Crusader), each client one group so any aura hides all. No ID shared across clients; the Devotion rows keep their keys. Retail Retribution Aura left out (not in the Midnight toolkit).
- **Hunter aspects (Forever).** Hawk, Monkey, Cheetah, Pack, Wild and Beast each get a reminder offered by known rank and cast on click; one 16-ID group so any aspect at any rank hides all.
- **Cleanup.** One guarded bag-count read, `ns:ItemInBags`, shared by the offer and the item click.

## v0.5.6 More Forever Reminders (Shipped: 2026-11-09)

**Scope:** More built-in Forever class-buff reminders, with buffs that cannot be up together grouped so any one present hides every member's reminder, and group buffs counting as their single-target buff. A human-review doc of every built-in reminder. Named v0.5.6, a patch, because no major feature ships (user decision).
**Phases:** 6 (80-85), 5 plans; Phase 85 was the user's in-game pass.
**Timeline:** 1 day (2026-11-09), 62 commits before the close. Outside `.planning/`: 9 files, +1534 / -24.
**Verified on:** WoW Forever, by the user: the mage armors and the familiar scroll click. Every other new row ships on community feedback (user decision). Retail is unchanged by construction.
**Requirements:** 21 / 21 closed; MREM-17 (Detect Invisibility) dropped by the user, along with every tracking skill.
**Known deferred items at close:** the untested rows' open questions (Water Shield's reused ID 408510; Battle Shout, Demonic Sacrifice and Divine Spirit durations; whether Amplify and Dampen Magic stack), tracked in `research/REMINDERS-NOT-INCLUDED.md`. Weapon imbues, poisons and oils went to backlog 999.29. See `milestones/v0.5.6-ROADMAP.md`.

### Key accomplishments

- **Forever-only group block.** One `if ns.CLIENT_IS_FOREVER then … end` block of `MetaReminderGroup` calls; Arcane Brilliance, Prayer of Fortitude/Spirit, Gift of the Wild, the Greater Blessings and every rank another player can apply now satisfy the single-target reminder. Salvation and Light retired (orphans; restore note kept in `Providers.lua`).
- **Mage armors and the familiar.** Ice Armor and Mage Armor grouped with Frost Armor; one familiar reminder whose click uses the best usable scroll in the bags (`type1 = "item"`, the milestone's only new behaviour), re-picked on a bag change only while it shows.
- **Other classes.** Warlock armors and Demonic Sacrifice, shaman shields, priest Inner Fire / Shadowguard / Shadow Protection, one "any aura" paladin row, one "any aspect" hunter row, Amplify/Dampen Magic. Shadowform shipped and was then dropped at review.
- **Review doc and its check.** `docs/REMINDERS.md` (one table per client, sorted by class, `/forever/` Wowhead links) and `scripts/reminders-doc-check.js`, which fails if the doc and `Providers.lua` disagree on any ID, group, class or duration.

## v0.5.5 Fresh-login buff time fix (Shipped: 2026-10-27, outside GSD)

**Scope:** One bug fix, done outside the GSD workflow: no milestone, phase, requirements or audit. One commit, `6f976e8`, on `topic/dev` (hard-reset to `main` first), fast-forwarded to `main` by the user. Phase numbering is untouched; the next GSD milestone still starts at Phase 80.
**Bug:** a buff already up at a fresh login (a flask with 40m left) showed its whole duration, "1h" or "2h" when stacked, until it was renewed. Leaving an engineering extension did not fix it either.
**Cause:** `GetTime()` counts from the client's launch. A buff applied before it has a negative start (`expiresAt - duration`) once synced to its aura, and `SetCooldown` stores the start as unsigned milliseconds, so it wrapped to about 49.7 days ahead. A `/reload` keeps `GetTime()` counting, so only a fresh login showed it.
**How it was found:** a temporary state dump (never committed) ran on its own 5s after login and printed the icon frame's `GetCooldownTimes()`. The timer said 2041s left, while the frame held a start 4,293,145s in the future. Dumps run by hand after the fact had only shown the correct timer.
**Fix:** `SetTimerSweep` in `Display.lua` draws a running timer's sweep with `SetCooldownFromExpirationTime(expiresAt, duration)`. Where that method is missing (unconfirmed on Forever), it clamps the start at zero. Every aura timing read was already secret-guarded (`ns:ReadableAuraExpiry`), so a `/reload` in combat shows no buff timer rather than an error.
**Correction to v0.5.4:** v0.5.4's cause ("the cooldown countdown format rounds hours up") was wrong; the "2h" was this bug. Its aura-format change (`SetUseAuraDisplayTime`) is kept because it matches the CDM's buff icons, and its comment now says so.
**Verified on:** Midnight retail, by the user.

## v0.5.4 Buff countdown display fix (Shipped: 2026-10-24)

> **Correction (2026-10-27):** the cause named below is wrong. The "2h" was a negative sweep start after a fresh client launch, fixed in v0.5.5 (above).

**Scope:** One bug, then a release. A buff timer's icon read "2h" with about 1h left. Started as "Login buff duration fix" and re-scoped the same day: the bug survived a `/reload`, so the cause was the countdown text, not the login read.
**Phases:** 1 (79), 1 plan. The user's in-game check was part of the phase (user decision).
**Timeline:** 1 day (2026-10-24), 5 commits. `Display.lua` only, +50 / -4.
**Verified on:** Midnight retail, 2026-10-24, user sign-off. Forever was not tested.
**Requirements:** 4 / 4 closed (BUFFTIME-01..03, VER-14).
**Known deferred items at close:** one `/reload` miss (the flask showed no timer until a relog), not reproduced and called a fluke by the user; the "6m shows 2h" case was not reproduced. Backlog unchanged. See `milestones/v0.5.4-ROADMAP.md`.

### Key accomplishments

- **Buff icons count down like the game's buffs.** Every buff timer icon (buff, reminder, Trinket/Pot, a cooldown's buff) uses the aura countdown format, `SetUseAuraDisplayTime(true)`, as the CDM's buff icons do. Real cooldowns keep the cooldown format. Pooled icons switch correctly, at the cost of one stamp compare per frame.

## v0.5.3 Display buff duration alongside cooldowns (Shipped: 2026-10-23)

**Scope:** Any cooldown TBT tracks, a spell or a bag item, can optionally carry its buff. While the buff runs, the icon shows it in the CDM's yellow aura style instead of the cooldown. The installer deploys to Forever's new `_forever_` folder. No Merge Mode change and no backlog item promoted.
**Phases:** 6 (73-78), 8 plans. Phase 78 was a single retail testing pass with no plans.
**Timeline:** 2 days (2026-10-22 → 2026-10-23), 70+ commits. 10 source/script files changed (+1483 / -224 before the Phase 78 gap fix), including the throwaway `tools/TBTProbe/DurationProbe.lua`.
**Verified on:** Midnight retail, including combat/M+ and a real logout and login, 2026-10-23, in Phase 78. Forever was not tested (servers down, user decision).
**Requirements:** 15 / 15 closed. BUFFDISP-04's in-game charge-count check was skipped by the user; it is code-verified.
**Known deferred items at close:** none new. Backlog 999.28 (one aura pass for buffs, reminders and cooldown buffs) was added during the Phase 78 pass, not for now. 999.11, 999.15, 999.16, 999.19 and 999.27 stay open. See `milestones/v0.5.3-ROADMAP.md`.

### Key accomplishments

- **Optional buff on any cooldown.** The Advanced tab gains a "Track buff duration" checkbox (off by default), an Aura ID (pre-filled with the spell ID for spells, empty for items) and a typed Duration. No API gives a buff's duration (2026-10-22 probe). Saved with no schema bump, so existing trackers load with the buff off.
- **Buff timer next to the cooldown.** The cast, or the item use, starts the buff alongside the cooldown. It ends early only on a readable aura loss (never on a secret read), a reset-on-cast or an edit. On Forever it watches the whole rank family.
- **The CDM's aura look.** While the buff runs, the icon shows the yellow fill clearing in full colour, with no edge and no cooldown. When it ends, the grey cooldown returns at once. Charge and item counts are kept, and buff-only, reminder and meta icons are unchanged.
- **Bag items get an edit dialog.** A bag item moved out of Suggested opens "Edit Item Tracker" on the Advanced tab: only the buff fields are editable, and the rest show greyed with their values.
- **The buff follows the live aura** (Phase 78 gap fix). A buff already up is picked up at login, reload, add and edit, and the timer follows the aura's real expiry (stacked flasks, an engineering extension) through the cooldown-buff half of `ns:RefreshAuraStates`. The typed Duration is never rewritten.
- **Install to `_forever_`**, and a cleanup that unified the milestone's own duplication (`ns:FinishTrackerEdit`, shared Duration box helpers) with a verdict for each hot path.

### Bugs found in this milestone's own work

- **A down-ranked cast on Forever would have ended its buff at the first aura read** (74 review CR-01). The watch list held one ID; it now uses the rank family.
- **The same-key handover hid the charge count** (caught by the Phase 75 plan check before execution).
- **A pooled icon widget returning to a tracker kept another tracker's sweep and grey** (75 review WR-02).
- **The first Phase 78 gap-fix build overwrote the user's typed Duration from the live aura.** Reverted by user decision: a read never rewrites a setting.
- **An unrelated edit dropped an aura-synced buff** (audit warning 1). `ns:ApplyCooldownBuffEdit` compared the synced duration; it now compares the typed one (`5533775`).

## v0.5.2 Improved Merge Mode and small fixes (Shipped: 2026-10-10)

**Scope:** Merge Mode moves Blizzard's own CDM item frames into TBT's layout instead of redrawing them (999.26), the redraw path is deleted rather than kept as a fallback, and the Merge Mode bugs that lived in it (999.21-999.25) are re-checked on the new path. Racials are removed from TBT entirely, because Forever's recent release supports them natively.
**Phases:** 6 (67-72), 17 plans; Phase 72 a single testing pass with no plans (retail including raid and M+, then Forever)
**Timeline:** 1 day (2026-10-10; backlog 999.21-999.25 recorded 2026-10-04), 118 commits, 10 source/script files changed (+1690 / -5062), `MergeReanchor.lua` added
**Verified on:** WoW Forever beta and Midnight retail including raid and M+, 2026-10-10 — Phase 72; results recorded in the 67-70 `HUMAN-UAT.md` files, all passed
**Requirements:** 18 / 18 closed, all verified in game in Phase 72; STEAL-12 widened on 2026-10-10 by user decision so every TBT container setting reaches the moved frames
**Known deferred items at close:** Divine Spirit (27841), added as a Forever priest reminder suggestion during Phase 72, ships unverified in game — no leveled priest was available. 61-HUMAN-UAT #2 still waits on backlog 999.19. Backlog 999.11, 999.15, 999.16, 999.19 and 999.27 stay open. See `milestones/v0.5.2-ROADMAP.md`

### Key accomplishments

- **Merge Mode moves Blizzard's own frames.** Each merged CDM entry is Blizzard's own item frame, placed on its TBT cell and styled with plain C setters only (position, scale, size, alpha, mouse, shown state, countdown and swipe), plus one `Layout` post-hook per viewer. No `SetParent`, no field write, no mixin call. Cooldowns, charges, glows, pandemic and dispel borders are Blizzard's own, and no taint was seen through combat, Edit Mode, a spec change, a raid or M+.
- **TBT's container settings drive the moved frames.** Order, direction, Centered, padding, scale and bar width apply to them, and resizing the CDM no longer changes them. A frame is re-placed only when its slot or size changes or its viewer re-lays out.
- **The prototype's open issues are fixed.** A reorder or category move in the CDM settings window updates TBT's preview at once. Edit Mode shows a TBT placeholder for any merged entry whose frame Blizzard is not drawing, bars included. A hidden TBT container hides the frames placed in it. Turning Merge Mode off hands every frame back and restores the viewers, without `/reload`.
- **About 2,800 lines of redraw path deleted.** The engine aura containers, merged aura timing reads, bar and time relays, merged pandemic, dispel and charge-count paths and `/tbt reanchor` are gone. Their removal closes 999.21-999.25, and a written whole-path review (`70-MERGE-PATH-REVIEW.md`) finds no way to paint one thing over every cell. Merge Mode reads no auras.
- **Racials removed.** No racial catalogue, provider, tracker kind, Suggested tile or stack display remains. Schema v12 drops saved racial trackers without a message, proven against a real SavedVariables file by `migrate-dryrun.js`. Closes 999.8, 999.10 and `RACE-06`.
- **Cleanup.** The dead `ns:EndTimer` is removed, the per-id forget and the item-frame collectors are unified, hot paths are reviewed with a verdict each, and CLAUDE.md lists `MergeReanchor.lua`.

### Bugs found in this milestone's own work

- **In Edit Mode and the CDM settings window, preview frames were never placed** (68 review CR-01). Placement walked `ns.mergeItemFrames`, which is empty in preview. Fixed in `46ed589` by recording intent only and flushing once per render through a walk of Blizzard's pools, which reaches hidden frames too.
- **v0.4.x racial cooldown tiles would have survived the upgrade as user cooldowns** (67 review WR-01). Phase 67's v8 step classified every `cd:<N>` as `userCd`, so v12 never saw them. Fixed in `c5c7e2b` with a frozen list of the 18 legacy racial cooldown IDs, mirrored in the dry-run.
- **A frame released after a Layout went back onto its stale captured anchor**, overriding Blizzard's fresh layout (69 review WR-02, `2b26963`). In the same review, a forced placement inside the mirror rebuild broke the "render before place" rule (WR-03, `ac3f8c1`).
- **The whole-path review wrongly called a potion constant unused** (70 review WR-01). `ns.SPELL_CATEGORY_COMBAT_POTION` still feeds the Pot meta-tracker's unresolved icon, so deleting it in cleanup would have broken that tile. The notes were corrected in `ca2c14b`, and the constant stays.
- **A load-time cleanup of the prototype's `/tbt reanchor` flag was shipping for a flag no released save holds.** The flag only ever existed in the unreleased prototype. The clear, its dry-run mirror and its selftest case were removed during the Phase 72 pass (`b8a6683`).

## v0.5.1 Clickable Reminders and new icons (Shipped: 2026-10-01)

**Scope:** Click a reminder to cast its spell out of combat, give TBT's tabs icons of their own, offer retail class-buff reminders, and first fix two bugs in the code this work touches (Edit Mode taint, Merge Mode charge count).
**Phases:** 6 (61-66), 12 plans; Phase 66 a single testing pass with no plans (Forever and retail together, by user decision at kickoff)
**Timeline:** 2 days (2026-09-30 → 2026-10-01), ~100 commits, 12 source/script files changed (+1225 / -278) plus 10 PNG sources and 10 BLP textures
**Verified on:** WoW Forever beta and Midnight retail including M+, 2026-10-01 — Phase 66, user sign-off (`.planning/testing/66-HUMAN-TESTING.md`)
**Requirements:** 16 / 16 closed, all validated in game; TAB-10 (faction icons) and REM-05 (reminder lead window) added mid-milestone from the user's in-game review of 61-63
**Known deferred items at close:** 62-HUMAN-UAT #2 (the release zip carries `Media/Textures` and not `Media/Source`) is checked by the user at release; 61-HUMAN-UAT #2 waits on backlog 999.19 / 999.20. Backlog 999.5, 999.8, 999.10, 999.11, 999.15, 999.16, 999.19, 999.20 and `RACE-06` stay open. See `milestones/v0.5.1-ROADMAP.md`

### Key accomplishments

- **Clickable reminders without tainting anything.** Each shown reminder gets a `SecureActionButtonTemplate` overlay parented to UIParent, placed from the icon's screen rect out of combat only and hidden in combat by a state driver. It never anchors to TBT's display tree, so TBT's frames stay untainted and combat raises no blocked action. A click casts the cast spell by name (highest known rank), with `useOnKeyDown = false` after the review found clicks could never fire under the default CVar.
- **A cast spell per reminder, and "no click" as a value.** The Advanced tab carries a Cast spell ID that follows the Spell ID until edited; an emptied box means no click action. Built-ins carry their own (Blood Pact none, Arcane Familiar casts Arcane Intellect), and two retail ally buffs cast on the target.
- **Reminders arrive before the buff is gone.** A reminder shows in the last 10% of its buff (never under 1 second) with the buff's real remaining time, and previews with a sweep in the CDM and Edit Mode.
- **TBT's own art pipeline.** Faction-themed tab and side-tab icons, resolved once per login; PNG sources in `Media/Source` converted to BLP2 by `scripts/png2blp.js`; `install.ps1` deploys and prunes `Media/Textures` and `.pkgmeta` keeps the sources out of the zip.
- **Retail class-buff suggestions for every class.** Rows are tagged per client against the one sanctioned flavour answer, so retail IDs that mean something else on Forever (6673, 465, 21562) are never offered there.
- **Two bug fixes first.** Selecting a TBT container no longer calls Blizzard's Edit Mode, and a merged charge spell shows its buff time and charges together.

### Bugs found in this milestone's own work

- **Clicks could never cast** under the default `ActionButtonUseKeyDown = 1` (63 review CR-01). Fixed with `useOnKeyDown = false`.
- **The reminder countdown was missing** on the icon and in preview, because `GetActiveTimers` excluded reminder timers (`064f76c`).
- **A Prismatic Barrier stayed visible in preview after Merge Mode was turned off.** It was first blamed on Blizzard's viewer; the user insisted it was TBT's, and it was: the off path never cleared the aura filters (`8ac21ae`). A reported bug is TBT's until proven otherwise.
- **Arcane Familiar could stay hidden forever** because built-ins covered all ranks by name on retail too, pulling talent 205022 into the watch list (64 review CR-01, `0bbee3e`).
- **Mark of the Wild was never offered** because the supplied ID, 102046, is a same-named spell no druid knows; changed to 1126 (`f2d4209`). The review had flagged it and left it to the in-game check.
- **A relative or forward-slash `TBT_WOW_ROOT` made `install.ps1` delete every file it had just copied** (65 review WR-01, `be337ab`).

## v0.5.0 Elaborate tracking (Shipped: 2026-09-29)

**Scope:** Make every user tracker editable after creation, name every tracker kind by one scheme in code and in saved data, and let custom trackers describe more than "a cast starts a fixed timer" — a separate aura ID, aura-loss opt-out, cross-spell rules, buff reminders, a load rule, class-buff reminders and reminder alternatives.
**Phases:** 13 (53-60; Phases 57.1-57.5 inserted mid-milestone rather than renumbered, following the 27.1 and 48.1 precedent — each grew out of the user's in-game review of the phase before it: the dialog redesign, Buff Reminders, the load rule, class-buff reminders and reminder alternatives), 42 plans; Phases 59 and 60 ran as testing passes with no plans
**Timeline:** 3 days (2026-09-27 → 2026-09-29; kickoff 2026-09-28), 290 commits, 11 source files changed (+7749 / -961)
**Verified on:** WoW Forever beta and Midnight retail including an M+ key, both 2026-09-29 — Phases 59 and 60 human-reviewed and approved by the user
**Requirements:** 33 / 33 closed — 29 validated as written, 4 adjusted by later user decisions (ADD-07 renamed General/Advanced and moved to side tabs, DTRK-01 superseded by the tabs, DTRK-03 superseded by the Reminders category, REM-02 revised so a reminder is a buff tracker), none dropped outright
**Known deferred items at close:** 999.5 (GCD grey), 999.8 (aura icon for divergent racials), 999.9 (Edit Mode taint), 999.10 (Shadowmeld cooldown timing), 999.11 (profiles), 999.15 (alerts), 999.16 (CDM state for spells also in the CDM), `RACE-06` (retail racials); eleven UAT items accepted rather than tested by name and two class-buff checks skipped (incl. 57.3 IN-06, a dropped talent override, not fixed). See `milestones/v0.5.0-ROADMAP.md`

### Key accomplishments

- **One naming scheme, carried through four schema migrations.** Every tracker kind — `userBuff`, `userCd`, `metaSkill`, `metaSkillCd`, `metaItem`, with `userItem` reserved and later `userReminder` and `metaReminder` — is named once in code and in saved data. Schema v8 re-keyed a v0.4.1 database; v9 dropped the saved `detailed` flag, v10 turned "show when absent" buffs into reminders, v11 moved a reminder's cast rule into its alternatives. Each was specified first in `scripts/migrate-dryrun.js`, mirrored in Lua, and checked by a real logout/login; all four ran on real saved data without loss on both clients.
- **Every user tracker is editable, spell ID included, from one field definition.** `TRACKER_FIELDS` drives both the add and the edit dialog, so each field Phases 55-57.5 added appeared in both with no second change. Changing the ID keeps the tracker's place and clears state held for the old one; duplicates are rejected per kind.
- **You see what you are about to track, and whether it will survive combat.** A live 50px CDM-styled portrait of the ID being typed, the game's cooldown suggested (and for buffs, the live aura's duration), and the static aura secrecy level (`C_Secrets.GetSpellAuraSecrecy`) on every TBT tooltip and the TOOL-01 line, with a "secret?" badge in the dialog.
- **General/Advanced, with no mode to switch.** Advanced values are just more settings, always in effect, stored as nil at their defaults — no saved mode flag, no "Reset to defaults". The dialog ended on Blizzard's panel frame with CDM-style icon side tabs after the 57.1 top tabs were compared against it in game. Advanced carries a separate aura ID, the aura-loss opt-out, cross-spell "ends/resets when you cast" rules that work in combat, and the Load setting.
- **Buff Reminders as a category of their own, with timers and alternatives.** A reminder is a buff tracker in its own tab and container that shows while its buff is missing. A cast starts its timer; its state is held while the aura cannot be read; a readable expiry syncs the timer, which is what lets a reminder show mid-combat when its buff runs out. "Also satisfied by" lets mutually exclusive buffs satisfy each other.
- **One load rule replaced the race gate.** When known / Always / Never on every tracker; an unloaded tracker is in no index, never processed or drawn, and shows greyed in the TBT tab. "Known" is re-evaluated on spellbook, talent, spec and login, covering Forever ranks and retail base/override spells. Racials became just spells, loaded When known.
- **Class-buff meta reminders, and built-ins that never block user trackers.** On Forever, the Reminders tab offers the class buffs this character knows as Suggested tiles (the blessings satisfying each other, Righteous Fury added, Blood Pact following the imp). Typed input always makes a user tracker, and a built-in and a user tracker for the same spell coexist — one cast starts both.

### Bugs found in this milestone's own work

- **A reminder's duration was dropped against the user's own framing.** 57.2's context wrote reminders as "no Duration, no timer, no cast rule", and the plans built exactly that, including a v10 migration that deleted `duration`, `keepOnAuraLoss` and `endOnCast`. The user's words had been that reminders are buffs that show when missing; the correction was "it was always supposed to have it". Gap plan 57.2-05 restored the fields, the timer and the rules, and changed v10 to keep them.
- **A typed racial was silently promoted to a built-in.** `ns:AddTrackedBuff` minted a `metaSkillCd` — with no Edit entry — for a racial spell ID typed on the Cooldowns tab, and the race gate hid a user tracker whose spell was another race's racial. Fixed so typed input always makes a user tracker and racial rules apply only to the built-in meta-trackers (`9ef4b08`, `913c7a3`).
- **A scratchpad helper was overwritten by a subagent.** A shared file in the session scratchpad was clobbered by another agent's write; every later plan carries "never overwrite another file in the scratchpad", and each agent now works in its own named folder.
- **A broad `taskkill` of node processes** ended processes this session had not started. Only a process an agent itself launched may be stopped.
- **Stale "Forever never reads SavedVariables" comments** outlived the platform fix of 2026-09-28 and kept describing a client bug that no longer exists; corrected in 57.2-02 (`EditModeFrames.lua`) once found. A comment asserting platform behaviour needs the same re-check as the note it came from.

## v0.4.1 Generic Item Tracking and Forever Racials (Shipped: 2026-09-26)

**Scope:** Track any usable consumable from the player's bags, mirror the Cooldown Manager's pandemic and dispel-type indicators onto TBT's own trackers, and give every WoW Forever race its own racial trackers.
**Phases:** 8 (46-52; Phase 48.1 inserted mid-milestone on user request rather than renumbered, following the Phase 27.1 precedent), 18 plans
**Timeline:** 3 days (2026-09-24 → 2026-09-26), 163 commits, 7 source files changed (+4231 / -198)
**Verified on:** WoW Forever beta and Midnight retail, both 2026-09-26 — retail including a Mythic+ run
**Requirements:** 22 / 22 closed; RACE-09 closed as obsolete rather than implemented
**Known deferred items at close:** 999.5 (GCD grey), 999.8 (aura icon for divergent racials), 999.9 (Edit Mode taint), 999.10 (Shadowmeld cooldown timing), `RACE-06` (retail racials), plus two shipped waivers — G8 and F-2's priest branch. See ROADMAP.md Backlog

### Key accomplishments

- **Generic item tracking, built on one measured bet that paid off.** The kickoff decision was that a per-item `C_Item.GetItemCooldown(itemID)` read already reflects a shared cooldown, so tracking items individually gets cooldown sharing *for free* and no spell-category table is needed. Confirmed in game: one health potion fired the cooldown on all three potions sharing it. Forever's categories were separately measured to differ from retail's, so the table that was avoided would also have been wrong.
- **Blizzard computes, TBT mirrors — twice over.** Both the pandemic highlight and the dispel-type border read Blizzard's own computed state instead of recomputing it. Recomputing is closed by the platform in both cases: the inputs are secret, and the APIs that would redo the math key off `auraInstanceID`, flagged `DisallowTaintedAccess`.
- **In-combat dispel borders, via an asymmetry in what stays readable.** `border:IsShown()` remains a plain boolean while `GetAtlas()` returns a secret string in combat. So *whether* to draw is decidable and *what* to draw is not — and the atlas is relayed into `SetAtlas` unread rather than discarded. Shipped as two routes: the aura engine draws it for an ordinary merged tracked buff, the atlas mirror covers bars, item-backed entries and the engine-off fallback.
- **Every Forever racial, one tracker each, race-gated.** Ten races and 21 racials collected in game by the user over a single session, replacing the two generic `racial`/`racial2` slots with one entry per racial visible only to its own race — migrated from the old keys without losing placement, and verified across a real logout/login.
- **Aura-loss cancellation became the default rather than an opt-in.** A per-row `cancelOnAuraLoss` flag existed for hours and was removed: making "does this end when its buff ends" something someone had to remember meant every racial that could end early arrived as its own separate bug report.

### Bugs found in this milestone's own work

- **A confident comment cost the same bug two investigations.** `StartRacialProc` asserted that a racial's cooldown tile "reads the live game handle, which already knows the longer in-combat cooldown". It does not — `ApplyUserCooldown` owns any tracker carrying a duration, by the deliberate CD-02 reversal. Shadowmeld's in-combat cooldown ran 10s instead of 2 minutes, and the first investigation repeated the comment's claim and closed it as cosmetic, because the comment made the claim look already-checked.
- **A passing gate proves the path it walks, not the feature.** ITEM-07's gate exercised drift-then-correct and passed. The empty-at-login entry point was never walked — `itemTrackedCounts` is runtime-only and was seeded only at tracker creation, so counts were blank after every reload until a user noticed.
- **`itemUseSpellToID` was fed by a table nothing filled** unless the player opened the Cooldown Manager. A correctly-wired chain reading from an empty table looks exactly like a working one when traced forwards; the defect is only visible tracing backwards from the table to ask who writes it.
- **`stylua` writes CRCRLF for a comment inside a multi-line expression**, turning a Lua file binary to git — invisible to `file`, `grep` and `git diff`, catchable only by `git ls-files --eol`. Hit in Phase 48.1, and again by the Phase 50 planner via `awk` on a `.md` file.
- **The Lua file-local upvalue trap fired for the fifth time**, hours after the developer had read the comment in `Providers.lua` documenting the four prior occurrences.

## v0.4.0 Cooldown Tracking and Full CDM View (Shipped: 2026-09-23)

**Scope:** Cooldown tracking as a first-class tracker type, an all-or-nothing Merge Mode that draws Blizzard's Cooldown Manager entries inside TBT's own containers, four base containers plus user-created ones, and a collapse back to a single TOC covering both Midnight retail and the WoW Forever beta.
**Phases:** 15 (31-45; Phase 39 renumbered to 35.1 mid-milestone, so no Phase 39 exists), 34 plans
**Timeline:** 4 days (2026-09-20 → 2026-09-23), 229 commits, 142 files changed
**Interface:** 120100 (Midnight retail) + 16001 (Forever beta) from **one** TOC — v0.3.0's two flavour-suffixed TOCs retired
**Verified on:** Forever `1.60.1.69913` (2026-09-21→22) and Midnight retail 12.1.x including Mythic+ and a raid encounter (2026-09-23)
**Requirements:** 58 / 58 closed
**Known deferred items at close:** 1 backlog todo (GCD grey, never consistently reproducible), the remaining racials (`RACE-06`/`RACE-07`), and the first real tag push — see ROADMAP.md Backlog

### Key accomplishments

- **Cooldown trackers, and the same spell tracked twice.** A spell's cooldown became a tracker type of its own — icon-only, with charge counts where the client reports them. Supporting a buff tracker *and* a cooldown tracker for the same spell required re-keying the database into a `cd:<spellID>` namespace (schema v6): until then the two were literally the same record, and adding one silently replaced the other.
- **Merge Mode, with engine-driven sweeps.** The milestone's hardest problem was giving a merged buff icon a cooldown sweep, and every attempt that *read* the aura failed for structural rather than incidental reasons — the CDM's `Cooldown` getters return secrets, the numeric setters are `AllowedWhenUntainted`, the aura instance IDs sit behind `DisallowTaintedAccess`, and plain aura reads are denied the moment a fight starts, which is the one time the sweep matters. The fix was to invert the shape: hand Blizzard widgets to an `AuraContainer` and let the engine draw. TBT never injects into, parents into, or writes to a CDM frame.
- **One download, two clients.** `TerribleBuffTracker.toc` declaring `## Interface: 120100, 16001`, one `.pkgmeta`, one CI job, one zip. Follows the pattern shipping Forever addons already use (Platynator declares six interface versions and no `## AllowLoadGameType:`), which deletes the two-flavour drift bug class rather than guarding against it.
- **Four base containers plus user-created ones**, each carrying its own scale, padding, orientation, items-per-row and bar width — with the v0.3.0 database migrated across v3→v6 without loss, verified against a real saved-variables file.
- **Centered growth**, where a buff icon row re-centres on its anchor as buffs come and go. Centring is against the *container's* width in cells, not the run's own — that is what keeps the midpoint where the player put it.
- **All grid arithmetic collapsed into one function**, `ns:GridSlotPlacement`. Each time the merged and own-tracker paths derived placement separately they drifted — first by padding, then by scale, then by origin.
- **A settings panel under Options > AddOns**, opened by `/tbt`, with the Merge Mode switch and the container list.
- **Racial trackers for gnome, troll and orc**, through two racial slots, plus racial cooldown tiles. Forever-only by construction.

### Bugs found in this milestone's own work

- **`.pkgmeta` was not ignoring `.planning`**, so every release zip carried 334 tracked planning files into players' AddOns folders. Fixed in `295c601`. The one Phase 42 change that affects what ships rather than source tidiness — and it cannot be verified without a real tag push.
- **Merged auras drifted out of position, and the cause was not the engine.** Display sizes a container from the number of slots it holds; merged entries were being *withheld* from that list while the engine drew them, so a narrower container re-centred on its anchor and every offset measured from it followed. Merged entries are now published-but-not-drawn, keeping the footprint constant.
- **The `.proc` reuse hazard was real, not theoretical.** `Providers.lua` decrements `proc.stacks` on the live racial timer, so reusing `bar.proc` as a scratch buffer — the obvious shortcut — would have wiped a table `RacialProviderMixin` was still mutating.
- **`ns:GetActiveTimers` was the addon's largest per-tick allocation**: two tables and a comparator closure at 20 Hz, in combat — while `Display.lua` hoisted `ByLayoutOrder` specifically to avoid exactly that, one call up the stack.
- **Four plan-verification assertions failed during Phase 42 and all four were the assertion's fault**, never the code's: an unescaped `.` in a grep pattern, and three counts that forgot `grep -c` matches the definition line too.

### Known issues at ship

- **Settings do not persist between sessions on the WoW Forever beta.** A client bug, not TBT's: the file is written correctly on logout and never read back on login. Retail is unaffected.
- **In restricted content a buff can keep showing until its typed duration runs out.** `C_Secrets.ShouldAurasBeSecret()` holds for the whole key, which switches off the cancellation scan. Timers still *start* correctly, because `UNIT_SPELLCAST_SUCCEEDED` is never secret.
- **Charge counts can be blank in restricted content**, and a potion first used inside a key may show no timer until the player is somewhere unrestricted.
- **A custom cooldown tracker runs on the duration the user typed**, timed from the observed cast, so haste, cooldown reduction and resets make it wrong. This was a deliberate reversal of `CD-02` on 2026-09-22 after the game-handle version was reported as a bug. Merged CDM slots keep the engine's handle and are unaffected.

### Process notes

- **The requirement checkboxes and eight `human_needed` verification reports were all closed in one pass at milestone close**, against the two run sheets and the user's blanket sign-offs on each — not row by row as the work landed. The traceability table was written on 2026-09-20 and never updated as Phases 43 and 44 ran. Every ✓ in this milestone's archive should be read with that provenance.
- **Neither run sheet is a completed tick-list.** Phase 43 was continuous play-testing, feature by feature, each defect fixed and re-tested on the same client. Phase 44's sheet states plainly that its Part 2 per-feature table was not itemised.
- **Phases 42 and 43 were swapped** on 2026-09-22: clean the code first, then review the cleaned code. Seven status lines written on 2026-09-21 still say "deferred to Phase 42" and mean Phase 43.
- **Phase 39 does not exist.** It was renumbered to 35.1 so that the config panel, which owns container create/delete, lands before the phase that builds user containers.
- **No test suite exists** — no build manifest, no `luacheck`, no automated regression gate. Every claim rests on in-game observation.
- `stylua` clean at exit; `.gitattributes` pins `*.lua` to `eol=crlf`, though `.md` files remain bare `text=auto` and can still be reflowed invisibly.

---

_See `.planning/milestones/v0.4.0-ROADMAP.md` for full phase details._
_See `.planning/milestones/v0.4.0-REQUIREMENTS.md` for requirement-level traceability._

---
## v0.3.0 WoW Forever compatibility (Shipped: 2026-09-19)

**Scope:** Multi-flavour support. One shared Lua/XML source set loading on both WoW Midnight retail and the WoW Forever beta, from two flavour-suffixed TOCs, with no forked source file and no runtime flavour branch.
**Phases:** 7 phases (25-30, with 27.1 inserted mid-milestone), 12 plans
**Timeline:** 2 days (2026-09-18 → 2026-09-19), 57 commits
**Interface:** 120100 (Midnight retail) + **16001** (Forever beta) — first release to ship two
**Verified on:** Forever `1.60.1.69913` / interface `16001`, and Midnight retail 12.1.x, both 2026-09-18
**Known deferred items at close:** 5 requirements (`DIST-03`…`DIST-07`, need a real tag push) + 4 tooling todos — see STATE.md Deferred Items

### Key accomplishments

- **Split flavour TOCs.** `TerribleBuffTracker.toc` became `TerribleBuffTracker_Mainline.toc` (Interface 120100) via a pure `git mv` — `1 file changed, 0 insertions(+), 0 deletions(-)` — and `TerribleBuffTracker_Camelot.toc` (Interface 16001) was copied from it. The two differ on exactly two lines, `## Interface:` and `## Notes:`, and `scripts/check-toc.ps1` enforces that as a pre-tag guard rather than leaving it to convention. The `_Camelot` suffix is case-sensitive and was verified through `git ls-files`, not a file browser.
- **`UNIT_SPELLCAST_SUCCEEDED` confirmed working on Forever.** This was the milestone-deciding unknown: TBT's entire detection strategy rests on that event delivering a usable spellID, and nothing else in the addon would have mattered if it did not. It does.
- **Argument-free multi-client `install.bat`.** Deploys the shared file set and both TOCs to every WoW client folder present on the machine in one pass across seven known flavour folders, silently skips absent ones, and exits nonzero with a diagnostic naming the root when none are found. Uses an explicit 10-file list rather than a glob, because `.#Display.lua` emacs lock files match `*.lua`.
- **Two flavour-pure release zips from one tag.** `.pkgmeta` split into `.pkgmeta-mainline` / `.pkgmeta-camelot` — byte-identical once each cross-ignore line is stripped — and `release.yml` gained a serialised (`max-parallel: 1`) two-job matrix passing `-m .pkgmeta-<flavor>`, `-g <flavor>`, and a `{game-type}`-templated `-n`.
- **TOOL-01: spell and aura IDs in every tooltip.** One shared implementation behind a capability existence check on `TooltipDataProcessor.AddTooltipPostCall` — a capability check, not a client-identity check, so a client lacking the API degrades to a silent no-op. Registered once for `AllTypes` and filtered against an allow-set, because `Enum.TooltipDataType` is engine-side and a member that does not exist on Forever would error at load if registered directly. Items are excluded by never being added. This is what made Forever cast-detection testing possible at all.
- **META-01: data-driven meta-tile hiding.** A Suggested meta tile is hidden when none of its catalog spells resolve on the current client, via per-provider `HasResolvableCatalog` and the memoised `ns:IsSuggestedKeyResolvable`. Chosen over the flavour guard the user first suggested, because the locked constraints forbid flavour branching — and it has a property the guard would not: a future Forever build that ships lust spells makes the tiles reappear with no code change.
- **Three Forever-only defects fixed with narrow defensive reads, no flavour branch.** The empty lust tooltip (`9fde1eb`), the drag nil-call on the Forever-absent `GetScaledCursorPositionForFrame` (`9e32f92`, 53 errors in one session), and a secret-value comparison in the new tooltip code that threw when hovering an aura in combat (`19c4ddc`).
- **A real retail bug corrected on the way.** The Trinket and Pot at-rest tiles had been presenting an unresolved hardcoded retail item as if it were real; an empty-bags alt saw an icon and name it could not obtain. Four unconditional `FALLBACK_ORDER[1]` sites gave way to a shared neutral placeholder. The one place v0.3 deliberately changed retail behaviour, and recorded under `### Changes` in the changelog for that reason.
- **The invisible-diff bug root-caused.** `stylua.toml` now pins `line_endings = "Windows"` so the bare invocation is correct, and `.gitattributes` declares line endings explicitly so a line-ending-only change can no longer produce an empty `git diff`.

### Bugs found in this milestone's own work

- **`duration = nil` would have crashed.** The placeholder was specified with a nil duration on the claim that consumers tolerate it; `BuffEngine.lua:283` computes `now + info.duration`. Caught in planning, before any code was written, and changed to `duration = 0`, the codebase's existing unresolved sentinel.
- **Omitting `-g` would have collided both zips.** The original decision was that `-g` must not be passed. Tracing the packager's `release.sh` showed TOC discovery ignores the ignore list and the auto-derive path needs exactly one game version, so both jobs would have emitted `TerribleBuffTracker-v0.3.0-.zip` and clobbered each other. `-g <flavor>` is the only mechanism that sets a correct `game_type`.
- **`/reload` does not test SavedVariables persistence.** Data survives in memory, so a `/reload`-based test cannot fail. Only logout→login exercises the load path, and doing so is what surfaced the Forever storage bug. A verification record asserting persistence on build `69913` was withdrawn.
- **A secret number reports `"number"` from `type()`.** A type check alone therefore passes and gives false confidence; `issecretvalue()` must come first, before any comparison or concatenation. The rule was already documented at `BuffEngine.lua:39` and was violated anyway in new code.

### Known issues at ship

- **Settings do not persist between sessions on the Forever beta.** A client-side bug, not TBT's: the file is written correctly on logout and is byte-identical to its `.bak`, but never read back on login, so each session starts from defaults and then overwrites the saved file. Other addons are affected identically, and there is no Forever API change to adapt to — `Blizzard_ClientSavedVariables` exists on both flavours and no new TOC directive governs it. Documented in `CHANGELOG.md` and `README.md`. Retail is unaffected.
- **Forever ships no retail spell data.** `C_Spell.GetSpellInfo(2825)` returns nil there, which is the exact discriminator META-01 relies on. Trinket, Pot and Lust tiles are all hidden on Forever as designed.

### Process notes

- Testing order was inverted mid-milestone at the user's request: Forever first, then retail for regressions. That turned Phase 26 from a dependent into a prerequisite, since `install.bat` could not deploy to any client after the TOC rename until it was fixed.
- No `WOW_PROJECT_ID`, `GetBuildInfo` or `IsTestBuild` token exists in any Lua file. The no-flavour-branch constraint held end to end.
- No rollback TOC was kept, by user choice, which is what made `VER-01` a hard blocking gate.
- Schema unchanged; no SavedVariables migration.
- stylua clean across all six Lua files at exit, all `w/crlf`.

---

_See `.planning/milestones/v0.3.0-ROADMAP.md` for full phase details._
_See `.planning/milestones/v0.3.0-REQUIREMENTS.md` for requirement-level traceability._

---

## v0.2.6 CDM Tab Placement Fix (Shipped: 2026-09)

**Scope:** Single-fix release. Developed and tagged outside the GSD workflow — no phase artifacts exist.
**Phases:** None (ad-hoc)
**Interface:** 120100 (unchanged)

### Key accomplishments

- TBT tab anchors under whichever Blizzard CDM tab is bottom-most, so a tab added by a future patch pushes ours down instead of covering it (12.1 added a "Group Buffs" tab that had been sitting on top of ours).
- The Group Buffs tab no longer stays highlighted while the TBT panel is open.

_Commit: `563b978`. No `.planning/` artifacts — recorded here and in `CHANGELOG.md` only._

---

## v0.2.5 12.1 Compatibility (Shipped: 2026-09)

**Scope:** Patch-compatibility release for WoW 12.1. Developed and tagged outside the GSD workflow — no phase artifacts exist.
**Phases:** None (ad-hoc)
**Interface bump:** 120100

### Key accomplishments

- Interface bumped to 12.1 (120100).
- Survives the fully-secret `UNIT_AURA` payload that 12.1 introduced — fixed the in-combat Lua error.
- Lust / heroism tracking keeps working in combat; a lust already running when first seen now shows correct remaining time instead of restarting at 40s.
- A Sated debuff lingering after a lust ends can no longer start a phantom timer.
- Timer cancellation no longer acts on a buff whose aura cannot be read.

_Commits: `ddbbbc1`, `ac44d6b`, `1003ad0`. No `.planning/` artifacts — recorded here and in `CHANGELOG.md` only._

---

## v0.2.4 SpellProvider Refactor (Shipped: 2026-04-22)

**Scope:** Pure internal architecture refactor. Zero user-facing feature additions.
**Phases:** 8 phases, 23 plans
**Timeline:** ~9 days (2026-04-13 → 2026-04-22)
**Interface bump:** 120005

### Key accomplishments

- **SpellProvider architecture** — Four providers (UserSpell, Trinket, Pot, Lust) implementing a common interface (`GetEventInterests`, `OnTrigger`, `GetDisplayInfo`, `RefreshAtRest`) registered on `ns.providers`. `ns:DispatchEventToProviders` routes events by declared interest; `BuffEngine.OnSpellCastSucceeded` and `OnUnitAura` are single-line dispatchers with zero `if/elseif` chains (PROV-01, PROV-02).
- **Unified ActiveProc shape** — 9-field normalized plain table (`{key, spellID, duration, label, expiresAt, aliveBuffs, ...}`) consumed by one Display codepath with zero type-specific branching (PROV-03, DISP-01).
- **Single icon-resolution dispatch** — `ns:GetDisplayInfoForKey(key)` replaces all duplicated resolution chains; providers own `RefreshAtRest` (PROV-04, PROV-F3 pulled forward from v0.3+).
- **Additive preview architecture** — Separate `ns.previewTimers` table eliminates the mid-CDM real-cast-loss bug (v0.2.3 regression) as an architectural side-effect (LIFE-03).
- **Shared tooltip handler** — `ns:ShowBuffTooltip` used uniformly by timer bars, buff icons, and CDM settings tiles (DISP-03).
- **CDMTab unification** — All icon/tooltip resolution flows through `ns:GetDisplayInfoForKey`; `ns.SUGGESTED_KEYS` ordered list replaces the old closure table; `CLASS_LUST_SPELL` / `GetHunterLustSpell` demoted to Providers.lua module-local (DISP-02).
- **Orphan removal** — Three backwards-compat shims (`GetAtRestMetaIcon`, `GetAtRestMetaInfo`, `ResolveSuggestedSpellID`), two `ns.*FALLBACK_ORDER` exports, CSV source files, and `_G.tbt` debug export all deleted. `RefreshMetaIcons` renamed to `RefreshProvidersAtRest` (DISP-04).
- **Hot-path audit** — Phase 24 verified zero per-frame/per-event allocation regressions on Display render, `OnUnitAura` dispatch, and `ScanActiveTimersForCancellation`.

### Bugs fixed as architectural side-effects

- Trinket/pot preview bars showing 0-second durations (PITFALL-4) — fixed by Phase 20's provider-owned `RefreshAtRest` + `GetDisplayInfoForKey`.
- Mid-CDM real-cast loss — fixed by Phase 21's additive-preview design (separate tables, no snapshot/restore).
- Phase 22 regression (`df48029`) surfaced the exact bug class the refactor was designed to eliminate: Display read-sites using `slot.spellID` instead of `slot.key` for lookup. Unmasked by Mage Time Warp where `.key = "lust"` ≠ `.spellID = 80353`. Fixed by standardizing all reads on `.key`.

### Process notes

- No COMBAT_LOG_EVENT_UNFILTERED introduced (platform constraint held).
- Schema unchanged (`CURRENT_SCHEMA_VERSION = 3`); no SavedVariables migration.
- stylua clean across all 6 Lua files at exit.
- Phase 24 audit surfaced and resolved `_G.tbt` debug export tech debt before squash-merge.

---

_See `.planning/milestones/v0.2.4-ROADMAP.md` for full phase details._
_See `.planning/milestones/v0.2.4-REQUIREMENTS.md` for requirement-level traceability._
_See `.planning/milestones/v0.2.4-MILESTONE-AUDIT.md` for the final audit report._
