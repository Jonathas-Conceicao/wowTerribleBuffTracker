# Project Retrospective

*A living document updated after each milestone. Lessons feed forward into future planning.*

## Milestone: v0.6.0 — Proc Overlay and Meta Tracker improvements

**Shipped:** 2026-12-01 (archived, squash-merged and released; CHANGELOG reviewed by the user on the branch, README deferred)
**Phases:** 10 (94-103) | **Plans:** 21 | **Commits:** 172 before the close | **Span:** 2 days

### What Was Built

- Proc overlays on both clients with Forever Suggested class procs, rotation, a liquid drain and
  Fingers of Frost's stack split; Forever stack numbers and six potion families; reminder lead
  time; meta tracker banners and tooltips.

### What Worked

- **StatusBar-driven clipping for secret values**: the drain and the stack gate never compare a
  secret, and both worked in combat on Forever first time once the geometry was right.
- **Live fixes during the testing pass**: the user tested, reported, and got a deploy within the
  same session, which settled most look-and-feel questions quickly.

### What Was Inefficient

- **New patterns where one existed**: overlays first got a red "unlearned" tint instead of the
  CDM's grey/hide look; the user had to call it out.
- **Patching around a filter** (a rune itemID allowlist) before finding the cause (Forever classes
  the runes as Trade Goods); reverted and fixed at the root after the user asked why.
- **The probe stayed installed** into the testing pass and cluttered the UI.
- **gsd-tools milestone complete** wrote junk accomplishments, a UTC date and dropped STATE notes;
  rebuilt by hand.

### Key Lessons

- Reuse the existing look and behaviour for a new surface before inventing one.
- When something is filtered out, find which filter and why before special-casing it.
- Uninstall the probe from every client once implementation starts.
- A pulse/scale animation on a parent does not move a child clip rect; hold the pulse while clipping.

## Milestone: v0.5.8 — Headmaster's Charge reminder

**Shipped:** 2026-11-26 (archived, squash-merged and released; CHANGELOG reviewed by the user on the branch)
**Phases:** 4 (90-93) | **Plans:** 1 | **Commits:** 19 before the close | **Span:** 1 day

### What Was Built

- A Forever Headmaster's Charge reminder offered while the staff is equipped, loaded everywhere,
  whose click uses main-hand slot 16 only while the staff is there.
- The first Release Review: the CHANGELOG section drafted on the branch and reviewed by the user.

### What Worked

- **Checking the secure path in both clients' source** before writing the click: `item = "16"`
  resolves to `UseInventoryItem(16)`, while `item:13937` would equip an unequipped staff.
- **Reusing v0.5.7's `offerItem` path**: only the slot offer and the slot click were new.

### What Was Inefficient

- **A plan gate grepped the whole file** for `item:13937` and hit the comment explaining why that
  form is banned; code-only greps fixed it.
- **The CHANGELOG draft wrapped under 70 columns**; the user rewrapped it to fill 70.

### Key Lessons

- CHANGELOG bullets fill up to 70 columns (a line may be exactly 70), two-space continuation.
- A grep gate that forbids a pattern must skip comments, or the explanation of the ban trips it.

## Milestone: v0.5.7 — Sleeping bag and some more

**Shipped:** 2026-11-10 (archived and squash-merged; changelog and tag by the user)
**Phases:** 5 (86, 87, 87.1, 88, 89) | **Plans:** 4 | **Commits:** 16 before the close | **Span:** 1 day

### What Was Built

- A Forever Well-Rested reminder offered while the sleeping bag is in the bags, loaded everywhere,
  whose click uses the bag.
- One reminder per paladin aura on Forever and retail, and one per hunter aspect on Forever, each
  grouped so any one up hides the rest.

### What Worked

- **Data-only rows again.** Only the sleeping bag needed new behaviour (`offerItem`); the auras and
  aspects were rows and one group call each, so an inserted phase (87.1) took one commit.
- **Reusing the familiar's item click** kept the bag click to a guarded count check.

### What Was Inefficient

- **The aspect group note was dense prose.** It listed short names ("Monkey; Cheetah; Pack") after a
  long Hawk rank list, and the user read it as Hawk and Monkey only. Fixed at review as a list.

### Key Lessons

- A group note listing several spells reads best as one line per spell with its full name; the doc
  check accepts a list as long as the paragraph has no blank line.

## Milestone: v0.5.6 — More Forever Reminders

