local _, ns = ...

-- Meta-key and prefix constants, hoisted to the very top of the file, before any function
-- definition: a file-local is only visible to functions declared AFTER it in the file (this
-- project's most-repeated bug), and every provider below mints or matches one of these. Core.lua
-- loads before this file per the TOC, so ns.META_KEY/ns.KEY_PREFIX/ns.KIND already exist here.
local LUST_KEY = ns.META_KEY.LUST
local TRINKET_KEY = ns.META_KEY.TRINKET
local POT_KEY = ns.META_KEY.POT
local META_ITEM_PREFIX = ns.KEY_PREFIX[ns.KIND.META_ITEM]

-- Registry of all SpellProviders in priority order. Populated at end of this file.
-- Phase 19 complete: { MetaItemTrinketProvider, MetaItemPotProvider, MetaSkillLustProvider, UserSpellProvider } — PROV-01 satisfied.
ns.providers = {}

-- Dispatch map: event name -> list of providers interested in that event.
-- Built once below after providers are registered. DO NOT rebuild per-event (PITFALL-7 performance trap).
local eventToProviders = {}

-- SpellProviderBaseMixin — defines the contract all providers must implement.
-- Concrete providers are built via CreateFromMixins(SpellProviderBaseMixin, ConcreteMixin).
-- Provider instances are constructed with CreateAndInitFromMixin(proto, ...) when Init is present.
local SpellProviderBaseMixin = {}

-- Returns a list of WoW event names this provider needs routed to it.
-- Override in concrete provider.
function SpellProviderBaseMixin:GetEventInterests()
	return {}
end

-- Called by BuffEngine dispatch when a registered event fires.
-- Returns an ActiveProc table if the event triggers a proc, or nil.
-- ActiveProc shape (Phase 22 normalized): { key, spellID (numeric), duration, expiresAt, startedAt, section, layoutOrder, label, aliveBuffs }
-- Override in concrete provider.
function SpellProviderBaseMixin:OnTrigger(event, ...)
	return nil
end

-- Returns display info for a provider key — unified contract for preview, at-rest, and runtime lookup.
-- Shape: { icon=number, label=string, duration=number, spellID=number }
-- spellID is ALWAYS numeric; for string-keyed providers, the provider resolves to its concrete
-- at-rest spellID (equipped trinket buff / bag pot buff / class-aware lust spell).
-- String-keyed providers (trinket/pot) return a neutral placeholder — spellID nil, duration 0,
-- icon 134400 — when nothing resolves at rest (D-03/D-04, Phase 27). Callers must therefore test
-- duration > 0 rather than assume a real duration.
-- Override in concrete provider. Default returns nil.
function SpellProviderBaseMixin:GetDisplayInfo(key)
	return nil
end

-- Refreshes the provider's at-rest cache (inventory scan, etc.). No-op by default.
-- D-17: Caller (ns:RefreshProvidersAtRest wrapper) combat-gates before calling. Defensive
-- guard at provider level is D-18 — inside concrete providers that touch restricted APIs.
-- D-19 / PITFALL-5: GetDisplayInfo MUST NOT call inventory APIs; only RefreshAtRest does.
function SpellProviderBaseMixin:RefreshAtRest() end

-- META-01 (Phase 27.1, D-09/D-12): answers whether this provider's catalog has anything to show
-- on the current client. Providers that carry no spell catalog are always displayable, so
-- UserSpellProvider and any future provider inherit "always shown" and only providers that
-- deliberately override can be hidden. This mechanism hides tiles whose catalog the *client*
-- cannot resolve; it names no client and no flavor, so a client that later ships those spells
-- makes the tile reappear automatically with no code change.
function SpellProviderBaseMixin:HasResolvableCatalog()
	return true
end

-- Expose on namespace so other providers (future) and tests can reference the base.
ns.SpellProviderBaseMixin = SpellProviderBaseMixin

-- UserSpellProviderMixin — kept its descriptive name rather than a kind-shaped one (53-CONTEXT
-- "Parsers and constants" leaves this to discretion) because it serves several kinds at once:
-- ns.KIND.USER_BUFF and ns.KIND.USER_CD (user-created trackers, keyed "userBuff:<id>" /
-- "userCd:<id>" in ns.db.trackedBuffs). The canonical
-- meta keys (ns.META_KEY.TRINKET, ns.META_KEY.POT, ns.META_KEY.LUST) are ignored -- the meta
-- providers further down this file own those, and have since Phases 18-19.
-- Phase 57.2: ns.KIND.USER_REMINDER ("userReminder:<id>") -- GetDisplayInfo serves its icon, name
-- and tooltip, and since 57.2-05 (user decision 2026-09-29: a reminder is a buff tracker in its own
-- category) OnTrigger starts its timer on a cast, resolved through its own namespace
-- (ns.reminderKeyBySpell, then ns.rankIndexReminder), so one cast can start a buff and a reminder.
-- Phase 57.4: ns.KIND.META_REMINDER ("metaReminder:<id>"), the built-in class-buff reminder, is
-- served the same way through its own namespace (ns.metaReminderKeyBySpell, then
-- ns.rankIndexMetaReminder), and starts through the same ns:StartReminderFromCast.
-- Phase 57.5 (RALT-01): a cast of a reminder's listed alternative ("Also satisfied by") starts
-- that reminder too, through ns.alternativeKeysBySpell and the same ns:StartReminderFromCast.
local UserSpellProviderMixin = {}

function UserSpellProviderMixin:GetEventInterests()
	return { "UNIT_SPELLCAST_SUCCEEDED" }
end

-- Phase 57 DTRK-03: the user buff proc build, shared by every buff-like tracker so the aliveBuffs
-- decision (opt-out, aura ID, WR-04 rank family) lives in one place. Callers: OnTrigger's buff and
-- reminder sides (below) and ns:RefreshAuraStates' readable-expiry start of a reminder timer
-- (57.2-05). Pooled, allocation-free: the caller writes ns.activeTimers. The cast callers check
-- entry.duration is a positive number first; the read-started reminder timer may pass none and
-- sets duration/expiresAt itself (57.2-05 review WR-05).
-- Phase 74 review IN-01: aliveBuffsOverride, when given, is used as the proc's aliveBuffs and the
-- choice below is skipped, so a caller with its own list (ns:StartCooldownBuffFromCast) does not
-- compute and then discard this one. The label fallback string is built only for a legacy entry
-- saved without a label (every add stores one), the same cost as on every user buff cast.
function ns:FillUserBuffProc(ownerKey, entry, now, aliveBuffsOverride)
	-- RANK-01: aliveBuffs becomes the shared family when one exists. This is a deliberate
	-- shared REFERENCE to Plan 01's ns.rankFamilies[ownerKey] array, not a copy -- safe
	-- because ns:ScanActiveTimersForCancellation only ever reads it with ipairs, and Plan 01
	-- allocates a fresh array per rebuild rather than reusing one, so a live proc's reference
	-- never goes stale. Must not be mutated or wiped here or anywhere downstream.
	local fams = ns.rankFamilies
	-- Phase 56: a detailed tracker's aura ID wins over the shared family, because ns.rankFamilies
	-- holds CAST IDs, not the aura -- an aura ID that differs from the cast ID.
	-- WR-04: when the tracker also covers all ranks, the aura ID must not drop the family (a
	-- Forever rank's aura is its own ID), so ns.detailedRankFamilies -- the aura ID plus the
	-- family, prebuilt by ns:RebuildRankIndex and shared read-only like ns.rankFamilies -- wins.
	-- An opted-out tracker (ns:CancelsOnAuraLoss false) carries no aliveBuffs at all: the scan
	-- skips a proc with none, and ns:AcquireProc already wiped any stale value. Whatever list is
	-- chosen below is checked only by ns:ScanActiveTimersForCancellation through
	-- ns:ReadPlayerAura, so an unreadable aura never ends the tracker (DTRK-06).
	local aliveBuffs = aliveBuffsOverride
	if aliveBuffs == nil and ns:CancelsOnAuraLoss(entry) then
		-- RALT-01 (Phase 57.5): a reminder with alternatives stays alive while any of the set is
		-- present ("End when the aura is lost" applies to the whole set). A shared read-only
		-- reference, like ns.rankFamilies, replaced wholesale per rebuild. A buff key never has one.
		local satisfiedBy = ns.satisfiedByWatch[ownerKey]
		local auraID = ns:DetailedAuraID(entry)
		if satisfiedBy then
			aliveBuffs = satisfiedBy
		elseif auraID then
			local detailedFams = ns.detailedRankFamilies
			aliveBuffs = (detailedFams and detailedFams[ownerKey]) or ns:AcquireAliveBuffs(ownerKey, auraID)
		else
			-- The shared family when one exists, otherwise the slot's pooled one-element list.
			-- Both are read-only downstream; only the pooled one may be wiped, and only by
			-- ns:AcquireAliveBuffs.
			aliveBuffs = (fams and fams[ownerKey]) or ns:AcquireAliveBuffs(ownerKey, entry.spellID)
		end
	end

	-- Pooled, not constructed: a cast allocates nothing. See the proc pool in BuffEngine.lua.
	local proc = ns:AcquireProc(ownerKey)
	-- RANK-02: key stays the stable slot identity; spellID is THE spell this slot tracks, read
	-- straight off the entry rather than derived from the key (the key is a string "userBuff:<n>"
	-- now, not the spell ID itself) -- both come from ownerKey/entry, not the cast ID, so
	-- whichever rank the player casts, TBT files the timer under the same slot the CDM holds for
	-- that tracker.
	proc.key = ownerKey -- string slot key
	proc.spellID = entry.spellID -- numeric (D-03): THE spell
	proc.duration = entry.duration
	-- nil-tolerant (WR-05): ns:RefreshAuraStates starts a timer for a reminder with no saved
	-- duration and overwrites both fields at once with the aura's own timing.
	proc.expiresAt = now + (entry.duration or 0)
	proc.startedAt = now
	proc.section = entry.section or "bars"
	proc.layoutOrder = entry.layoutOrder
	proc.label = entry.label or ("Spell " .. tostring(entry.spellID))
	proc.aliveBuffs = aliveBuffs
	-- Phase 57.2-05 review WR-01: the cast time, for the ns.CAST_AURA_GRACE window. Not startedAt,
	-- which the reminder expiry sync rewrites. A read-started reminder timer clears it again, and
	-- so does a reminder's first readable present read (57.5 review WR-03: the timer is confirmed).
	proc.castAt = now
	return proc
end

-- Phase 58: the "direct ID first, then the rank family" rule every milestone cast namespace uses
-- (cooldowns, user reminders, metaReminders), so OnTrigger resolves each namespace with one call.
-- byID is the namespace's cast index, rankIdx its rank index. Returns key, entry for a tracked
-- owner, else nil, nil. Two table lookups on a miss; no table, closure or string. The buff side
-- keeps its own lookup (it predates the milestone). On ns, so declaration order cannot matter.
function ns:ResolveCastOwner(tracked, byID, rankIdx, spellID)
	local key = byID[spellID]
	local entry = key and tracked[key]
	if not entry then
		key = rankIdx and rankIdx[spellID]
		entry = key and tracked[key]
	end
	if entry then
		return key, entry
	end
	return nil, nil
end

-- The cooldown side of a cast for ONE cooldown namespace: byKey is the cast index
-- (ns.cooldownKeyBySpell), rankIdx that namespace's rank index. The
-- direct hit wins, then the rank family (ns:ResolveCastOwner). Starts the cooldown unless the
-- tracker is hidden, and returns the resolved key (hidden or not) or nil. Two table lookups on a
-- miss, no allocation. On ns, not a file-local, so declaration order can never make it nil at the
-- call site.
function ns:StartCooldownFromCast(tracked, byKey, rankIdx, spellID)
	local cdKey, cdEntry = ns:ResolveCastOwner(tracked, byKey, rankIdx, spellID)
	if not cdEntry then
		return nil
	end
	if cdEntry.section ~= "hidden" then
		ns.cooldownStarts[cdKey] = GetTime()
		ns:MarkCooldownsDirty()
	end
	return cdKey
end

-- --- the cooldown's buff (Phase 74, BUFFCD-03/BUFFCD-04) ---------------------------------------
--
-- A user cooldown or a bag item (Phase 76, BUFFCD-07) with "Track buff duration" on also runs its
-- buff: the cast that starts the cooldown files a buff proc of the typed duration
-- (ns:CooldownBuffDuration) in ns.activeTimers. A bag item's use arrives through
-- MetaItemBagProviderMixin:OnTrigger (itemUseSpellToID), not the cast index, and its load is
-- fixed ALWAYS, so the load rule holds for it too.
-- Decisions (74-CONTEXT "Timer behaviour"):
--   * same moment and same hidden-section rule as the cooldown (ns:StartCooldownFromCast); the
--     load rule is inherited, because the cast index only holds loaded trackers;
--   * a recast restarts it: the pooled proc is simply refilled;
--   * on its own it ends early only through ns:ScanActiveTimersForCancellation, which reads
--     aliveBuffs (ns:CooldownBuffAliveBuffs) through ns:ReadPlayerAura and never ends a timer on
--     an unreadable read. Nothing here reads an aura, so scripts/aura-read-gate.js is untouched.
--     It also ends with its cooldown: a "Resets when you cast" rule (ns:ApplyEndOnCast, an
--     orchestrator decision -- the ability's state is gone, so its buff goes with it), an edit
--     that turns the buff off or changes its Duration (ns:ApplyCooldownBuffEdit, run by both
--     edit commits, ns:UpdateTrackedBuff and ns:UpdateTrackedItemBuff), moving the tracker to
--     hidden (ns:SetBuffSection), and unloading or removing the tracker;
--   * keyed under the cooldown's own key, so only that icon draws it (RenderIconContainer's
--     live-timer branch). A cooldown filed in a bar container (old saved data) starts no buff:
--     RenderBarContainer draws every timer in its container, and the buff must never show as a
--     separate bar.
-- Fill-then-override, as ns:RefreshAuraStates does: Fill sets the cooldown's duration, so it is
-- overwritten; aliveBuffs goes in as Fill's override (review IN-01). castAt and startedAt stay at
-- now, keeping the cast grace. Pooled and allocation-free. On ns, so declaration order cannot
-- make it nil.
-- ns:FillCooldownBuffProc holds the guards and the fill, shared with ns:RefreshAuraStates' read-start
-- of a buff already up (Phase 78); it returns the filled proc, or nil when the guards refuse it, and
-- files nothing. ns:StartCooldownBuffFromCast files it and redraws, and returns true when the buff
-- started, nil otherwise.
function ns:FillCooldownBuffProc(key, entry, now)
	if not (entry and ns:IsCooldownSlotEntry(entry) and entry.section ~= "hidden") then
		return nil
	end
	-- One hash read on the cast path: ns.CONTAINER_BY_KEY is the keyed twin of ns.CONTAINERS (Core.lua).
	local def = ns.CONTAINER_BY_KEY[entry.section]
	if not (def and def.kind ~= "bar") then
		return nil
	end
	local duration = ns:CooldownBuffDuration(entry)
	if not duration then
		return nil
	end
	-- Set unconditionally: a cooldown's buff has no "End when the aura is lost" opt-out. Locked
	-- decision (review WR-02): it follows the user-buff readable-only aura-loss rule as is, and an
	-- aura that never lands on the player readably (an ally-targeted buff, or a wrong typed Aura
	-- ID) ending the timer is for the user to correct in the Aura ID box.
	-- Review CR-01: the rank family when the Aura ID follows the Spell ID, the typed ID plus the
	-- family when one is typed (ns:CooldownBuffAliveBuffs), so a down-ranked cast keeps its buff.
	-- Review IN-01: handed to Fill as its override, so Fill's own choice is never computed.
	local aliveBuffs = ns:CooldownBuffAliveBuffs(key, entry)
	local proc = ns:FillUserBuffProc(key, entry, now, aliveBuffs)
	-- Phase 76: a bag item's buff proc has no spellID (Fill copies entry.spellID, nil for an
	-- item), so itemID lets ns:ShowBuffTooltip show the item's tooltip on the icon. Nil for a
	-- userCd; ns:AcquireProc wipes the pooled proc, so no stale itemID survives.
	proc.itemID = entry.itemID
	proc.duration = duration
	proc.expiresAt = now + duration
	-- The typed Duration this buff started under. ns:RefreshAuraStates may move duration to the
	-- aura's own, so ns:ApplyCooldownBuffEdit compares this one (audit warning 1).
	proc.typedDuration = duration
	return proc
end

function ns:StartCooldownBuffFromCast(key, entry)
	local proc = ns:FillCooldownBuffProc(key, entry, GetTime())
	if proc == nil then
		return nil
	end
	ns.activeTimers[key] = proc
	if ns.QueueCastAuraRecheck then
		ns:QueueCastAuraRecheck()
	end
	if ns.UpdateDisplay then
		ns:UpdateDisplay()
	end
	return true
end

-- --- the reminder start (Phase 57.2-05; shared since Phase 57.4) ------------------------------
--
-- A reminder is a buff tracker in its own category (user decision 2026-09-29): a cast starts
-- its timer, and the cast is evidence the buff is up, so the reminder hides at once, in combat
-- too. Its timer is engine-internal (ns:GetActiveTimers never hands it to Display) and its end
-- shows the reminder again. The dispatcher only redraws for the buff side's returned proc, so
-- this side redraws itself; a spell tracked as both redraws twice, accepted like
-- ns:ApplyEndOnCast's redraw.
--
-- One copy for both reminder kinds (MREM-01: a metaReminder behaves exactly like a user
-- reminder): OnTrigger calls it for the user reminder and for the built-in one, each resolved in
-- its own namespace. On ns, not a file-local, so declaration order can never make it nil.
--
-- 57.2-05 review WR-05: the cast is evidence the buff is up whatever the timer, so a reminder
-- saved with no duration (an earlier v10 build, or a metaReminder row with no timer such as
-- Blood Pact) still hides here; it only starts no timer.
--
-- Phase 57.5 (RALT-01): skipRedraw lets a caller that starts several reminders (the
-- alternatives side of OnTrigger) redraw once itself. Returns true when the reminder started,
-- nothing when the guard below refused it.
function ns:StartReminderFromCast(key, entry, skipRedraw)
	if not (entry and ns:IsReminderEntry(entry) and entry.section ~= "hidden") then
		return
	end
	local duration = entry.duration
	if type(duration) == "number" and duration > 0 then
		-- 57.2-05 review WR-03: an aura event just before this cast already synced the timer to
		-- the aura's real expiry (ns:RefreshAuraStates stamps proc.syncedAt); refilling it with
		-- the typed duration would undo that until the next readable aura event. Within
		-- ns.CAST_AURA_GRACE of a sync, the synced timer stands. A refill wipes syncedAt.
		local now = GetTime()
		local running = ns.activeTimers[key]
		local synced = running ~= nil and running.syncedAt ~= nil and now - running.syncedAt < ns.CAST_AURA_GRACE
		if not synced then
			ns.activeTimers[key] = ns:FillUserBuffProc(key, entry, now)
		end
	end
	ns.auraState[key] = true
	-- Phase 57.4 review CR-01: the cast names no target, so re-read the aura once the cast grace
	-- has passed (a class buff cast on someone else must bring the reminder back).
	if ns.QueueCastAuraRecheck then
		ns:QueueCastAuraRecheck()
	end
	if not skipRedraw and ns.UpdateDisplay then
		ns:UpdateDisplay()
	end
	return true
end

-- Args from UNIT_SPELLCAST_SUCCEEDED: unit (string), castGUID (string), spellID (number)
function UserSpellProviderMixin:OnTrigger(event, unit, _, spellID)
	if event ~= "UNIT_SPELLCAST_SUCCEEDED" then
		return nil
	end
	if unit ~= "player" then
		return nil
	end
	if type(spellID) ~= "number" then
		return nil
	end

	-- ONE CAST, FOUR POSSIBLE TRACKERS. User cooldowns (ns.KIND.USER_CD), user reminders and
	-- built-in class-buff reminders (ns.KIND.META_REMINDER, Phase 57.4) each live in their own
	-- namespace, so the same spell can be tracked as a buff, a user reminder, a built-in reminder
	-- and a user cooldown, and a single cast has to start all of them. The cooldowns and the reminders are
	-- handled first, as side effects, and the buff decides the return value -- which keeps
	-- ns:DispatchEventToProviders' one-proc-per-provider contract intact. Phase 57.5 (RALT-01):
	-- the cast also starts every reminder that lists it as an alternative
	-- (ns.alternativeKeysBySpell), after both reminder namespaces resolved.
	--
	-- Resolving a tracker means: the cast index (ns.buffKeyBySpell / ns.cooldownKeyBySpell /
	-- ns.reminderKeyBySpell / ns.metaReminderKeyBySpell), else the
	-- rank index for this namespace.
	-- RANK-01/RANK-02: the flat castSpellID -> ownerKey map never contains an ID that is itself a
	-- tracker slot, so the direct hit always wins and the fallback can never shadow a real tracker. Cost on a cast that matches nothing: two failed
	-- table lookups per namespace. No API call, no protected call, no allocation -- all of that
	-- happened at rebuild time.
	local tracked = ns.db and ns.db.trackedBuffs
	if not tracked then
		return nil
	end

	-- --- the cooldown side ---------------------------------------------------------------
	--
	-- The cooldown itself is a slot, not a timer: its run lives in ns.cooldownStarts, never in
	-- ns.activeTimers. When its buff is on (Phase 74), the same cast also files a buff proc under
	-- the cooldown's key (ns:StartCooldownBuffFromCast), which ns:ScanActiveTimersForCancellation
	-- can end on a readable aura loss. The cast is still not a timer, but it IS the start of
	-- one -- a custom cooldown tracker runs on the duration the user typed rather than the game's
	-- own cooldown, and this is the only place that start time exists. MarkCooldownsDirty also
	-- picks up a fresh charge count without waiting for SPELL_UPDATE_CHARGES.
	-- One namespace (ns.cooldownKeyBySpell) holds the user cooldowns; its key feeds the cross-spell
	-- skip rule below.
	local cdKey = ns:StartCooldownFromCast(tracked, ns.cooldownKeyBySpell, ns.rankIndexCooldown, spellID)
	if cdKey then
		ns:StartCooldownBuffFromCast(cdKey, tracked[cdKey])
	end

	-- --- reminder resolution (Phase 57.2-05) -----------------------------------------------
	--
	-- The reminder this cast resolves to, if any -- its own namespace, direct ID first, then the
	-- rank family (ns:ResolveCastOwner). Resolved here for the reminder side and the alternatives
	-- side below. No reminder is ever in the cross-spell index now (RALT-01, Phase 57.5: a
	-- reminder's list is its alternatives), so the skip rule needs no reminder key.
	local reminderKey, reminderEntry =
		ns:ResolveCastOwner(tracked, ns.reminderKeyBySpell, ns.rankIndexReminder, spellID)

	-- --- the cross-spell side (Phase 57 DTRK-05) -------------------------------------------
	--
	-- "aura A clears when skill B is cast" / "cooldown A resets when B is cast". Works in
	-- combat because UNIT_SPELLCAST_SUCCEEDED's spellID is always safe to use. The index is
	-- rank/override-expanded at rebuild time (ns:RebuildDetailedRuleIndex), so casting a rank or
	-- an override of B triggers the rule too. Placed before the buff side decides its return
	-- value, like the cooldown side above, so a cast that starts no buff still ends other
	-- trackers. One table lookup on a cast that matches nothing.
	local endKeys = ns.endKeysBySpell[spellID]
	if endKeys then
		-- Skip rule: the same two lookups the buff side makes below, so ns:ApplyEndOnCast never
		-- ends the key this same cast is about to (re)start.
		local startingBuffKey = ns.buffKeyBySpell[spellID]
		if startingBuffKey == nil and ns.rankIndex then
			startingBuffKey = ns.rankIndex[spellID]
		end
		ns:ApplyEndOnCast(endKeys, cdKey, startingBuffKey)
	end

	-- --- the reminder side (Phase 57.2-05) ---------------------------------------------------
	--
	-- The user reminder this cast resolved to above starts through the shared
	-- ns:StartReminderFromCast (its hidden-section and duration rules live there).
	if reminderEntry then
		ns:StartReminderFromCast(reminderKey, reminderEntry)
	end

	-- --- the built-in reminder side (Phase 57.4) ---------------------------------------------
	--
	-- A built-in reminder's own namespace (user rule 2026-09-29: a built-in and a user tracker for
	-- one spell never block each other, and one cast starts both): direct ID first, then the rank
	-- family, exactly like the user reminder resolution above. It never feeds the cross-spell skip
	-- rule, because ns.endKeysBySpell never holds a built-in key. Two more table lookups on a
	-- miss, no allocation.
	local metaReminderKey, metaReminderEntry =
		ns:ResolveCastOwner(tracked, ns.metaReminderKeyBySpell, ns.rankIndexMetaReminder, spellID)
	if metaReminderEntry then
		ns:StartReminderFromCast(metaReminderKey, metaReminderEntry)
	end

	-- --- the alternatives side (Phase 57.5, RALT-01) ------------------------------------------
	--
	-- Casting a listed alternative starts every reminder that lists it, with that reminder's own
	-- duration, hidden-section rule and post-cast re-check (ns:StartReminderFromCast). The keys
	-- this cast already started directly are skipped. One redraw for the lot. One table lookup on
	-- a miss, a numeric loop over a prebuilt array on a hit, no allocation.
	local altKeys = ns.alternativeKeysBySpell[spellID]
	if altKeys then
		local startedAny = false
		for i = 1, #altKeys do
			local altKey = altKeys[i]
			if
				altKey ~= reminderKey
				and altKey ~= metaReminderKey
				and ns:StartReminderFromCast(altKey, tracked[altKey], true)
			then
				startedAny = true
			end
		end
		if startedAny and ns.UpdateDisplay then
			ns:UpdateDisplay()
		end
	end

	-- --- the buff side -------------------------------------------------------------------
	local ownerKey = ns.buffKeyBySpell[spellID]
	local entry = ownerKey and tracked[ownerKey]
	if not entry then
		local idx = ns.rankIndex
		local mapped = idx and idx[spellID]
		if mapped ~= nil then
			ownerKey = mapped
			entry = tracked[mapped]
		end
	end
	if not entry then
		return nil
	end
	-- Carries over the section="hidden" guard from the branching cast handler BuffEngine used to
	-- have (its "branch 3"), which Phase 17 removed once this dispatcher took the work over.
	if entry.section == "hidden" then
		return nil
	end
	-- Defence in depth: a cooldown entry cannot reach here now that the namespaces are split --
	-- ownerKey comes from ns.buffKeyBySpell, which only ever indexes userBuff entries -- but a
	-- stale database from before the scheme migration could still carry a mismatched kind here,
	-- and it must not become a timer.
	if entry.trackerType ~= ns.KIND.USER_BUFF then
		return nil
	end

	-- Phase 57.4 review CR-01: the same post-grace re-read as the reminder side, so a buff cast
	-- on another player ends its timer once the aura reads absent.
	if ns.QueueCastAuraRecheck then
		ns:QueueCastAuraRecheck()
	end
	return ns:FillUserBuffProc(ownerKey, entry, GetTime())
end

-- key: a canonical "userBuff:<id>" or "userCd:<id>" string (also reached, before any tracker
-- exists, for "metaReminder:<id>" class-buff tiles via the ns:MetaReminderDef branch -- Phase 57.4).
-- Returns { icon, label, duration, spellID } or nil if the key names no spell at all.
-- D-04/D-05/D-06/D-07: spellID numeric, duration real, icon/label derived.
function UserSpellProviderMixin:GetDisplayInfo(key)
	local entry = ns.db and ns.db.trackedBuffs and ns.db.trackedBuffs[key]
	-- A tracked entry's own spellID is authoritative and needs no parse. An untracked key (a
	-- Suggested tile or a drag ghost) falls back to parsing its own kind.
	local spellID = (entry and type(entry.spellID) == "number" and entry.spellID) or ns:SpellKeySpellID(key)
	if not spellID then
		return nil
	end
	-- Pooled per key: this is on the render path for every placeholder slot. See
	-- ns:AcquireDisplayInfo in BuffEngine.lua for why sharing is safe here.
	local info = ns:AcquireDisplayInfo(key)
	if not entry then
		-- Phase 57.4: a Suggested class-buff tile (an untracked metaReminder key) answers with the
		-- spell's real icon and name and the table's duration, so the tile tooltip reads right and
		-- the entry AddSuggestedTracker creates inherits a real label.
		local metaDef = ns:KeyNumericID(key, ns.KIND.META_REMINDER) and ns:MetaReminderDef(spellID)
		if metaDef then
			info.icon = ns:GetSpellIcon(spellID)
			info.label = ns:SpellLabel(spellID)
			info.duration = metaDef.duration or 0
			info.spellID = spellID
			return info
		end
		info.icon = 134400
		info.label = "Spell " .. tostring(spellID)
		info.duration = 0
		info.spellID = spellID
		return info
	end
	info.icon = ns:GetSpellIcon(spellID)
	info.label = entry.label or ("Spell " .. tostring(spellID))
	info.duration = entry.duration
	info.spellID = spellID
	return info
