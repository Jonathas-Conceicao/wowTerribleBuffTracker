-- TBT Proc Probe — throwaway, never shipped (2026-11-30, backlog 999.30 / 999.27 / 999.19).
--
-- Answers, on both clients, what the game offers for:
--   P1  Proc overlays (999.30). What SPELL_ACTIVATION_OVERLAY_SHOW/HIDE and the GLOW pair carry
--       for Clearcasting and Missile Barrage (spellID, overlayFileDataID, location, scale, colour),
--       and which of it is secret in and out of combat.
--   P2  Proc duration. Can TBT drive a "drain down" bar from the aura? Chain under test:
--       CDM item frame field auraInstanceID (or GetPlayerAuraBySpellID) -> C_UnitAuras.GetAuraDuration
--       -> StatusBar:SetTimerDuration(..., RemainingTime). Every step is pcall'd and logged.
--   P3  Overlay art. Which Interface\SpellActivationOverlay\ textures resolve on this client
--       (Texture:SetTexture success + GetTexture fileID), so retail art can be used on Forever.
--   P4  CDM stacks (999.19 / 999.27). For every active CDM item frame: the CDM's own aura fields,
--       auraDataCached.applications, C_UnitAuras.GetAuraApplicationDisplayCount, the text the CDM
--       put on its Applications / ChargeCount font strings, and whether a (secret) count can be
--       written onto a TBT-owned FontString.
--
-- CDM access follows MergeMode.lua's rules: plain field reads on item frames reached through
-- viewer.itemFramePool:EnumerateActive, C widget getters only, never a Blizzard mixin method.
--
-- Auto-runs 3s after every login / reload (P3 texture scan + one P4 dump) and auto-shows the
-- probe overlay on every SPELL_ACTIVATION_OVERLAY_SHOW. Usage:
--   /tbtproc show                 copy window with the whole log      /tbtproc clear
--   /tbtproc cdm                  P4 dump of every active CDM item frame
--   /tbtproc cdm watch | stop     P4 dump of items with an aura up, every second
--   (auto)                        DEFAULT_WATCHES (11213 Clearcasting, 400589 Missile Barrage) are
--                                 armed on every login: each shows its own probe overlay while
--                                 the CDM has the aura up
--   /tbtproc watch <spellID> [tex]  add a watch, or change one's texture; tex = path or fileID
--   /tbtproc unwatch [spellID]    drop one watch, or all
--   /tbtproc tex [path|fileID ...]  P3 scan (default candidate list when no args)
--   /tbtproc preview <path|fileID>  static 10s drain preview of a texture (no aura needed)
--   /tbtproc fill std | rev       StatusBar fill style for the drain (find which one drains DOWN)
--   /tbtproc auto on | off        auto-show on Blizzard overlay events (default on)
--   /tbtproc hide
--
-- Secret-value discipline: issecretvalue() first, before type/compare/concat/index.

local report = {}
local MAX_LINES = 4000

local state = {
	auto = true,
	-- The shade fills over the ELAPSED part, so it must grow from the top: a vertical StatusBar
	-- normally fills bottom-up. Flip with /tbtproc fill std if it grows from the bottom.
	fill = "Reverse",
	watches = {}, -- spellID -> { tex = path|fileID, present = bool }
	cdmWatch = false,
}

-- Armed on every login so nothing needs retyping after a reload: the two Forever mage procs
-- under test. 400589 is Missile Barrage's BUFF; 400588 is the talent and never shows as an aura.
-- overlay = draw the proc probe overlay; stacks = draw the stack mirror (P4) while the aura is up.
local DEFAULT_WATCHES = {
	-- Run 5: the stack mirror is on all three, so a NON-stacking aura's raw count (expected 0) is seen.
	{ id = 11213, overlay = true, stacks = true }, -- Arcane Concentration (Clearcasting), non-stacking
	{ id = 400589, overlay = true, stacks = true }, -- Missile Barrage (buff)
	{ id = 400574, stacks = true }, -- Arcane Blast stacking buff, in the CDM's buff icons (run 2 dump)
}

-- Logged at login so a pasted log always says which build produced it. Run 2 (2026-11-30) was
-- silently the previous build, which is what made Missile Barrage look broken.
local PROBE_BUILD = "run5: stacks on all watches, CDM cache-replace log, curve test"

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v)
end

local function D(v)
	if IsSecret(v) then
		return "<SECRET>"
	end
	if v == nil then
		return "nil"
	end
	local t = type(v)
	if t == "table" then
		if canaccesstable and not canaccesstable(v) then
			return "<forbidden table>"
		end
		return "<table>"
	end
	if t == "userdata" then
		return "<userdata>"
	end
	return tostring(v)
end

-- Login results are pinned here so event spam can never rotate them out of the log.
local pinned = {}
local pinning = false

