# TerribleBuffTracker

## What This Is

A WoW addon for manually tracking buff and cooldown timers, running on both **Midnight retail** (Interface 120100) and the **WoW Forever beta** (Interface 16001) from one shared source set. Because `COMBAT_LOG_EVENT_UNFILTERED` is disabled in Midnight, TBT uses `UNIT_SPELLCAST_SUCCEEDED` plus known durations to create visual timer bars and icons anchored to Blizzard's Cooldown Manager (CDM).

## Core Value

Players can see countdown timers for buffs/cooldowns that the game no longer surfaces automatically.

## Next Milestone

Not started. Open candidates are in the ROADMAP Backlog (999.11, 999.15, 999.16, 999.19, 999.27,
999.28, 999.35), plus community feedback on the untested v0.6.0 procs and reminder lead time.

<details>
<summary>v0.6.0 Proc Overlay and Meta Tracker improvements — SHIPPED 2026-12-01</summary>

10 phases (94-103), 21 plans, 28/28 requirements. Proc overlays on both clients with Forever
Suggested procs, Forever stack numbers and potion-family trackers, reminder lead time, and meta
tracker banners and tooltips. The testing pass added rotation, the liquid drain, Fingers of Frost's
stack split, learned non-stacking auras, three more potion families and the unknown rules.
Archives: [`milestones/v0.6.0-ROADMAP.md`](milestones/v0.6.0-ROADMAP.md) and
[`milestones/v0.6.0-REQUIREMENTS.md`](milestones/v0.6.0-REQUIREMENTS.md). Kickoff notes follow.

**Goal:** Show procs as Blizzard-style screen overlays, make TBT's meta trackers recognisable, and
round off reminders, Forever potions and Forever stack counts.

**Kickoff (user, 2026-11-30).** Phases start at **94**. Branch
`milestone/v0.6.0-proc-overlay-meta-trackers`, cut from `topic/dev` (`acde475`), which carries the
pre-milestone work: backlog intake 999.30-999.34, the meta banner art and preview, the single
probe and its findings (`.planning/research/PROC-STACKS-PROBE.md`). The squash merge to `main` at
close carries all of it. Closes with cleanup, the user's in-game pass, then Release Review.

**Target features:**

- **Proc Overlays (999.30), a new TBT tab "Overlays"** in the CDM settings window. Tab icon: the
  reminder bell turned upside down until the user's own art lands before the milestone closes.
  - Shown while the **CDM has the aura up**: presence from the CDM item frame's fields, drain from
    `StatusBar:SetMinMaxValues(t0, secret expirationTime)` (proved in combat on Forever).
  - **Suggested (Forever only, for now):** each class's known procs that exist on Forever, looking
    exactly like Blizzard's version (texture, position, size, colour), e.g. Mage Clearcasting and
    Druid Omen of Clarity. **Which procs exist on Forever, and their retail-style presentation,
    is researched inside the overlay phase, not at kickoff (user, 2026-11-30).** Art ships only
    for those procs, taken from the SpellActivationOverlay addon (Blizzard's retail BLPs; Forever
    has none: `IconAlert` resolves, `Arcane_Missiles` does not).
  - **Custom overlays, both clients:** created like buff trackers, but drawn as overlay art.
    CDM-driven (the buff must be in the CDM). The user picks art, colour, size and position, for
    suggested and custom overlays alike.
  - **Duration indicator:** none, down, up, left or right, per overlay.
  - **Retail:** the same tab with no suggestions.
- **Forever stack counter (999.27 as reframed by the user):** stack numbers drawn over Blizzard's
  buff icons in Merge Mode, Forever only, because Forever's CDM does not draw them. Fed by writing
  the CDM's secret `auraDataCached.applications` into a TBT FontString. Stacking buffs show 1 or
  more; a "0" on non-stacking buffs is acceptable, with presentation refined at review. The
  original 999.27 charge-count bug stays in the backlog.