end

-- Expose for future extension and testing.
ns.UserSpellProviderMixin = UserSpellProviderMixin

-- Static lookup: spellID -> { duration, itemID } for tracked on-use trinkets (D-08).
local TRINKET_SPELLS = {
	-- Light Company Guidon
	[1259633] = { duration = 15, itemID = 249344 },
	-- Vaelgor's Final Stare
	[1260459] = { duration = 15, itemID = 249346 },
	-- Emberwing Feather
	[1250508] = { duration = 15, itemID = 250144 },
	-- Algeth'ar Puzzle Box
	[383781] = { duration = 20, itemID = 193701 },
	-- Echo of L'ura
	[250768] = { duration = 45, itemID = 151340 },
	-- Radiant Sunstone
	[1254624] = { duration = 20, itemID = 252411 },
	-- Freightrunner's Flask
	[1250533] = { duration = 15, itemID = 250215 },
	-- Seed of Radiant Hope
	[1263644] = { duration = 12, itemID = 250254 },
	-- Void Execution Mandate
	[1250557] = { duration = 20, itemID = 250225 },
}

-- Static lookup: spellID -> { duration, itemID } for tracked damage potions.
local POT_SPELLS = {
	-- Light's Potential
	[1236616] = { duration = 30, itemID = 241308 },
	-- Potion of Recklessness
	[1236994] = { duration = 30, itemID = 241288 },
	-- Draught of Rampant Abandon
	[1236998] = { duration = 30, itemID = 241292 },
	-- Void-Shrouded Tincture
	[1236551] = { duration = 12, itemID = 241302 },
}

-- Derived at module load: itemID -> true sets (D-11).
local TRINKET_ITEM_IDS = {}
for _, def in pairs(TRINKET_SPELLS) do
	TRINKET_ITEM_IDS[def.itemID] = true
end
local POT_ITEM_IDS = {}
for _, def in pairs(POT_SPELLS) do
	POT_ITEM_IDS[def.itemID] = true
end

-- Still the pot scan's real iteration order (Providers.lua MetaItemPotProviderMixin:RefreshAtRest below).
local POT_FALLBACK_ORDER = { 241308, 241288, 241292, 241302 }

-- Namespace exports for the data tables (consumed by tests and future provider extensions).
ns.TRINKET_SPELLS = TRINKET_SPELLS
ns.POT_SPELLS = POT_SPELLS
ns.TRINKET_ITEM_IDS = TRINKET_ITEM_IDS
ns.POT_ITEM_IDS = POT_ITEM_IDS

-- Reverse lookup: given an itemID, find the matching buff spellID in a spell table.
-- Used by MetaItemTrinketProvider:RefreshAtRest and MetaItemPotProvider:RefreshAtRest to resolve
-- equipped-item/bag-item -> buff-spell. Returns (spellID, duration) on match or (nil, nil) on miss.
local function FindSpellByItemID(spellTable, itemID)
	if not itemID then
		return nil, nil
	end
	for spellID, def in pairs(spellTable) do
		if def.itemID == itemID then
			return spellID, def.duration
		end
	end
	return nil, nil
end

-- META-01 (Phase 27.1, D-09): answers "does this client know any spell in this catalog?" for a
-- spellID-keyed table. Deliberately NOT an inventory or equipment test — the catalogs below
-- resolve via C_Spell.GetSpellInfo on retail even with nothing equipped or bagged, so this must
-- stay a pure client-capability check. A false result means the catalog is unusable on this
-- client, not that the player happens to own nothing.
local function AnyCatalogSpellResolves(catalog)
	for spellID in pairs(catalog) do
		if C_Spell.GetSpellInfo(spellID) then
			return true
		end
	end
	return false
end

-- Phase 27 / D-03/D-04: Shared neutral placeholder for string-keyed providers when nothing
-- resolves at rest. Returns a non-nil table so the `if info then` gates at CDMTab.lua:137 and
-- CDMTab.lua:518 still fire and both Suggested tiles stay draggable — a literal nil would make
-- them permanently un-addable. duration is 0, not nil, because BuffEngine.lua:283 computes
-- `expiresAt = now + info.duration` unconditionally inside its own `if info then`; a nil
-- duration would throw there. 0 is the codebase's existing unresolved-duration sentinel
-- (see the no-entry branch of the numeric-key provider's GetDisplayInfo above; CDMTab.lua:98's
-- duration > 0 check).
-- fallbackIcon (Phase 43.1) replaces the question mark where the caller has something more
-- useful to draw. It changes the PICTURE only: spellID stays nil and duration stays 0, so
-- "unresolved" still means unresolved everywhere that tests it, and D-05's rule against guessing
-- a spell from an unmatched item is untouched.
local function UnresolvedDisplayInfo(key, label, fallbackIcon)
	local info = ns:AcquireDisplayInfo(key)
	info.icon = fallbackIcon or 134400
	info.label = label
	info.duration = 0
	info.spellID = nil
	return info
end

-- Lust data tables. Consumed by MetaSkillLustProvider:OnTrigger (below) and ScanActiveTimersForCancellation
-- (via proc.aliveBuffs).

-- Maps Sated-family debuff spellID -> corresponding lust buff spellID.
ns.SATED_DEBUFF_TO_LUST = {
	[57724] = 2825, -- Sated -> Bloodlust
	[57723] = 32182, -- Exhaustion -> Heroism (covers Heroism + Drums)
	[80354] = 80353, -- Temporal Displacement -> Time Warp
	[390435] = 390386, -- Exhaustion (Evoker) -> Fury of the Aspects
	[264689] = 264667, -- Fatigued -> Primal Rage (Hunter pet)
}