-- Consecutive identical messages collapse into one line with a repeat count. Forever fires
-- SPELL_ACTIVATION_OVERLAY_HIDE (nil spellID) in bursts all the time; uncollapsed, it pushed the
-- whole login dump out of the 4000-line buffer on the first run (2026-11-30).
local lastMsg, lastIndex, repeats = nil, nil, 0

local function Log(fmt, ...)
	local n = select("#", ...)
	local args = {}
	for i = 1, n do
		args[i] = D((select(i, ...)))
	end
	local msg = (InCombatLockdown() and "[COMBAT] " or "") .. string.format(fmt, unpack(args, 1, n))
	local line = string.format("[%.1f] ", GetTime()) .. msg
	if pinning then
		pinned[#pinned + 1] = line
		return
	end
	if msg == lastMsg and lastIndex == #report then
		repeats = repeats + 1
		report[lastIndex] = line .. "  (x" .. repeats .. ")"
		return
	end
	report[#report + 1] = line
	lastMsg, lastIndex, repeats = msg, #report, 1
	if #report > MAX_LINES then
		table.remove(report, 1)
		lastIndex = #report
	end
end

local function Chat(msg)
	print("|cff00ccffTBT ProcProbe|r: " .. msg)
end

-- pcall + log. Returns ok, r1, r2.
local function Try(label, fn, ...)
	if type(fn) ~= "function" then
		Log("%s: API MISSING", label)
		return false
	end
	local ok, r1, r2 = pcall(fn, ...)
	if ok then
		Log("%s ok -> %s, %s", label, r1, r2)
	else
		Log("%s ERROR: %s", label, r1)
	end
	return ok, r1, r2
end

local function SpellName(spellID)
	if IsSecret(spellID) or type(spellID) ~= "number" then
		return D(spellID)
	end
	local ok, name = pcall(C_Spell.GetSpellName, spellID)
	if ok and name and not IsSecret(name) then
		return name .. " (" .. spellID .. ")"
	end
	return tostring(spellID)
end

---------------------------------------------------------------------------------------------------
-- CDM item frames (read only)

local VIEWERS =
	{ "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer" }

local function ForEachItem(fn)
	for _, name in ipairs(VIEWERS) do
		local viewer = _G[name]
		local pool = viewer and viewer.itemFramePool
		if pool and pool.EnumerateActive then
			for item in pool:EnumerateActive() do
				fn(name, item)
			end
		end
	end
end

local function CooldownInfo(item)
	local cdID = item.cooldownID
	if cdID == nil or IsSecret(cdID) then
		return nil, cdID
	end
	local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cdID)
	if ok and type(info) == "table" then
		return info, cdID
	end
	return nil, cdID
end

-- Secret-safe equality: a secret never matches.
local function Eq(a, b)
	return not IsSecret(a) and a == b
end

local function InfoMatches(info, spellID)
	if not info then
		return false
	end
	if Eq(info.spellID, spellID) or Eq(info.overrideSpellID, spellID) or Eq(info.overrideTooltipSpellID, spellID) then
		return true
	end
	local linked = info.linkedSpellIDs
	if not IsSecret(linked) and type(linked) == "table" then
		for _, id in ipairs(linked) do
			if Eq(id, spellID) then
				return true
			end
		end
	end
	return false
end

local function ItemMatches(item, spellID)
	if Eq(item.auraSpellID, spellID) then
		return true
	end
	return InfoMatches(CooldownInfo(item), spellID)
end

-- True when the CDM holds an aura instance on this item. A secret instance ID still counts.
local function ItemHasAura(item)
	local id = item.auraInstanceID
	return IsSecret(id) or id ~= nil
end

local function FindItem(spellID, wantAura)
	local found, foundViewer
	ForEachItem(function(viewerName, item)
		if not found and ItemMatches(item, spellID) and (not wantAura or ItemHasAura(item)) then
			found, foundViewer = item, viewerName
		end
	end)
	return found, foundViewer
end

-- A TBT-owned FontString to test whether a (possibly secret) count can be written by tainted code.
local sinkFS
local function SinkFontString()
	if not sinkFS then
		local holder = CreateFrame("Frame", nil, UIParent)
		holder:Hide()
		sinkFS = holder:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	end
	return sinkFS
end

local function DumpItem(viewerName, item)
	local info, cdID = CooldownInfo(item)
	local shownOK, shown = pcall(item.IsShown, item)
	Log(
		"  %s #%s cdID=%s shown=%s spell=%s override=%s hasAura=%s selfAura=%s charges=%s",
		viewerName,
		item.layoutIndex,
		cdID,
		shownOK and shown or "?",
		info and SpellName(info.spellID) or "?",
		info and info.overrideSpellID,
		info and info.hasAura,
		info and info.selfAura,
		info and info.charges
	)

	local unit, auraID = item.auraDataUnit, item.auraInstanceID
	Log("    aura fields: auraSpellID=%s auraInstanceID=%s unit=%s", item.auraSpellID, auraID, unit)

	local cached = item.auraDataCached
	if not IsSecret(cached) and type(cached) == "table" and (not canaccesstable or canaccesstable(cached)) then
		local okA, apps = pcall(function()
			return cached.applications
		end)
		Log("    auraDataCached.applications = %s (read ok=%s)", okA and apps or nil, okA)
		local fs = SinkFontString()
		if okA then
			Try("    sink SetText(applications)", fs.SetText, fs, apps)
		end
	else
		Log("    auraDataCached = %s", cached)
	end

	if ItemHasAura(item) then
		local u = (not IsSecret(unit) and unit ~= nil) and unit or "player"
		local ok, count =
			Try("    GetAuraApplicationDisplayCount", C_UnitAuras.GetAuraApplicationDisplayCount, u, auraID, 1, 999)
		if ok then
			local fs = SinkFontString()
			Try("    sink SetText(displayCount)", fs.SetText, fs, count)
		end
		Try("    GetAuraDuration", C_UnitAuras.GetAuraDuration, u, auraID)
	end

	-- What the CDM itself wrote on its font strings.
	local appFS = (item.Applications and item.Applications.Applications) or (item.Icon and item.Icon.Applications)
	if appFS and appFS.GetText then
		local okT, text = pcall(appFS.GetText, appFS)
		local okS, vis = pcall(appFS.IsVisible, appFS)
		Log("    CDM Applications text=%q visible=%s", okT and D(text) or "ERR", okS and vis or "?")
	end
	local charge = item.ChargeCount and item.ChargeCount.Current
	if charge and charge.GetText then
		local okT, text = pcall(charge.GetText, charge)
		local okS, vis = pcall(item.ChargeCount.IsShown, item.ChargeCount)
		Log("    CDM ChargeCount text=%q shown=%s", okT and D(text) or "ERR", okS and vis or "?")
	end
	if info and Eq(info.charges, true) and not IsSecret(info.spellID) and info.spellID then
		local ok, ch = pcall(C_Spell.GetSpellCharges, info.spellID)
		if ok and type(ch) == "table" then
			Log("    GetSpellCharges current=%s max=%s", ch.currentCharges, ch.maxCharges)
		else
			Log("    GetSpellCharges -> ok=%s %s", ok, ch)
		end
	end
end

local function DumpCdm(onlyWithAura)
	Log("=== CDM dump (%s) ===", onlyWithAura and "items with an aura" or "all items")
	local n = 0
	ForEachItem(function(viewerName, item)
		if not onlyWithAura or ItemHasAura(item) then
			n = n + 1
			local ok, err = pcall(DumpItem, viewerName, item)
			if not ok then
				Log("  dump ERROR on %s: %s", viewerName, err)
			end
		end
	end)
	Log("=== CDM dump end: %s item(s) ===", n)
	return n
end

---------------------------------------------------------------------------------------------------
-- Probe overlay. Bright art at full size behind; in front, a StatusBar of the same art darkened,
-- which fills over the elapsed part, so the bright art reads as draining down.
--
-- Why the shade fills instead of the art draining: in combat GetAuraDuration refuses a tainted
-- caller (run 1, 2026-11-30) and every Cooldown setter plus SetTimerDuration reject secret
-- arguments from addon code. StatusBar:SetMinMaxValues and :SetValue accept them
-- ("AllowedWhenTainted"). So min = the moment the CDM showed the aura (a plain number), max = the
-- CDM's cached expirationTime (secret is fine), value = GetTime(). That is the ELAPSED fraction
-- with no arithmetic on a secret, hence the shade.

local SIZE_SCALE = 0.8
local LONG, SHORT = 256 * SIZE_SCALE, 128 * SIZE_SCALE
local SHADE = 0.22

local procFrames = {} -- key (spellID, or "preview") -> frame; one per proc so they can overlap
local frameCount = 0
local learnedDuration = {} -- spellID -> seconds, read out of combat from the CDM's cached aura

local function CachedField(item, key)
	local cached = item and item.auraDataCached
	if IsSecret(cached) or type(cached) ~= "table" or (canaccesstable and not canaccesstable(cached)) then
		return nil, false
	end
	local ok, v = pcall(function()
		return cached[key]
	end)
	return v, ok
end

local function EnsureProcFrame(key)
	if procFrames[key] then
		return procFrames[key]
	end
	frameCount = frameCount + 1
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetPoint("CENTER", UIParent, "CENTER", -320 - (frameCount - 1) * 130, 60)
	f:SetFrameStrata("HIGH")

	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints()

	f.bar = CreateFrame("StatusBar", nil, f)
	f.bar:SetAllPoints()
	f.bar:SetOrientation("VERTICAL")
	f.bar:SetMinMaxValues(0, 1)
	f.bar:SetValue(0)

	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.label:SetPoint("TOP", f, "BOTTOM", 0, -4)

	f.acc = 0
	f:SetScript("OnUpdate", function(self, elapsed)
		if self.previewElapsed then
			self.previewElapsed = self.previewElapsed + elapsed
			if self.previewElapsed >= 10 then
				self.previewElapsed = nil
				self:Hide()
				return
			end
			self.bar:SetMinMaxValues(0, 10)
			self.bar:SetValue(self.previewElapsed)
			return
		end
		self.acc = self.acc + elapsed
		if self.acc < 0.05 or not self.t0 then
			return
		end
		self.acc = 0
		local now = GetTime()
		if self.mode == "expiration" then
			local exp = CachedField(self.item, "expirationTime")
			local ok, err = pcall(self.bar.SetMinMaxValues, self.bar, self.t0, exp)
			if not self.loggedTick then
				self.loggedTick = true
				Log("  tick: SetMinMaxValues(t0, expirationTime=%s) ok=%s %s", exp, ok, ok and "" or err)
			end
			if not ok then
				self.mode = learnedDuration[self.spellID] and "learned" or "static"
				Log("  -> falling back to %s", self.mode)
			end
		elseif self.mode == "learned" then
			self.bar:SetMinMaxValues(self.t0, self.t0 + learnedDuration[self.spellID])
		end
		if self.mode ~= "static" then
			self.bar:SetValue(now)
		end
	end)
	f:Hide()
	procFrames[key] = f
	return f
end

local function ApplyFill(f)
	if f.bar.SetFillStyle and Enum.StatusBarFillStyle then
		Try("SetFillStyle(" .. state.fill .. ")", f.bar.SetFillStyle, f.bar, Enum.StatusBarFillStyle[state.fill])
	end
end

local function SizeFor(locationType)
	local L = Enum.ScreenLocationType
	if IsSecret(locationType) or not L then
		return SHORT, LONG
	end
	if locationType == L.Center then
		return LONG, LONG
	elseif locationType == L.Top or locationType == L.Bottom or locationType == L.TopBottom then
		return LONG, SHORT
	elseif locationType == L.TopLeft or locationType == L.TopRight then
		return SHORT, SHORT
	end
	return SHORT, LONG
end

-- True when the texture really resolved to a file. pcall(SetTexture) succeeding is NOT proof:
-- run 1 reported ok=true for Arcane_Missiles on Forever and drew nothing.
local function Resolved(tex)
	return not IsSecret(tex) and type(tex) == "number"
end

local function SetArt(f, tex, r, g, b)
	f.bg:SetTexture(nil)
	pcall(f.bg.SetTexture, f.bg, tex)
	local found = Resolved(f.bg:GetTexture())
	f.bg:SetDesaturated(false)
	f.bg:SetAlpha(1)
	if found then
		pcall(f.bar.SetStatusBarTexture, f.bar, tex)
	else
		-- Visible stand-in so a missing file is never mistaken for a broken timer.
		f.bg:SetColorTexture(0.35, 0.55, 1, 0.8)
		f.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	end
	Log(
		"art %s: resolved=%s fileID=%s%s",
		tex,
		found,
		f.bg:GetTexture(),
		found and "" or "  -> TEXTURE NOT FOUND, colour stand-in"
	)
	if
		found
		and type(r) == "number"
		and type(g) == "number"
		and type(b) == "number"
		and not IsSecret(r)
		and not IsSecret(g)
		and not IsSecret(b)
	then
		f.bg:SetVertexColor(r / 255, g / 255, b / 255)
	else
		f.bg:SetVertexColor(1, 1, 1)
	end
	local fill = f.bar:GetStatusBarTexture()
	if fill then
		fill:SetDesaturated(true)
		fill:SetVertexColor(SHADE, SHADE, SHADE, found and 1 or 0.9)
	end
end

local function ShowProc(spellID, tex, locationType, scale, r, g, b, item, source)
	local f = EnsureProcFrame(spellID)
	f.previewElapsed = nil
	local w, h = SizeFor(locationType)
	if type(scale) == "number" and not IsSecret(scale) and scale > 0 then
		w, h = w * scale, h * scale
	end
	f:SetSize(w, h)
	SetArt(f, tex, r, g, b)
	ApplyFill(f)
	f.label:SetText("TBT probe: " .. SpellName(spellID) .. " [" .. source .. "]")

	f.spellID, f.item, f.t0, f.loggedTick = spellID, item, GetTime(), false
	f.bar:SetMinMaxValues(0, 1)
	f.bar:SetValue(0)

	local dur, okD = CachedField(item, "duration")
	local exp, okE = CachedField(item, "expirationTime")
	local apps = CachedField(item, "applications")
	Log(
		"ShowProc %s via %s size=%.0fx%.0f; CDM cached: duration=%s (read=%s) expirationTime=%s (read=%s) applications=%s",
		SpellName(spellID),
		source,
		w,
		h,
		dur,
		okD,
		exp,
		okE,
		apps
	)
	if not IsSecret(dur) and type(dur) == "number" and dur > 0 then
		learnedDuration[spellID] = dur
		Log("  learned duration %s = %ss", SpellName(spellID), dur)
	end
	if not item then
		f.mode = learnedDuration[spellID] and "learned" or "static"
	elseif IsSecret(exp) or type(exp) == "number" then
		f.mode = "expiration"
	else
		f.mode = learnedDuration[spellID] and "learned" or "static"
	end
	Log("  drain mode: %s", f.mode)
	f:Show()
end

local function HideProc(key, reason)
	local f = procFrames[key]
	if f and f:IsShown() then
		f:Hide()
		f.t0, f.previewElapsed = nil, nil
		Log("HideProc %s: %s", key == "preview" and "preview" or SpellName(key), reason)
	end
end

---------------------------------------------------------------------------------------------------
-- P3 texture scan

local OVERLAY_DIR = "Interface\\SpellActivationOverlay\\"
local CANDIDATES = {
	"Arcane_Missiles",
	"Arcane_Missiles_1",
	"Arcane_Missiles_2",
	"Arcane_Missiles_3",
	"GenericArc_01",
	"GenericArc_02",
	"GenericArc_03",
	"GenericArc_04",
	"GenericArc_05",
	"GenericArc_06",
	"GenericTop_01",
	"GenericTop_02",
	"Hot_Streak",
	"Brain_Freeze",
	"Frozen_Fingers",
	"Art_of_War",
}

local scanTex
local function ScanTextures(list)
	if not scanTex then
		local holder = CreateFrame("Frame", nil, UIParent)
		holder:Hide()
		scanTex = holder:CreateTexture()
	end
	Log("=== texture scan ===")
	local hits = 0
	for _, entry in ipairs(list) do
		local tex = tonumber(entry) or (entry:find("\\", 1, true) and entry or OVERLAY_DIR .. entry)
		scanTex:SetTexture(nil)
		local ok, res = pcall(scanTex.SetTexture, scanTex, tex)
		local got = scanTex:GetTexture()
		local hit = ok and res and type(got) == "number"
		if hit then
			hits = hits + 1
		end
		Log("  %s -> SetTexture=%s GetTexture=%s %s", tex, ok and res, got, hit and "FOUND" or "")
	end
	Log("=== texture scan end: %s found ===", hits)
	return hits
end

local function TexArg(arg)
	return tonumber(arg) or (arg:find("\\", 1, true) and arg or OVERLAY_DIR .. arg)
end

-- P4 stack mirror: a TBT-owned icon showing the CDM's stack count for a watched aura. Bottom-right
-- is auraDataCached.applications written straight into SetText (a secret is allowed if SetText
-- accepts it from tainted code); top-left is GetAuraApplicationDisplayCount's string.
local stackFrames = {}
local stackCount = 0

local function EnsureStackFrame(spellID)
	if stackFrames[spellID] then
		return stackFrames[spellID]
	end
	stackCount = stackCount + 1
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(44, 44)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, -160 - (stackCount - 1) * 60)
	f:SetFrameStrata("HIGH")
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	local okT, tex = pcall(C_Spell.GetSpellTexture, spellID)
	if okT and tex and not IsSecret(tex) then
		f.icon:SetTexture(tex)
	else
		f.icon:SetColorTexture(0.3, 0.3, 0.3, 0.9)
	end
	f.raw = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
	f.raw:SetPoint("BOTTOMRIGHT", -2, 2)
	f.api = f:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	f.api:SetPoint("TOPLEFT", 2, -2)
	f.api:SetTextColor(0.4, 1, 0.4)
	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.label:SetPoint("TOP", f, "BOTTOM", 0, -2)
	f.label:SetText("TBT stacks: " .. SpellName(spellID) .. "  (raw BR / API TL)")
	f:Hide()
	stackFrames[spellID] = f
	return f