- **Meta tracker identity (999.33 plus the user's tooltip ask):**
  - A meta tracker is **anything placed from Suggested** (Lust, Trinket, Pot, the new potions,
    bag-item trackers, class-buff reminders, suggested overlays). Typed-in trackers never are.
  - The TBT banner is drawn on meta trackers' tiles in the CDM tab only, never on user-created
    ones and never on the on-screen display. The current art stays until the user redraws it.
  - Every meta tracker tooltip opens with `TBT Meta Tracker: <name>` and one short line saying
    what it tracks, then any extra info (IDs and so on). Lust on retail included. Short and direct.
- **Reminder lead time (999.31):** set per reminder, meta reminders included, typed like
  durations (`30`, `45s`, `2m`). The default shows 10% of the buff's duration, as today. A meta
  reminder deleted and re-dragged from Suggested starts again from the defaults.
- **Forever potion meta-trackers (999.32):** Health, Mana and Rejuvenation. Each shows the best
  usable rank in the bags and its count, plus the shared potion cooldown; with none in the bags
  the tile stays, desaturated, with a count of 0.
- **Suggested hides tracked reminders (999.34)**, as the item catalogue already does. Reverses the
  Phase 57.4 choice.

**Scope rule:** nothing works differently from today except what is listed above.

</details>

<details>
<summary>Earlier "Next Milestone" note (2026-11-30)</summary>

Open candidates were in the ROADMAP Backlog (999.11, 999.15, 999.16, 999.19, 999.27, 999.28,
999.30-999.34), plus community feedback on the untested v0.5.6 and v0.5.7 Forever and retail rows.

</details>

<details>
<summary>v0.5.8 Headmaster's Charge reminder — SHIPPED 2026-11-26</summary>

4 phases (90-93), 1 plan, 8/8 requirements. A Forever Headmaster's Charge reminder offered while
the staff is equipped, loaded on every character, whose click uses the equipped staff (slot 16)
and does nothing otherwise. Verified in game. The first milestone closed with a Release Review.
Archives: [`milestones/v0.5.8-ROADMAP.md`](milestones/v0.5.8-ROADMAP.md) and
[`milestones/v0.5.8-REQUIREMENTS.md`](milestones/v0.5.8-REQUIREMENTS.md). Kickoff notes follow.

**Goal:** A Forever reminder for Headmaster's Charge's party Intellect buff, offered while the staff
is equipped, whose click uses the equipped staff.

**A patch (user, 2026-11-26):** no major feature. Phases start at **90**. Branch
`milestone/v0.5.8-headmasters-charge`, cut from `main` (`821dd37`). The first milestone to close
with a **Release Review** phase (see Milestone Close-out); the setup edits to `CLAUDE.md` and this
file ride in the milestone branch (user decision). Research done before kickoff, inline: every Wowhead
Forever BiS guide was swept for endgame gear whose Use grants a long buff; Headmaster's Charge is the
only one that can be kept up (Mark of the Dragon Lord and Heart of the Scale stay out of scope).

**Target features (user, 2026-11-26):**

- **Headmaster's Charge reminder (Forever only).** Buff Headmaster's Charge
  ([18264](https://www.wowhead.com/forever/spell=18264), +20 Intellect to party members within
  30 yd, 15 min), from the staff Headmaster's Charge
  ([13937](https://www.wowhead.com/forever/item=13937), main hand, 10 min cooldown, Darkmaster
  Gandling, Scholomance). Forever's staff gives Intellect, not Classic's numbers.
  - Suggested offers it only while the staff is equipped.
  - Once placed it stays loaded on every character, staff or not, until the user removes it
    (user decision, like Well-Rested).
  - A click uses the main-hand slot (`/use 16`) only while the staff is equipped there; otherwise
    the click does nothing and raises no error.
- `docs/REMINDERS.md` covers the new row; the usual cleanup phase, the user's in-game pass on
  Forever (a mage), then the Release Review.

**Scope rule (carried from v0.5.6):** nothing works differently from today except what is listed
above.

</details>

<details>
<summary>Earlier "Next Milestone" note (2026-11-10)</summary>

Open candidates are in the ROADMAP Backlog (999.11, 999.15, 999.16, 999.19, 999.27, 999.28, 999.29),
plus community feedback on the untested v0.5.6 and v0.5.7 Forever and retail rows.

</details>

<details>
<summary>v0.5.7 Sleeping bag and some more — SHIPPED 2026-11-10</summary>

5 phases (86, 87, 87.1, 88, 89), 4 plans, 13/13 requirements. A Forever Well-Rested reminder
offered while the Cozy Sleeping Bag is in the bags, loaded on every character, whose click uses the
bag; one reminder per paladin aura on Forever and retail; one per hunter aspect on Forever
(added mid-milestone). The sleeping bag verified in game; the aura and aspect rows ship on
community feedback. Archives: [`milestones/v0.5.7-ROADMAP.md`](milestones/v0.5.7-ROADMAP.md) and
[`milestones/v0.5.7-REQUIREMENTS.md`](milestones/v0.5.7-REQUIREMENTS.md). Kickoff notes follow.

**Goal:** A Forever reminder for the Cozy Sleeping Bag's Well-Rested buff, and one reminder per
paladin aura on both clients, grouped so any aura up hides them all.

**A patch (user, 2026-11-10):** no major feature. Phases start at **86**. Branch
`milestone/v0.5.7-sleeping-bag-and-more`, cut from `main` (`ed54e01`). Research done inline (user
decision): item and spell looked up on Wowhead's `/forever/` pages; Forever aura ranks from
`research/FOREVER-REMINDERS.md`; retail auras are the three the shipped retail Devotion row already
lists.

**Target features (user, 2026-11-10):**

- **Sleeping bag reminder (Forever only).** Buff Well-Rested
  ([429959](https://www.wowhead.com/forever/spell=429959), 2 h, stacks up to 3), from the Cozy
  Sleeping Bag ([211527](https://www.wowhead.com/forever/item=211527), 1 h cooldown). Using the item
  unfurls the bag; the buff comes after resting in it for a minute, so the reminder hides on the
  aura, not on the click.
  - Suggested lists it only while the bag is in the character's bags.
  - Once placed it loads on every character (reminders are account-wide): a character without the
    bag still sees it when the buff is missing (user decision).
  - A click uses the bag when it is in the bags; without it, the click does nothing and raises no
    error, as the familiar scroll click does.
- **One reminder per paladin aura, on each client, never mixing IDs.** Grouped like the blessings:
  any aura up hides every aura reminder (user decision; today's behaviour, more tiles to choose).
  - Forever (top ranks): Devotion 10293 (existing row), Retribution 10301, Concentration 19746,
    Shadow Resistance 19896, Frost Resistance 19898, Fire Resistance 19900. Sanctity Aura stays out.
  - Retail: Devotion 465 (existing row), Concentration 317920, Crusader 32223. Retribution Aura
    (183435) is still documented on retail but no longer in the class toolkit, so it stays out.
- `docs/REMINDERS.md` and its check script cover the new rows; the usual cleanup phase, then the
  user's in-game pass.

**Scope rule (carried from v0.5.6):** nothing works differently from today except what is listed
above. New rows are data through `MetaReminderRow` / `MetaReminderGroup`; the only new behaviour is
the sleeping bag's item-based Suggested offer and its always-loaded rule.

</details>

<details>
<summary>v0.5.6 More Forever Reminders — SHIPPED 2026-11-09</summary>

6 phases (80-85), 5 plans, 21/21 requirements (MREM-17 dropped). New Forever class-buff reminders
with exclusive groups; group buffs and other players' ranks satisfy the single-target reminder;
the familiar reminder's click uses the best scroll in the bags; `docs/REMINDERS.md` plus
`scripts/reminders-doc-check.js`. Mage armors and the familiar verified in game; the rest ships on
community feedback. Archives: [`milestones/v0.5.6-ROADMAP.md`](milestones/v0.5.6-ROADMAP.md) and
[`milestones/v0.5.6-REQUIREMENTS.md`](milestones/v0.5.6-REQUIREMENTS.md). Kickoff notes follow.

**Goal:** TBT suggests more Forever class-buff reminders, and buffs that cannot be up together are
grouped so any one present satisfies the others, as the five paladin blessings already are.

**Named v0.5.6, not v0.6 (user, 2026-11-09, at roadmap approval):** no major feature ships, so it
is a patch to the current version (v0.5.5). The kickoff, research and requirements commits still
say "v0.6", and the roadmap commit says "v0.5.9", an interim name the user corrected.

**Phases start at 80.** Numbering continues from v0.5.4's Phase 79 (v0.5.5 was done outside GSD
and used no phase). Branch: `milestone/v0.5.6-more-forever-reminders`, cut from `main` (`21c018d`) on
2026-11-09. Research: one focused researcher builds the candidate catalogue (Forever spell IDs,
ranks, durations, exclusive groups, Wowhead links) instead of the 4-way fan-out (user decision).

**Target features (set by the user at kickoff, 2026-11-09):**

- **Mage armors, the main one.** Frost Armor (7301) already ships; Ice Armor and Mage Armor (and
  Molten Armor, if Forever has it) join it as one exclusive group, so any armor up satisfies the
  reminder. The user plays a mage on Forever and tests these in game.
- **More Forever class/self buffs, found by research**, each with the right exclusive group
  (`MetaReminderGroup`, as the blessings use). Rows the user cannot test stay marked
  "(unverified in game)" in their comment, as the existing rows are.
- **Group buffs count as alternatives.** Arcane Brilliance, Prayer of Fortitude, Gift of the Wild
  and the Greater Blessings satisfy their single-target reminder. This reverses the 2026-09-29
  decision that they do not count (user decision, 2026-11-09).
- **A human-review doc**, `docs/REMINDERS.md`, listing every recommended reminder, Forever and
  retail, old and new, with Wowhead links, kept in the repo next to the code and not shipped.
- **Forever IDs and Forever links only (user, 2026-11-09).** Every new spell ID must be WoW
  Forever's own, not Classic Era's or Classic's, and every Forever link uses Wowhead's `/forever/`
  path (`https://www.wowhead.com/forever/spell=<id>`). Retail links use the plain retail path.
  A Classic page is not evidence for a Forever ID.
- **Forever only.** New rows are Forever rows; retail rows are unchanged and appear only in the doc.
- The usual cleanup phase, then one Forever testing pass by the user.

</details>

<details>
<summary>v0.5.4 Buff countdown display fix — SHIPPED 2026-10-24</summary>

1 phase (79), 1 plan, 4/4 requirements. Buff timer icons use the aura countdown format
(`SetUseAuraDisplayTime(true)`, as the CDM's buff icons do), so a buff with about 1h left no longer
reads "2h"; real cooldowns keep theirs. First scoped as "Login buff duration fix" and re-scoped the
same day (the bug survived a `/reload`). Verified in game on Midnight retail by the user. Branch
`milestone/v0.5.4-login-buff-duration-fix`, squash-merged to `main`; CHANGELOG, release and tag by
the user. Archives: [`milestones/v0.5.4-ROADMAP.md`](milestones/v0.5.4-ROADMAP.md) and
[`milestones/v0.5.4-REQUIREMENTS.md`](milestones/v0.5.4-REQUIREMENTS.md).

</details>

<details>
<summary>v0.5.3 Display buff duration alongside cooldowns — SHIPPED 2026-10-23</summary>

6 phases (73-78), 8 plans, 15/15 requirements. Verified in game on Midnight retail (combat/M+ and a
real logout and login included) on 2026-10-23, in one testing pass. Forever was not tested (servers
down). Squash-merged to `main` (`126f998`); CHANGELOG, release and tag by the user. Archives:
[`milestones/v0.5.3-ROADMAP.md`](milestones/v0.5.3-ROADMAP.md) and
[`milestones/v0.5.3-REQUIREMENTS.md`](milestones/v0.5.3-REQUIREMENTS.md).

</details>

<details>
<summary>v0.5.3 milestone goal, as set at kickoff</summary>

**Goal:** Any cooldown TBT tracks, a spell or a bag item, can optionally carry its buff. While that
buff runs, the icon shows the buff's countdown with the CDM's yellow aura fill instead of the
cooldown. Once the buff ends, the cooldown shows as it does today.

**Phases start at 73.** Numbering continues from v0.5.2's Phase 72 and never restarts. Branch:
`milestone/v0.5.3-buff-duration-alongside-cooldowns`, cut from `main` on 2026-10-22. Research
skipped by user decision: one retail probe answered the only open question
(`.planning/research/BUFF-DURATION-PROBE.md` — no API gives a buff's duration, so it is typed).
Nothing in this milestone touches Merge Mode, and no backlog item is promoted. Forever is not
tested this milestone (servers down); it is assumed to behave as retail for everything here.

**Target features (set by the user at kickoff, 2026-10-22):**

- **Buff duration on cooldown trackers (the main feature).** The Advanced tab of the tracker dialog
  gains a "track buff duration" checkbox, **off by default**, plus an aura ID and a duration, both
  typed by the user. For a spell cooldown the aura ID is pre-filled with the spell ID; for an item it
  starts empty. Items become editable once moved out of Suggested: only these buff fields can be
  changed, and the item's other fields show their values greyed out. A Suggested item tile has no
  edit entry.
- **The icon follows the CDM's look.** An icon is **normal** (no cooldown, no buff), **yellow** (the
  buff is running: the CDM's aura colour fills the icon and the sweep clears it back to full colour;
  the cooldown is not shown) or **white-to-grey** (the cooldown is running, the look TBT already
  has). An icon is grey only while a cooldown shows and no buff duration does. The buff and the
  cooldown are tracked separately; the cooldown appears when the buff ends.
- **Install to `_forever_`.** Forever now ships as its own product (`wowf`, 1.60.1.70532, still
  interface 16001) in `World of Warcraft\_forever_`. `install.ps1` deploys there instead of
  `_classic_beta_`.

</details>

<details>
<summary>v0.5.2 Improved Merge Mode and small fixes — SHIPPED 2026-10-10</summary>

6 phases (67-72), 17 plans, 18/18 requirements, verified in game on Midnight retail (including raid
and M+) and the WoW Forever beta on 2026-10-10 in one testing pass. Squash-merge to `main`, release
and tag by the user. Archives: [`milestones/v0.5.2-ROADMAP.md`](milestones/v0.5.2-ROADMAP.md) and
[`milestones/v0.5.2-REQUIREMENTS.md`](milestones/v0.5.2-REQUIREMENTS.md).

</details>

<details>
<summary>v0.5.2 milestone goal, as set at kickoff</summary>

**Goal:** Merge Mode stops redrawing the CDM and instead places Blizzard's own CDM item frames into
TBT's layout, deleting the redraw machinery and the bugs that lived in it. Racials are removed from
TBT, because Forever's recent release supports them natively.

**Phases start at 67.** Numbering continues from v0.5.1's Phase 66 and never restarts. Branch:
`milestone/v0.5.2-improved-merge-mode`, cut from `topic/dev` on 2026-10-10. It already carries the
re-anchor prototype (`3bc4ad6`). Research skipped: `.planning/research/MERGE-REANCHOR-POC.md` and
backlog 999.26 are the settled design.

**Target features (set by the user at kickoff, 2026-10-10):**

- **Merge Mode by moving Blizzard's frames (backlog 999.26).** The prototype becomes the only Merge
  Mode path. TBT keeps its mirror and layout; for each merged slot it hides its own widget and
  anchors Blizzard's item frame onto it with `SetPoint`/`SetScale` (`SetWidth` for bars) only — no
  `SetParent`, no field writes, no mixin calls — plus one `hooksecurefunc` on each viewer's `Layout`.
  The old redraw path is deleted, not kept as a fallback, and the `/tbt reanchor` toggle goes with
  it. The POC's open issues are fixed: reordering in the CDM settings window corrupts the preview,
  Edit Mode is missing merged bars, and a hidden TBT container still shows the moved frames. A frame
  is re-placed only when its slot changes or Blizzard re-lays out its viewer.
- **Merge Mode bugs 999.21-999.24, closed by deleting their code paths** and re-checked in game:
  stale charges after a spec change, Freezing with another Frost Mage in the group, another mage's
  Touch of the Magi, and mind control. 999.24's requirement carries over: the whole path is reviewed
  so that **nothing can paint one thing over every cell**.
- **999.25 (Centered) treated as obsolete** by user decision — it was tied to 999.24 — and re-checked
  in testing on the new path.
- **Remove racials entirely.** Forever's recent release has full native racial support and TBT has
  no retail racials, so the whole feature goes: the racial catalogue, the racial meta-tracker, the
  Suggested tiles and the racial tracker kinds, plus a saved-data migration that drops saved racial
  trackers. Closes 999.8, 999.10 and `RACE-06`.
- **Closed without code:** 999.5 (GCD grey) — no longer seen, considered fixed with the rework and
  re-checked in testing; 999.20 — recorded in error on 2026-09-30, custom buffs have always shown
  their countdown number.
- **Cleanup phase**, then **one human testing pass**: retail including M+, and Forever.

</details>

<details>
<summary>v0.5.1 Clickable Reminders and new icons — SHIPPED 2026-10-01</summary>

6 phases (61-66), 12 plans, 16/16 requirements, verified in game on the WoW Forever beta and
Midnight retail (including M+) on 2026-10-01 in one testing pass. Squash-merged to `main`; release
and tag by the user. Archives: [`milestones/v0.5.1-ROADMAP.md`](milestones/v0.5.1-ROADMAP.md) and
[`milestones/v0.5.1-REQUIREMENTS.md`](milestones/v0.5.1-REQUIREMENTS.md).

</details>

<details>
<summary>v0.5.1 milestone goal, as set at kickoff</summary>

**Goal:** Clicking a reminder casts its spell out of combat, TBT's tabs carry icons of their own,
retail gets class-buff reminder suggestions, and two bugs in the code this work touches are fixed
first.

**Phases start at 61.** Numbering continues from v0.5.0's Phase 60 and never restarts. Branch:
`milestone/v0.5.1-clickable-reminders-new-icons`, cut from `topic/dev` on 2026-09-30. Research
skipped: backlog 999.18 is the settled design.

**Target features, in the build order the user set at kickoff (2026-09-30):**

- **Edit Mode taint (backlog 999.9).** Stop calling `EditModeManagerFrame.ClearSelectedSystem` from
  `ns:SelectContainer`; accept that Blizzard's yellow highlight may linger. First, because clickable
  reminders add secure frames next to Edit Mode and 999.18 must not make this taint worse.
- **Merge Mode charge count (backlog 999.17).** A charge spell's count stays visible while its buff
  is up, as on the CDM's own icon. Reproduced on retail with the Mage's Prismatic Barrier.
- **New tab icons.** The three CDM tabs (TBT Cooldowns / Buffs / Reminders) use `icon_cooldown`,
  `icon_buff` and `icon_reminder`; the tracker dialog's General / Advanced side tabs use `icon_info`
  and `icon_advanced`, replacing `INV_Misc_Book_09` and the `GM-icon-settings` atlas. Art lives in
  `Media/Source` (PNG, not shipped) and `Media/Textures` (BLP, shipped), converted by
  `scripts/png2blp.js`; `install.ps1` must deploy `Media/Textures` and `.pkgmeta` must ignore
  `Media/Source`. The TBT logo (`tbt_icon_64x64`) stays where it is, on the TOC `## IconTexture:`
  and the settings panel.
- **Clickable reminders (backlog 999.18).** A separate secure overlay per reminder icon, placed by
  screen coordinates and never anchored to TBT's display tree, casts the reminder's spell on click.
  On by default, out of combat only, disabled during Edit Mode. A new Advanced setting on reminders
  sets the cast spell (defaults to the reminder's own spell); built-in reminders ship with it set.
- **Retail class-buff reminder suggestions.** The retail counterpart of v0.5.0's Forever class-buff
  meta reminders. Specified so far: **Mage** — Arcane Intellect (cast 1459), and Arcane Familiar
  (loads when talent 205022 is known, checks aura 210126, casts 1459). The user supplies the other
  classes' buffs and IDs when the phase starts. Built after clickable reminders so clicks can be
  tested before the retail content lands.
- **Closing sequence:** cleanup, then **one** human testing phase — Forever first, then retail, in a
  single pass rather than v0.5.0's two separate review phases.

</details>

<details>
<summary>v0.5.0 Elaborate tracking — SHIPPED 2026-09-29 as v0.5.0</summary>

13 phases (53-60, including 57.1-57.5 inserted mid-milestone), 42 plans, 33/33 requirements closed
(4 adjusted by later user decisions), verified in game on both the WoW Forever beta and Midnight
retail (including M+) on 2026-09-29. Squash-merged to `main` as `9aa91d7` and tagged `v0.5.0`.
Archives: [`milestones/v0.5.0-ROADMAP.md`](milestones/v0.5.0-ROADMAP.md) and
[`milestones/v0.5.0-REQUIREMENTS.md`](milestones/v0.5.0-REQUIREMENTS.md).

</details>

<details>
<summary>v0.5.0 milestone goal, as set at kickoff</summary>

**Goal:** User-defined trackers become fully configurable after creation, every tracker kind follows
one naming scheme, and custom trackers gain a detailed mode that can describe richer behaviour than
"a cast starts a fixed timer".

**Phases start at 53.** Numbering continues from v0.4.1's Phase 52 and never restarts. Branch:
`milestone/v0.5.0-elaborate-tracking`, cut from `topic/dev` on 2026-09-28.

**Target features** (scope set with the user at kickoff, 2026-09-28):

- **Naming scheme (backlog 999.13).** One consistent set of tracker kinds — user buff, user cooldown,
  meta skill (Lust, racials, ...), meta item (trinket, pot, bag consumables), and user item if custom
  item trackers ever exist. **Renamed in code AND in saved data** (`trackerType` values and key
  prefixes), with a schema migration on the existing `schemaVersion` chain. Comes first: editing and
  detailed tracking both add behaviour per kind.
- **Edit trackers (backlog 999.12).** Every input of a user-defined tracker is editable after creation,
  including the spell ID. The edit dialog is driven by the same field list as the add dialog, so any
  option added later is editable automatically.
- **Simple and detailed tracking — both modes get:**
  - a **live preview** of the spell/aura ID being entered (icon, name, and the game tooltip on hover);
  - an **auto-suggested cooldown** from the game when one is available;
  - the **secrecy level** (`C_Secrets.GetSpellAuraSecrecy` → `Enum.SecrecyLevel`) shown beside the
    spell ID, on **both** TBT's own tooltips and the global spell/aura-ID tooltip line TOOL-01 adds;
  - a small **"secret?" highlight** whenever a spell being added has a secrecy level > 0
    (`AlwaysSecret` or `ContextuallySecret`), whose tooltip explains what that means for the tracker —
    e.g. aura-driven behaviour will not update in combat or M+.
- **Detailed tracking only (backlog 999.14):**
  - a **separate aura ID** — by default a custom tracker keeps aura ID = spell ID, as today;
  - **show when present / show when absent** — visibility driven by the aura;
  - an **opt-out of aura-loss cancellation** (default stays ON, the lesson of the removed racial
    `cancelOnAuraLoss` opt-in);
  - **cross-spell rules**, such as "aura A clears when skill B is cast" — cast-driven, so they work in
    combat too.

**Explicitly out:** special handling for a spell that is also tracked by the CDM (backlog 999.16);
alerts (999.15); profiles (999.11); the open bugs 999.5, 999.9 and 999.10. The detailed-tracking
design itself is settled in that phase's discussion, not here.

**Closing sequence, following v0.4.1:** cleanup, then a Forever review pass, then a retail review pass
as the literal last phase.

**All of the above shipped, reshaped by five inserted phases.** The simple/detailed switch became
General and Advanced settings with no saved mode flag (57.1), and "show when present / absent" was
replaced by a Buff Reminders category of its own (57.2), so "only while present" was dropped. The
milestone also gained a When known / Always / Never load rule that replaced the racial race gate
(57.3), Forever class-buff meta reminders (57.4) and reminder alternatives (57.5). Everything
listed under "Explicitly out" stayed out.

</details>

<details>
<summary>v0.4.1 Generic Item Tracking and Forever Racials — SHIPPED 2026-09-26 as v0.4.1</summary>

8 phases (46-52, including 48.1 inserted mid-milestone), 18 plans, 22/22 requirements closed,
verified in game on both flavours on 2026-09-26. Squash-merged to `main` as `c30084a` and tagged
`v0.4.1`. Archives: [`milestones/v0.4.1-ROADMAP.md`](milestones/v0.4.1-ROADMAP.md),
[`milestones/v0.4.1-REQUIREMENTS.md`](milestones/v0.4.1-REQUIREMENTS.md) and
`milestones/v0.4.1-phases/`.

</details>

<details>
<summary>v0.4.1 milestone goal, as set at kickoff</summary>

**Goal:** TBT can track any usable consumable out of the player's own bags as a first-class cooldown
tracker, completes the Forever racial catalogue, and carries the Cooldown Manager's pandemic refresh
indicator through into Merge Mode.

**Phases start at 46.** Numbering continues from v0.4.0's Phase 45 and never restarts.

**Target features:**

- **Generic item tracking (backlog 999.6), both flavours.** Opening the CDM scans the player's bags and
  offers every likely consumable in Suggested on the Cooldowns tab, each showing its icon and current
  count. Dragging one creates an ordinary cooldown tracker. **Spell categories are not used** — a
  per-item `C_Item.GetItemCooldown(itemID)` read already reflects a shared cooldown, so tracking items
  individually gets sharing for free. Counts decrement on `UNIT_SPELLCAST_SUCCEEDED` (the press is not
  the use) and reconcile against `GetItemCount` out of combat. Measured on Forever 1.60.1 across two
  probe runs; the findings and the settled design are in ROADMAP 999.6.
  **Changed from Forever-only to both flavours** by user decision at kickoff, 2026-09-24 (`ITEM-10`):
  unlike the racial tiles, this duplicates nothing retail's own CDM already provides for items the
  player chooses to track. Both probe runs were Forever-only, so retail's item-cooldown secrecy in
  combat is unmeasured — the reads are guarded `issecretvalue()`-then-`type()` and degrade to "no
  cooldown shown" rather than erroring, and retail is verified in Phase 52's review pass.
- **Forever racial catalogue (`RACE-07`).** v0.4.0 ships gnome, troll and orc; every other race resolves
  to a "not yet supported" tile. This milestone fills in the remaining **Forever** races, each an
  individually-specified special case supplied by the user. **`RACE-06` — the retail catalogue — stays
  deferred** by user decision at kickoff, 2026-09-24.
- **Pandemic highlight in Merge Mode (backlog 999.7).** Carry the CDM's refresh-window indicator onto
  TBT's mirrored icons and bars. Researched 2026-09-24 (`.planning/research/PANDEMIC.md`): the signal is
  the plain field `itemFrame.PandemicIcon`, read inside the already-whitelisted
  `itemFramePool:EnumerateActive` walk — a frame reference can never be secret, unlike the
  `pandemicStartTime`/`pandemicEndTime` numbers. Recomputing the window is **closed** — it needs
  `auraInstanceID`, which Blizzard flags `DisallowTaintedAccess`. Five unknowns need an in-game spike
  before the plan locks.

**Bandages are explicitly out.** The gate is a debuff (Recently Bandaged, spell 11196, 60s) with no item
cooldown, auras cannot be read in combat on Forever, and the debuff lands on the recipient rather than the
caster — so a self-tracker cannot fire on "bandage used". Deferred with findings recorded, 2026-09-24.

**All of the above shipped.** The only kickoff target that moved was `RACE-07`, which grew into
`RACE-10` mid-milestone by user decision — every racial became its own race-gated tracker entry
instead of filling two generic slots. `RACE-09` was closed as obsolete rather than implemented, its
subject having stopped existing.

</details>

<details>
<summary>v0.4.0 Cooldown Tracking and Full CDM View — SHIPPED 2026-09-23 as v0.4.0</summary>

**Goal:** TBT stops being a buff-only addon anchored beside the CDM and becomes a complete tracking
surface — cooldowns as well as buffs, four pinned base containers plus user-created ones, and an
optional mode where it takes over the CDM's entire display.

**Phases started at 31.** Numbering continues from v0.3's Phase 30 and never restarts.

**Target features:**

*Block A — backlog cleanup, up front and small:*
- **999.1** — Edit Mode containers select on mouse-DOWN, not mouse-UP.
- **999.3** — **Migrate to a single TOC.** One `TerribleBuffTracker_Mainline.toc` carrying all interface
  versions; `_Camelot.toc` deleted. **One zip for everything** — the two `.pkgmeta-*` files collapse to a
  single `.pkgmeta` and the two-job CI matrix is retired.
- **999.4** — `install.bat` substitutes a real dev version into the deployed TOC (never the repo TOC) and
  prunes stale files, including the leftover TOCs in `_beta_` / `_ptr_`.

*Block B — the three features:*
- **Cooldown tracking.** A tracker can register a spell cooldown, not only a buff. Cooldowns render as
  **icons only**, with **charge counts** for multi-charge spells. Built on the tier-1 duration path
  (`C_Spell.GetSpellCooldownDuration` → `SetCooldownFromDurationObject`), measured working with
  genuinely secret values in combat on 2026-09-20.
- **Four base containers + user containers + CDM steal mode.** TBT gains four base containers mirroring
  Blizzard's — Tracked Buffs, Tracked Bars, Essential Cooldowns, Utility Cooldowns — with pinned names,
  not deletable. Users can create extra containers with full per-container settings. **Steal mode** is
  optional and **all-or-nothing across all four categories**: when on, every Blizzard CDM container is
  hidden and its items appear in TBT's matching container alongside the user's own trackers. Enabled from
  a **new config panel**, reached by a gear/settings square next to the `+` button on TBT's CDM tab.
- **Racial meta-tracker (gnome, troll, orc) + rank grouping.** A racial meta-tracker whose entries are each an
  explicitly-specified special case. **This milestone implements gnome (Eureka!), troll (Berserking) and orc (Blood Fury plus a second racial), tracked through two racial slots, plus racial cooldown tiles** — including Eureka!'s
  cast-driven stack consumption prototyped 2026-09-20 — and every other racial appears marked *not yet
  supported*, with a tooltip saying so in the CDM preview. **The next minor milestone completes the
  catalog for both flavours.** Separately, a redesigned add panel prompts on multi-rank spells with a
  **"cover all ranks" checkbox, checked by default, present on Forever and absent on retail**; the same
  panel is where a new entry is configured as a cooldown tracker or a buff tracker.

*Block C — closing sequence, order fixed:*
1. Everything above implemented and tested **on Forever** as it is built.
2. **Second to last:** a retail pass (M+ and raid) confirming no regressions.
3. **Last:** **999.2** — `README.md`, the CurseForge/Wago descriptions and `CHANGELOG.md`, written once
   everything is reviewed and tested, immediately before merge/release. **Trinket and Pot meta-trackers
   stay as-is**; only the wording changes.

</details>

<details>
<summary>v0.3 WoW Forever compatibility — SHIPPED 2026-09-19 as v0.3.0</summary>

**Goal:** One shared source set loading correctly on both Midnight retail (Interface 120100) and WoW
Forever beta (Interface 16001), with two user-facing additions (TOOL-01, META-01) approved
mid-milestone on 2026-09-18.

Delivered in full, with one deferral: `DIST-03`…`DIST-07` (the observable half of two-flavour
packaging) require a real tag push and were deferred to the first release by explicit user decision.
25 of 30 requirements closed. See `.planning/milestones/v0.3.0-ROADMAP.md` and the v0.3.0 entry in
`.planning/MILESTONES.md`.

</details>

### Deferred Past v0.4.0

Recorded so they are not lost now that v0.4.0 has absorbed the rest of the backlog.

- **Complete the racial catalog (next minor milestone, `RACE-06` / `RACE-07`).** v0.4.0 ships gnome, troll and orc; every other racial
  is present but marked *not yet supported*. The follow-up fills in both retail and Forever racials, each
  specified by the user as its own special case.
- **`DIST-03`…`DIST-07` are superseded, not merely deferred.** They described two distinctly-named zips
  from one tag and a per-flavour game-version tag. v0.4.0's single-TOC / single-zip decision removes the
  mechanism they were written against, so v0.4.0 must restate them as single-zip equivalents rather than
  carry them forward verbatim.
- **Forever content support (`FCON-01`…`FCON-03`)** — Forever-appropriate lust, trinket and consumable
  catalogs, and per-flavour Suggested sections. Still blocked on knowing Forever's content and level cap.
  META-01 already hides what does not resolve, so shipping real catalogs makes the tiles reappear with no
  code change.
- **The four tooling todos** under `.planning/todos/pending/`. Two of them — stale-file pruning and the
  runtime file set being enumerated in three places — are touched directly by 999.4 and the single-TOC
  migration, so they should be reconciled inside this milestone rather than left pending.

## Requirements

### Validated

- Timer tracking via UNIT_SPELLCAST_SUCCEEDED + GetTime() + known duration — v0.1
- Timer bars and buff icons displayed anchored to CDM — v0.1
- Config UI for adding/removing tracked buffs (spell ID, duration, label) — v0.1
- Enable/disable individual buffs — v0.1
- Display mode toggle per buff (bar or icon) — v0.1
- Preview mode (starts all timers for testing) — v0.1
- SavedVariables persistence (account-wide) — v0.1
- `/tbt` slash command to open config — v0.1
- CI/CD with BigWigs Packager for CurseForge/Wago/GitHub releases — v0.1
- Schema migration v0→v1: section-based buff management model (bars/buffs/hidden) — v0.2 Phase 1
- Edit Mode: two independent movable containers (bars, buffs) with position persistence, floating checkbox panel, NineSlice overlay — v0.2 Phase 2
- CDM tab shell: TBT Buffs tab in CDM settings, content panel, /tbt opens CDM, ConfigUI.lua removed — v0.2 Phase 3
- CDM tab sections: 4 collapsible sections, icon grids, Add dialog, delete zone visual, right-click context menus — v0.2 Phase 4
- Drag-and-drop: section-to-section drag, within-section reorder, CDM-style reorder marker, delete zone drag — v0.2 Phase 5
- UNIT_AURA event registration (player-filtered), secret-value blocked flag, isFullUpdate suppression, preview guard, debug toggle — v0.2.1 Phase 7
- Aura scan cancellation: ScanActiveTimersForCancellation removes timers for absent buffs via GetPlayerAuraBySpellID — v0.2.1 Phase 8
- Lust meta-buff: Sated-family debuff detection auto-starts 40s timer, class-aware CDM icon, Suggested section activated as static catalog — v0.2.1 Phase 10
- Trinket meta-tracker: shared slot tracking all season on-use trinkets via cast detection, shared-slot overwrite (newest cast wins) — v0.2.3 Phases 12-13
- Damage pot meta-tracker: shared slot tracking all current-season damage potions via cast detection, shared-slot overwrite — v0.2.3 Phases 12-13
- Dynamic CDM icon resolution: trinket shows equipped trinket icon, pot shows bag consumable icon; refreshes on CDM settings open (out of combat); falls back to first CSV entry — v0.2.3 Phase 14
- Active timer icon switches to cast spell icon; reverts to at-rest resolved icon on expiry — v0.2.3 Phases 13-15
- SpellProvider skeleton: Providers.lua with SpellProviderBaseMixin + UserSpellProviderMixin (CreateFromMixins); ns:DispatchEventToProviders routes user-spell casts through provider OnTrigger — v0.2.4 Phase 17 (PROV-03)
- TrinketProvider + PotProvider (separate mixins per D-05); static data relocated to Providers.lua with ns.* exports preserved; BuffEngine.OnSpellCastSucceeded reduced to single dispatcher call (zero if/elseif branches); cast-triggered procs carry castSpellID for aura cancellation; Display.lua metaSlot dual-index replaced with timer.key lookup — v0.2.4 Phase 18 (PROV-02, LIFE-01)
- LustProvider (4th and final provider registered at position 3); lust data colocated (SATED_DEBUFF_TO_LUST, SHARED_LUST_BUFFS new export, CLASS_LUST_SPELL, GetHunterLustSpell) with ns.* exports; BuffEngine.OnUnitAura rewritten dispatch-first preserving LUST-01 by architecture (dispatcher is dumb and uniform — providers self-govern secret/preview safety); no-restart guard provider-internal; ScanActiveTimersForCancellation reads ns.SHARED_LUST_BUFFS; flag renamed secretGateLogged / ClearSecretGateLog for clarity — v0.2.4 Phase 19 (PROV-01, LIFE-02)
- GetDisplayInfo unified provider contract (collapsed GetPreviewInfo + GetAtRestInfo); ns:GetDisplayInfoForKey dispatch helper via local keyToProvider table; PROV-F3 pulled in — TrinketProvider/PotProvider own minimal atRest cache (spellID + duration; icon/label derived via GetSpellIcon + C_Spell.GetSpellInfo) and RefreshAtRest with combat gate; ns:RefreshMetaIcons reduced to thin wrapper iterating ns.providers; BuffEngine shims (GetAtRestMetaIcon, GetAtRestMetaInfo, ResolveSuggestedSpellID) delegate through ns:GetDisplayInfoForKey — v0.2.4 Phase 20 (PROV-04, PROV-F3 absorbed)
- Additive-preview architecture: separate ns.previewTimers table; StartAllPreviewTimers skips running slots and uses ns:GetDisplayInfoForKey as sole data source; ClearAllTimers wipes only previews (no snapshot/restore); ns:GetActiveTimers merges both tables with real-priority override; ns.previewActive flag and OnUnitAura guard deleted; fixes trinket/pot 0-second preview bug AND mid-CDM real cast loss in one pass — v0.2.4 Phase 21 (LIFE-03)
- Display unification + proc shape cleanup: 9-field normalized proc shape (dropped icon/source/castSpellID/lustBuffID/string-coexistence); proc.spellID always numeric drives icon + tooltip + cancellation; unified ScanActiveTimersForCancellation via proc.aliveBuffs list (single-loop strategy, no source branching); ns:ShowBuffTooltip shared handler between Display bar/icon OnEnter; Display derives icon per-widget via cachedSpellID/cachedIcon cache (providers stay UI-agnostic); SHARED_LUST_BUFFS demoted to Providers.lua local; GetSuggestedAtRestIcon + metaIconsDirty flag fully deleted — v0.2.4 Phase 22 (DISP-01, DISP-03)
- Orphan removal and release prep: three backwards-compat shims (GetAtRestMetaIcon, GetAtRestMetaInfo, ResolveSuggestedSpellID), ns.TRINKET_FALLBACK_ORDER / ns.POT_FALLBACK_ORDER namespace exports, and stale phase-lifecycle comments all deleted (grep-gated sweep); ns:RefreshMetaIcons renamed ns:RefreshProvidersAtRest to match post-refactor architecture; pots_info.csv and trinket_info.csv source files removed; hot-path audit confirmed no allocation regressions on Display render, OnUnitAura dispatch, or ScanActiveTimersForCancellation; v0.2.4 CHANGELOG entry added; stylua-clean — v0.2.4 Phase 24 (DISP-04)
- 12.1 compatibility: interface bump to 120100; survives the fully-secret `UNIT_AURA` payload; lust/heroism tracking keeps working in combat; an already-running lust shows correct remaining time instead of restarting at 40s; a lingering Sated debuff can no longer start a phantom timer; cancellation no longer acts on an unreadable aura — v0.2.5 (shipped outside GSD)
- CDM tab placement fix: TBT tab anchors under whichever Blizzard tab is bottom-most (so a future patch's tab pushes ours down instead of covering it); Group Buffs tab no longer stays highlighted while the TBT panel is open — v0.2.6 (shipped outside GSD)
- Split flavor TOCs (`TerribleBuffTracker_Mainline.toc` at 120100, `TerribleBuffTracker_Camelot.toc` at 16001) sharing one identical file list, with `scripts/check-toc.ps1` as a pre-tag drift guard; verified in-game on both flavours 2026-09-18 — Forever on build `1.60.1.69913`, and retail from `_Mainline.toc` once the stale unsuffixed TOC was deleted from the deployed folder (`TOC-01`/`VER-01` closed) — v0.3 Phase 25
- Argument-free multi-client `install.bat` deploying the shared file set and both TOCs to every client folder present, skipping absent ones, failing when none found — v0.3 Phase 26
- Provider at-rest defensive fix: Trinket and Pot tiles never present an unresolved hardcoded fallback as real; a shared neutral placeholder with `duration = 0` keeps both tiles draggable rather than returning nil (`nil` would throw at `BuffEngine.lua:283`, which computes `now + info.duration`); confirmed on both flavours — Forever showed the question-mark placeholder, retail kept all three tiles present and draggable — v0.3 Phase 27
- TOOL-01 spell and aura ID tooltip: one shared implementation behind a capability existence check on `TooltipDataProcessor.AddTooltipPostCall`, no flavor branch; what unblocked Forever cast-detection testing at all — v0.3 Phase 27.1
- META-01 data-driven meta-tile hide via per-provider `HasResolvableCatalog` and the memoised `ns:IsSuggestedKeyResolvable`, plus the PAR-02 resolve-before-`SetSpellByID` guard; verified in both directions — Forever hides all three tiles as designed, retail keeps all three present and draggable — v0.3 Phase 27.1
- Forever in-game verification pass on build `1.60.1.69913`, interface `16001`, 2026-09-18: `UNIT_SPELLCAST_SUCCEEDED` delivers a usable spellID, CDM attaches, the tab injects, bars and icons render on CDM's atlases, Edit Mode works end-to-end, combat produces no uncaught aura-read error; zero failures, two Forever-only defects found and fixed (`9fde1eb`, `9e32f92`). **Correction:** the pass originally recorded SavedVariables as persisting, on the basis of a `/reload` test. That test could not have failed — `/reload` keeps the data in memory and never exercises the load path. Cross-session persistence is broken on this beta; see Context — v0.3 Phase 28
- Packaging split into two flavor-pure configs: `.pkgmeta` replaced by `.pkgmeta-mainline` / `.pkgmeta-camelot` (identical shared config, each cross-ignoring the other flavor's TOC); `release.yml` gained a serialised two-job matrix (`max-parallel: 1`) passing `-m .pkgmeta-<flavor>` and a `{game-type}`-templated `-n`, with `RELEASE_NOTES.md` regenerated per job; `CHANGELOG.md`'s v0.3.0 entry names the tested beta build and interface. Guard-verified via `check-toc.ps1` assertion 3 and reviewed statically — configured and guard-verified, **not yet exercised by a real tag push** (`DIST-03`…`DIST-07` remain the milestone's one open gap, deferred to the first release by user decision) — v0.3 Phase 29
- One naming scheme for every tracker kind in code and saved data (`userBuff`, `userCd`, `metaSkill`, `metaSkillCd`, `metaItem`, `userItem` reserved), a v0.4.1 database migrated by schema v8 with nothing lost across a real logout/login — v0.5.0 Phase 53 (NAME-01/02)
- Every user tracker editable after creation, spell ID included, from one shared `TRACKER_FIELDS` definition driving both the add and the edit dialog; ID changes keep the tracker's place; duplicates rejected per kind — v0.5.0 Phase 54 (EDIT-01..04)
- Live ID preview (50px CDM-styled portrait, game tooltip on hover), a suggested cooldown from the game (and a live-aura duration for buffs), the aura secrecy level on TBT tooltips and the TOOL-01 line, and a "secret?" badge — v0.5.0 Phases 55-56 (ADD-04..06, SECR-01..03)
- General/Advanced settings with no saved mode flag (schema v9), on Blizzard's panel frame with CDM-style icon side tabs: a separate aura ID, the aura-loss opt-out, cross-spell "ends/resets when you cast" rules that work in combat, and an unreadable aura never treated as absent — v0.5.0 Phases 56-57.1 (ADD-07, DTRK-01/02/04/05/06; DTRK-03 superseded by REM)
- Buff Reminders: a third TBT tab and container; a reminder is a buff tracker shown while its buff is missing, with its state held while unreadable and its timer synced to a readable expiry; "show when absent" buffs migrated by schema v10 — v0.5.0 Phase 57.2 (REM-01..04)
- One load rule, When known / Always / Never, on every tracker; unloaded trackers are never processed or drawn and show greyed; the racial race gate is gone — v0.5.0 Phase 57.3 (LOAD-01..04)
- Forever class-buff meta reminders from Suggested, every known rank counting; "Also satisfied by" alternatives for reminders (schema v11), the paladin blessings satisfying each other — v0.5.0 Phases 57.4-57.5 (MREM-01..03, RALT-01..03)
- Selecting a TBT container in Edit Mode calls no Blizzard Edit Mode method; a merged charge spell shows its buff time and charge count together — v0.5.1 Phase 61 (EDM-08, STEAL-09)
- TBT's own faction-themed tab and side-tab icons from `Media/Textures` (BLP built from `Media/Source` PNGs by `scripts/png2blp.js`), deployed by install and shipped by the packager — v0.5.1 Phases 62-63 (TAB-08..10, INST-10, DIST-13)
- Clickable reminders: out of combat, left-clicking a shown reminder casts its cast spell through a secure overlay on UIParent, per-container "Click to Cast", an editable Cast spell ID (empty = no click); reminders show in the last 10% (min 1s) of their buff with its real remaining time — v0.5.1 Phase 63 (CLICK-01..06, REM-05)
- Retail class-buff reminder suggestions for every class, rows tagged per client, ally buffs cast on the target — v0.5.1 Phase 64 (MREM-04/05)
- Racials removed from TBT on every client — catalogue, provider, tracker kinds, Suggested tiles and stack display gone; saved racial trackers (v0.4.x racial cooldown tiles included) dropped silently by schema v12, proven by `migrate-dryrun.js` — v0.5.2 Phase 67 (RACE-11, RACE-12, MIG-03)
- Merge Mode moves Blizzard's own CDM item frames onto TBT's cells, styled with plain C setters only plus one `Layout` post-hook per viewer; TBT's container settings drive them, re-placed only when a slot, size or viewer layout changes, handed back on Merge Mode off without `/reload` — v0.5.2 Phase 68 (STEAL-10..12, STEAL-16..18)
- CDM settings-window reorders reach TBT's preview at once, Edit Mode shows a placeholder for a merged entry Blizzard is not drawing, and a hidden TBT container hides its moved frames — v0.5.2 Phase 69 (STEAL-13..15)
- The Merge Mode redraw path and `/tbt reanchor` deleted; Merge Mode reads no auras; 999.21-999.25 closed on the new path, with a whole-path review that nothing paints one thing over every cell — v0.5.2 Phase 70 (STEAL-19..23)
- No cooldown icon stays grey through the GCD on either client (999.5 closed) — v0.5.2 Phase 72 (VER-12)
- `install.ps1` deploys to Forever's own `_forever_` folder (product `wowf`) instead of `_classic_beta_` — v0.5.3 Phase 73 (INST-11)
- Optional buff on any user cooldown tracker: an Advanced-tab "Track buff duration" checkbox (off by default), Aura ID (pre-filled with the spell ID) and a typed Duration, with no schema bump. The cast starts the buff alongside the cooldown; it ends early only on a readable aura loss, a reset-on-cast or an edit — v0.5.3 Phase 74 (BUFFCD-01..04, BUFFCD-08)
- The CDM's yellow aura look on a cooldown icon while its buff runs (the fill clears in full colour, no edge); the grey cooldown returns at once when the buff ends; charge and item counts kept; buff-only and meta icons unchanged — v0.5.3 Phase 75 (BUFFDISP-01..05)
- Bag items moved out of Suggested are editable: only the buff fields can be changed, the item's other fields show greyed; using the item starts its buff — v0.5.3 Phase 76 (BUFFCD-05..07)
- A cooldown's buff already up is picked up at login, reload, add and edit, and its timer follows the aura's real expiry (stacking, extensions) through `ns:RefreshAuraStates`; the typed Duration is never rewritten — v0.5.3 Phase 78 gap fix
- Buff timer icons count down in the aura format (`SetUseAuraDisplayTime(true)`), as the CDM's buff icons do; real cooldowns keep the cooldown format — v0.5.4 Phase 79 (BUFFTIME-01..03). **v0.5.4 named the wrong cause** for the "2h for 1h" bug; the real one was fixed in v0.5.5 (next line)
- A buff applied before the client launched (a flask still up at a fresh login) shows its real time: the timer branch draws its sweep with `SetCooldownFromExpirationTime`, because the start time (`expiresAt - duration`) is negative while `GetTime()` is small, and `SetCooldown` wraps a negative start to ~2^32 ms ahead — v0.5.5 (`6f976e8`, outside GSD)

- More Forever class-buff reminders with exclusive groups (mage, warlock and shaman armors/shields, priest buffs, any paladin aura, any hunter aspect, Amplify/Dampen Magic, Demonic Sacrifice); group buffs and other players' ranks satisfy the single-target reminder; Salvation and Light retired — v0.5.6 Phases 80-82 (RALT-04..07, MREM-06..16, MREM-18)
- The familiar reminder's click uses the best usable scroll in the bags — v0.5.6 Phase 81 (CLICK-07), verified in game
- `docs/REMINDERS.md`, kept in step with `Providers.lua` by `scripts/reminders-doc-check.js` — v0.5.6 Phase 83 (DOC-06, DOC-07)
- Forever Well-Rested reminder: offered while the Cozy Sleeping Bag is in the bags (`offerItem`), loaded on every Forever character once placed, a click uses the bag and does nothing without it — v0.5.7 Phase 86 (SBAG-01..04), verified in game
- One reminder per paladin aura on Forever (six) and retail (three), each client one group, no shared IDs — v0.5.7 Phase 87 (PAURA-01..04, DOC-08)
- One reminder per Forever hunter aspect, any aspect at any rank hides all — v0.5.7 Phase 87.1 (HASP-01, HASP-02)
- Forever Headmaster's Charge reminder: offered while the staff is equipped (`offerSlot`), loaded on every Forever character once placed, a click uses slot 16 only while the staff is there — v0.5.8 Phase 90 (HCHG-01..04, DOC-09), verified in game; since v0.6.0 loaded only while the staff is equipped
- Overlays tab: CDM-driven screen overlays on both clients, with art, colour, size, position, rotation, a duration drain, a preview and an optional hide-the-buff (Merge Mode); unknown overlays (CDM `isKnown`, or another class's proc row) never drawn — v0.6.0 Phases 94-95, 102 (PROC-01..07, PROC-10, PROC-11), verified in game on Forever and retail
- Forever Suggested class procs with SpellActivationOverlay art; Fingers of Frost's second side shows only at two charges — v0.6.0 Phase 96, 102 (PROC-08, PROC-09); mage and druid verified, six classes untested
- Forever stack numbers in Merge Mode, non-stacking auras learned out of combat and hidden — v0.6.0 Phase 97, 102 (STACK-01..03), verified in game
- Forever potion-family trackers (Health, Mana, Rejuvenation, Discolored, Healthstone, Mana Gem): best usable rank, count, shared cooldown — v0.6.0 Phase 98, 102 (FPOT-01..04), verified in game
- Per-reminder lead time; Suggested hides class-buff reminders already tracked — v0.6.0 Phase 99 (LEAD-01..03, SUG-03), shipped untested in game
- Meta tracker identity: user-drawn banners on meta tiles (meta and item variants), `TBT Meta Tracker:` tooltips — v0.6.0 Phase 100, 103 (MTRK-01, MTRK-02, ART-01), verified in game

### Active

No milestone in progress. Every milestone's requirements are archived under
`.planning/milestones/` (v0.6.0 is the latest).

Still open in the backlog (999.30-999.34 shipped in v0.6.0):

- **999.11, 999.15, 999.16** — see the ROADMAP Backlog.
- **999.19** — stack count on custom trackers' buff icons, Forever only (61-HUMAN-UAT #2 waits on it).
- **999.27** — custom cooldown trackers keep a stale charge count after a spec change.
- **999.28** — one aura pass for buffs, reminders and cooldown buffs, with a buff option (on for new
  buffs, off for existing ones and debuffs) to take presence and duration from the game.
- **999.35** — README update (and screenshots) for the v0.6.0 features, deferred at its Release Review.

999.29 (weapon enchant reminders) was closed as fixed on 2026-11-30.

## Current State

**Last shipped:** v0.3.0 WoW Forever compatibility (tagged 2026-09-19) — interface 120100 (Midnight retail) + 16001 (Forever beta). First release to ship two flavours.

**Planning drift note:** v0.2.5 (12.1 compatibility) and v0.2.6 (CDM tab placement) were both developed, tagged and released outside the GSD workflow, so they have no phase artifacts under `.planning/phases/`. They are recorded in `CHANGELOG.md`, `MILESTONES.md` and the Validated list above; that is the whole of their planning record — no phases are reconstructed retroactively. **v0.5.5 is the same** (2026-10-27): one commit, `6f976e8`, on `topic/dev`, fast-forwarded to `main` by the user. It has no milestone, phase, requirements or audit. Its record is `MILESTONES.md`, the Validated list above and `CHANGELOG.md`.

**v0.5.5 Fresh-login buff time fix (outside GSD, 2026-10-27)** — a buff already up at a fresh login (a flask with 40m left) showed its whole duration ("1h", or "2h" when stacked) until renewed, and following the aura through an engineering extension did not help. Found with a state dump that ran automatically 5s after login: the timer was right (2041s left), but the icon's countdown frame held a start 4,293,145s ahead. `GetTime()` counts from the client's launch, so a buff applied before it has a negative start once synced to the aura, and `SetCooldown` stores the start as unsigned milliseconds (a wrap to ~49.7 days). A `/reload` keeps `GetTime()` counting, which is why only a fresh login showed it. This was also the real cause of v0.5.4's "2h"; v0.5.4's rounding explanation was wrong. Fix: `SetTimerSweep` in `Display.lua` uses `SetCooldownFromExpirationTime`, with a clamp-at-zero fallback where the method is missing.

**v0.6.0 Proc Overlay and Meta Tracker improvements shipped 2026-12-01** — 10 phases (94-103), 21 plans, 28/28 requirements. Overlays, stacks, potion families, banners and tooltips verified in game by the user (overlays on retail too, in raids); reminder lead time and six classes' procs ship untested by user decision. CHANGELOG reviewed by the user; README deferred to 999.35. Squash-merged to `main`; tagged and pushed with `release.bat 0.6.0` at the user's request. See [`milestones/v0.6.0-ROADMAP.md`](milestones/v0.6.0-ROADMAP.md).

**Earlier —** **v0.5.8 Headmaster's Charge reminder shipped 2026-11-26** — 4 phases (90-93), 1 plan, 8/8 requirements, verified in game on Forever. The first Release Review: CHANGELOG drafted and reviewed by the user on the branch. Squash-merged to `main`; tagged and pushed with `release.bat 0.5.8` at the user's request. See [`milestones/v0.5.8-ROADMAP.md`](milestones/v0.5.8-ROADMAP.md).

**Earlier —** **v0.5.7 Sleeping bag and some more shipped 2026-11-10** — 5 phases (86, 87, 87.1, 88, 89), 4 plans, 13/13 requirements. The sleeping bag reminder verified in game on Forever; the paladin aura and hunter aspect rows ship on community feedback. Squash-merged to `main`; CHANGELOG, release and tag by the user. See [`milestones/v0.5.7-ROADMAP.md`](milestones/v0.5.7-ROADMAP.md).

**Earlier —** **v0.5.6 More Forever Reminders shipped 2026-11-09** — 6 phases (80-85), 5 plans, 21/21 requirements (MREM-17 dropped). Mage armors and the familiar click verified in game on Forever; the other new rows ship on community feedback. Squash-merged to `main`; CHANGELOG, release and tag by the user. See [`milestones/v0.5.6-ROADMAP.md`](milestones/v0.5.6-ROADMAP.md).

**Earlier —** **v0.5.4 Buff countdown display fix shipped 2026-10-24** — 1 phase (79), 1 plan, 4/4 requirements, verified in game on Midnight retail; squash-merged to `main`, CHANGELOG and tag by the user. See [`milestones/v0.5.4-ROADMAP.md`](milestones/v0.5.4-ROADMAP.md).

**Earlier —** **v0.5.3 Display buff duration alongside cooldowns shipped 2026-10-23** — 6 phases (73-78), 8 plans, 15/15 requirements, verified in game on Midnight retail (Forever not tested, servers down); the user squash-merges to `main`, writes the CHANGELOG entry and tags the release. See [`milestones/v0.5.3-ROADMAP.md`](milestones/v0.5.3-ROADMAP.md).

**Earlier —** v0.5.2 Improved Merge Mode and small fixes shipped 2026-10-10 — 6 phases (67-72), 17 plans, 18/18 requirements, verified in game on both flavours including retail raid and M+; the user squash-merges to `main`, writes the CHANGELOG entry and tags the release. See [`milestones/v0.5.2-ROADMAP.md`](milestones/v0.5.2-ROADMAP.md).

**Earlier —** v0.5.1 Clickable Reminders and new icons shipped 2026-10-01 — 6 phases (61-66), 12 plans, 16/16 requirements, verified in game on both flavours including retail M+, squash-merged to `main`. See [`milestones/v0.5.1-ROADMAP.md`](milestones/v0.5.1-ROADMAP.md).
**Earlier —** v0.5.0 Elaborate tracking shipped 2026-09-29 — 13 phases (53-60, including 57.1-57.5 inserted), 42 plans, 33/33 requirements, verified in game on both flavours including retail M+, squash-merged to `main` and tagged `v0.5.0`. See [`milestones/v0.5.0-ROADMAP.md`](milestones/v0.5.0-ROADMAP.md).
**Earlier —** v0.4.1 Generic Item Tracking and Forever Racials shipped 2026-09-26 — 8 phases (46-52), 18 plans, 22/22 requirements, verified in game on both flavours, squash-merged to `main` and tagged `v0.4.1`. See [`milestones/v0.4.1-ROADMAP.md`](milestones/v0.4.1-ROADMAP.md).

**Earlier —** v0.4.0 Cooldown Tracking and Full CDM View is **archived** (2026-09-23) — 15 phases (31-45), 34 plans, 58/58 requirements, see [`milestones/v0.4.0-ROADMAP.md`](milestones/v0.4.0-ROADMAP.md). It is **not yet released**: squash-merge the milestone branch to `main`, then run `scripts/release.bat 0.4.0` from `main`, which creates the `v0.4.0` tag itself and pushes. Phase numbering never restarts, so the next milestone starts after Phase 45.

**Phase 45 closed the documentation (2026-09-23):** `README.md` rewritten for what v0.4.0 actually ships, and the v0.4.0 `CHANGELOG.md` entry appended above v0.3.0 with a byte-level append-only proof. Both are drafts for the user to rewrite in their own voice; `README.md` is also the single source pasted by hand into CurseForge and Wago, so no separate store-description file exists by decision (D-08). All 58 v0.4.0 requirements are closed, including `DIST-09`…`DIST-12`, which superseded v0.3.0's deferred `DIST-03`…`DIST-07` when packaging collapsed to a single TOC and a single zip. What remains unproven is not a requirement but an observation: no real tag push has happened yet, so the published zip's name and its `## Version:` substitution are still only verified locally.

**Open backlog:** Phase 999.1 (Edit Mode container selects on click-release instead of click-down) — captured during v0.2.4 verification, still awaiting promotion.

**v0.3.0 shipped 2026-09-19.** Functional on WoW Forever as of build `1.60.1.69913` and regression-free
on Midnight retail, both verified in-game 2026-09-18. The two retail items that were provisional at
Phase 30 are now closed: the retail pass was re-run after deleting the stale unsuffixed
`TerribleBuffTracker.toc` from the deployed folder (so the load is genuinely from `_Mainline.toc`), and
META-01's retail behaviour was confirmed — all three meta tiles present and draggable. **One requirement
group remains open by decision:** `DIST-03`…`DIST-07`, the observable half of two-flavour packaging,
which cannot be checked without a real tag push.

**Known issue shipped with v0.3.0:** settings do not persist between sessions on the Forever beta. A
client-side bug — see Context.

### Out of Scope

- Updating timer durations from aura data for buff trackers — future enhancement (backlog 999.28).
  Reminders (v0.5.0) and cooldown buffs (v0.5.3) already follow a readable aura's expiry
- Aura-based buff auto-discovery — only checks already-tracked buffs
- Preview preserving per-buff state on CDM open/close — works at timer level but could be more granular

## Context

- WoW Midnight (Interface 120000+), COMBAT_LOG_EVENT_UNFILTERED disabled
- **Forever ships no retail spell data (found 2026-09-18, `FOREVER-TEST-PASS.md`):** the lust Suggested tile rendered the `134400` question-mark icon, which only occurs when `C_Spell.GetSpellInfo(2825)` returns nil. That nil is the exact discriminator META-01's data-driven hide relies on — the mechanism needs no flavor check, and a client that later ships those spells shows the tiles again with no code change.
- **`GetScaledCursorPositionForFrame` is absent from Forever's engine (found 2026-09-18, `FOREVER-TEST-PASS.md`):** `CDMTab.lua`'s ghost-frame `OnUpdate` called it every frame of every drag — 53 errors in one session. Fixed in `9e32f92` by reusing the `GetCursorPosition()`/`GetScale()` idiom the file's three other cursor sites already used, removing the engine dependency instead of shimming it. The defect was pre-existing since v0.2.0, not a v0.3 regression — the lesson generalises: an engine-side global present on Midnight is not guaranteed on Forever.
- **SavedVariables do NOT persist across sessions on the Forever beta (corrected 2026-09-19):** an earlier note here claimed they did, on build `1.60.1.69913`, because Edit Mode container positions survived `/reload`. **That test was invalid** — `/reload` keeps the data in memory and never exercises the load path, so it could not have failed. Logout and log back in and every value is a hardcoded default; the saved file is written correctly on logout and is byte-identical to its `.bak`, so the client writes but never reads. Other addons are affected identically, which is what first surfaced it. The third-party report filed against build `69893` was right. **TBT is not at fault and there is nothing to adapt to:** `Blizzard_ClientSavedVariables` is present on both flavours and no new TOC directive governs addon storage. Documented as a known issue in `CHANGELOG.md` and `README.md`; retail is unaffected. **Superseded 2026-09-28:** the user reports SavedVariables have been persisting on Forever for a while now — Blizzard fixed it platform-side. Persistence can be tested on either client again; `README.md` no longer carries the known issue; `CHANGELOG.md` keeps it only under the v0.3.0 release notes, where it was accurate at the time.
- CDM is Blizzard's Cooldown Manager — addon must integrate with its settings UI
- Blizzard UI source available at `C:\Users\jonat\Repositories\wow-ui-source`
- CDM templates: `Interface/AddOns/Blizzard_CooldownViewer/CooldownViewer.xml` and `.lua`
- Edit Mode: `Interface/AddOns/Blizzard_EditMode/Shared/EditModeSystemTemplates.lua`
- Layout: `Interface/AddOns/Blizzard_SharedXML/LayoutFrame.lua` and `GridLayoutUtil.lua`
- Current display anchors bars/icons to CDM containers; Edit Mode will decouple this
- **WoW Forever** is Blizzard's third game pillar (Classic-inspired with its own quirks) alongside Retail (Midnight) and Classic; it follows a Midnight-style API, so cross-flavor code should stay shared
- Forever beta ships under product `wow_classic_beta` → installs to `World of Warcraft\_classic_beta_`; build `1.60.1.69893+` → Interface **16001**
- Forever's game-type token is `camelot` (Blizzard TOCs declare `## AllowLoadGameType: standard, camelot`); BigWigs packager's flavor TOC suffix is `_Camelot`, and it maps interface prefix `16???` → game type `forever`
- Forever ships `Blizzard_CooldownViewer` (including `GroupBuffFilter.lua`), `Blizzard_EditMode`, and the secret-value API docs — TBT's hard dependencies are all present
- Forever API/style mirrors: `BigWigsMods/WoWUI` branch `forever-beta` (primary) and `Gethe/wow-ui-source` branch `forever`

## Constraints

- **API**: No COMBAT_LOG_EVENT_UNFILTERED — must use UNIT_SPELLCAST_SUCCEEDED
- **UI Framework**: Must use WoW's native frame/widget system (no external libs)
- **CDM Dependency**: Tab must integrate with existing CDM settings window, not replace it
- **Compatibility**: Interface 120100 (Midnight retail) **and** 16001 (Forever beta). **Changing in v0.4.0:** from one shared source set selected by two flavour-suffixed TOCs, to a **single `TerribleBuffTracker_Mainline.toc` declaring all interface versions**, shipped as **one zip**. `scripts/check-toc.ps1`, `.pkgmeta-mainline`, `.pkgmeta-camelot` and the two-job CI matrix are all retired by that migration
- **Migration**: Must not break existing TerribleBuffTrackerDB data
- **Cross-flavor**: one shared Lua/XML file set must load on both Interface 120100 (Midnight) and 16001 (Forever) — no flavor-forked *source files*. **Narrowed in v0.4.0:** the blanket ban on runtime flavour *detection* no longer holds. The "cover all ranks" checkbox is present on Forever and absent on retail by an explicit version check, by user decision 2026-09-20. Everywhere else the data-absence / capability-check pattern is still the default, and no second copy of a source file may exist
- **Forever fixes stay narrow**: Forever-specific breakage is fixed solely with narrow defensive reads — no `WOW_PROJECT_ID` branch, no flavor-forked code path. That half of the original parity-only constraint still holds and is still binding. The parity-only *scope* was widened on 2026-09-18 with explicit user approval to admit two capabilities beyond parity: TOOL-01 (spell and aura ID tooltip) and META-01 (data-driven meta-tile hide)

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Integrate as CDM tab rather than standalone window | Matches Blizzard UI patterns, reduces addon footprint | ✓ Good — shipped v0.2.0 |
| Two independent Edit Mode elements (bars + buffs) | Users may want bars and buff icons in different positions | ✓ Good — shipped v0.2.0 |
| Copy CDM settings once on fresh install | Sensible defaults without ongoing coupling | ✓ Good — shipped v0.2.0 |
| New buffs land in Not Displayed | User explicitly chooses where to show, avoids clutter | ✓ Good — shipped v0.2.0 |
| Stateless providers; BuffEngine owns all lifecycle (Option A) | Keeps providers testable and side-effect-free; single place to reason about proc expiry and reproc | ✓ Good — shipped v0.2.4 |
| Plain-table ActiveProc (no metatable) | Avoids per-instance metatable GC overhead in hot paths | ✓ Good — shipped v0.2.4 |
| Dispatcher-first event flow; providers self-govern secret/preview safety | LUST-01 ordering preserved by architecture instead of by an explicit branch in BuffEngine | ✓ Good — shipped v0.2.4 |
| Additive preview with separate `ns.previewTimers` | Eliminates snapshot/restore and the mid-CDM real-cast-loss bug as an architectural side-effect | ✓ Good — shipped v0.2.4 |
| Key-driven display reads (`proc.key`, not `proc.spellID`) | `.key` is stable across meta-buff slot contents; `.spellID` is a derived numeric. Phase 22 regression proved this is load-bearing | ✓ Good — codified in v0.2.4 after `df48029` regression fix |
| No refactors during cleanup phases | Keeps release-prep phases narrow and predictable; prevents last-mile scope creep. Protects code that **predates the milestone**; `CLAUDE.md`'s GSD Workflow cleanup mandate separately covers duplication the milestone itself introduces — complementary, not contradictory (settled 2026-09-18) | ✓ Good — Phase 16 + Phase 24 honored this. Phase 30 is where the two rules first collided (real v0.3-introduced duplication in `install.bat` / `.pkgmeta-*`); the reading above was settled by user decision on 2026-09-18 |
| Split flavor TOCs (`_Mainline` + `_Camelot`) over a single multi-interface TOC | Client selects the right TOC per flavor with no reliance on comma-form parsing; CurseForge/Wago receive correctly-tagged per-flavor uploads | ✓ Good — shipped v0.3.0. **Superseded 2026-09-20** by the single-TOC decision below |
| `install.bat` installs to every client present, no arguments | Simplest possible change; `./scripts/install.bat` keeps working unchanged in the existing workflow | ✓ Good — shipped v0.3.0; deployed every Forever test build during the milestone |
| v0.3 is metadata + tooling only — no Forever features | Establishes a verified cross-flavor baseline before any Forever-specific capability work | **Superseded 2026-09-18** — widened with explicit user approval to admit TOOL-01 and META-01: TOOL-01 was a hard prerequisite for testing cast detection on Forever at all (no other way to discover Forever spell IDs on that client), and META-01 removed three tiles that could never carry a value there |
| Widen v0.3 scope to admit TOOL-01 + META-01 | The alternative was an untestable milestone: no way to discover a working Forever spell ID without a diagnostic tooltip, and three tiles permanently showing a wrong retail value with no data-driven hide | ✓ Good — approved 2026-09-18, both shipped Phase 27.1 |
| Migrate to a single TOC, one zip for everything (v0.4.0) | The WoWUI community FAQ states Forever is classed as `mainline` intentionally, so `_Mainline.toc` loads there too — which made the two-TOC split rest on a contradicted assumption and put two loadable TOCs in every dev Forever folder. One TOC deletes the bug class. One zip is what a single TOC naturally implies | Decided 2026-09-20 by the user, reversing the locked two-flavour-zip decision. **Blocking gate:** `_Mainline.toc` loading on Forever is unverified. Confirm it in-game with `_Camelot.toc` still in place as rollback before deleting anything |
| Four base containers mirroring Blizzard's CDM, names pinned and undeletable | Preserves the grouping the player already configured in the CDM, and gives stolen items an unambiguous destination. Two containers could not express four categories | Decided 2026-09-20. Existing `TBTBarContainer` → Tracked Bars, `TBTBuffContainer` → Tracked Buffs; the two cooldown containers start at defaults |
| Steal mode is all-or-nothing across all four CDM categories | A per-category toggle multiplies the states TBT has to render and reason about for no clear user gain in the first cut | Decided 2026-09-20. Optional feature, off by default; when on, **all** Blizzard CDM containers are hidden |
| TBT keeps its own containers; never inject into Blizzard's | Measured 2026-09-20: five injection variants, including one using zero Blizzard Lua, all tainted the CDM until `/reload`. Calling any Blizzard CDM mixin method leaves the frame tainted afterwards, and taint is sticky across combats | Locked. See `.planning/research/TEST-PLAN-CDM-INJECTION-AND-COOLDOWNS.md`. Narrowed, not reversed, by the decision below: joining Blizzard's container stays forbidden |
| Merge Mode moves Blizzard's own CDM frames onto TBT's cells instead of redrawing them (v0.5.2) | The redraw path needed aura reads, engine aura overlays, bar relays and pandemic/dispel/charge reads, each a workaround for secret values and the source of 999.21-999.24. Moving the frames — `SetPoint`/`SetScale` only, never `SetParent`, one `Layout` post-hook per viewer — passed a retail raid boss with no taint and looks exactly like the CDM | Decided 2026-10-10 by the user after the POC (`.planning/research/MERGE-REANCHOR-POC.md`). The old path is deleted, not kept as a fallback. ✓ Good — shipped v0.5.2 (Phases 68-70), widened to every plain C setter the container settings need, no taint through a retail raid and M+ |
| Remove the racial feature entirely (v0.5.2) | Forever's recent release supports racials natively and TBT never built retail racials (`RACE-06`), so the feature no longer earns its code. Saved racial trackers are migrated away rather than left orphaned | Decided 2026-10-10 by the user. Supersedes the racial rows above; closes 999.8, 999.10 and `RACE-06`. ✓ Shipped v0.5.2 (Phase 67, schema v12) |
| "Cover all ranks" shown by flavour version, not by data | User decision 2026-09-20, taken after being offered the data-driven alternative (show the checkbox only when the spell resolves to a multi-rank family, which would need no flavour check). The user wants the control unconditionally present on Forever and unconditionally absent on retail — not appearing dynamically, not disabled-but-visible | Narrows the v0.3 no-flavour-branch constraint. This is the one sanctioned runtime flavour check; it does not license a second one |
| Racial meta-tracker ships with Eureka! only | Every racial is an individually-specified special case and the user supplies each spec. Shipping one proven case now keeps v0.4.0 from blocking on a full catalog | Decided 2026-09-20. All other racials appear marked *not yet supported* with an explanatory tooltip; the next minor milestone completes the catalog. Widened 2026-09-23: troll (Berserking) and orc (Blood Fury + a second racial) shipped as well, verified on Forever; racial cooldown tiles added. The next minor milestone still completes the catalogue. |
| Built-in class-buff reminder rows are tagged per client (Forever, retail, or both) | Several retail spell IDs exist on Forever with another meaning (6673 Battle Shout rank 1, 465 Devotion Aura rank 1, 21562 Prayer of Fortitude), so "is the spell known" alone would offer retail rows on Forever. The tag reads the existing `ns.CLIENT_IS_FOREVER`, the one sanctioned interface-range comparison, so no second comparison is added | Decided 2026-09-30 by the user (Phase 64). Licenses reading that one answer per row; still no second flavour check anywhere |
| Clickable reminders through secure overlays on UIParent, never anchored to TBT's frames | A secure button inside TBT's display tree would taint it and could not move in combat. Overlays are placed from each icon's screen rect out of combat only, hidden in combat by a state driver, cast by spell name (highest known rank) with `useOnKeyDown = false` | ✓ Good — shipped v0.5.1 (Phase 63), tested through combat, Edit Mode, layout switches and M+ |
| Trinket and Pot meta-trackers stay as-is | TBT's version has custom durations and bar display, and META-01 already hides them on Forever. Whatever the CDM now does natively, the trackers keep a reason to exist | Decided 2026-09-20 — closes the product half of 999.2. Only the public copy changes |
| A cooldown's buff duration is typed, never looked up | The 2026-10-22 retail probe found no API that returns a buff's duration; description and tooltip text is English-only, holds several numbers and grammar escapes, and is often empty of any number. The user chose explicit config over a learn-from-aura scheme | Decided 2026-10-22 (v0.5.3 kickoff). Opt-in per tracker, off by default; aura ID pre-filled with the spell ID for spells, empty for items. ✓ Shipped v0.5.3 |
| A read never rewrites a value the user typed | Asked to "auto-correct" a buff whose live duration differed, a first build overwrote the saved Duration. A live aura can be longer than one use (two flasks stacked = 2h), and the setting is the user's | Decided 2026-10-22 by the user (Phase 78). Live data drives only the running timer (`SyncProcToAura`); `ns.db` is never written from an aura read |
| Group buffs satisfy their single-target class-buff reminder | Reverses the 2026-09-29 exclusion: a raid buff (Arcane Brilliance, Prayer of Fortitude, Gift of the Wild, a Greater Blessing) on the player means the single-target buff is not needed | Decided 2026-11-09 by the user (v0.5.6 kickoff). Through the existing alternatives lists; user input still never reaches a built-in's alternatives. ✓ Shipped v0.5.6 |
| Untested built-in reminder rows ship and are fixed on community feedback | The user can test only a mage on Forever; holding every other class's rows for in-game checks would block the release indefinitely | Decided 2026-11-09 by the user (Phase 85). Rows keep "(unverified in game)" in their `Providers.lua` comment; the public doc has no verified column |
| A reminder from an item is offered by item count, not by known spell, and loads on every character | Reminders are account-wide: a character without the Cozy Sleeping Bag still wants the Well-Rested reminder it placed elsewhere, and a click without the bag must do nothing | Decided 2026-11-10 by the user (v0.5.7 kickoff). `offerItem` on the row; the user's Never load setting still applies. ✓ Shipped v0.5.7, verified in game |
| Paladin auras and hunter aspects: one reminder each, grouped | The player picks which aura or aspect tiles to place; any one up means the class buff is handled, as with the blessings | Decided 2026-11-10 by the user (v0.5.7). Forever and retail aura rows never share an ID. ✓ Shipped v0.5.7 (untested in game) |
| Forms and stances are not reminders | Shadowform, like a druid form or a warrior stance, is toggled on purpose, so a "missing" icon is noise | Decided 2026-11-09 by the user (Phase 85); Shadowform dropped |
| A cooldown's buff has no "End when the aura is lost" opt-out | A buff that never lands readably (wrong Aura ID, ally-targeted) ending the timer is for the user to fix in the Aura ID box | Decided 2026-10-22 (Phase 74 review WR-02); also covers the read-sync shortening a timer (v0.5.3 audit warning 2). ✓ Shipped v0.5.3 |
| README and CHANGELOG drafted by agents in a closing Release Review phase, reviewed by the user as its last step | Mirrors TerribleGroupFinder's setup. Before this the user wrote each CHANGELOG entry on `main` after the squash-merge and the README was refreshed ad hoc; now both land in the milestone's squash commit, already reviewed. The user stays the owner: they rewrite either file as they see fit | Decided 2026-11-26 by the user. See Milestone Close-out. ✓ First run v0.5.8 |
| Secret values drive geometry, never comparisons | The overlay drain and Fingers of Frost's stack split pass the secret expiration or count straight to a StatusBar and clip art against its fill; no arithmetic or comparison on a secret | Decided 2026-12-01 (v0.6.0 Phase 102). ✓ Shipped v0.6.0, verified in combat on Forever |
| "Can't be known" is unknown | An overlay for another class's proc, a Mana Gem family on a non-mage and Headmaster's Charge without the staff equipped are unknown: never drawn, greyed or hidden per Show Unlearned | Decided 2026-12-01 by the user (v0.6.0 Phase 102); replaces HCHG-03's load-everywhere. ✓ Shipped v0.6.0 |
| Stack counts are learned, not known | No API says whether an aura stacks; a readable count out of combat is remembered per cooldownID (`auraStacks`), and a /reload in combat may show 0 until seen again | Decided 2026-12-01 by the user (v0.6.0 Phase 102). ✓ Shipped v0.6.0, verified in game |
| An equipped weapon's reminder is offered while equipped and its click uses the slot, never the item | `/use item:<id>` on an unequipped weapon equips it; `item = "16"` resolves to `UseInventoryItem(16)` (retail and Forever secure templates) | Decided 2026-11-26 by the user (v0.5.8 kickoff). `offerSlot` on the row; no overlay while the staff is elsewhere. ✓ Shipped v0.5.8, verified in game |

## Milestone Close-out

**Milestones are atomic.** What ships is the net difference from the previous release. A bug
that is introduced and fixed inside the same milestone never existed as far as anything outside
`.planning/` is concerned: it is not mentioned in `CHANGELOG.md`, `README.md`, `CLAUDE.md`, code
or doc comments, or the squash-merge commit message on `main`. Only internal planning files
(phase SUMMARY / REVIEW / UAT files, STATE.md) record it. A bug in an already *released* version
that the milestone fixes is changelog material as usual.

**Closing sequence.** The usual cleanup phase, then the human testing pass, then a **Release
Review** phase as the last phase of the roadmap. `/gsd-new-milestone` adds it, and
`/gsd-complete-milestone` does not start until it is complete. Its steps, in order:

1. **Strip in-milestone bugs.** Remove every mention of a bug introduced and fixed inside the
   milestone from code and doc comments, `README.md` and `CLAUDE.md`. No behaviour change. Run
   `stylua .`.
2. **README screenshots.** List any screenshot in `Assets/` whose screen the milestone changed,
   for the user to re-take. Agents never generate or edit images.
3. **README update.** Bring `README.md` in line with what the milestone ships: a new feature
   gets its line, a removed one loses it. Smallest edit that is true; keep the user's voice.
   `README.md` is also the text the user pastes into CurseForge and Wago.
4. **Changelog draft.** Add the new `## vX.Y.Z — <Milestone name>` section at the top of
   `CHANGELOG.md`, above the previous release, touching nothing below it. Write it from the
   milestone's net changes against the previous tag, folding in anything landed between
   milestones: an optional one-line summary, then `### New Features` / `### Improvements` /
   `### Removed` / `### Fixes`, player-facing, short, wrapped near 70 columns like the
   existing entries. Fixes lists only bugs that existed in a released version. The release
   workflow publishes the first `## ` section as the release notes, so this section is what
   players read.
5. **User review (the phase's UAT, last step).** The user reviews and, as they see fit, rewrites
   `README.md` and the drafted `CHANGELOG.md` section. Agents change these two files only as
   the user directs; every edit the user makes is authoritative and is never "restored". The
   user's confirmation closes the phase.

Then `/gsd-complete-milestone`: archive, and squash-merge the milestone branch to `main`
(the reviewed README and CHANGELOG ride in the squash commit). The user runs
`./scripts/release.bat X.Y.Z` from `main`, which tags and pushes.

During a milestone, agents do not add `CHANGELOG.md` entries; step 4 writes them once.

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd:transition`):
1. Requirements invalidated? Move to Out of Scope with reason
2. Requirements validated? Move to Validated with phase reference
3. New requirements emerged? Add to Active
4. Decisions to log? Add to Key Decisions
5. "What This Is" still accurate? Update if drifted

**After each milestone** (via `/gsd:complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-12-01 after the v0.6.0 Proc Overlay and Meta Tracker improvements milestone*