-- D-12: Demoted from ns.* export to module-local. Only MetaSkillLustProvider reads it at OnTrigger time
-- to populate proc.aliveBuffs. BuffEngine no longer consumes it (cancellation reads proc.aliveBuffs
-- directly — no SHARED_LUST_BUFFS lookup from BuffEngine after Phase 22).
local SHARED_LUST_BUFFS_LOCAL = {
	[32182] = { 32182, 1243972 }, -- Heroism + Void-touched Drums share Exhaustion (57723)
	[2825] = { 2825 }, -- Bloodlust
	[264667] = { 264667, 466904 }, -- Primal Rage + Harrier's Cry (MM Hunter) share Fatigued
	[80353] = { 80353 }, -- Time Warp
	[390386] = { 390386 }, -- Fury of the Aspects
}

-- Provider-local class -> lust spellID map (D-18 Phase 23).
-- Previously ns.* exported for CDMTab's Suggested section; CDMTab migrated to
-- ns:GetDisplayInfoForKey(ns.META_KEY.LUST) in Phase 23 Plan 23-02 — no external readers remain.
local CLASS_LUST_SPELL = {
	SHAMAN = 2825, -- Bloodlust
	MAGE = 80353, -- Time Warp
	EVOKER = 390386, -- Fury of the Aspects
}

-- Hunter uses Primal Rage by default; MM Hunter (spec ID 254) uses Harrier's Cry.
local function GetHunterLustSpell()
	local specIndex = GetSpecialization()
	if specIndex then
		local specID = GetSpecializationInfo(specIndex)
		if specID == 254 then -- Marksmanship
			return 466904 -- Harrier's Cry
		end
	end
	return 264667 -- Primal Rage (BM/Survival)
end

-- MetaItemTrinketProviderMixin (Phase 18, D-05) — handles trinket on-use cast detection.
-- Keyed by the canonical meta key TRINKET_KEY (D-01); proc.aliveBuffs drives cancellation scan (Phase 22).
-- Does NOT read equipment or inventory APIs (PITFALL-5) — icons come from C_Spell.GetSpellInfo via ns:GetSpellIcon.
local MetaItemTrinketProviderMixin = {}

function MetaItemTrinketProviderMixin:GetEventInterests()
	return { "UNIT_SPELLCAST_SUCCEEDED" }
end

-- Args from UNIT_SPELLCAST_SUCCEEDED: unit, castGUID, spellID
function MetaItemTrinketProviderMixin:OnTrigger(event, unit, _, spellID)
	if event ~= "UNIT_SPELLCAST_SUCCEEDED" then
		return nil
	end
	if unit ~= "player" then
		return nil
	end
	if type(spellID) ~= "number" then
		return nil
	end

	local trinketDef = TRINKET_SPELLS[spellID]
	if not trinketDef then
		return nil
	end

	local metaEntry = ns.db and ns.db.trackedBuffs and ns.db.trackedBuffs[TRINKET_KEY]
	if not metaEntry or metaEntry.section == "hidden" then
		return nil
	end

	local now = GetTime()
	local spellInfo = C_Spell.GetSpellInfo(spellID)
	local label = (spellInfo and spellInfo.name) or metaEntry.label or "Trinket"

	local proc = ns:AcquireProc(TRINKET_KEY)
	proc.key = TRINKET_KEY -- D-01 canonical meta key
	proc.spellID = spellID -- numeric cast spell (D-03)
	proc.duration = trinketDef.duration
	proc.expiresAt = now + trinketDef.duration
	proc.startedAt = now
	proc.section = metaEntry.section or "bars"
	proc.layoutOrder = metaEntry.layoutOrder
	proc.label = label
	proc.aliveBuffs = ns:AcquireAliveBuffs(TRINKET_KEY, spellID) -- D-05: cancel when the buff is absent
	return proc
end

-- D-13: Minimal at-rest cache — only { spellID, duration }. Icon/label DERIVED in GetDisplayInfo
-- via ns:GetSpellIcon + C_Spell.GetSpellInfo. Single source of truth: spellID is the key.
MetaItemTrinketProviderMixin.atRest = { spellID = nil, duration = nil }

-- D-14: Scans equipped INVSLOT_TRINKET1/2; reverse-looks up to buff spellID. Writes ONLY
-- { spellID, duration } to cache; leaves it honestly nil when no equipped trinket matches
-- TRINKET_ITEM_IDS (Phase 27 / D-05 — no unconditional hardcoded fallback assignment).
-- D-17/D-18: ns:RefreshProvidersAtRest wrapper combat-gates; defensive double-gate here for any
-- future caller that invokes RefreshAtRest directly.
-- PITFALL-5: inventory APIs here, NEVER in GetDisplayInfo.
function MetaItemTrinketProviderMixin:RefreshAtRest()
	if InCombatLockdown() then
		return
	end
	local trinketItemID
	-- Phase 43.1: the first equipped trinket, whether or not the catalog knows it, purely so the
	-- unresolved tile has something better than a question mark to draw. It is NOT a guess about
	-- which buff the trinket procs -- spellID and duration below are still left honestly nil when
	-- the catalog cannot answer, which is D-05's rule and stays intact. Showing the equipped
	-- item's icon for an item-backed tile is what the CDM does too (ItemUtil.GetEquipSlotTexture,
	-- used by GetSpellTexture for an equipSlot entry).
	local fallbackIcon
	for _, slot in ipairs({ INVSLOT_TRINKET1, INVSLOT_TRINKET2 }) do
		local equipped = GetInventoryItemID("player", slot)
		if equipped and not fallbackIcon and GetInventoryItemTexture then
			local texture = GetInventoryItemTexture("player", slot)
			if not issecretvalue(texture) and texture then
				fallbackIcon = texture
			end
		end
		if equipped and TRINKET_ITEM_IDS[equipped] then
			trinketItemID = equipped
			break
		end
	end
	local spellID, duration = FindSpellByItemID(TRINKET_SPELLS, trinketItemID)
	self.atRest.spellID = spellID
	self.atRest.duration = duration
	self.atRest.fallbackIcon = fallbackIcon
end

-- D-04/D-05/D-06/D-07/D-16: Read cache; derive icon + label from spellID; return real duration.
-- Phase 27 / D-03/D-04: if the cache is unpopulated (no equipped trinket resolved), returns the
-- neutral placeholder below — never a CSV-order guess, and still never nil.
function MetaItemTrinketProviderMixin:GetDisplayInfo(key)
	local spellID = self.atRest.spellID
	local duration = self.atRest.duration
	if not spellID then
		-- The equipped trinket's own icon when there is one, resolved at rest -- never an
		-- inventory call from here (PITFALL-5). Falls back to the question mark when nothing is
		-- equipped at all, which is then the honest answer rather than a gap.
		return UnresolvedDisplayInfo(TRINKET_KEY, "Trinket", self.atRest.fallbackIcon)
	end
	local spellInfo = C_Spell.GetSpellInfo(spellID)
	local info = ns:AcquireDisplayInfo(TRINKET_KEY)
	info.icon = ns:GetSpellIcon(spellID)
	info.label = (spellInfo and spellInfo.name) or "Trinket"
	info.duration = duration
	info.spellID = spellID
	return info
end

-- META-01: trinket tiles stay visible whenever any spell in TRINKET_SPELLS resolves on this
-- client, regardless of whether a matching trinket is actually equipped (D-09).
function MetaItemTrinketProviderMixin:HasResolvableCatalog()
	return AnyCatalogSpellResolves(TRINKET_SPELLS)
end

local MetaItemTrinketProvider = CreateFromMixins(SpellProviderBaseMixin, MetaItemTrinketProviderMixin)

-- MetaItemPotProviderMixin (Phase 18, D-05) — handles damage pot cast detection.
-- Keyed by the canonical meta key POT_KEY (D-01); proc.aliveBuffs drives cancellation scan (Phase 22).
local MetaItemPotProviderMixin = {}

function MetaItemPotProviderMixin:GetEventInterests()
	return { "UNIT_SPELLCAST_SUCCEEDED" }
end

function MetaItemPotProviderMixin:OnTrigger(event, unit, _, spellID)
	if event ~= "UNIT_SPELLCAST_SUCCEEDED" then
		return nil
	end
	if unit ~= "player" then
		return nil
	end
	if type(spellID) ~= "number" then
		return nil
	end

	local potDef = POT_SPELLS[spellID]
	if not potDef then
		return nil
	end

	local metaEntry = ns.db and ns.db.trackedBuffs and ns.db.trackedBuffs[POT_KEY]
	if not metaEntry or metaEntry.section == "hidden" then
		return nil
	end

	local now = GetTime()
	local spellInfo = C_Spell.GetSpellInfo(spellID)
	local label = (spellInfo and spellInfo.name) or metaEntry.label or "Damage Pot"

	local proc = ns:AcquireProc(POT_KEY)
	proc.key = POT_KEY
	proc.spellID = spellID -- numeric cast spell
	proc.duration = potDef.duration
	proc.expiresAt = now + potDef.duration
	proc.startedAt = now
	proc.section = metaEntry.section or "bars"
	proc.layoutOrder = metaEntry.layoutOrder
	proc.label = label
	proc.aliveBuffs = ns:AcquireAliveBuffs(POT_KEY, spellID) -- D-06
	return proc
end

-- D-13: Minimal at-rest cache.
MetaItemPotProviderMixin.atRest = { spellID = nil, duration = nil }

-- D-14: Scans bags via C_Item.GetItemCount in CSV order; first count>0 wins. Leaves the cache
-- honestly nil when no bagged potion matches (Phase 27 / D-05 — no unconditional hardcoded
-- fallback assignment).
-- D-17/D-18: combat-gated.
function MetaItemPotProviderMixin:RefreshAtRest()
	if InCombatLockdown() then
		return
	end
	local potItemID
	for _, itemID in ipairs(POT_FALLBACK_ORDER) do
		if (C_Item.GetItemCount(itemID) or 0) > 0 then
			potItemID = itemID
			break
		end
	end
	local spellID, duration = FindSpellByItemID(POT_SPELLS, potItemID)
	self.atRest.spellID = spellID
	self.atRest.duration = duration
end

-- D-04/D-05/D-06/D-07/D-16. Phase 27 / D-03/D-04: unpopulated cache returns the neutral
-- placeholder below — never a CSV-order guess, and still never nil.
function MetaItemPotProviderMixin:GetDisplayInfo(key)
	local spellID = self.atRest.spellID
	local duration = self.atRest.duration
	if not spellID then
		-- The CDM's own combat-potion icon rather than a question mark. A constant, not a scan:
		-- generic item cooldowns are identified by spell category and the CDM shows one fixed
		-- icon per category without naming the item, so this IS the right picture even when no
		-- specific potion has been resolved.
		return UnresolvedDisplayInfo(POT_KEY, "Damage Pot", ns.SPELL_CATEGORY_ICON[ns.SPELL_CATEGORY_COMBAT_POTION])
	end
	local spellInfo = C_Spell.GetSpellInfo(spellID)
	local info = ns:AcquireDisplayInfo(POT_KEY)
	info.icon = ns:GetSpellIcon(spellID)
	info.label = (spellInfo and spellInfo.name) or "Damage Pot"
	info.duration = duration
	info.spellID = spellID
	return info
end

-- META-01: pot tiles stay visible whenever any spell in POT_SPELLS resolves on this client,
-- regardless of whether a matching potion is actually bagged (D-09).
function MetaItemPotProviderMixin:HasResolvableCatalog()
	return AnyCatalogSpellResolves(POT_SPELLS)
end

local MetaItemPotProvider = CreateFromMixins(SpellProviderBaseMixin, MetaItemPotProviderMixin)

-- MetaSkillLustProviderMixin (Phase 19, D-01) — handles lust debuff detection via UNIT_AURA.
-- Independent concrete mixin extending SpellProviderBaseMixin; NOT shared with other providers.
-- Registered at position 3 in ns.providers (before UserSpellProvider) — satisfies PROV-01.
--
-- Gate handling (D-09/D-10/D-11):
--   * NO top-level C_Secrets.ShouldAurasBeSecret() check — Sated debuff spellIDs are Blizzard-allowlisted
--     as safe to read even when secrets are active. This is the original LUST-01 rationale.
--   * addedAuras is iterated ONLY when readable — the whole UNIT_AURA payload is secret while aura
--     restrictions are active, so OnTrigger falls back to reading the Sated debuffs by spell ID.
--   * Per-entry issecretvalue(aura.spellId) defensive check IS preserved on the readable path —
--     required in case the individual aura spellId itself is a secret-value opaque handle.
--   * No preview gate at all — providers run normally while preview is up. In v0.2.3 the caller
--     guarded StartLustTimer behind a global preview flag; no such flag exists any more. Phase 21
--     (LIFE-03) made preview ADDITIVE instead: ns:StartAllPreviewTimers writes to its own
--     ns.previewTimers table and skips any key a real proc already owns, so a provider firing
--     during preview needs no gate to win — it simply wins.
--
-- No-restart guard (D-12): provider-internal. If ns.activeTimers[LUST_KEY] exists and has not expired,
-- return nil without writing a new proc. Dispatcher remains dumb — no "no-refresh" mode.
local MetaSkillLustProviderMixin = {}

local LUST_DURATION = 40

-- Shared ActiveProc builder for both detection paths (D-08 shape).
-- startedAt is when the lust buff went out: GetTime() for a freshly added Sated debuff, or the
-- Sated debuff's derived application time on the fallback path.
local function BuildLustProc(entry, lustSpellID, startedAt)
	local lustInfo = C_Spell.GetSpellInfo(lustSpellID)
	local lustLabel = (lustInfo and lustInfo.name) or "Lust / Heroism"
	if ns.debugLogging then
		print("|cff00ccffTBT Debug|r: Lust detected (spellID " .. lustSpellID .. "), timer started.")
	end
	local proc = ns:AcquireProc(LUST_KEY)
	proc.key = LUST_KEY
	proc.spellID = lustSpellID -- numeric (D-03); was the LUST_KEY string
	proc.duration = LUST_DURATION
	proc.expiresAt = startedAt + LUST_DURATION
	proc.startedAt = startedAt
	proc.section = entry.section or "bars"
	proc.layoutOrder = entry.layoutOrder
	proc.label = lustLabel
	-- D-07. SHARED_LUST_BUFFS_LOCAL's lists are module constants shared across every cast, so
	-- they are assigned by reference and never wiped; only the fallback is pooled.
	proc.aliveBuffs = SHARED_LUST_BUFFS_LOCAL[lustSpellID] or ns:AcquireAliveBuffs(LUST_KEY, lustSpellID)
	return proc
end

-- Derives when an aura was applied from its own duration/expirationTime. Returns nil when either
-- field is secret or the aura carries no duration (permanent auras).
local function GetAuraAppliedAt(aura)
	local duration, expirationTime = aura.duration, aura.expirationTime
	if issecretvalue(duration) or issecretvalue(expirationTime) then
		return nil
	end
	if not duration or duration <= 0 or not expirationTime or expirationTime <= 0 then
		return nil
	end
	return expirationTime - duration
end

-- Fallback used when the UNIT_AURA payload is secret: read the Sated debuffs by spell ID, which
-- stays legal for the never-secret spells (ns:ReadPlayerAura asks first). Presence alone is not
-- enough — Sated lingers ~600s after a 40s lust, so the aura's own application time decides whether
-- the lust it came from is still up: no phantom timers off the Sated tail, and a lust that landed
-- before we could read it still gets the correct remaining time.
local function ScanSatedBySpellID(entry, now)
	for satedID, lustSpellID in pairs(ns.SATED_DEBUFF_TO_LUST) do
		local aura, readable = ns:ReadPlayerAura(satedID)
		if readable and aura then
			local appliedAt = GetAuraAppliedAt(aura)
			if appliedAt and appliedAt + LUST_DURATION > now then
				return BuildLustProc(entry, lustSpellID, appliedAt)
			end
		end
	end
	return nil
end

function MetaSkillLustProviderMixin:GetEventInterests()
	return { "UNIT_AURA" }
end

-- Args from UNIT_AURA: unit (string), updateInfo (table with addedAuras field)
-- Scans updateInfo.addedAuras when readable, otherwise reads the Sated debuffs by spell ID.
-- Returns the first Sated-matching proc (single proc, not a list per D-08), or nil if no match /
-- no-restart guard trips / entry hidden / aura data unreadable.
function MetaSkillLustProviderMixin:OnTrigger(event, unit, updateInfo)
	if event ~= "UNIT_AURA" then
		return nil
	end
	if unit ~= "player" then
		return nil
	end
	if not updateInfo then
		return nil
	end

	-- Entry guard: require a user-configured LUST_KEY entry not in hidden section.
	local entry = ns.db and ns.db.trackedBuffs and ns.db.trackedBuffs[LUST_KEY]
	if not entry or entry.section == "hidden" then
		return nil
	end

	-- No-restart guard (D-12): don't overwrite an already-running lust proc.
	local existing = ns.activeTimers and ns.activeTimers[LUST_KEY]
	if existing and existing.expiresAt and existing.expiresAt > GetTime() then
		return nil
	end

	-- Fast path: scan addedAuras for a Sated-family debuff. First match wins.
	-- Readability is checked on the LIST, not per entry — ipairs on a secret table errors before
	-- any per-entry guard could run.
	local addedAuras = updateInfo.addedAuras
	if ns:CanReadTable(addedAuras) then
		for _, aura in ipairs(addedAuras) do
			-- D-10: per-entry secret check; table index with aura.spellId only if safe.
			if not issecretvalue(aura.spellId) then
				local lustSpellID = ns.SATED_DEBUFF_TO_LUST[aura.spellId]
				if lustSpellID then
					return BuildLustProc(entry, lustSpellID, GetTime())
				end
			end
		end
		return nil
	end

	-- Readable payload carrying no additions: nothing could have been applied, skip the poll.
	if not issecretvalue(addedAuras) and addedAuras == nil then
		return nil
	end

	-- Payload is secret (in combat): fall back to the by-spell-ID Sated read.
	return ScanSatedBySpellID(entry, GetTime())