end

-- Curve test (run 5): could a curve map the secret count to an alpha that hides 0 and 1? The docs
-- mark LuaCurveObject:Evaluate "AllowedWhenUntainted", so a refusal in combat is expected.
local stackCurve
local function CurveTest(apps)
	if not stackCurve then
		local ok, curve = pcall(function()
			return C_CurveUtil.CreateCurve()
		end)
		if not ok or not curve then
			Log("  curve: CreateCurve unavailable (%s)", curve)
			return
		end
		pcall(curve.AddPoint, curve, 0, 0)
		pcall(curve.AddPoint, curve, 1, 0)
		pcall(curve.AddPoint, curve, 1.5, 1)
		pcall(curve.AddPoint, curve, 100, 1)
		stackCurve = curve
	end
	local ok, alpha = pcall(stackCurve.Evaluate, stackCurve, apps)
	Log("  curve: Evaluate(applications=%s) ok=%s -> %s", apps, ok, alpha)
end

local function UpdateStacks(spellID, item, first)
	local f = EnsureStackFrame(spellID)
	local apps = CachedField(item, "applications")
	if first then
		CurveTest(apps)
	end
	local okRaw, errRaw = pcall(f.raw.SetText, f.raw, apps)
	local unit, id = item.auraDataUnit, item.auraInstanceID
	if IsSecret(unit) or unit == nil then
		unit = "player"
	end
	local okApi, count = pcall(C_UnitAuras.GetAuraApplicationDisplayCount, unit, id, 1, 999)
	local okSet, errSet = false, nil
	if okApi then
		okSet, errSet = pcall(f.api.SetText, f.api, count)
	else
		f.api:SetText("")
	end
	if first then
		Log("  stacks: SetText(applications=%s) ok=%s %s", apps, okRaw, okRaw and "" or errRaw)
		Log(
			"  stacks: GetAuraApplicationDisplayCount ok=%s -> %s; SetText ok=%s %s",
			okApi,
			count,
			okSet,
			(okApi and not okSet) and errSet or ""
		)
	end
	f:Show()