**Shipped:** 2026-11-09 (archived and squash-merged; changelog and tag by the user)
**Phases:** 6 (80-85) | **Plans:** 5 | **Commits:** 62 before the close | **Span:** 1 day

### What Was Built

- A Forever-only block of reminder groups; group buffs and other players' ranks count as the buff.
- Mage armors grouped, and a familiar reminder whose click uses the best scroll in the bags.
- Rows for warlock, shaman, priest, paladin, hunter and the mage situational buffs.
- `docs/REMINDERS.md` with Wowhead `/forever/` links, and a script that keeps it in step with the code.

### What Worked

- **Data-only rows.** Everything except the familiar click went through the existing
  `MetaReminderRow` / `MetaReminderGroup`, so the "nothing works differently" rule was easy to keep.
- **Gate scripts that fail first.** Each phase's gate was run against the old source before
  execution; two regexes that would have passed on a `fix(8x):` commit were caught that way.
- **Front-loaded questions at the autonomous kickoff** (tracking skills dropped, script for the doc
  check) let Phases 80-84 run without a stop.

### What Was Inefficient

- **The version name changed three times** (v0.6, v0.5.9, v0.5.6), leaving three names in commits.
- **The doc was shaped before the user saw it.** Per-class tables, a verified column and a Not
  included table were built and checked by the script, then restructured at review.
- **The first doc check could pass while wrong** (a row in two groups, cells not tied to groups);
  the review found it, not the selftest.

### Key Lessons

- Ask what a human-review doc should look like (columns, grouping, what is internal) before
  building the checker around it.
- A row that is a form or a stance (Shadowform) is not a reminder; screen candidates for that.
- A row a later group call names loses its earlier group: keep one group per row and check it.

## v0.5.5 — Fresh-login buff time fix (outside GSD, 2026-10-27)

One commit (`6f976e8`), no milestone. It records the real cause of v0.5.4's bug.

### Key Lessons

- **Run a diagnostic dump on its own at reload/login, not only by hand.** A by-hand `/tbt dump` after
  a `/reload` showed a correct timer, and v0.5.4 closed on a fix for the wrong cause. The dump that
  found the bug ran on its own 5s after a fresh login, and printed the icon frame's own
  `GetCooldownTimes()` next to the timer. From now on, every temporary dump does both: it runs on
  its own after `PLAYER_ENTERING_WORLD`, and it prints what the widget holds as well as TBT's
  state. Then ask for a fresh login as well as a `/reload`.
- **`GetTime()` is not a wall clock.** It counts from the client's launch, so anything computed
  as `expiration - duration` from an aura can be negative after a fresh launch. A `/reload` never
  shows that.
- **v0.5.4 accepted a cause nobody had observed.** "The countdown rounds hours up" was inferred
  from an API doc sentence, never measured. A display bug needs the widget's own state before a
  cause is written down.

## Milestone: v0.5.4 — Buff countdown display fix

**Shipped:** 2026-10-24 (archived and squash-merged; changelog and tag by the user)
**Phases:** 1 (79) | **Plans:** 1 | **Commits:** 5 | **Span:** 1 day

### What Was Built

- Buff timer icons use the aura countdown format; real cooldowns keep the cooldown format.

### What Worked

- **Asking the user what the bug looked like before planning.** "Did it stay wrong?" and "what did
  the game's own buff show?" turned a login bug into a display bug in two answers.
- **Copying the CDM.** Blizzard's own buff icons already solve this with one documented call.

### What Was Inefficient

- **The milestone was scoped on the first report.** It was written as a cold-login bug before
  anyone checked whether a `/reload` reproduced it, so the requirements and roadmap were written
  twice.
- **A forbidden `sed -i` on `ROADMAP.md`, then a `git checkout` to undo it**, discarded uncommitted
  re-scope edits, which had to be redone.

### Key Lessons

- Before scoping a bug as "on login", ask whether it survives a `/reload` and what the game's own
  UI shows at the same moment.
- A wrong number on a CooldownFrame can be the countdown format, not the timer: check
  `SetUseAuraDisplayTime` first.

## Milestone: v0.5.3 — Display buff duration alongside cooldowns

**Shipped:** 2026-10-23 (archived; squash-merge, changelog and tag by the user)
**Phases:** 6 (73-78) | **Plans:** 8 | **Commits:** 70+ | **Span:** 2 days

### What Was Built