end

-- D-04/D-05/D-06/D-07: Class-aware fresh resolution — no cache needed. Hunter uses MM-spec-aware
-- helper; others use static class map; default 2825 (Bloodlust) if class unknown.
-- RefreshAtRest stays as base no-op (D-14) — this method is always cheap.
function MetaSkillLustProviderMixin:GetDisplayInfo(key)
	local _, classFilename = UnitClass("player")
	local lustSpellID
	if classFilename == "HUNTER" then
		lustSpellID = GetHunterLustSpell()
	else
		lustSpellID = CLASS_LUST_SPELL[classFilename] or 2825
	end
	if not lustSpellID then
		return nil
	end
	local spellInfo = C_Spell.GetSpellInfo(lustSpellID)
	local info = ns:AcquireDisplayInfo(LUST_KEY)
	info.icon = ns:GetSpellIcon(lustSpellID)
	info.label = (spellInfo and spellInfo.name) or "Lust / Heroism"
	info.duration = LUST_DURATION
	info.spellID = lustSpellID
	return info
end

-- META-01: cannot reuse AnyCatalogSpellResolves — SHARED_LUST_BUFFS_LOCAL's values are variant
-- arrays, not definition tables, so this walks primaries and variants directly. The MM-Hunter
-- variant 466904 is a spell GetDisplayInfo can actually name, so it must be part of the test.
function MetaSkillLustProviderMixin:HasResolvableCatalog()
	for primarySpellID, variants in pairs(SHARED_LUST_BUFFS_LOCAL) do
		if C_Spell.GetSpellInfo(primarySpellID) then
			return true
		end
		for _, variantSpellID in ipairs(variants) do
			if C_Spell.GetSpellInfo(variantSpellID) then
				return true
			end
		end
	end
	return false
end

local MetaSkillLustProvider = CreateFromMixins(SpellProviderBaseMixin, MetaSkillLustProviderMixin)

-- Class buffs as built-in reminders (Phase 57.4, MREM-01..03; retail rows Phase 64, MREM-04/05).
-- Each row carries a client tag (forever / retail / both) read against ns.CLIENT_IS_FOREVER only
-- (PROJECT.md Key Decision 2026-09-30); "is it known" alone is not enough, because 6673, 465 and
-- 21562 exist on Forever with another meaning. An off-client row is never registered, so a placed
-- one reads as an orphan. Forever spell IDs are from the user (2026-09-29). The class and name on each row are
-- reference comments only and are never saved ("class and name are to be noted for future
-- reference on the code"). The aura ID is the row's auraID, else its spell ID (Phase 64: 474750
-- watches 474754, 364342 watches 381748); the user verifies each in game with TBT's ID tooltip.
--
-- Deliberately NOT here (user decision 2026-09-29): the shaman totems Strength of Earth (25361)
-- and Windfury (10609) are left out because their auras have different IDs from the casts.
--
-- Also not here (user, 2026-11-09, Phase 82): detection and tracking skills such as Detect
-- Invisibility, Track Beasts and Find Herbs/Minerals (MREM-17 was dropped); Soul Link, which needs
-- a "pet is out" load rule; and Sanctity Aura, which is not on the Forever paladin list and is
-- added only if a Forever paladin sees it.
--
-- Group versions count (user, 2026-11-09, RALT-05/06): the 2026-09-29 decision that group versions
-- do not count was reversed. On Forever, Arcane Brilliance, Prayer of Fortitude, Prayer of Spirit,
-- Gift of the Wild and the Greater Blessings now count as the buff being present, and every rank
-- another player can apply is listed too (RALT-07), as alternatives in the Forever block after the
-- rows. IDs are from research §12.2/§12.3 (.planning/research/FOREVER-REMINDERS.md).
--
-- On Forever every rank the character knows counts, through the rank family (ns:ResolveRankFamily;
-- a metaReminder is rank-covering wherever ns.CLIENT_HAS_SPELL_RANKS). Retail has no ranks, so a
-- retail row watches its single aura ID (Phase 64 review CR-01/WR-01). A row's duration is in
-- minutes; 0 = no timer (aura only).
--
-- In-game verification (internal notes only; the public doc carries no verified column): the
-- original Mage, Paladin and Warlock rows were tested in game on 2026-09-29 (57.4-HUMAN-UAT), and
-- Ice Armor, Mage Armor and the familiar scroll on 2026-11-09 (Phase 85), and Well-Rested with the
-- sleeping bag on 2026-11-10 (Phase 89). Every other row keeps "(unverified in game)" in its
-- trailing comment; the v0.5.6 and v0.5.7 rows ship on community feedback.
-- Righteous Fury (25780, added in Phase 57.5) assumes its aura ID equals its spell ID.
--
-- Shadowform (15473) was dropped on 2026-11-09 (Phase 85): it is a form like a druid's, not a buff
-- to be reminded of. A placed one is an orphan per the WR-02 rule below.
--
-- Blessing of Sanctuary (20914) was removed on 2026-09-29 (Phase 57.5, RALT-03): it no longer
-- exists on Forever. A placed one is an orphan per the WR-02 rule below -- greyed, "no longer
-- offered", with no data deleted.
--
-- Blessing of Salvation (1038; Greater Blessing of Salvation 25895) and Blessing of Light (19979;
-- Greater Blessing of Light 25890) were removed on 2026-11-09 (Phase 80, MREM-06): they no longer
-- exist on Forever. Revoker, a blessing that existed only on Forever for a while (no spell ID
-- recorded), is gone as well. A placed 1038 or 19979 is an orphan per the WR-02 rule below --
-- greyed, "no longer offered", with no data deleted. This note exists so they can be restored if
-- Blizzard brings them back; they are deliberately kept out of the public reminders doc.
--
-- Alternatives (RALT-03, Phase 57.5): a MetaReminderGroup after the rows makes its members list
-- each other as alternatives ("Also satisfied by", RALT-01), so any one member present or cast
-- satisfies every member's reminder. ns:ApplyMetaReminderDef applies them from here; user input
-- never reaches a built-in's alternatives. The v0.5.6 group calls are Forever-only and live in one
-- `if ns.CLIENT_IS_FOREVER then ... end` block after the rows (RALT-04).
--
-- This table is a metaReminder's one source of truth: ns:ApplyMetaReminderDef rewrites the entry's
-- derived fields from it at every ns:RebuildCastIndex, so a changed row needs no migration.
-- Changing a row's spell ID (or removing a row) is different: the key is "metaReminder:<spellID>",
-- so a saved entry for the old ID becomes an orphan. It is not loaded and its TBT tab tile says
-- to remove it (review WR-02); the new ID is offered in Suggested as a separate reminder.
--
-- Review doc (DOC-07): docs/REMINDERS.md lists every row, group member and alternative here with
-- Wowhead links for human review. A row or group change updates that file too, and
-- `node scripts/reminders-doc-check.js` proves the two agree (Phase 84 re-runs it).
local META_REMINDER_DEFS = {}
local metaReminderDefsBySpellID = {}
local metaReminderOfferSlots = {}