end

local function HideStacks(spellID)
	if stackFrames[spellID] then
		stackFrames[spellID]:Hide()
	end
end

local function AddWatch(spellID, tex, opts)
	opts = opts or { overlay = true }
	state.watches[spellID] = {
		tex = tex or (OVERLAY_DIR .. "Arcane_Missiles"),
		present = false,
		overlay = opts.overlay,
		stacks = opts.stacks,
	}
	local item, viewerName = FindItem(spellID, false)
	Log(
		"WATCH set: %s tex=%s CDM item=%s",
		SpellName(spellID),
		state.watches[spellID].tex,
		item and viewerName or "none"
	)
	if C_Secrets then
		Try("  GetSpellAuraSecrecy (0 never, 1 always, 2 contextual)", C_Secrets.GetSpellAuraSecrecy, spellID)
		Try("  ShouldSpellAuraBeSecret", C_Secrets.ShouldSpellAuraBeSecret, spellID)
	end
	return item, viewerName
end

---------------------------------------------------------------------------------------------------
-- Events

-- The log is saved to SavedVariables (TBTProcProbeLogDB) on every logout and /reload, so a run
-- is never lost to a reload and can be read straight from WTF\...\SavedVariables\TBTProbe.lua
-- instead of copied by hand. Run 3 (2026-11-30): a hand copy came back as the OLD probe's report.
-- Lines are plain strings already (D() renders secrets as "<SECRET>"), so nothing secret is saved.
local function CopyLines(t)
	local out = {}
	for i = 1, #t do
		out[i] = t[i]
	end
	return out
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("SPELL_ACTIVATION_OVERLAY_SHOW")
ev:RegisterEvent("SPELL_ACTIVATION_OVERLAY_HIDE")
ev:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
ev:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")