- An optional buff on any cooldown, spell or bag item: Advanced-tab checkbox, Aura ID and typed
  Duration, off by default, no schema bump. The cast or item use starts it alongside the cooldown.
- The CDM's yellow aura look on the icon while the buff runs, then the grey cooldown at once, with
  charge and item counts kept.
- A buff-only edit dialog for bag items moved out of Suggested.
- A buff already up is picked up and follows the aura's real expiry (Phase 78 gap fix).
- Install goes to `_forever_` instead of `_classic_beta_`.

### What Worked

- **Probe instead of research.** One retail probe settled the only open question (no API gives a
  buff's duration), so the design never changed after kickoff.
- **The autonomous run, with all questions up front.** Phases 73-77 ran unattended, and all in-game
  checks were deferred to one pass, which passed with one gap.
- **Reading the CDM source for the look.** The colours, edge and reverse settings came straight
  from `CooldownViewer.lua`, and the user called the visuals "100% what I requested".
- **The integration check found a regression in the gap fix itself** (an unrelated edit dropped an
  aura-synced buff) before release.

### What Was Inefficient

- **The gap fix took three tries.** The first build only ran on edit and rewrote the user's Duration
  from the aura; the second added its own pass; the third reused the reminder refresh. Reading how
  reminders already did it first would have gone straight to the third.
- **"Auto-correct" was read as rewriting a saved setting.** The user had to say it should not; a
  stacked flask shows why a live value is not the setting.

### Patterns Established

- Live aura data drives only the running timer (`SyncProcToAura`); a read never writes `ns.db`.
- A new kind of aura-driven timer joins `ns:RefreshAuraStates` (shared `ReadWatchedList`) instead of
  getting its own walk and its own call sites.
- Guards and fill split from filing (`ns:FillCooldownBuffProc` vs `ns:StartCooldownBuffFromCast`),
  so a read-start and a cast-start share the rules without the cast's side effects.

### Key Lessons

- Before writing a new aura path, find the existing one that already does the nearest thing, and
  extend it.
- Ask what "correct" means before touching a value the user typed; the default is never to
  overwrite it.

## Milestone: v0.5.2 — Improved Merge Mode and small fixes

**Shipped:** 2026-10-10 (archived; squash-merge, changelog and tag by the user)
**Phases:** 6 (67-72) | **Plans:** 17 | **Commits:** 118 | **Span:** 1 day

### What Was Built

- Merge Mode by moving Blizzard's own CDM item frames onto TBT's cells, styled with plain C setters only and one `Layout` post-hook per viewer; TBT's container settings drive the moved frames, and Merge Mode turns off without `/reload`.
- The prototype's open issues fixed: CDM settings-window reorders, an Edit Mode placeholder for merged entries Blizzard is not drawing, hidden containers hiding their moved frames.
- About 2,800 lines of redraw path deleted, closing 999.21-999.25; Merge Mode reads no auras, and a written whole-path review finds no way to paint one thing over every cell.
- Racials removed entirely, with saved racial trackers dropped silently by schema v12.

### What Worked

- **Prototype first, decision second.** The re-anchor POC passed a retail raid boss with no taint before the milestone committed to it, so the design never changed mid-milestone.
- **Deleting instead of keeping a fallback.** Five Merge Mode bugs closed by removing the code they lived in, and the re-checks in Phase 72 all passed.
- **Code review before the game again caught the worst bug:** preview frames were never placed (68 CR-01), found and fixed before any in-game test.
- **One testing pass for everything.** All 22 deferred in-game checks across Phases 67-70 passed in Phase 72, on retail raid and M+ and on Forever, with no rework.

### What Was Inefficient

- **Phase 68 needed two review passes.** The first fix round reshaped placement (record intent, flush once per render), and the second review found follow-ups in the new shape.
- **A written review stated a false fact.** The whole-path review called a potion constant unused; the phase code review caught it (70 WR-01). Same shape as the Shadowmeld comment recorded in STATE.md.
- **Cleanup for state no player has.** The prototype's `/tbt reanchor` flag got a load-time clear, a dry-run mirror and a selftest case, though the flag never shipped. Removed during Phase 72.
- **A late feature in a testing pass.** Divine Spirit was added during Phase 72 and ships unverified in game, since no leveled priest was available.

### Patterns Established

- Touching Blizzard's frames: plain C setters on the item frames and their regions, one `hooksecurefunc` on each viewer's `Layout`; never `SetParent`, a field write or a mixin call; every frame handed back when the feature is off.
- Placement records intent during the render and flushes once at its end, walking Blizzard's pools rather than a shown-frames list, so hidden and preview frames are reached.
- A migration that drops retired data names the retired IDs in a frozen local list recovered from the released source (`git show`), not from the current catalogue.

### Key Lessons

- "Unused" is a grep result, not a recollection; check before writing it into a review.
- Migrate only what a released version could have saved. Check the release history for both directions: data a past release wrote (v0.4.x racial cooldown tiles) and data no release ever wrote (the prototype flag).
- Prefer deleting a workaround path over fixing its bugs one by one when a sounder path exists.

## Milestone: v0.5.1 — Clickable Reminders and new icons

**Shipped:** 2026-10-01 (squash-merged; changelog and tag by the user)
**Phases:** 6 (61-66) | **Plans:** 12 | **Commits:** ~100 | **Span:** 2 days

### What Was Built

- Out-of-combat click-to-cast on every reminder, through secure overlays on UIParent that never touch TBT's display tree; per-container "Click to Cast"; an editable Cast spell ID where empty means no click.
- Reminders that show in the last 10% (min 1s) of their buff with its real remaining time.
- Faction-themed tab and side-tab icons, with a PNG→BLP2 converter and install/packager support for `Media/Textures`.
- Retail class-buff reminder suggestions for every class, rows tagged per client.
- Edit Mode taint (999.9) and Merge Mode charge count (999.17) fixed first.

### What Worked

- **One testing pass instead of two review phases.** The user tested each phase's features as they landed, so Phase 66 closed in a day with no rework.
- **Code review before in-game testing caught the worst bugs:** clicks that could never fire (CR-01, `useOnKeyDown`), and Arcane Familiar's watch list pulling in a talent.
- **Follow-ups built straight from the user's in-game review** (faction icons, lead window) instead of inserting phases.

### What Was Inefficient

- **A real TBT bug was first blamed on Blizzard** (the Prismatic Barrier leftover after Merge Mode off). The user had to insist; the cause was TBT's own off path. Investigate a reported bug as TBT's first.
- **A review flag was parked instead of resolved.** Mark of the Wild 102046 vs 1126 was raised, left to the in-game check, and failed there. A spell ID the review doubts can be checked against a database before shipping.
- **A power cut mid-session** left it unclear whether planning had finished; checking git and the phase directory answered it in one step.

### Patterns Established

- Secure click areas live on UIParent, placed from screen rects out of combat, hidden in combat by a state driver, and every write deferred to `PLAYER_REGEN_ENABLED`.
- Per-row client tags read the one existing flavour answer; no second comparison.
- Art: `Media/Source` PNG (not shipped) → `scripts/png2blp.js` → `Media/Textures` BLP (shipped).

### Key Lessons

- A user-reported bug is TBT's until proven otherwise.
- Normalise any path a script compares against `FullName`; an unnormalised root turned a prune into "delete everything".
- Cleanup merges of milestone-introduced duplicates need an explicit difference table and an in-game check, because nothing else proves behaviour preservation here.

## Milestone: v0.4.0 — Cooldown Tracking and Full CDM View

**Shipped:** 2026-09-23 (archived; not yet tagged)
**Phases:** 15 (31-45; 39 renumbered to 35.1) | **Plans:** 34 | **Commits:** 229 | **Span:** 4 days

### What Was Built

- Cooldown trackers as a first-class type, icon-only with charge counts, and schema v6 re-keying
  cooldowns into a `cd:<spellID>` namespace so a spell can be tracked as a buff *and* a cooldown
- Merge Mode: Blizzard's CDM containers move off screen, their entries drawn inside TBT's own
  containers, with merged buff icons swept by Blizzard's `AuraContainer` engine
- Four base containers plus user-created ones, each with independent settings; Centered growth
- Collapse back to a single TOC (`120100, 16001`), one `.pkgmeta`, one CI job, one zip
- A settings panel under Options > AddOns; rank grouping on Forever; gnome/troll/orc racials
- v3→v6 migration verified against a real v0.3.0 saved-variables file

### What Worked

- **Inverting a problem instead of grinding at it.** The merged-sweep problem consumed real effort
  against the read path before the shape changed to "hand Blizzard widgets to the engine". The
  lesson generalises: when every variant of an approach fails for the *same* structural reason
  — here, secrets on every getter and `AllowedWhenUntainted` on every setter — that is a signal to
  change shape, not to try harder.
- **Swapping cleanup before the verification pass.** Phase 42 ran before Phase 43 by user decision,
  so the end-to-end pass exercised the cleaned code rather than code about to be rewritten.
- **Writing the hot-path audit down instead of acting on it.** 14 findings, 1 removed and 13
  justified in writing. The audit is the durable output; most of what looks like waste in the render
  path is load-bearing, and now says why.
- **Fixing bugs against a live client, one at a time.** Fourteen Merge Mode defects across two
  characters, each re-tested on the same client before moving on. For an addon with no test suite,
  this tight loop is the only real gate.

### What Was Inefficient

- **Tracking lagged the work by three days and then needed a reconciliation pass.** The traceability
  table was written at roadmap creation on 2026-09-20 with rows reading "in-game pass in Phase 43".
  Those passes ran and nobody ticked anything. At close, 38 of 58 checkboxes were open, eight
  `VERIFICATION.md` files still said `human_needed`, the ROADMAP still recorded `STEAL-04` and
  `STEAL-05` as PARTIAL, the Progress table said "Not started" for eleven completed phases, and the
  retail run sheet's own header said "not started" while its body recorded the run complete. None of
  it was wrong work — it was unrecorded work, and reconstructing it at the end cost a full pass and
  produced weaker evidence than ticking as it happened would have.
- **A stale fact reached public copy through a plan.** `45-01-PLAN.md` instructed the README to say
  merged buff icons draw no sweep — true when the plan's context was written, false by the time it
  executed. The executor followed it faithfully. Only a review against the live code caught it.
- **Line-ending damage, twice, in one session.** `sed -i` silently reflowed a `.md` file CRLF→LF with
  an empty `git diff`, and a regex replacement whose `\r?$` consumed the CR left eight files mixed.
  Both were caught only by `git ls-files --eol`.

### Patterns Established

- **Engine-driven rendering for anything the client marks secret.** Do not read and draw; hand
  Blizzard widgets to a Blizzard container and let it draw. The only route that survives combat.
- **One function owns grid arithmetic** (`ns:GridSlotPlacement`). Every time two paths derived
  placement separately they drifted — by padding, then scale, then origin.
- **Module-level scratch tables plus a hoisted comparator** in any per-tick function, with the
  shared-buffer contract and its single-caller assumption written into the source.
- **Amend history with dated notes; never rewrite it.** Used for the PROJECT.md Key Decisions row,
  the ROADMAP Phase 40 block, and the requirement rows that changed meaning rather than status.

### Key Lessons

1. **Tick the box when the work happens.** Everything else in this retrospective's "inefficient"
   section is downstream of not doing that.
2. **A plan written from older context can carry a stale fact past a faithful executor.** Plans are
   not self-validating; a review against live code is the only thing that catches this class.
3. **"Zero deletions in the diff" does not prove a file is unharmed.** With `text=auto`, a CRLF→LF
   reflow is invisible to `git diff` entirely. `git ls-files --eol` is the only witness.
4. **A PARTIAL marked once tends to stay marked.** `STEAL-04` was fixed during play-testing and the
   record said PARTIAL for another two days, in three separate files, and made it into public copy.

### Tooling Observations

- `gsd-sdk`'s write-side handlers were unusable again and are now actively dangerous, not merely
  absent: `state.begin-phase` parsed its `--phase/--name/--plans` flags positionally, wrote
  `Phase: --phase` and invented progress counters into STATE.md, and deleted a hand-written line in
  the process. `worktree.reap-orphans` and `audit-open` are unregistered;
  `roadmap.update-plan-progress` returned "no matching checkbox found" against a checkbox that was
  plainly there. Every STATE/ROADMAP/MILESTONES write this milestone was done by hand.
- Worktree isolation worked cleanly for both Phase 45 plans — fast-forward merges, no conflicts.

---

## Milestone: v0.3.0 — WoW Forever compatibility

**Shipped:** 2026-09-19
**Phases:** 7 (25-30, with 27.1 inserted) | **Plans:** 12 | **Commits:** 57 | **Span:** 2 days

### What Was Built

- Two flavour-suffixed TOCs (`_Mainline` at 120100, `_Camelot` at 16001) over one shared Lua/XML source
  set, with `scripts/check-toc.ps1` as a pre-tag drift guard and `.gitattributes` closing the
  line-ending blind spot.
- Argument-free multi-client `install.bat` deploying to every WoW client folder present on the machine.
- Two flavour-pure release zips from one tag: `.pkgmeta-mainline` / `.pkgmeta-camelot` plus a serialised
  two-job matrix in `release.yml`.
- TOOL-01, a spell-and-aura-ID tooltip, and META-01, data-driven meta-tile hiding.
- Three Forever-only defects fixed with narrow defensive reads, plus one real retail bug corrected on
  the way (the Trinket/Pot placeholder).

### What Worked

- **The blocking gate was the right shape.** Making `VER-01` (retail still loads after the rename) a
  hard gate rather than a deferred cleanup item was what made the no-rollback-TOC decision safe to take.
  The desk-level proof helped more than expected: `git log --stat` showing `1 file changed, 0
  insertions(+), 0 deletions(-)` for the rename meant the retail pass was confirmation rather than
  discovery, and it ran quickly.
- **Planners caught two of my own wrong decisions before they cost anything.** `duration = nil` would
  have thrown at `BuffEngine.lua:283`; omitting `-g` would have made both CI jobs emit the same filename
  and clobber each other. Both were specified confidently and both were wrong, and both were found by
  tracing the actual consumer — the arithmetic site, and the packager's own `release.sh` — rather than
  by reasoning about what "should" work.
- **Capability checks over client-identity checks.** Guarding on `TooltipDataProcessor.AddTooltipPostCall`
  existing, rather than on which client is running, meant one implementation served both flavours and a
  client lacking the API degrades to a silent no-op.
- **Data-driven beats a flavour guard, and not only because a constraint said so.** META-01 hides a tile
  when its catalog does not resolve. A future Forever build that ships lust spells makes the tiles
  reappear with no code change; a `WOW_PROJECT_ID` check would have needed editing.

### What Was Inefficient

- **The test-order inversion should have been asked about up front.** Phase 25 was designed retail-first.
  The user could only test Forever first, which turned Phase 26 from a dependent into a prerequisite —
  `install.bat` could not deploy to any client after the rename until it was fixed — and left
  `25-INGAME-VERIFICATION.md` superseded for execution while still being the formal record. Two
  run-sheets had to be written to paper over a sequencing assumption never checked with the person doing
  the testing.
- **Record hygiene drifted badly from reality.** At close, 23 requirement checkboxes sat unchecked while
  the traceability table in the same file recorded them verified, three `VERIFICATION.md` files still
  read `human_needed` after their gates had passed, and `DIST-01/02/08` read "Pending" after being
  verified. The pre-close audit flagged nine items, six of which were stale records rather than open
  work. Updating a requirement's status at the moment it closes is cheaper than reconstructing it later.
- **I raced my own executor.** After explicitly promising to serialise executors, I ran
  `git add && git commit` while a Phase 30 executor had files staged, bundling its `STATE.md`,
  `ROADMAP.md` and `30-VERIFICATION.md` into an unrelated commit. The commit boundary is the artifact
  here, and it was lost for no gain.
- **Repeated shell-quoting failures.** A regex mangled `REQUIREMENTS.md`, a template literal broke a
  heredoc, and heredoc quoting failed twice more. Each cost a retry. Writing the script to a file and
  running it is more reliable than escaping it through a shell.

### Patterns Established

- **`issecretvalue()` before any comparison or concatenation — including on a value an API just returned
  successfully.** A `pcall` does not cover this: the call succeeds and the comparison after it raises.
  And `type()` reports `"number"` for a secret number, so a type check alone passes and gives false
  confidence. The rule was already written at `BuffEngine.lua:39` and was violated anyway in new code.
- **`/reload` is not a persistence test.** The data survives in memory, so the test cannot fail. Only
  logout→login exercises the load path.
- **A line-ending-only change can produce a literally empty `git diff`** under `core.autocrlf=true` with
  no `.gitattributes`. It happened twice before anyone noticed. Fixed at the root (`stylua.toml`) and the
  blind spot itself closed (`.gitattributes`).
- **An engine-side global present on Midnight is not guaranteed on Forever.**
  `GetScaledCursorPositionForFrame` had shipped since v0.2.0 and threw 53 errors in one Forever drag
  session. Prefer the idiom a file already uses elsewhere over the convenience wrapper.
- **Verify a guard actually fails before trusting it.** `check-toc.ps1` was proven against four
  independent negative cases, and that exercise found two real bugs in the guard itself — a PowerShell
  drive-syntax parse error and a `Where-Object` filter that silently never matched.

### Key Lessons

1. **Trace the consumer, don't reason about the contract.** Both of my wrong decisions this milestone
   were caught by reading the code that would receive the value — the arithmetic at
   `BuffEngine.lua:283`, the discovery logic in the packager's `release.sh`. Neither was caught by
   thinking harder about the API.
2. **Ask who is running the test before designing the test order.** The whole Phase 25/26 resequencing
   followed from assuming a retail-first pass was available.
3. **Close a record when it closes.** Six of the nine items the pre-close audit flagged were bookkeeping
   lag, not work.
4. **A green CI check is not evidence.** The packager omits a game-version tag silently, so
   `DIST-06` explicitly requires reading the log in full. Worth generalising to any CI-verified claim.
5. **State the invalidating detail plainly and early.** The false SavedVariables claim survived in
   `PROJECT.md` for a day because the original record said "verified" without saying "by `/reload`". The
   method was the whole problem, and it was the part left out.

### Cost Observations

- Model mix: predominantly Opus for orchestration and planning, with GSD subagents (`gsd-planner`,
  `gsd-executor`, `gsd-verifier`) doing the bulk of per-phase work.
- Long single-session run with one compaction; the autonomous run covered Phases 25-28 in one stretch.
- Notable: the milestone's two most expensive mistakes cost nothing in the end, because both were caught
  in planning rather than after implementation. The cheap-to-fix window is before the code exists.
- `gsd-sdk` handler gaps recurred all milestone — `state.milestone-switch` does not exist,
  `state.record-session` and `state.record-metric` are silent no-ops against this project's STATE.md
  shape, `audit-open` is not a registered `query` subcommand (only reachable through `gsd-tools.cjs`),
  and `milestone.complete` could not be invoked at all: positional version is rejected and `--version`
  is swallowed by the CLI's own flag. Every one of these was worked around manually.

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Phases | Plans | Key Change |
|-----------|--------|-------|------------|
| v0.2.0 | 6 | — | First GSD milestone; CDM tab + Edit Mode rework |
| v0.2.1 | 5 | — | Secret-value gating introduced as a first-class concern |
| v0.2.3 | 5 | — | Meta-trackers; data tables split from logic |
| v0.2.4 | 8 | 23 | Provider architecture; unified `ActiveProc`; zero type-branching in Display |
| v0.2.5 / v0.2.6 | 0 | 0 | **Shipped outside GSD** — no phase artifacts exist, and were not reconstructed |
| v0.3.0 | 7 | 12 | First multi-flavour release; first inserted decimal phase (27.1); first milestone to close with a deliberate requirement-level deferral |
| v0.4.0 | 15 | 34 | Largest milestone by 2×; first renumbered phase (39→35.1) and first swapped pair (42↔43); first to close 100% of its requirements — and the first to need a full reconciliation pass at close because tracking lagged the work by three days |

### Cumulative Quality

No automated test suite exists — this is a WoW addon, and correctness is established by static gates
(`grep`, `stylua --check`, `git ls-files --eol`, `check-toc.ps1`) plus human in-game verification
against a named build.

| Milestone | Static gates | In-game verification | Zero-dep |
|-----------|--------------|----------------------|----------|
| v0.2.4 | stylua + grep-gated dead-code sweep | per-phase human verify | yes |
| v0.3.0 | + `check-toc.ps1`, `.gitattributes`, `stylua.toml` | two ordered run-sheets, build `1.60.1.69913` | yes |
| v0.4.0 | − `check-toc.ps1` (single TOC made it moot); grep-asserted plan acceptance criteria; byte-level append-only proof on `CHANGELOG.md` | continuous play-testing on Forever `1.60.1.69913`, then retail M+ and raid — neither itemised row by row | yes |

### Top Lessons (Verified Across Milestones)

1. **Read the consumer.** v0.2.4's `df48029` regression (Display reading `slot.spellID` instead of
   `slot.key`) and v0.3's `duration = nil` are the same failure: assuming a value's shape instead of
   checking the site that uses it.
2. **A record without its method is not evidence.** "Verified" with no build number, or with no mention
   that the test was a `/reload`, has repeatedly turned out to mean less than it claimed.
3. **Guards must be proven to fail.** Every guard this project added and then tested negatively had a
   bug in it.