-- Load-time only: builds one row and indexes it. knownID is the spell the load rule and the
-- Suggested offer ask (the buff itself unless named); petBook adds the pet spellbook to the
-- row's rank family; castID is the spell a click casts (nil = the row's own spellID, false = none).
-- opts is nil or a load-time table: client ("forever", "retail" or "both"; nil = "forever"), auraID
-- (nil = the aura is the spell ID) and allyCast (true = a click does not force the player as unit),
-- and useItems: an ordered list of { itemID, minLevel } pairs, highest tier first and never sorted,
-- that a click on the reminder picks from (the first one in the bags the player's level allows,
-- CLICK-07); nil for every other row. Each pair's third field, the "item:<id>" click attribute,
-- is filled in here at load, so ReminderClick.lua's PickUseItem builds no string per flush.
-- offerItem is nil or an item ID: when set, the Suggested offer asks whether that item is in the
-- bags instead of whether knownID is known (SBAG-02), and the load rule loads the row without
-- asking a known spell (SBAG-03). Two rows set it: Well-Rested (the Cozy Sleeping Bag) and
-- Headmaster's Charge (the staff). offerSlot is nil or an inventory slot number; when set (with
-- offerItem), the Suggested offer asks whether offerItem is equipped in that slot instead of in the
-- bags (HCHG-02), and a click uses that slot, only while the item is equipped there (HCHG-04). Its
-- click attribute string, def.slotAttr, is built here once at load. Only Headmaster's Charge sets it.
-- This is the ONE point where a row is kept off a client: an unregistered row is neither offered
-- nor loaded (an already-placed entry for it is an orphan via ns:IsOrphanMetaReminder). Existing
-- Forever rows need no argument because nil means forever.
local function MetaReminderRow(spellID, minutes, knownID, petBook, castID, opts)
	local client = opts and opts.client or "forever"
	local isForever = ns.CLIENT_IS_FOREVER == true
	if not (client == "both" or (client == "forever" and isForever) or (client == "retail" and not isForever)) then
		return
	end
	local useItems = opts and opts.useItems or nil
	if useItems then
		for i = 1, #useItems do
			useItems[i][3] = "item:" .. useItems[i][1]
		end
	end
	local offerSlot = opts and opts.offerSlot or nil
	local def = {
		auraID = opts and opts.auraID or nil,
		allyCast = opts ~= nil and opts.allyCast == true,
		useItems = useItems,
		offerItem = opts and opts.offerItem or nil,
		offerSlot = offerSlot,
		slotAttr = offerSlot and tostring(offerSlot) or nil,
		spellID = spellID,
		duration = minutes > 0 and minutes * 60 or nil,
		knownID = knownID or spellID,
		petBook = petBook == true,
		castID = castID == nil and spellID or castID,
		key = ns:TrackerKey(ns.KIND.META_REMINDER, spellID),
	}
	META_REMINDER_DEFS[#META_REMINDER_DEFS + 1] = def
	metaReminderDefsBySpellID[spellID] = def
	if offerSlot then
		metaReminderOfferSlots[offerSlot] = true
	end
end

-- Load-time only (RALT-03, Phase 57.5): every listed row's def.alternatives becomes a fresh array
-- of the OTHER IDs in the group, in argument order. Called after the rows it names. The def's
-- array is never handed out: ns:ApplyMetaReminderDef gives each entry a copy (57.5 review IN-03).
local function MetaReminderGroup(...)
	local ids = { ... }
	for i = 1, #ids do
		local def = metaReminderDefsBySpellID[ids[i]]
		if def then
			local others = {}
			for j = 1, #ids do
				if j ~= i then
					others[#others + 1] = ids[j]
				end
			end
			def.alternatives = others
		end
	end
end

MetaReminderRow(1459, 60, nil, nil, nil, { client = "both" }) -- Mage: Arcane Intellect, same ID and duration on Forever and retail
MetaReminderRow(7301, 30) -- Mage: Frost Armor
MetaReminderRow(10220, 30) -- Mage: Ice Armor
MetaReminderRow(22783, 30) -- Mage: Mage Armor
MetaReminderRow(1302303, 60, 1296017, nil, false, { useItems = { { 277493, 25 }, { 277483, 16 }, { 275069, 5 } } }) -- Mage: Familiar scroll; keyed on the Cat aura 1302303; any tier (Cat 1302303, Frog 1302285, Rat 1296202) satisfies it; loads when Comprehend Scroll 1296017 is known (no familiar is a known spell); no cast spell, a click uses the best usable scroll in the bags (CLICK-07)
MetaReminderRow(10938, 60) -- Priest: Power Word: Fortitude (unverified in game)
MetaReminderRow(27841, 60) -- Priest: Divine Spirit (top vanilla rank; ranks 14752, 14818, 14819 resolve through the rank family by name; Discipline talent, so the row is offered only to a priest who knows a rank; 60 min per the user, unverified in game)
MetaReminderRow(9885, 60) -- Druid: Mark of the Wild (unverified in game)
MetaReminderRow(9910, 10) -- Druid: Thorns (unverified in game)
MetaReminderRow(25289, 3) -- Warrior: Battle Shout (unverified in game)
MetaReminderRow(20906, 30) -- Hunter: Trueshot Aura (unverified in game)
MetaReminderRow(11767, 0, 688, true, false) -- Warlock: Blood Pact (the imp's; loads when Summon Imp 688 is known; no cast spell: the imp casts it, so no click action (CLICK-06))
MetaReminderRow(20217, 60) -- Paladin: Blessing of Kings
MetaReminderRow(25291, 60) -- Paladin: Blessing of Might
MetaReminderRow(25290, 60) -- Paladin: Blessing of Wisdom
MetaReminderRow(25780, 30) -- Paladin: Righteous Fury (aura ID = spell ID, unverified)

-- Warlock armors (Phase 82, MREM-08): Demon Armor and Demon Skin; grouped in the Forever block.
MetaReminderRow(11735, 30) -- Warlock: Demon Armor (MREM-08) (unverified in game)
MetaReminderRow(696, 30) -- Warlock: Demon Skin (MREM-08) (unverified in game)
-- Shaman shields (Phase 82, MREM-09): Lightning Shield and Water Shield; grouped in the Forever block.
MetaReminderRow(10432, 10) -- Shaman: Lightning Shield (MREM-09; 3 charges, so it can drop before the timer) (unverified in game)
MetaReminderRow(408510, 10) -- Shaman: Water Shield (MREM-09; Restoration talent; a reused ID, check in game) (unverified in game)
-- Priest buffs (Phase 82, MREM-10/14/16): Inner Fire and Shadowguard are self-only; Shadow
-- Protection can come from another priest, so its ranks are listed in the Forever block.
MetaReminderRow(10952, 10) -- Priest: Inner Fire (MREM-10) (unverified in game)
MetaReminderRow(19312, 10) -- Priest: Shadowguard (MREM-14; Troll; the known-spell rule offers it only to a priest who knows it) (unverified in game)
MetaReminderRow(10958, 10) -- Priest: Shadow Protection (MREM-16; situational) (unverified in game)
-- Paladin auras (Phase 82 MREM-11, Phase 87 PAURA-01): one row per aura, keyed on its top rank,
-- permanent; the Forever block groups them with every rank, so any aura up hides them all (PAURA-02).
-- None of these IDs is a retail row ID (PAURA-04).
MetaReminderRow(10293, 0) -- Paladin: Devotion Aura (MREM-11; permanent; keyed on 10293, never the retail Devotion row's ID 465, which is Forever rank 1 and only an alternative here) (unverified in game)
MetaReminderRow(10301, 0) -- Paladin: Retribution Aura (PAURA-01; permanent) (unverified in game)
MetaReminderRow(19746, 0) -- Paladin: Concentration Aura (PAURA-01; permanent; one rank) (unverified in game)
MetaReminderRow(19896, 0) -- Paladin: Shadow Resistance Aura (PAURA-01; permanent) (unverified in game)
MetaReminderRow(19898, 0) -- Paladin: Frost Resistance Aura (PAURA-01; permanent) (unverified in game)
MetaReminderRow(19900, 0) -- Paladin: Fire Resistance Aura (PAURA-01; permanent) (unverified in game)
-- Hunter aspects (Phase 82 MREM-12, Phase 87.1 HASP-01): one row per aspect, keyed on its top rank,
-- permanent, each offered to a hunter who knows a rank of it; the Forever block groups them with
-- every rank, so any aspect up hides them all (HASP-02). Viper and Falcon never count.
MetaReminderRow(25296, 0) -- Hunter: Aspect of the Hawk (MREM-12; permanent) (unverified in game)
MetaReminderRow(13163, 0) -- Hunter: Aspect of the Monkey (HASP-01; permanent; one rank) (unverified in game)
MetaReminderRow(5118, 0) -- Hunter: Aspect of the Cheetah (HASP-01; permanent; one rank) (unverified in game)
MetaReminderRow(13159, 0) -- Hunter: Aspect of the Pack (HASP-01; permanent; one rank) (unverified in game)
MetaReminderRow(20190, 0) -- Hunter: Aspect of the Wild (HASP-01; permanent; rank 2, rank 1 is 20043) (unverified in game)
MetaReminderRow(13161, 0) -- Hunter: Aspect of the Beast (HASP-01; permanent; Forever ranks 1299445-1299447 are in the group and the name family) (unverified in game)
-- Mage situational pair (Phase 82, MREM-15): Amplify Magic and Dampen Magic; grouped in the Forever block.
MetaReminderRow(10170, 10) -- Mage: Amplify Magic (MREM-15; situational) (unverified in game)
MetaReminderRow(10174, 10) -- Mage: Dampen Magic (MREM-15; situational) (unverified in game)
-- Demonic Sacrifice (Phase 82, MREM-13): last, the only row with a separate aura ID.
MetaReminderRow(18788, 120, nil, nil, nil, { auraID = 18789 }) -- Warlock: Demonic Sacrifice (MREM-13; the cast 18788 carries no buff, the row watches aura 18789; a click casts 18788) (unverified in game)
-- Well-Rested (Phase 86, SBAG-01..04): the Cozy Sleeping Bag, offered while it is in the bags.
MetaReminderRow(429959, 120, nil, nil, false, { offerItem = 211527, useItems = { { 211527, 1 } } }) -- General: Well-Rested (the Cozy Sleeping Bag 211527; offered while the bag is in the bags and loaded on every character, SBAG-02/03; no cast spell, a click uses the bag, CLICK-07; the bag only unfurls, the buff arrives after a minute of rest and stacks to 3, so the aura, not the click, hides the reminder)
-- Headmaster's Charge (Phase 90, HCHG-01..04): the staff 13937, offered while it is equipped in the main hand.
MetaReminderRow(18264, 15, nil, nil, false, { offerItem = 13937, offerSlot = 16 }) -- General: Headmaster's Charge (+20 Intellect party buff from the staff 13937, main hand, 10 min cooldown; offered while the staff is equipped, HCHG-02, and loaded on every character once placed, HCHG-03; no cast spell, a click uses main-hand slot 16 only while the staff is there, HCHG-04; anyone's staff applies 18264, so the aura hides it)

-- The retail rows (user data 2026-09-30, MREM-04/MREM-05).
-- Arcane Familiar trade-off: a cast of 1459 starts only the Arcane Intellect row (the cast index
-- holds one owner per spell), so the familiar's reminder hides through its aura 210126 (UNIT_AURA
-- and the post-cast re-check); listing 1459 as its alternative would wrongly let Arcane Intellect
-- alone satisfy it.
MetaReminderRow(210126, 60, 205022, nil, 1459, { client = "retail" }) -- Mage: Arcane Familiar; keyed on its aura 210126 so it never collides with metaReminder:1459; loads when talent 205022 is known; a click casts Arcane Intellect 1459, which grants the familiar
MetaReminderRow(21562, 60, nil, nil, nil, { client = "retail" }) -- Priest: Power Word: Fortitude
MetaReminderRow(1126, 60, nil, nil, nil, { client = "retail" }) -- Druid: Mark of the Wild (1126 is the druid's spell; 102046, from the original table, is a same-named non-player spell no druid knows, so that row was never offered)
MetaReminderRow(474750, 60, nil, nil, nil, { client = "retail", auraID = 474754, allyCast = true }) -- Druid: Symbiotic Relationship (aura 474754; cast on your target)
MetaReminderRow(6673, 60, nil, nil, nil, { client = "retail" }) -- Warrior: Battle Shout
MetaReminderRow(462854, 60, nil, nil, nil, { client = "retail" }) -- Shaman: Skyfury
MetaReminderRow(192106, 60, nil, nil, nil, { client = "retail" }) -- Shaman: Lightning Shield (user, 2026-10-01; aura ID = spell ID)
MetaReminderRow(364342, 60, nil, nil, nil, { client = "retail", auraID = 381748 }) -- Evoker: Blessing of the Bronze (aura 381748)
MetaReminderRow(369459, 60, nil, nil, nil, { client = "retail", allyCast = true }) -- Evoker: Source of Magic (cast on your target)
MetaReminderRow(465, 0, nil, nil, nil, { client = "retail" }) -- Paladin: Devotion Aura (permanent: no duration, shown once the aura is gone, no lead window)
MetaReminderRow(317920, 0, nil, nil, nil, { client = "retail" }) -- Paladin: Concentration Aura (PAURA-03; permanent) (unverified in game)
MetaReminderRow(32223, 0, nil, nil, nil, { client = "retail" }) -- Paladin: Crusader Aura (PAURA-03; permanent) (unverified in game)

-- Retail paladin auras (PAURA-03): Devotion, Concentration and Crusader are rows, so any one up
-- hides all three. Retribution Aura 183435 is not a row: documented but no longer in the class
-- toolkit (user, 2026-11-10). Declared after the three rows, which it needs.
MetaReminderGroup(465, 317920, 32223)

-- The Forever group block (RALT-04, Phase 80): every Forever group call lives in this one block.
-- 21562, 1459, 1126, 6673 and 465 are Forever ranks and also retail row IDs (1459 is a `both`
-- row), so an ungated call would give retail rows Forever alternatives. Phases 81-82 add their
-- groups inside this block (mage armors, familiar scrolls, the other class rows).
-- MetaReminderGroup gives each listed ID that has a row the others as alternatives; an ID without
-- a row is a one-way alternative. A second call naming the same row REPLACES its alternatives, so
-- a row ID appears in exactly one call here. IDs are from research §12.2/§12.3.
if ns.CLIENT_IS_FOREVER then
	-- Arcane Intellect: ranks 1-5 and Arcane Brilliance (RALT-05, RALT-07)
	MetaReminderGroup(1459, 1460, 1461, 10156, 10157, 23028)
	-- Power Word: Fortitude: ranks 1-6 and Prayer of Fortitude ranks 1-2
	MetaReminderGroup(10938, 1243, 1244, 1245, 2791, 10937, 21562, 21564)
	-- Divine Spirit: ranks 1-4 and Prayer of Spirit
	MetaReminderGroup(27841, 14752, 14818, 14819, 27681)
	-- Mark of the Wild: ranks 1-7 and Gift of the Wild ranks 1-2
	MetaReminderGroup(9885, 1126, 5232, 6756, 5234, 8907, 9884, 21849, 21850)
	-- Thorns: ranks 1-6
	MetaReminderGroup(9910, 467, 782, 1075, 8914, 9756)
	-- Battle Shout: ranks 1-7
	MetaReminderGroup(25289, 6673, 5242, 6192, 11549, 11550, 11551)
	-- Trueshot Aura: ranks 1-3
	MetaReminderGroup(20906, 19506, 20905)
	-- Blood Pact: ranks 1-5; the extra data IDs (7871-7873 and others) are left out until an
	-- in-game ID tooltip shows one on the player (RALT-07)
	MetaReminderGroup(11767, 6307, 7804, 7805, 11766)
	-- The blessings (RALT-06): Kings, Might, Wisdom, the Might ranks, the Wisdom ranks, Greater
	-- Kings, Greater Might, Greater Wisdom. Any one satisfies every blessing reminder; a paladin
	-- holds one own blessing per target. 1038/19979 are retired (see the note in the header).
	MetaReminderGroup(
		20217,
		25291,
		25290,
		19740,
		19834,
		19835,
		19836,
		19837,
		19838,
		19742,
		19850,
		19852,
		19853,
		19854,
		25898,
		25782,
		25916,
		25894,
		25918
	)
	-- The mage armors (MREM-07): Frost, Ice and Mage Armor are mutual alternatives, the game allows
	-- one armor at a time; the rank family covers each armor's lower ranks (they are self-only).
	-- Molten Armor is not learnable on Forever.
	MetaReminderGroup(7301, 10220, 22783)
	-- The familiar (MREM-18): any tier (Cat, Frog, Rat) hides the familiar reminder; 1302285 and
	-- 1296202 have no row, so they are one-way alternatives. Not grouped with Arcane Intellect or
	-- the armors.
	MetaReminderGroup(1302303, 1302285, 1296202)
	-- Warlock armors (MREM-08): Demon Armor and Demon Skin are mutual, one armor at a time
	MetaReminderGroup(11735, 696)
	-- Shaman shields (MREM-09): only one elemental shield at a time
	MetaReminderGroup(10432, 408510)
	-- Shadow Protection (MREM-16, RALT-07): ranks 1-2 and Prayer of Shadow Protection, one-way
	MetaReminderGroup(10958, 976, 10957, 27683)
	-- Paladin auras (MREM-11, PAURA-02, RALT-07): the six aura rows (10293, 10301, 19746, 19896,
	-- 19898, 19900) and every lower rank; any one up hides every aura reminder. Devotion ranks (465
	-- is rank 1 here and the retail row's ID, which is why it is only in this block), Retribution
	-- ranks, Concentration, Shadow/Frost/Fire Resistance ranks. Sanctity Aura is not listed.
	MetaReminderGroup(
		10293,
		465,
		10290,
		643,
		10291,
		1032,
		10292,
		7294,
		10298,
		10299,
		10300,
		10301,
		19746,
		19876,
		19895,
		19896,
		19888,
		19897,
		19898,
		19891,
		19899,
		19900
	)
	-- Hunter aspects (MREM-12, HASP-02): the six aspect rows (Hawk 25296, Monkey 13163, Cheetah
	-- 5118, Pack 13159, Wild 20190, Beast 13161) and every lower or Forever-added rank: Hawk 13165,
	-- 14318, 14319, 14320, 14321, 14322; Wild 20043; Beast 1299445, 1299446, 1299447. Any aspect up
	-- hides every aspect reminder ("Only one Aspect can be active at a time"). Viper and Falcon are
	-- deliberately not listed (not on the Forever hunter list).
	MetaReminderGroup(
		25296,
		13163,
		5118,
		13159,
		20190,
		13161,
		13165,
		14318,
		14319,
		14320,
		14321,
		14322,
		20043,
		1299445,
		1299446,
		1299447
	)
	-- Amplify Magic and Dampen Magic with every rank (MREM-15, RALT-07): any one up hides both
	MetaReminderGroup(10170, 10174, 1008, 8455, 10169, 604, 8450, 8451, 10173)
	-- Demonic Sacrifice, last (MREM-13): the other three sacrifice buffs, one-way; the row watches aura 18789
	MetaReminderGroup(18788, 18790, 18791, 18792)
end

-- The table row for a class-buff spell ID, or nil. One map read.
function ns:MetaReminderDef(spellID)
	return metaReminderDefsBySpellID[spellID]
end

-- The spell the load rule and the Suggested offer ask for a row: the buff itself, except Blood
-- Pact, whose row names Summon Imp. A spell ID with no row answers itself.
function ns:MetaReminderKnownID(spellID)
	local def = metaReminderDefsBySpellID[spellID]
	return def and def.knownID or spellID
end

-- The item a row's Suggested offer asks for and whose load rule asks no known spell (SBAG-02/03), or nil; one map read.
function ns:MetaReminderOfferItem(spellID)
	local def = metaReminderDefsBySpellID[spellID]
	return def and def.offerItem or nil
end

-- The inventory slot an item-offered row's item must be equipped in (Headmaster's Charge: 16), or
-- nil for a row offered from the bags or not offered by an item at all.
function ns:MetaReminderOfferSlot(spellID)
	local def = metaReminderDefsBySpellID[spellID]
	return def and def.offerSlot or nil
end

-- True only for a row whose rank family also reads the pet spellbook (Blood Pact).
function ns:MetaReminderUsesPetBook(spellID)
	local def = metaReminderDefsBySpellID[spellID]
	return def ~= nil and def.petBook == true
end

-- The spell a click on a reminder casts (CLICK-06), or nil for "no click action". A built-in reads
-- its table row (Blood Pact is data: castID = false); a user reminder reads entry.castID, defaulting
-- to its own spell ID when nil, and false when the user emptied the box (no click action). Called by ReminderClick.lua; no API call, no allocation.
function ns:ReminderCastID(entry)
	if not ns:IsReminderEntry(entry) then
		return nil
	end
	local id
	if entry.trackerType == ns.KIND.META_REMINDER then
		local def = metaReminderDefsBySpellID[entry.spellID]
		if not def or def.castID == false then
			return nil
		end
		id = def.castID
	else
		id = entry.castID
		-- false: the user emptied the Cast spell ID box -- no click action, as for Blood Pact.
		if id == false then
			return nil
		end
		if type(id) ~= "number" then
			id = entry.spellID
		end
	end
	if issecretvalue(id) or type(id) ~= "number" or id <= 0 then
		return nil
	end
	return id
end

-- The ordered { itemID, minLevel } list a click on a reminder picks an item from (CLICK-07), or
-- nil; each pair's third field is its "item:<id>" click attribute, built once by MetaReminderRow,
-- the only place a useItems list is built. Only a built-in row carries one (the familiar
-- scrolls and the sleeping bag). Called by ReminderClick.lua's Flush; one map read, no allocation.
function ns:ReminderUseItems(entry)
	if entry.trackerType ~= ns.KIND.META_REMINDER then
		return nil
	end
	local def = metaReminderDefsBySpellID[entry.spellID]
	return def and def.useItems or nil
end

-- For a row with offerSlot (Headmaster's Charge), the slot click attribute built once at load
-- (def.slotAttr) while offerItem is equipped in that slot, else nil; the second value is true so
-- ReminderClick.lua's Flush counts it as an item reminder either way (HCHG-04). nil, false for every
-- other entry, including a nil entry. One map read, plus one guarded call only for a slot row; no
-- allocation. Never "item:<id>": for an unequipped staff that secure action would equip it.
function ns:ReminderEquippedUse(entry)
	if not entry or entry.trackerType ~= ns.KIND.META_REMINDER then
		return nil, false
	end
	local def = metaReminderDefsBySpellID[entry.spellID]
	if not (def and def.offerSlot) then
		return nil, false
	end
	if ns:ItemEquippedInSlot(def.offerItem, def.offerSlot) then
		return def.slotAttr, true
	end
	return nil, true
end

-- Whether a click on a reminder should force the player as the cast unit: nil for the ally-cast
-- rows (Symbiotic Relationship, Source of Magic), "player" for everything else (Phase 63 self-cast).
-- Called by ReminderClick.lua's flush; nil leaves the overlay's unit unset so the game's default
-- targeting applies (a friendly target receives the cast); no API call, no allocation.
function ns:ReminderCastUnit(entry)
	if entry.trackerType == ns.KIND.META_REMINDER then
		local def = metaReminderDefsBySpellID[entry.spellID]
		if def and def.allyCast then
			return nil
		end
	end
	return "player"
end

-- Rewrites a metaReminder entry's derived fields from its table row. The table is the one source
-- of truth; this runs from ns:RebuildCastIndex every rebuild, before any index reads the entry.
-- An entry whose row was removed (or re-keyed) keeps its saved copy untouched and is never loaded
-- (ns:IsOrphanMetaReminder, review WR-02). Each field is written only when different.
-- The data is fixed: rank-covering wherever the client has spell ranks (MREM-03; Forever), the aura
-- ID comes from the row (nil = the spell ID), and no aura-loss opt-out or cross-spell rule applies.
-- Phase 64 review CR-01/WR-01: retail has no ranks, so there a metaReminder is NOT rank-covering and
-- watches its single aura ID like a retail userReminder. Forcing coverage on retail made the
-- name-matched spellbook scan pull the Arcane Familiar talent 205022 into its own watch list, and
-- rebuilt retail families uncached on every in-combat SPELLS_CHANGED. Reads the existing
-- ns.CLIENT_HAS_SPELL_RANKS answer (no new flavour comparison); a retail entry saved with
-- coverAllRanks = true by the earlier Phase 64 build is cleared here on its next rebuild.
-- Alternatives (RALT-03, Phase 57.5) come from the table only, never from user input, and a row
-- with no group clears them. This runs before
-- ns:RebuildDetailedRuleIndex reads them, in the same ns:RebuildCastIndex.
-- 57.5 review IN-03: the entry gets its OWN copy of the row's array, never the def's table, so an
-- in-place edit of a saved list can never reach the def or another row of the blessing group. The
-- copy is made only when the entry's list differs by content (the first rebuild after the row
-- changed); a saved copy that already matches is kept, so a rebuild allocates nothing.
function ns:ApplyMetaReminderDef(entry)
	local def = metaReminderDefsBySpellID[entry.spellID]
	if not def then
		return
	end
	if entry.duration ~= def.duration then
		entry.duration = def.duration
	end
	local covers = ns.CLIENT_HAS_SPELL_RANKS == true or nil
	if entry.coverAllRanks ~= covers then
		entry.coverAllRanks = covers
	end
	if entry.auraID ~= def.auraID then
		entry.auraID = def.auraID
	end
	if entry.keepOnAuraLoss ~= nil then
		entry.keepOnAuraLoss = nil
	end
	if entry.endOnCast ~= nil then
		entry.endOnCast = nil
	end
	if entry.castID ~= nil then
		entry.castID = nil
	end
	-- ns:SameIDList / ns:CopyIDList (Core.lua, 57.5 review IN-03); a def's array is always a proper
	-- sequence (MetaReminderGroup builds it).
	if entry.alternatives ~= def.alternatives and not ns:SameIDList(entry.alternatives, def.alternatives) then
		entry.alternatives = def.alternatives and ns:CopyIDList(def.alternatives)
	end
end

-- The Reminders tab's Suggested offer: the metaReminder keys for every row this character knows,
-- in table order. Render-time, called only by the Reminders tab's Suggested section (CDM open and
-- after a drag), never per frame; the rank families it needs are cached in ns.endRuleFamilies
-- (shared with the cast rules through ns:CastRuleFamily) until the next SPELLS_CHANGED. The table
-- holds only the rows tagged for this client (MREM-04/05), so the offer needs no flavour gate of its own. Fails closed: a row never read readably is not
-- offered; any known rank offers the row. Rebuilt into a module-level array, never a fresh table.
-- A row with offerItem (Well-Rested) is offered while that item is in the bags instead of when a
-- spell is known (SBAG-02). No memo applies: this list is rebuilt on every ns:RefreshTBTSections
-- (every CDM open, every drag), and a BAG_UPDATE while the CDM is open already redraws through
-- ns:MarkItemCatalogueDirty; ns:IsSuggestedKeyResolvable's memo covers only ns.SUGGESTED_KEYS. So
-- the offer follows the bag arriving or leaving with no new event hook.
-- A row with offerSlot (Headmaster's Charge) is offered while the item is equipped in that slot
-- (HCHG-02). Core's PLAYER_EQUIPMENT_CHANGED branch redraws through ns:MarkItemCatalogueDirty for
-- that slot, because BAG_UPDATE is not ordered after the slot update and does not fire for a change
-- that touches no bag.
local metaReminderSuggestionKeys = {}

-- Whether the bags hold at least one of the item: the one guarded count read shared by the
-- Suggested offer (SBAG-02) and ReminderClick.lua's PickUseItem (CLICK-07). A missing API, a failed
-- call or a secret or non-number count all mean no. Never called per frame; no allocation.
function ns:ItemInBags(itemID)
	if not (C_Item and C_Item.GetItemCount) then
		return false
	end
	local ok, count = pcall(C_Item.GetItemCount, itemID)
	return ok and not issecretvalue(count) and type(count) == "number" and count > 0
end

-- Whether the item is equipped in the inventory slot: the one guarded equipped read shared by the
-- Suggested offer (HCHG-02) and ReminderClick.lua's Flush through ns:ReminderEquippedUse (HCHG-04).
-- A missing API, a failed call or a secret or non-number item ID all mean no. Never called per
-- frame; no allocation.
function ns:ItemEquippedInSlot(itemID, slot)
	if not GetInventoryItemID then
		return false
	end
	local ok, equipped = pcall(GetInventoryItemID, "player", slot)
	return ok and not issecretvalue(equipped) and type(equipped) == "number" and equipped == itemID
end

-- Whether an offer row asks this inventory slot: one table read. Read by Core's
-- PLAYER_EQUIPMENT_CHANGED branch; the set is empty on retail, so it is false for every slot there.
function ns:IsMetaReminderOfferSlot(slot)
	if issecretvalue(slot) or type(slot) ~= "number" then
		return false
	end
	return metaReminderOfferSlots[slot] == true
end

function ns:MetaReminderSuggestionKeys()
	wipe(metaReminderSuggestionKeys)
	for _, def in ipairs(META_REMINDER_DEFS) do
		-- SBAG-02/HCHG-02: an item-offered row asks the bags, or the equipped slot when it names one;
		-- every other row asks the known spell.
		local offered
		if def.offerSlot then
			offered = ns:ItemEquippedInSlot(def.offerItem, def.offerSlot)
		elseif def.offerItem then
			offered = ns:ItemInBags(def.offerItem)
		else
			offered = ns:ResolveSpellKnown(def.knownID, false) == true
		end
		if offered then
			metaReminderSuggestionKeys[#metaReminderSuggestionKeys + 1] = def.key
		end
	end
	return metaReminderSuggestionKeys
end

-- Bag-derived consumables catalogue (ITEM-01/ITEM-08, Phase 46). Keyed by itemID, never by bag
-- and slot -- bag/slot is positional and shifts when stacks split or bags are sorted, so it is
-- only how items are DISCOVERED, not their identity. A duplicated itemID across several bag
-- slots collapses to one catalogue row.
--
-- Five module-level tables, wiped and refilled by ns:RefreshItemCatalogue, never reallocated:
-- itemCatalogueIDs is the final, ascending, admitted list; itemCatalogueIcons/Counts are
-- itemID-keyed side tables; itemCatalogueSeen is scratch-only, used to de-dup the bag walk
-- before classification and carries no meaning once the scan ends; itemUseSpellToID (Phase 47,
-- D-01) is keyed by the item's USE-SPELL ID and holds the itemID, the opposite direction of every
-- other table here. An arriving UNIT_SPELLCAST_SUCCEEDED carries a spellID, not an itemID, and
-- this is what lets MetaItemBagProviderMixin:OnTrigger recognise a landed item use from that spellID
-- alone. Capturing it costs no extra API call: C_Item.GetItemSpell is already called below as half
-- of the ITEM-08 taxonomy filter, and its second return (the use-spell ID) was previously thrown
-- away.
--
-- ns:RefreshTBTSections has eleven call sites and redraws Suggested on every CDM open and after
-- every drag, add, move and delete -- the same lesson ns:IsSuggestedKeyResolvable's memo records.
-- The render path must read these tables and never call
-- ns:RefreshItemCatalogue itself; Plan 02 owns the dirty-flag-driven trigger that decides when a
-- rescan actually happens.
local itemCatalogueIDs = {}
local itemCatalogueIcons = {}
local itemCatalogueCounts = {}
local itemCatalogueSeen = {}
local itemCatalogueDirty = true
local itemUseSpellToID = {}

-- itemID -> icon fileID, for items that are TRACKED but not in the player's bags.
--
-- Separate from itemCatalogueIcons on purpose, and not merged into it: that table IS the
-- catalogue, and the Suggested section offers exactly what it holds (ITEM-02). Writing a
-- not-held item's icon into it would make the item offer itself as Suggested for an item the
-- player cannot use -- the phantom tile ns:ItemDisplayInfo's header says it exists to prevent.
-- This table feeds display only, and nothing iterates it.
--
-- Memoised because ns:GetDisplayInfoForKey is on the CDM tab's render path, which redraws on
-- every open and every drag, and the item tile loop's own comment sets the standard: "no
-- C_Container/C_Item call belongs on this render path". One GetItemInfoInstant per distinct
-- tracked-but-unheld itemID per session, and never once for an item that is in the bags.
--
-- `false` is a memoised MISS, distinct from nil meaning "not looked up yet" -- an item the client
-- cannot resolve at all must not be re-asked on every render either.
local itemIconFallback = {}

-- Runtime tracked-item count store (Phase 47, D-03). Keyed by the TRACKER KEY ("metaItem:<itemID>"),
-- not by itemID -- the opposite of itemCatalogueCounts above. Runtime-only and deliberately never
-- persisted, for the same reason ns.cooldownStarts is not: a count drifts while logged out
-- through mail, the bank or an alt, and there is no way to check it while offline.
--
-- Deliberately NOT itemCatalogueCounts: that table is wipe()d and refilled from a live bag walk
-- every rescan and holds NO ENTRY AT ALL for a zero-stock item -- reusing it would silently break
-- ITEM-09 (tile survives the stack reaching zero) the moment a rescan runs. This table is never
-- wiped by ns:RefreshItemCatalogue and is the only correct source for a tracked item's count.
local itemTrackedCounts = {}

-- Phase 98 (FPOT-01/FPOT-04): the Forever item families behind metaItem:potHealth, potMana,
-- potRejuv, and (Phase 102, user 2026-12-01) potDiscolored, healthstone and manaGem. Forever item IDs
-- only, verified on wowhead.com/forever. The Discolored Healing Potion line (4596 and Forever's
-- 247239-247242, 241650) is its own family, never mixed into Health. Within each `items` list the
-- ORDER IS THE TIE-BREAK at equal required level (earlier wins); the pick itself ranks by the
-- runtime required level, never by position. Healthstones (every rank, each with its two Improved
-- Healthstone variants) and Mana Gems are listed strongest first, so the strongest held one wins
-- whatever level they require. `class` marks a family only that class can make: it loads only on
-- that class (Core.lua's load rule) and is suggested only there. Excluded by name: Combat Healing
-- Potion, Combat Mana Potion, the Battleground Draughts and Wildvine Potion (classic-era items, not
-- Forever additions, not family-named). The field is named `items` so
-- scripts/reminders-doc-check.js never parses it. Required levels are NOT stored: they are read at
-- runtime from C_Item.GetItemInfo. Empty on retail, so every structure derived below is empty there
-- too.
local POTION_FAMILY_DEFS = {}
if ns.CLIENT_IS_FOREVER then
	POTION_FAMILY_DEFS = {
		{
			key = ns.META_KEY.POT_HEALTH,
			label = "Health Potion",
			items = { 118, 858, 929, 1710, 3928, 13446 },
		},
		{
			key = ns.META_KEY.POT_DISCOLORED,
			label = "Discolored Healing Potion",
			items = { 4596, 247239, 247240, 247241, 247242, 241650 },
		},
		{
			key = ns.META_KEY.POT_MANA,
			label = "Mana Potion",
			items = { 2455, 3385, 3827, 6149, 13443, 13444 },
		},
		{
			key = ns.META_KEY.POT_REJUV,
			label = "Rejuvenation Potion",
			items = { 2456, 18253 },
		},
		{
			key = ns.META_KEY.HEALTHSTONE,
			label = "Healthstone",
			-- Major, Greater, Healthstone, Lesser, Minor; each rank's Improved (2/2, 1/1) first.
			items = {
				19013,
				19012,
				9421,
				19011,
				19010,
				5510,
				19009,
				19008,
				5509,
				19007,
				19006,
				5511,
				19005,
				19004,
				5512,
			},
		},
		{
			key = ns.META_KEY.MANA_GEM,
			label = "Mana Gem",
			class = "MAGE",
			-- Mana Ruby, Citrine, Jade, Agate.
			items = { 8008, 8007, 5513, 5514 },
		},
	}
end

-- Derived once at file load from POTION_FAMILY_DEFS. ns.POTION_FAMILY_KEYS is every family key in
-- table order; potionFamilyDefByKey maps key -> def and potionItemFamilyKey maps itemID -> family
-- key. ns.potionFamilyKeySet and ns.potionFamilyClass are Core.lua's tables.
ns.POTION_FAMILY_KEYS = {}
local potionFamilyDefByKey = {}
local potionItemFamilyKey = {}
for _, def in ipairs(POTION_FAMILY_DEFS) do
	ns.POTION_FAMILY_KEYS[#ns.POTION_FAMILY_KEYS + 1] = def.key
	potionFamilyDefByKey[def.key] = def
	ns.potionFamilyKeySet[def.key] = true
	ns.potionFamilyClass[def.key] = def.class
	for _, itemID in ipairs(def.items) do
		potionItemFamilyKey[itemID] = def.key
	end
end

-- The family keys the Cooldowns tab's Suggested section offers, in table order: every family but
-- a class-only one on another class. Refilled per call (never reassigned), like
-- ns:ProcSuggestionKeys; the class never changes in a session, so the answer is stable.
local familySuggestionKeys = {}
function ns:PotionFamilySuggestionKeys()
	wipe(familySuggestionKeys)
	local _, classFile = UnitClass("player")
	for _, def in ipairs(POTION_FAMILY_DEFS) do
		if def.class == nil or def.class == classFile then
			familySuggestionKeys[#familySuggestionKeys + 1] = def.key
		end
	end
	return familySuggestionKeys
end

-- Runtime-only pick state (never persisted, never written to ns.db):
--   potionMinLevel           itemID -> required level, memoised only on a readable answer
--   potionMinLevelRequested  itemID -> true once RequestLoadItemDataByID was asked (once a session)
--   potionItemUseSpell       itemID -> use-spell (memo)
--   potionUseSpellToItem     use-spell -> itemID (the decrement provider's one lookup)
--   potionFamilyBest         family key -> picked itemID, or nil when none is held and usable
--   potionFamilyCount        family key -> the picked item's count, 0 when none
--   potionPlayerLevelHint    the last readable level-event payload, or nil
local potionMinLevel = {}
local potionMinLevelRequested = {}
local potionItemUseSpell = {}
local potionUseSpellToItem = {}
local potionFamilyBest = {}
local potionFamilyCount = {}
local potionPlayerLevelHint = nil
-- family key -> the item the tile shows: the last picked one, kept when the family empties, like
-- the icon. The tooltip shows this item's own tooltip.
local potionFamilyShownItem = {}
-- family key -> the highest rank usable at the player's level, held or not: what a family that has
-- never had anything picked shows (user, 2026-12-01: not the lowest rank).
local potionFamilyUsableItem = {}

-- The required level of one potion, or nil when unknown. In combat (allowLoad falsy) only the memo
-- answers: no API call at all. Out of combat a miss asks the client to load the item's data, at
-- most once per item per session (T-98-04); the arriving load event re-picks. IsUsableItem is
-- never used (locked: measured dynamic on Forever).
local function PotionMinLevel(itemID, allowLoad)
	local cached = potionMinLevel[itemID]
	if cached ~= nil then
		return cached
	end
	if not allowLoad or not C_Item.GetItemInfo then
		return nil
	end
	local _, _, _, _, minLevel = C_Item.GetItemInfo(itemID)
	if not issecretvalue(minLevel) and type(minLevel) == "number" then
		potionMinLevel[itemID] = minLevel
		return minLevel
	end
	if potionMinLevelRequested[itemID] == nil and C_Item.RequestLoadItemDataByID then
		potionMinLevelRequested[itemID] = true
		pcall(C_Item.RequestLoadItemDataByID, itemID)
	end
	return nil
end

-- The player's level for the pick: the larger of UnitLevel and the last level-event payload (which
-- UnitLevel may lag behind inside PLAYER_LEVEL_UP), whichever is readable, or nil.
local function PotionPlayerLevel()
	local level = UnitLevel("player")
	if issecretvalue(level) or type(level) ~= "number" then
		level = nil
	end
	local hint = potionPlayerLevelHint
	if level and hint then
		return math.max(level, hint)
	end
	return level or hint
end

-- The one per-family pick, shared by the full refresh and the in-combat re-pick. The best item is
-- the HELD item with the highest required level at or below `level`; the strict greater-than keeps
-- the earlier-listed item at equal level. The same rule over every item, held or not, gives the
-- usable rank shown while nothing was ever picked. skipItemID (the potion just used) is left out because the
-- bag count may not have caught up with the use yet. Allocation-free.
local function PickPotionFamily(def, level, allowLoad, skipItemID)
	local items = def.items
	local best, bestCount, bestMinLevel = nil, 0, -1
	local usable, usableMinLevel = nil, -1
	for i = 1, #items do
		local itemID = items[i]
		if allowLoad and potionItemUseSpell[itemID] == nil then
			local _, useSpellID = C_Item.GetItemSpell(itemID)
			if not issecretvalue(useSpellID) and type(useSpellID) == "number" then
				potionItemUseSpell[itemID] = useSpellID
				potionUseSpellToItem[useSpellID] = itemID
			end
		end
		local minLevel = PotionMinLevel(itemID, allowLoad)
		if minLevel ~= nil and minLevel <= level then
			if minLevel > usableMinLevel then
				usable = itemID
				usableMinLevel = minLevel
			end
			if itemID ~= skipItemID and minLevel > bestMinLevel then
				local count = C_Item.GetItemCount(itemID)
				if not issecretvalue(count) and type(count) == "number" and count > 0 then
					best = itemID
					bestCount = count
					bestMinLevel = minLevel
				end
			end
		end
	end

	local key = def.key
	potionFamilyBest[key] = best
	potionFamilyCount[key] = bestCount

	-- Icon: the picked rank's; with nothing held, the highest usable rank's until something was
	-- ever picked (rank 1 while no required level is known yet); a previously picked icon is kept
	-- when the family empties. The tooltip follows the same item.
	if usable then
		potionFamilyUsableItem[key] = usable
	end
	if best then
		potionFamilyShownItem[key] = best
	end
	local iconItemID = best
	if not iconItemID and potionFamilyShownItem[key] == nil then
		iconItemID = potionFamilyUsableItem[key]
		if not iconItemID and ns.potionFamilyIcon[key] == nil then
			iconItemID = items[1]
		end
	end
	if iconItemID then
		local _, _, _, _, icon = C_Item.GetItemInfoInstant(iconItemID)
		if not issecretvalue(icon) and type(icon) == "number" then
			ns.potionFamilyIcon[key] = icon
		end
	end

	-- A tracked family shows its count from the tracked-count store: 0, never nil, when none held.
	if ns.db and ns.db.trackedBuffs and ns.db.trackedBuffs[key] then
		itemTrackedCounts[key] = bestCount
	end
end

-- Phase 98 (FPOT-01): re-picks every potion family. levelOverride is a level-event payload; a
-- readable one is kept as the level hint so a later rebuild (which passes none) cannot undo it
-- while UnitLevel still lags. In combat the pick uses cached required levels only. A no-op on
-- retail, where the family table is empty.
function ns:RefreshPotionFamilies(levelOverride)
	if POTION_FAMILY_DEFS[1] == nil then
		return
	end
	if not issecretvalue(levelOverride) and type(levelOverride) == "number" then
		potionPlayerLevelHint = levelOverride
	end
	local level = PotionPlayerLevel()
	if not level then
		return
	end
	local allowLoad = not InCombatLockdown()
	for i = 1, #POTION_FAMILY_DEFS do
		PickPotionFamily(POTION_FAMILY_DEFS[i], level, allowLoad, nil)
	end
	ns:MarkCooldownsDirty()
end

-- The picked rank's count for a family key, 0 when none is held (or on retail).
function ns:PotionFamilyCount(key)
	return potionFamilyCount[key] or 0
end

-- The item a family tile stands for: the picked (or last picked) one, else the highest usable rank,
-- else the family's first item.
-- Nil for any key that is not a family key. Hover-time: the meta tooltip shows this item's tooltip.
function ns:PotionFamilyItemID(key)
	local def = potionFamilyDefByKey[key]
	if not def then
		return nil
	end
	return potionFamilyShownItem[key] or potionFamilyUsableItem[key] or def.items[1]
end

-- True when itemID belongs to a potion family; false for a secret or non-number and on retail.
function ns:IsPotionFamilyItem(itemID)
	if issecretvalue(itemID) or type(itemID) ~= "number" then
		return false
	end
	return potionItemFamilyKey[itemID] ~= nil
end

-- Phase 98: called once, at tracker creation, by AddSuggestedTracker (Plan 02), modelled on
-- ns:SeedItemTracker. The refresh writes the tracked count (the entry already exists); the
-- cooldown is seeded from the picked item, or rank 1 (every Forever potion shares one cooldown).
-- The picked item ID and icon are never written to the entry.
function ns:SeedPotionFamilyTracker(key, entry)
	local def = potionFamilyDefByKey[key]
	if not entry or not def then
		return
	end
	ns:RefreshPotionFamilies()

	local start, duration, enable = C_Item.GetItemCooldown(potionFamilyBest[key] or def.items[1])
	local readableStart = not issecretvalue(start) and type(start) == "number"
	local readableDuration = not issecretvalue(duration) and type(duration) == "number"
	local readableEnable = not issecretvalue(enable) and enable
	if readableStart and readableDuration and readableEnable and duration > 0 then
		entry.duration = duration
		ns.cooldownStarts[key] = start
	else
		-- Creation rule, as ns:SeedItemTracker: a brand-new tracker has no stamp to preserve.
		ns.cooldownStarts[key] = nil
	end
end

-- Rebuilds the consumables catalogue unconditionally and clears the dirty flag. No return value.
-- Never call this from a render path -- see the header comment above.
-- Phase 98 (FPOT-01): ends by re-picking the potion families, so the Suggested tiles read a fresh pick.
function ns:RefreshItemCatalogue()
	wipe(itemCatalogueIDs)
	wipe(itemCatalogueIcons)
	wipe(itemCatalogueCounts)
	wipe(itemCatalogueSeen)
	wipe(itemUseSpellToID)

	-- Discovery: every distinct itemID currently held, bag 0 (backpack) through bag 5 (the
	-- retail/Forever reagent bag). Literal integers, not Enum.BagIndex.* -- the literals are
	-- what TBT's own probe measured working on Forever 1.60.1, and Enum.BagIndex's presence on
	-- that client is unproven. A bag the player does not have (e.g. no reagent bag) simply
	-- returns 0 slots, a data-absence condition rather than a flavour branch.
	for bag = 0, 5 do
		-- Guarded like every other API read in this function, and for a sharper reason: this one
		-- is a LOOP BOUND. A secret or nil here raises inside the `for` itself, and the raise
		-- lands after wipe() has already emptied the catalogue but before itemCatalogueDirty is
		-- cleared at the end -- so the catalogue would be left empty AND permanently dirty, and
		-- every following BAG_UPDATE would re-enter and re-raise instead of degrading. Skipping
		-- an unreadable bag loses at most that bag's rows on this pass.
		local numSlots = C_Container.GetContainerNumSlots(bag)
		if issecretvalue(numSlots) or type(numSlots) ~= "number" then
			numSlots = 0
		end
		for slot = 1, numSlots do
			local id = C_Container.GetContainerItemID(bag, slot)
			if not issecretvalue(id) and type(id) == "number" then
				itemCatalogueSeen[id] = true
			end
		end
	end

	-- Classification: taxonomy only, per the locked filter (D-02) -- classID ==
	-- Enum.ItemClass.Consumable (0) with subClassID ~= Enum.ItemConsumableSubclass.Bandage (7), or
	-- classID == Enum.ItemClass.Tradegoods (7) of any subclass -- and a use-spell exists. Trade Goods
	-- joined on 2026-12-01: Forever classes Dark Rune (20520) and Demonic Rune (12662) as Trade Goods /
	-- Other (7/11), with a use-spell, and the Consumable-only filter hid them (user's /dump). A trade
	-- good without a use-spell (plain reagents) is still left out by the use-spell test. Literal
	-- 0/7 for the same Forever-unverified-Enum reason as the bag range above. No item-name matching
	-- anywhere -- it would break on a non-English client.
	for itemID in pairs(itemCatalogueSeen) do
		local _, _, _, _, icon, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
		if
			not issecretvalue(classID)
			and type(classID) == "number"
			and not issecretvalue(subClassID)
			and type(subClassID) == "number"
			and ((classID == 0 and subClassID ~= 7) or classID == 7)
		then
			local _, useSpellID = C_Item.GetItemSpell(itemID)
			-- issecretvalue() BEFORE the truthiness test: a secret non-nil spellID is truthy
			-- under a naive "if useSpellID then", which would admit an item on false evidence.
			if not issecretvalue(useSpellID) and useSpellID then
				itemCatalogueIDs[#itemCatalogueIDs + 1] = itemID

				-- D-01: capture the use-spell -> itemID map here, at no extra API cost -- this
				-- read already happened as half the taxonomy filter above. The surviving value
				-- has only been proven non-secret and truthy so far; MetaItemBagProviderMixin:OnTrigger
				-- compares it against a numeric event spellID, so it is gated on
				-- type() == "number" as well before being trusted as a table key.
				if type(useSpellID) == "number" then
					-- Collision detection (CONTEXT.md leaves this to discretion): two catalogued
					-- items sharing one use-spell is a known, accepted gap -- last writer wins --
					-- but it is cheap to notice, so log it under the existing debug flag rather
					-- than guess. Never surfaces to a user with debug logging off. This is a new,
					-- self-contained print and does not call, extend or relocate Core.lua's
					-- protected debug cast/item log (D-06).
					local occupant = itemUseSpellToID[useSpellID]
					if occupant ~= nil and occupant ~= itemID and ns.debugLogging then
						print(
							"|cff00ccffTBT Debug|r: use-spell "
								.. useSpellID
								.. " collides between item "
								.. occupant
								.. " and item "
								.. itemID
								.. " -- last writer wins."
						)
					end
					itemUseSpellToID[useSpellID] = itemID
				end

				-- Reuse the icon this same GetItemInfoInstant call already returned rather than
				-- a second C_Item.GetItemIconByID call: GetItemInfoInstant's icon is documented
				-- non-nilable once the call succeeds, and the reuse costs zero extra API calls.
				if not issecretvalue(icon) and type(icon) == "number" then
					itemCatalogueIcons[itemID] = icon
				end

				-- The API's own aggregate, not a per-slot sum -- it already de-duplicates across
				-- every bag a stack of this item might be split across.
				local count = C_Item.GetItemCount(itemID)
				if not issecretvalue(count) and type(count) == "number" then
					itemCatalogueCounts[itemID] = count
				end
			end
		end
	end

	-- Ascending, deterministic and locale-free -- itemID order is stable across bag sorts, where
	-- bag-walk order is not, and C_Item.GetItemNameByID can return nothing before an item is
	-- cached, which rules out sorting by name.
	table.sort(itemCatalogueIDs)

	-- B1: the wipe above drops every use-spell entry, including those for TRACKED items. A
	-- tracked item at zero stock is absent from the bag walk entirely (the ITEM-09 case), so
	-- refilling from the bags alone would silently un-register exactly the items that most need
	-- to stay registered. Re-register from ns.db.trackedBuffs, which does not depend on the bags.
	ns:RegisterAllTrackedItemUseSpells()

	-- Phase 98 (FPOT-01): a CDM open or a coalesced BAG_UPDATE redraw reads a fresh potion pick.
	ns:RefreshPotionFamilies()

	itemCatalogueDirty = false
end

-- The catalogue's itemID array, ascending, BY REFERENCE. Callers must iterate, never retain or
-- mutate.
function ns:ItemCatalogue()
	return itemCatalogueIDs
end

-- The cached icon fileID for itemID, or nil when it was unreadable at scan time.
function ns:ItemCatalogueIcon(itemID)
	return itemCatalogueIcons[itemID]
end

-- The cached bag count for itemID, or nil when it was unreadable at scan time.
function ns:ItemCatalogueCount(itemID)
	return itemCatalogueCounts[itemID]
end

-- The tracked count for a "metaItem:<itemID>" tracker key, as a number, or nil when no count has
-- ever been readable for it. Read by Display.lua ONLY. This must never be swapped for
-- ns:ItemCatalogueCount -- see itemTrackedCounts' header comment above for why the two tables
-- are not interchangeable (D-03).
function ns:TrackedItemCount(key)
	return itemTrackedCounts[key]
end

-- Called once, at tracker creation, by AddSuggestedTracker (Plan 02). Seeds the tracked count
-- from a guarded C_Item.GetItemCount and seeds entry.duration / ns.cooldownStarts[key] from a
-- guarded C_Item.GetItemCooldown (D-05). No return value.
-- ns:RegisterTrackedItemUseSpell(itemID)
-- Writes one itemID's use-spell into itemUseSpellToID WITHOUT a bag walk.
--
-- Phase 47 code review, BLOCKER B1. The map was originally filled only by
-- ns:RefreshItemCatalogue, which runs only while Blizzard's Cooldown Manager is open
-- (CDMTab.lua:36 and the ns.configOpen-gated rebuild at :66). That is correct for the SUGGESTED
-- list, which only matters when the CDM is on screen -- but the landed-use decrement has to work
-- all session, whether or not the player ever opens that panel. Without this, a player who never
-- opened the CDM got an empty map, and every use of every tracked item silently failed to
-- decrement its count or refresh the shared cooldown, leaving the combat-end reconcile -- itself
-- combat-gated -- as the only correction. That is the opposite of the locked design, where the
-- decrement is the primary mechanism and the reconcile only absorbs drift.
--
-- A tracked item is already known from ns.db.trackedBuffs, so this needs no bag access at all.
function ns:RegisterTrackedItemUseSpell(itemID)
	if issecretvalue(itemID) or type(itemID) ~= "number" then
		return
	end
	local _, useSpellID = C_Item.GetItemSpell(itemID)
	-- issecretvalue() before the truthiness test, per the locked ordering: a secret non-nil
	-- spellID is truthy under a naive `if useSpellID then` and would poison the map with a key
	-- that can never match an arriving cast.
	if not issecretvalue(useSpellID) and useSpellID then
		itemUseSpellToID[useSpellID] = itemID
	end
end

-- ns:RegisterAllTrackedItemUseSpells()
-- Re-registers every tracked item's use-spell. Called on world entry (so a tracker restored from
-- SavedVariables works before the CDM is ever opened) and at the end of ns:RefreshItemCatalogue
-- (whose wipe would otherwise drop tracked entries for any item no longer in the bags -- exactly
-- the zero-stock case ITEM-09 exists to cover).
function ns:RegisterAllTrackedItemUseSpells()
	if not ns.db or not ns.db.trackedBuffs then
		return
	end
	for _, entry in pairs(ns.db.trackedBuffs) do
		if ns:IsBagItemEntry(entry) then
			ns:RegisterTrackedItemUseSpell(entry.itemID)
		end
	end
end

function ns:SeedItemTracker(key, itemID, entry)
	if not entry or type(itemID) ~= "number" then
		return
	end

	-- B1: register the use-spell at creation, so a newly dragged tracker decrements from its very
	-- first use without waiting on a catalogue rescan.
	ns:RegisterTrackedItemUseSpell(itemID)

	-- issecretvalue() BEFORE type(): the locked ordering (T-47-01). A legitimate 0 is a real
	-- answer and must be stored; an unreadable count leaves the key absent so the tile shows no
	-- number rather than a wrong one.
	local count = C_Item.GetItemCount(itemID)
	if not issecretvalue(count) and type(count) == "number" then
		itemTrackedCounts[key] = count
	end

	-- D-05: seed the cooldown too. Creation is the ONE place the degrade rule kept by
	-- ns:RefreshTrackedItemCooldowns below does NOT apply -- a freshly created tracker has no
	-- stamp worth preserving, and a stale ns.cooldownStarts[key] left behind by a previously
	-- deleted tracker of the same itemID would otherwise produce a phantom sweep on this new one.
	-- issecretvalue() before type() on start/duration, and before the truthiness test on enable --
	-- its documented type differs between C_Item and C_Container, so a strict `== true` is wrong.
	local start, duration, enable = C_Item.GetItemCooldown(itemID)
	local readableStart = not issecretvalue(start) and type(start) == "number"
	local readableDuration = not issecretvalue(duration) and type(duration) == "number"
	local readableEnable = not issecretvalue(enable) and enable
	if readableStart and readableDuration and readableEnable and duration > 0 then
		entry.duration = duration
		ns.cooldownStarts[key] = start
	else
		-- Unreadable, disabled, or zero-duration: not an error, "not on cooldown right now" --
		-- but unlike ns:RefreshTrackedItemCooldowns' degrade rule, a brand-new tracker has no
		-- prior stamp to preserve, so clearing here is correct and entry.duration stays at the 0
		-- ns:ItemDisplayInfo already gave it.
		ns.cooldownStarts[key] = nil
	end
end

-- Re-reads C_Item.GetItemCooldown for EVERY tracked item entry and re-stamps it (D-02, D-04).
-- One read per tracked item, not only the item just used -- this is the entire mechanism behind
-- ITEM-05 (a shared cooldown shows up for free), with no spell-category table. Not combat-gated:
-- PATTERNS.md section 8 is explicit that only the count reconcile below is. Allocates nothing;
-- iterates in place. No return value.
-- Phase 98 (FPOT-02): a potion family entry is stamped too, read from the picked item, else rank 1
-- (every Forever potion shares one cooldown, so any family item answers).
function ns:RefreshTrackedItemCooldowns()
	if not ns.db or not ns.db.trackedBuffs then
		return
	end
	for key, entry in pairs(ns.db.trackedBuffs) do
		if ns:IsBagItemEntry(entry) or ns:IsPotionFamilyEntry(entry) then
			local itemID = entry.itemID
			if type(itemID) ~= "number" then
				itemID = potionFamilyBest[key]
				if not itemID then
					local def = potionFamilyDefByKey[key]
					itemID = def and def.items[1]
				end
			end
			if itemID then
				-- issecretvalue() before type()/truthiness -- the same ordering as ns:SeedItemTracker
				-- above, and the worked example this whole project cites (Providers.lua ~line 970).
				local start, duration, enable = C_Item.GetItemCooldown(itemID)
				local readableStart = not issecretvalue(start) and type(start) == "number"
				local readableDuration = not issecretvalue(duration) and type(duration) == "number"
				local readableEnable = not issecretvalue(enable) and enable
				if readableStart and readableDuration and readableEnable and duration > 0 then
					entry.duration = duration
					ns.cooldownStarts[key] = start
				end
				-- On ANY other outcome, leave both exactly as they were -- never clear, never zero,
				-- never error. A zero/unreadable duration means "not on cooldown right now", not an
				-- error, and the existing stamp expires on its own clock inside ApplyUserCooldown
				-- (Display.lua) -- clearing it here is what would break ITEM-09.
			end
		end
	end
end

-- Reconciles every tracked item's count against C_Item.GetItemCount and prunes orphaned keys
-- (D-03). Combat-gated internally, so callers may call it unconditionally from any branch. No
-- return value.
-- Phase 98 (FPOT-01): also re-picks the potion families, which writes the tracked family counts;
-- tracked family keys survive the prune below because they are in ns.db.trackedBuffs.
function ns:ReconcileTrackedItemCounts()
	if InCombatLockdown() then
		return
	end
	if not ns.db or not ns.db.trackedBuffs then
		return
	end

	ns:RefreshPotionFamilies()

	for key, entry in pairs(ns.db.trackedBuffs) do
		if ns:IsBagItemEntry(entry) then
			local count = C_Item.GetItemCount(entry.itemID)
			if not issecretvalue(count) and type(count) == "number" then
				itemTrackedCounts[key] = count
			end
			-- Unreadable: leave the existing value. It is a real answer from a moment the API
			-- could answer, and is a better guess than discarding it on a transient failure.
		end
	end

	-- Prune: a key with no corresponding entry in ns.db.trackedBuffs is what keeps a
	-- deleted-and-re-added tracker from inheriting a stale count. Clearing an existing field
	-- during a pairs traversal of that same table is permitted.
	for key in pairs(itemTrackedCounts) do
		if not ns.db.trackedBuffs[key] then
			itemTrackedCounts[key] = nil
		end
	end

	-- Unconditional: without this the reconcile is invisible -- the render path's
	-- generation-gated block only re-runs when this fires, so the corrected number would never
	-- actually reach the tile.
	ns:MarkCooldownsDirty()
end

-- Sets the dirty flag and returns. Does no scanning work itself -- CDMTab.lua's coalescing
-- consumer (ns:RequestItemCatalogueRebuild) owns deciding when a rescan actually runs. Guarded:
-- CDMTab.lua loads after this file, so the field is nil until it runs; the guard is what makes
-- this file order-independent rather than assuming load order stays fixed.
function ns:MarkItemCatalogueDirty()
	itemCatalogueDirty = true
	if ns.RequestItemCatalogueRebuild then
		ns:RequestItemCatalogueRebuild()
	end
end

-- Whether the catalogue needs a rescan before its next read. Read by Plan 02's coalescing
-- consumer.
function ns:IsItemCatalogueDirty()
	return itemCatalogueDirty
end

-- itemID -> a pooled { icon, label, duration, spellID } table, the same shape every other
-- provider's GetDisplayInfo returns, or nil when itemID is not (or no longer) in the catalogue --
-- neither the icon nor the count accessor has an entry for it -- so a "metaItem:" key for an item
-- the player no longer holds resolves to nil rather than a phantom tile.
--
-- spellID is always nil and duration is always 0: an itemID is not a spellID, and Phase 46 reads
-- no item cooldowns (that is Phase 47's work). Leaving spellID nil is what makes
-- ns:ShowBuffTooltip's type(proc.spellID) == "number" test correctly decline SetSpellByID.
--
-- Pooled via ns:AcquireDisplayInfo, never a fresh table -- this is on the render and hover path,
-- same as UserSpellProviderMixin:GetDisplayInfo above. displayInfoPool (BuffEngine.lua) gains one
-- entry per distinct itemID ever catalogued -- bounded by the player's distinct consumables, tens
-- at most.
function ns:ItemDisplayInfo(itemID)
	local icon = ns:ItemCatalogueIcon(itemID)
	local count = ns:ItemCatalogueCount(itemID)

	-- Reported 2026-09-24: a TRACKED item the character does not hold drew the 134400 question
	-- mark on the CDM tab while its cooldown icon drew correctly. Both halves of that are
	-- explained by the same line -- CDMTab.lua:189-194 -- which stores entry.iconOverride at
	-- creation precisely because "ApplyCachedIcon reads entry.iconOverride straight off the DB
	-- entry and NEVER re-derives it". Display therefore had a stored answer and the tab did not;
	-- the tab re-derives through here, and here read the bag catalogue and nothing else.
	--
	-- Fixed at the source rather than by teaching the tab about iconOverride, because every other
	-- consumer of this function has the same gap: the drag ghost (CDMTab.lua:592), the delete
	-- confirmation, and any future one. An itemID's icon is a static property of the item, not of
	-- whether it is in a bag, so the catalogue was simply the wrong and narrower source.
	--
	-- ITEM-09 is the requirement this restores in the UI: "a tracked item keeps its tile after
	-- the stack reaches zero and the item leaves the player's bags". The tile kept its slot, but
	-- it lost its face.
	if icon == nil then
		local cached = itemIconFallback[itemID]
		if cached == nil then
			-- GetItemInfoInstant returns (itemID, type, subType, equipLoc, icon, classID,
			-- subClassID) -- icon is the fifth, and this is the same call and the same unpacking
			-- ns:RefreshItemCatalogue already uses. "Instant" is load-bearing: it answers from
			-- the client's own cache with no server round trip, so it cannot stall a render.
			local _, _, _, _, instantIcon = C_Item.GetItemInfoInstant(itemID)
			-- issecretvalue() BEFORE type(), the locked ordering, as everywhere else here.
			if not issecretvalue(instantIcon) and type(instantIcon) == "number" then
				cached = instantIcon
			else
				cached = false
			end
			itemIconFallback[itemID] = cached
		end
		if cached then
			icon = cached
		end
	end

	-- Unchanged in meaning: an item with no icon from EITHER source and no count is one this
	-- client knows nothing about, and still resolves to nil rather than a phantom tile.
	if icon == nil and count == nil then
		return nil
	end

	local info = ns:AcquireDisplayInfo(META_ITEM_PREFIX .. itemID)
	info.icon = icon or 134400

	-- issecretvalue() BEFORE type(): the locked ordering. An unreadable name degrades to the
	-- placeholder label rather than erroring -- an item can legitimately have no cached name yet.
	local name = C_Item.GetItemNameByID(itemID)
	if not issecretvalue(name) and type(name) == "string" then
		info.label = name
	else
		info.label = "Item " .. tostring(itemID)
	end

	info.duration = 0
	info.spellID = nil
	return info
end

-- Build the concrete UserSpellProvider by merging base + concrete mixins.
-- CreateFromMixins produces a flat copy; no metatable, no shared state between instances (PITFALL-7 GC-safe).
local UserSpellProvider = CreateFromMixins(SpellProviderBaseMixin, UserSpellProviderMixin)

-- MetaItemBagProviderMixin (Phase 47, D-01) -- ties a landed UNIT_SPELLCAST_SUCCEEDED to the item
-- tracking runtime state built earlier in this file (itemUseSpellToID, itemTrackedCounts,
-- ns:RefreshTrackedItemCooldowns). No hook of any kind is registered anywhere in this phase: the
-- four item-use hooks were measured firing on the button press rather than the landed use and are
-- rejected on the production path (D-01).
local MetaItemBagProviderMixin = {}

function MetaItemBagProviderMixin:GetEventInterests()
	return { "UNIT_SPELLCAST_SUCCEEDED" }
end

-- Args from UNIT_SPELLCAST_SUCCEEDED: unit (string), castGUID (string), spellID (number).
--
-- EVERY PATH RETURNS NIL, UNCONDITIONALLY (T-47-04). ns:DispatchEventToProviders is the single
-- writer of ns.activeTimers for cast-triggered procs and performs NO VALIDATION on what a
-- provider returns (see its own design note below: `if proc then ns.activeTimers[proc.key] =
-- proc end`). The item's own cooldown is a slot (entry.duration and the stamp, written by
-- ns:RefreshTrackedItemCooldowns), never a returned proc -- a truthy return here would create a
-- phantom timer. When the item's buff is on (Phase 76, BUFFCD-07), the same use files a buff
-- proc under the item's own key through ns:StartCooldownBuffFromCast, a side-effect write exactly
-- like a user cooldown's cast; OnTrigger itself still builds no table and acquires no proc.
function MetaItemBagProviderMixin:OnTrigger(event, unit, _, spellID)
	if event ~= "UNIT_SPELLCAST_SUCCEEDED" then
		return nil
	end
	if unit ~= "player" then
		return nil
	end
	if type(spellID) ~= "number" then
		return nil
	end

	-- The lookup that keeps an ordinary player cast cheap: one hash lookup and nothing else.
	-- This MUST come before any table walk (hot-path rule) -- the walk over
	-- ns.db.trackedBuffs lives in ns:RefreshTrackedItemCooldowns, reached only past this point.
	local itemID = itemUseSpellToID[spellID]
	if itemID == nil then
		return nil
	end

	-- Past this point the cast IS a landed use of a catalogued item (D-01).
	local key = META_ITEM_PREFIX .. itemID
	local tracked = ns.db and ns.db.trackedBuffs
	local entry = tracked and tracked[key]
	if entry then
		-- Decrement only when a count is already present -- a nil count means "never readable",
		-- and turning that into 0 would assert something the addon does not know. Clamped at
		-- zero below so the count can never go negative (D-03).
		local current = itemTrackedCounts[key]
		if current ~= nil then
			itemTrackedCounts[key] = math.max(0, current - 1)
		end
	end

	-- Re-read and re-stamp EVERY tracked item's cooldown, not only the one just used -- the whole
	-- of ITEM-05 (D-02, D-04). The stamp taken at this moment is also what keeps a zero-stock
	-- item's sweep running for ITEM-09.
	ns:RefreshTrackedItemCooldowns()
	ns:MarkCooldownsDirty()

	-- Phase 76 (BUFFCD-07): the item's buff starts at the same moment as its cooldown, after the
	-- refresh so the cooldown stamp is current. The key came from itemUseSpellToID, so it names
	-- the item the use-spell map currently holds, not necessarily the item that was used: with
	-- two tracked items sharing one use-spell, the map keeps whichever one
	-- RegisterAllTrackedItemUseSpells wrote last, and that depends on pairs() order over
	-- ns.db.trackedBuffs (last writer wins, accepted by 76-CONTEXT). The hidden-section,
	-- bar-container and buff-off refusals live inside.
	if entry then
		ns:StartCooldownBuffFromCast(key, entry)
	end

	return nil
end

local MetaItemBagProvider = CreateFromMixins(SpellProviderBaseMixin, MetaItemBagProviderMixin)

-- MetaItemPotionFamilyProviderMixin (Phase 98, FPOT-01/FPOT-02) -- the Forever potion families'
-- landed-use decrement and display info. Registered only when the family table is non-empty, so
-- retail casts never visit it.
local MetaItemPotionFamilyProviderMixin = {}

function MetaItemPotionFamilyProviderMixin:GetEventInterests()
	return { "UNIT_SPELLCAST_SUCCEEDED" }
end

-- Args from UNIT_SPELLCAST_SUCCEEDED: unit (string), castGUID (string), spellID (number).
-- EVERY PATH RETURNS NIL (T-47-04): a truthy return would become a phantom timer. Only the shown
-- rank's count drops (a different held rank's use leaves the tile's number alone); when it reaches
-- 0 that one family is re-picked from cached required levels and GetItemCount, skipping the used
-- item, so the tile greys only when the family is truly empty. No table constructor.
function MetaItemPotionFamilyProviderMixin:OnTrigger(event, unit, _, spellID)
	if event ~= "UNIT_SPELLCAST_SUCCEEDED" then
		return nil
	end
	if unit ~= "player" then
		return nil
	end
	if type(spellID) ~= "number" then
		return nil
	end
	local itemID = potionUseSpellToItem[spellID]
	if itemID == nil then
		return nil
	end

	-- Compare use-spells, not item IDs: two potions of a family may share one spell, and
	-- the spell map keeps only one of them.
	local key = potionItemFamilyKey[itemID]
	local tracked = ns.db and ns.db.trackedBuffs
	local shown = key and potionFamilyBest[key]
	if tracked and tracked[key] and shown and potionItemUseSpell[shown] == spellID then
		local current = itemTrackedCounts[key]
		if current ~= nil then
			itemTrackedCounts[key] = math.max(0, current - 1)
			potionFamilyCount[key] = itemTrackedCounts[key]
			if itemTrackedCounts[key] == 0 then
				local level = PotionPlayerLevel()
				if level then
					PickPotionFamily(potionFamilyDefByKey[key], level, false, shown)
				end
			end
		end
	end

	-- A family item's use starts a shared cooldown (potions, healthstones, gems each share
	-- one): re-stamp every tracked item.
	if key then
		ns:RefreshTrackedItemCooldowns()
		ns:MarkCooldownsDirty()
	end

	return nil
end

-- Pooled info for a family key: the picked rank's icon (or rank 1's, memoised at most once per
-- key), duration 0 and spellID nil -- never nil info.
function MetaItemPotionFamilyProviderMixin:GetDisplayInfo(key)
	local def = potionFamilyDefByKey[key]
	if not def then
		return nil
	end
	local icon = ns.potionFamilyIcon[key]
	if icon == nil then
		local _, _, _, _, rankOneIcon = C_Item.GetItemInfoInstant(def.items[1])
		if not issecretvalue(rankOneIcon) and type(rankOneIcon) == "number" then
			ns.potionFamilyIcon[key] = rankOneIcon
			icon = rankOneIcon
		end
	end
	return UnresolvedDisplayInfo(key, def.label, icon or 134400)
end

local MetaItemPotionFamilyProvider = CreateFromMixins(SpellProviderBaseMixin, MetaItemPotionFamilyProviderMixin)

-- Provider registry, one row per kind served (53-CONTEXT "Parsers and constants" — provider names
-- follow the scheme):
--   MetaItemTrinketProvider  -- ns.META_KEY.TRINKET (metaItem)
--   MetaItemPotProvider      -- ns.META_KEY.POT (metaItem)
--   MetaSkillLustProvider    -- ns.META_KEY.LUST (metaSkill)
--   MetaItemBagProvider      -- ns.KIND.META_ITEM bag items, per-itemID (dynamic; never a proc)
--   MetaItemPotionFamilyProvider -- every POTION_FAMILY_DEFS key (potions, healthstones, gems; Forever
--                               only, Phase 98; inserted below only when the family table is set)
--   UserSpellProvider        -- ns.KIND.USER_BUFF, ns.KIND.USER_CD, and
--                               both reminder kinds (USER_REMINDER, META_REMINDER -- Phase 57.4)
ns.providers = {
	MetaItemTrinketProvider,
	MetaItemPotProvider,
	MetaSkillLustProvider,
	MetaItemBagProvider,
	UserSpellProvider,
}
-- Phase 98: data-driven, before UserSpellProvider; retail (empty table) never registers it.
if POTION_FAMILY_DEFS[1] ~= nil then
	table.insert(ns.providers, #ns.providers, MetaItemPotionFamilyProvider)
end

-- D-08/D-09/D-10/D-11: Key-to-provider dispatch map for ns:GetDisplayInfoForKey.
-- LOCAL to Providers.lua by design (D-09) — future meta-providers update the map here,
-- not at call sites. O(1) lookup, no iteration (D-10). No OwnsKey method on base mixin (D-11).
local keyToProvider = {
	[ns.META_KEY.TRINKET] = MetaItemTrinketProvider,
	[ns.META_KEY.POT] = MetaItemPotProvider,
	[ns.META_KEY.LUST] = MetaSkillLustProvider,
}
-- Phase 98: the potion family keys (none on retail).
for _, def in ipairs(POTION_FAMILY_DEFS) do
	keyToProvider[def.key] = MetaItemPotionFamilyProvider
end

-- META-01 (D-10): memoises ns:IsSuggestedKeyResolvable answers per key, for the lifetime of the
-- session. Module-local — never exported.
local catalogResolvable = {}

-- ns:GetDisplayInfoForKey(key)
-- Returns { icon, label, duration, spellID } for any provider key, or nil if unresolvable.
-- Callers read the subset of fields they need; the full shape is returned unconditionally.
-- Order: (a) every tracker key is a string now, so a non-string key cannot be one; (b) the fixed
-- meta keys (metaItem:trinket, metaItem:pot, metaSkill:lust) route via keyToProvider with no
-- parse; (c) a TRACKED entry dispatches on its own kind, also with no parse -- this is what keeps
-- the render path (placeholders call this every tick) parse-free for anything already tracked,
-- and a bag item never reaches the spell provider (46-RESEARCH.md Pitfall 4 guard preserved: an
-- itemID is never treated as a spellID); (d) an UNTRACKED key (a Suggested tile, a drag ghost)
-- falls back to parsing its own kind; (e) otherwise nil, which covers the runtime-only "cdm:"
-- (MergeMode) and "__tbt_example__" keys -- never saved, left unrenamed per 53-CONTEXT discretion.
function ns:GetDisplayInfoForKey(key)
	if type(key) ~= "string" then
		return nil
	end
	local p = keyToProvider[key]
	if p then
		return p:GetDisplayInfo(key)
	end
	local entry = ns.db and ns.db.trackedBuffs and ns.db.trackedBuffs[key]
	if entry then
		local kind = entry.trackerType
		-- Phase 57.2: a user reminder shows the same icon, name and tooltip as a user buff, so it
		-- dispatches here too, and so does the built-in class-buff reminder (Phase 57.4,
		-- ns.KIND.META_REMINDER): it is a spell-keyed reminder with no provider of its own.
		if
			kind == ns.KIND.USER_BUFF
			or kind == ns.KIND.USER_CD
			or kind == ns.KIND.USER_REMINDER
			or kind == ns.KIND.META_REMINDER
		then
			return UserSpellProvider:GetDisplayInfo(key)
		end
		if ns:IsBagItemEntry(entry) then
			return ns:ItemDisplayInfo(entry.itemID)
		end
	end
	local itemID = ns:ItemKeyItemID(key)
	if itemID then
		return ns:ItemDisplayInfo(itemID)
	end
	if ns:SpellKeySpellID(key) then
		return UserSpellProvider:GetDisplayInfo(key)
	end
	return nil
end

-- ns:IsSuggestedKeyResolvable(key)
-- META-01 (D-09/D-10): answers whether a Suggested-section key is worth rendering on this
-- client. ns:RefreshTBTSections has eleven call sites and redraws the Suggested section on
-- every CDM open and after every drag, so the catalog walk must happen once per key for the
-- session and the render path must only read this cache. The first call can only arrive from
-- a user-triggered CDM open, long after PLAYER_ENTERING_WORLD, so the client's spell data is
-- fully loaded by then and a sticky one-shot answer is safe — no invalidation hook is added.
function ns:IsSuggestedKeyResolvable(key)
	local cached = catalogResolvable[key]
	if cached ~= nil then
		return cached
	end
	local p = keyToProvider[key]
	if not p then
		return true
	end
	local result = (p:HasResolvableCatalog() and true) or false
	catalogResolvable[key] = result
	return result
end

-- Build eventToProviders map once after ns.providers is populated.
-- PITFALL-7 performance trap: do NOT rebuild this per event.
for _, provider in ipairs(ns.providers) do
	for _, event in ipairs(provider:GetEventInterests()) do
		if not eventToProviders[event] then
			eventToProviders[event] = {}
		end
		table.insert(eventToProviders[event], provider)
	end
end

-- ns:DispatchEventToProviders(event, ...)
-- Routes the event to all providers that declared interest via GetEventInterests().
-- Each interested provider's OnTrigger is called; if it returns a proc, the proc is stored
-- in ns.activeTimers keyed by proc.key (replace-on-reproc).
-- Returns the number of procs handled (0 if no match).
--
-- DESIGN NOTE (the migration that finished in Phases 17-19):
-- This loop is now the ONLY writer of ns.activeTimers for cast-triggered procs. The coexistence
-- period is over: BuffEngine's own branching cast handler is gone, and ns:OnSpellCastSucceeded
-- does nothing but call straight into here (BuffEngine.lua, "zero branches"). User-spell,
-- trinket, pot and lust procs all arrive through a provider's OnTrigger, so there is one writer
-- and no way to get a duplicate entry for a key. Three other writers, all by design:
--   * the user-spell OnTrigger writes a reminder's proc itself, under the reminder's own key, as
--     a side effect, because a provider returns one proc and the same cast may also start a buff
--     (Phase 57.2-05);
--   * ns:RefreshAuraStates (BuffEngine.lua) starts a reminder's timer from a readable aura
--     expiry when none runs -- read-started, not cast-triggered (Phase 57.2-05);
--   * ns:StartCooldownBuffFromCast writes a cooldown's buff proc under the tracker's own key as
--     a side effect of the same cast, because a provider returns only one proc. Two callers: the
--     user-spell OnTrigger for a cooldown (Phase 74) and MetaItemBagProviderMixin:OnTrigger for
--     a bag item (Phase 76).
function ns:DispatchEventToProviders(event, ...)
	local interested = eventToProviders[event]
	if not interested then
		return 0
	end
	local handled = 0
	for _, provider in ipairs(interested) do
		local proc = provider:OnTrigger(event, ...)
		if proc then
			ns.activeTimers[proc.key] = proc
			handled = handled + 1
			if ns.UpdateDisplay then
				ns:UpdateDisplay()
			end
		end
	end
	return handled
end