local autoRan = false

ev:SetScript("OnEvent", function(_, event, ...)
	if event == "PLAYER_LOGOUT" then
		TBTProcProbeLogDB = {
			build = PROBE_BUILD,
			saved = date("%Y-%m-%d %H:%M:%S"),
			client = (GetBuildInfo()),
			pinned = CopyLines(pinned),
			report = CopyLines(report),
		}
		return
	elseif event == "PLAYER_ENTERING_WORLD" then
		if autoRan then
			return
		end
		autoRan = true
		C_Timer.After(3, function()
			pinning = true
			Log(
				"=== login auto-run: client %s, interface %s, displaySpellActivationOverlays=%s ===",
				(GetBuildInfo()),
				select(4, GetBuildInfo()),
				GetCVarBool("displaySpellActivationOverlays")
			)
			local hits = ScanTextures(CANDIDATES)
			local n = DumpCdm(false)
			Log("probe build: %s", PROBE_BUILD)
			for _, w in ipairs(DEFAULT_WATCHES) do
				AddWatch(w.id, nil, w)
			end
			pinning = false
			Chat(
				string.format(
					"[run5] armed: watching 11213, 400589, 400574 (all with stack mirrors). %d/%d overlay textures found, %d CDM items dumped. Log is saved on logout/reload; /tbtproc show to view.",
					hits,
					#CANDIDATES,
					n
				)
			)
		end)
	elseif event == "PLAYER_REGEN_DISABLED" then
		Log("--- combat start ---")
	elseif event == "PLAYER_REGEN_ENABLED" then
		Log("--- combat end ---")
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		local _, _, spellID = ...
		Log("cast %s", SpellName(spellID))
	elseif event == "SPELL_ACTIVATION_OVERLAY_SHOW" then
		local spellID, fileID, loc, scale, r, g, b = ...
		Log(
			"OVERLAY_SHOW spell=%s file=%s loc=%s scale=%s rgb=%s,%s,%s",
			SpellName(spellID),
			fileID,
			loc,
			scale,
			r,
			g,
			b
		)
		Try("  IsSpellOverlayed", C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed, spellID)
		if IsSecret(spellID) then
			return
		end
		local item, viewerName = FindItem(spellID, false)
		Log("  CDM item for spell: %s", item and viewerName or "none")
		if item then
			pcall(DumpItem, viewerName, item)
		end
		if state.auto and not IsSecret(fileID) then
			ShowProc(spellID, fileID, loc, scale, r, g, b, item, "overlay event")
		end
	elseif event == "SPELL_ACTIVATION_OVERLAY_HIDE" then
		local spellID = ...
		Log("OVERLAY_HIDE spell=%s", SpellName(spellID))
		-- Watched procs are shown and hidden by the CDM watch only; a nil spellID means "hide all".
		if state.auto then
			for key in pairs(procFrames) do
				if key ~= "preview" and not state.watches[key] and (spellID == nil or Eq(spellID, key)) then
					HideProc(key, "overlay hide")
				end
			end
		end
	elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
		Log("GLOW_SHOW spell=%s", SpellName((...)))
	elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
		Log("GLOW_HIDE spell=%s", SpellName((...)))
	end
end)

-- Aura tooltips: TBT's "Aura spell ID" line went missing while Missile Barrage was up, even out of
-- combat (run 1). TBT's post-call returns early when tooltipData.id is secret, so log exactly that
-- for every aura tooltip: the id, its secrecy, and whether the player is in combat.
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	local auraTypes = {}
	for _, member in ipairs({ "UnitAura", "UnitBuff", "UnitDebuff" }) do
		local v = Enum.TooltipDataType[member]
		if v ~= nil then
			auraTypes[v] = member
		end
	end
	TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes or "ALL", function(_, data)
		if not data then
			return
		end
		local member = auraTypes[data.type]
		if member then
			Log("TOOLTIP %s id=%s secret=%s", member, data.id, IsSecret(data.id))
		end
	end)
end

-- Watch loop: CDM-driven proc display for procs without a Blizzard overlay, plus the cdm watch dump.
local ticker = CreateFrame("Frame")
local acc, dumpAcc = 0, 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	acc = acc + elapsed
	dumpAcc = dumpAcc + elapsed
	if state.cdmWatch and dumpAcc >= 1 then
		dumpAcc = 0
		DumpCdm(true)
	end
	if acc < 0.1 then
		return
	end
	acc = 0
	for spellID, w in pairs(state.watches) do
		local item, viewerName = FindItem(spellID, true)
		local present = item ~= nil
		if present and not w.present then
			Log("WATCH %s: aura UP (CDM item in %s)", SpellName(spellID), viewerName)
			local okD, errD = pcall(DumpItem, viewerName, item)
			if not okD then
				Log("  dump ERROR: %s", errD)
			end
			if w.overlay then
				ShowProc(spellID, w.tex, nil, 1, nil, nil, nil, item, "CDM watch")
			end
		elseif not present and w.present then
			Log("WATCH %s: aura DOWN", SpellName(spellID))
			HideProc(spellID, "watch: aura down")
			HideStacks(spellID)
		end
		if present and w.stacks then
			UpdateStacks(spellID, item, not w.present)
		end
		-- Does the CDM replace its cached aura table when the stack count changes? If it never
		-- does, a counter fed from auraDataCached freezes at its first value. Table references are
		-- plain, so the comparison is safe; the count is only readable out of combat.
		if present then
			local cached = item.auraDataCached
			if not w.present then
				w.cache, w.replaced = cached, 0
				Log("  cache: first table, applications=%s", (CachedField(item, "applications")))
			elseif not IsSecret(cached) and cached ~= w.cache then
				w.cache, w.replaced = cached, w.replaced + 1
				Log(
					"WATCH %s: CDM cache REPLACED (#%s), applications=%s",
					SpellName(spellID),
					w.replaced,
					(CachedField(item, "applications"))
				)
			end
		elseif w.present then
			Log("  cache: %s replaced %s time(s) while up", SpellName(spellID), w.replaced or 0)
		end
		w.present = present
	end
end)

---------------------------------------------------------------------------------------------------
-- copy window

local copyFrame
local function ShowCopyWindow()
	if not copyFrame then
		local f = CreateFrame("Frame", "TBTProcProbeCopyFrame", UIParent)
		f:SetSize(820, 540)
		f:SetPoint("CENTER")
		f:SetFrameStrata("FULLSCREEN_DIALOG")
		f:EnableMouse(true)
		f:SetMovable(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0.04, 0.04, 0.05, 0.96)
		local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		title:SetPoint("TOP", 0, -12)
		title:SetText("TBT PROC PROBE (/tbtproc) — " .. PROBE_BUILD:match("^[^:]+") .. " — Ctrl+A then Ctrl+C")
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 0, 0)
		local scroll = CreateFrame("ScrollFrame", "TBTProcProbeCopyScroll", f, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 14, -40)
		scroll:SetPoint("BOTTOMRIGHT", -34, 14)
		local edit = CreateFrame("EditBox", nil, scroll)
		edit:SetMultiLine(true)
		edit:SetMaxLetters(0)
		edit:SetAutoFocus(false)
		edit:SetFontObject("ChatFontNormal")
		edit:SetWidth(760)
		edit:SetScript("OnEscapePressed", function()
			f:Hide()
		end)
		scroll:SetScrollChild(edit)
		f.edit = edit
		tinsert(UISpecialFrames, "TBTProcProbeCopyFrame")
		copyFrame = f
	end
	local text = "===== TBT PROC PROBE LOG ("
		.. PROBE_BUILD
		.. ") =====\n"
		.. table.concat(pinned, "\n")
		.. "\n=== live log ===\n"
		.. table.concat(report, "\n")
	copyFrame.edit:SetText(text)
	copyFrame.edit:SetHeight(math.max(440, (#pinned + #report) * 14))
	copyFrame.edit:HighlightText()
	copyFrame.edit:SetFocus()
	copyFrame:Show()
end

---------------------------------------------------------------------------------------------------
-- slash

SLASH_TBTPROCPROBE1 = "/tbtproc"
SlashCmdList.TBTPROCPROBE = function(msg)
	local args = {}
	for w in (msg or ""):gmatch("%S+") do
		args[#args + 1] = w
	end
	local cmd = (args[1] or "help"):lower()

	if cmd == "show" then
		ShowCopyWindow()
	elseif cmd == "clear" then
		-- Clears everything, login section included, and refreshes an open window. Keeping the
		-- pinned section read as "clear does nothing" (user, 2026-11-30).
		wipe(report)
		wipe(pinned)
		lastMsg, lastIndex, repeats = nil, nil, 0
		if copyFrame and copyFrame:IsShown() then
			ShowCopyWindow()
		end
		Chat("log cleared")
	elseif cmd == "cdm" then
		if args[2] == "watch" then
			state.cdmWatch = true
			Chat("CDM watch on (items with an aura, every 1s). /tbtproc cdm stop")
		elseif args[2] == "stop" then
			state.cdmWatch = false
			Chat("CDM watch off")
		else
			Chat(DumpCdm(false) .. " CDM items dumped")
		end
	elseif cmd == "watch" and tonumber(args[2]) then
		local spellID = tonumber(args[2])
		HideProc(spellID, "re-watch")
		local item, viewerName = AddWatch(spellID, args[3] and TexArg(args[3]))
		Chat(
			"watching "
				.. SpellName(spellID)
				.. (item and (" in " .. viewerName) or " — NOT in any CDM viewer, add it to the CDM")
		)
	elseif cmd == "unwatch" then
		local spellID = tonumber(args[2])
		for key in pairs(state.watches) do
			if not spellID or key == spellID then
				state.watches[key] = nil
				HideProc(key, "unwatch")
			end
		end
		Chat(spellID and ("stopped watching " .. SpellName(spellID)) or "all watches off")
	elseif cmd == "tex" then
		local list = {}
		for i = 2, #args do
			list[#list + 1] = args[i]
		end
		Chat(ScanTextures(#list > 0 and list or CANDIDATES) .. " found")
	elseif cmd == "preview" and args[2] then
		local tex = TexArg(args[2])
		local f = EnsureProcFrame("preview")
		f:SetSize(SHORT, LONG)
		SetArt(f, tex)
		ApplyFill(f)
		f.label:SetText("TBT probe preview: " .. tostring(tex))
		f.t0 = nil
		f.previewElapsed = 0
		f.bar:SetMinMaxValues(0, 10)
		f.bar:SetValue(0)
		f:Show()
	elseif cmd == "fill" and (args[2] == "std" or args[2] == "rev") then
		state.fill = args[2] == "rev" and "Reverse" or "Standard"
		for _, f in pairs(procFrames) do
			ApplyFill(f)
		end
		Chat("fill style " .. state.fill)
	elseif cmd == "auto" and (args[2] == "on" or args[2] == "off") then
		state.auto = args[2] == "on"
		Chat("auto-show on overlay events " .. args[2])
	elseif cmd == "hide" then
		for key in pairs(procFrames) do
			HideProc(key, "manual")
		end
	else
		Chat(
			"/tbtproc show | clear | cdm [watch|stop] | watch <spellID> [tex] | unwatch | tex [list] | preview <tex> | fill std|rev | auto on|off | hide"
		)
	end
end
