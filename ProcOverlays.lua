local _, ns = ...

-- Proc overlays (Phase 94, PROC-02/03/06/10): the Overlays tab's data, geometry and drawing.
--
-- A user overlay is a record in ns.db.overlays keyed userOverlay:<spellID> (Core.lua ns.KIND),
-- never in ns.db.trackedBuffs, so no buff, cooldown or reminder path ever sees one. This file
-- holds the data API the tab calls, Blizzard's SpellActivationOverlayFrame geometry, and the
-- TBT-owned frame at screen centre that draws an overlay with Blizzard's own
-- SpellActivationOverlayTemplate (fade in, pulse, fade out, sound). Presence (whether the CDM
-- holds the overlay's aura) lives in this file too, from plan 94-02.
--
-- Bound by MergeMode.lua's CDM rules 1-4: field reads only on a CDM frame, no Blizzard mixin
-- method called on one, no field written on one, nothing ever parented into one. Every value
-- that can be secret goes through issecretvalue() before any compare or concat. Every function
-- called from another file, or from a function declared above it, is defined on ns (the
-- file-local upvalue-order trap).

-- Filled by the presence engine (plan 94-02): [key] = true while a CDM item frame tracks the
-- overlay's spell. Declared first so ns:IsOverlayTrackedByCDM can answer from the start.
local overlayCDMTracked = {}

---------------------------------------------------------------------------------------------------
-- Geometry (PROC-03), transcribed from Blizzard_FrameXML/SpellActivationOverlay.lua, where
-- sizeScale = 0.8, longSide = 256 * sizeScale and shortSide = 128 * sizeScale. The centre frame
-- is a LONG_SIDE square at UIParent CENTER. Positions use TBT's own string keys, not
-- Enum.ScreenLocationType: nothing here may assume the enum's members exist on every client.

local LONG_SIDE = 256 * 0.8
local SHORT_SIDE = 128 * 0.8

-- Every position the picker offers (Phase 95), in display order.
ns.OVERLAY_POSITIONS = {
	{ key = "Center", label = "Center" },
	{ key = "Left", label = "Left" },
	{ key = "Right", label = "Right" },
	{ key = "Top", label = "Top" },
	{ key = "Bottom", label = "Bottom" },
	{ key = "TopLeft", label = "Top Left" },
	{ key = "TopRight", label = "Top Right" },
	{ key = "LeftOutside", label = "Left (Outside)" },
	{ key = "RightOutside", label = "Right (Outside)" },
	{ key = "LeftRight", label = "Left + Right" },
	{ key = "TopBottom", label = "Top + Bottom" },
	{ key = "LeftRightOutside", label = "Left + Right (Outside)" },
}

-- Defaults resolved at read time, never stamped onto a record. "Top" is one texture and leaves
-- the sides free, where most built-in procs sit. Phase 95's editor writes position and scale.
ns.OVERLAY_DEFAULT_POSITION = "Top"
ns.OVERLAY_DEFAULT_SCALE = 1

-- One simple position = one texture: size, anchor point on the art, anchor point on the centre
-- frame, and offset. Blizzard's ShowOverlay, branch for branch.
local SIMPLE = {
	Center = { w = LONG_SIDE, h = LONG_SIDE, point = "CENTER", relPoint = "CENTER", x = 0, y = 0 },
	Left = { w = SHORT_SIDE, h = LONG_SIDE, point = "RIGHT", relPoint = "LEFT", x = 0, y = 0 },
	LeftOutside = { w = SHORT_SIDE, h = LONG_SIDE, point = "RIGHT", relPoint = "LEFT", x = -SHORT_SIDE, y = 0 },
	Right = { w = SHORT_SIDE, h = LONG_SIDE, point = "LEFT", relPoint = "RIGHT", x = 0, y = 0 },
	RightOutside = { w = SHORT_SIDE, h = LONG_SIDE, point = "LEFT", relPoint = "RIGHT", x = SHORT_SIDE, y = 0 },
	Top = { w = LONG_SIDE, h = SHORT_SIDE, point = "BOTTOM", relPoint = "TOP", x = 0, y = 0 },
	Bottom = { w = LONG_SIDE, h = SHORT_SIDE, point = "TOP", relPoint = "BOTTOM", x = 0, y = 0 },
	TopRight = { w = SHORT_SIDE, h = SHORT_SIDE, point = "BOTTOMLEFT", relPoint = "TOPRIGHT", x = 0, y = 0 },
	TopLeft = { w = SHORT_SIDE, h = SHORT_SIDE, point = "BOTTOMRIGHT", relPoint = "TOPLEFT", x = 0, y = 0 },
}

-- A complex position draws two textures, the second mirrored by the flip tables below.
local COMPLEX = {
	LeftRight = { "Left", "Right" },
	TopBottom = { "Top", "Bottom" },
	LeftRightOutside = { "LeftOutside", "RightOutside" },
}

local H_FLIPPED = { Right = true, RightOutside = true }
local V_FLIPPED = { Bottom = true }

-- PARTS[position] = the simple positions it draws, for every known position, built once here so
-- the show path never allocates a list.
local PARTS = {}
for name in pairs(SIMPLE) do
	PARTS[name] = { name }
end
for name, parts in pairs(COMPLEX) do
	PARTS[name] = parts
end

-- The record's position if it names a known one, else the default.
function ns:OverlayPosition(entry)
	local position = entry and entry.position
	if type(position) == "string" and PARTS[position] then
		return position
	end
	return ns.OVERLAY_DEFAULT_POSITION
end

-- The record's scale if it is a positive finite number, else the default.
function ns:OverlayScale(entry)
	local scale = entry and entry.scale
	if type(scale) == "number" and scale > 0 and scale < math.huge then
		return scale
	end
	return ns.OVERLAY_DEFAULT_SCALE
end

---------------------------------------------------------------------------------------------------
-- Drawing. One TBT-owned parent at screen centre, like Blizzard's SpellActivationOverlayFrame;
-- each overlay key owns up to two art frames (two for a complex position), created once and kept,
-- never reallocated per show.

local PLACEHOLDER_TEXTURE = "Interface\\Buttons\\WHITE8X8"

local parentFrame
local artFrames = {}
local shownKeys = {}

-- Blizzard's own opacity setting, the one cheap thing it honours. displaySpellActivationOverlays
-- is deliberately NOT honoured: a player who turned Blizzard's procs off may still want TBT's.
local OPACITY_CVAR = "spellActivationOverlayOpacity"
local OPACITY_CVAR_LOWER = OPACITY_CVAR:lower()

local function OverlayOpacity()
	local raw = GetCVar and GetCVar(OPACITY_CVAR)
	if raw == nil or issecretvalue(raw) then
		return 1
	end
	local value = tonumber(raw)
	if value and value >= 0 and value <= 1 then
		return value
	end
	return 1
end

local function EnsureParent()
	if parentFrame then
		return parentFrame
	end
	parentFrame = CreateFrame("Frame", "TBTProcOverlayFrame", UIParent)
	parentFrame:SetPoint("CENTER")
	parentFrame:SetSize(LONG_SIDE, LONG_SIDE)
	parentFrame:SetAlpha(OverlayOpacity())
	-- The template's fade-out OnFinished calls overlay:GetParent():ReleaseOverlay(overlay). TBT
	-- keeps its art frames per key instead of pooling them, so releasing one is hiding it.
	function parentFrame:ReleaseOverlay(overlay)
		overlay:Hide()
	end
	return parentFrame
end

-- An art frame inheriting Blizzard's template when the client has it (capability check), else a
-- plain frame with a texture child: no animation, plain Show/Hide, never an error.
local function NewArtFrame(parent)
	if SpellActivationOverlayTextureMixin then
		local ok, frame = pcall(CreateFrame, "Frame", nil, parent, "SpellActivationOverlayTemplate")
		if ok and frame then
			frame:Hide()
			if frame.texture and frame.animIn and frame.animOut and frame.pulse then
				return frame
			end
		end
	end
	local frame = CreateFrame("Frame", nil, parent)
	frame.texture = frame:CreateTexture(nil, "ARTWORK")
	frame.texture:SetAllPoints()
	frame:Hide()
	return frame
end

-- The per-key slot list, made once per key so the show path allocates nothing after the first show.
local function SlotsFor(key)
	local slots = artFrames[key]
	if not slots then
		slots = {}
		artFrames[key] = slots
	end
	return slots
end

local function PlaceArt(frame, simple, scale)
	local geo = SIMPLE[simple]
	frame:ClearAllPoints()
	frame:SetPoint(geo.point, parentFrame, geo.relPoint, geo.x, geo.y)
	frame:SetSize(geo.w * scale, geo.h * scale)
	local left, right, top, bottom = 0, 1, 0, 1
	if V_FLIPPED[simple] then
		top, bottom = 1, 0
	end
	if H_FLIPPED[simple] then
		left, right = 1, 0
	end
	local texture = frame.texture
	texture:SetTexCoord(left, right, top, bottom)
	-- Placeholder until Phase 96 ships proc art: a translucent gold block.
	texture:SetTexture(PLACEHOLDER_TEXTURE)
	texture:SetVertexColor(1, 0.82, 0, 0.35)
end

-- Draws the overlay at its position and scale. Plays Blizzard's proc sound once per key on the
-- not-shown -> shown edge (one sound for both halves of a complex position). Safe to call again
-- while shown: it re-applies the geometry and makes no sound.
function ns:ShowOverlayArt(key)
	local entry = ns.db and ns.db.overlays and ns.db.overlays[key]
	if not entry then
		return
	end
	EnsureParent()
	local parts = PARTS[ns:OverlayPosition(entry)]
	local scale = ns:OverlayScale(entry)
	local slots = SlotsFor(key)
	for i = 1, 2 do
		local simple = parts[i]
		local frame = slots[i]
		if simple then
			if not frame then
				frame = NewArtFrame(parentFrame)
				slots[i] = frame
			end
			PlaceArt(frame, simple, scale)
			if frame.animOut then
				-- In case it is fading out: Blizzard stops the fade and shows it again. The fade
				-- paused the pulse, so a frame still on screen resumes it.
				frame.animOut:Stop()
				if frame:IsShown() and frame.pulse.IsPaused and frame.pulse:IsPaused() then
					frame.pulse:Play()
				end
			end
			frame:Show()
		elseif frame and frame:IsShown() then
			if frame.pulse then
				frame.pulse:Stop()
			end
			if frame.animOut then
				frame.animOut:Stop()
			end
			frame:Hide()
		end
	end
	if not shownKeys[key] then
		shownKeys[key] = true
		if SOUNDKIT and SOUNDKIT.UI_POWER_AURA_GENERIC then
			PlaySound(SOUNDKIT.UI_POWER_AURA_GENERIC)
		end
	end
end

-- Blizzard's HideOverlays: pause the pulse and fade out; the fade's OnFinished hides the frame
-- through TBTProcOverlayFrame:ReleaseOverlay. A fallback frame just hides.
function ns:HideOverlayArt(key)
	shownKeys[key] = nil
	local slots = artFrames[key]
	if not slots then
		return
	end
	for i = 1, 2 do
		local frame = slots[i]
		if frame and frame:IsShown() then
			if frame.pulse and frame.animOut then
				if not frame.animOut:IsPlaying() then
					frame.pulse:Pause()
					frame.animOut:Play()
				end
			else
				frame:Hide()
			end
		end
	end
end

-- True while the overlay's art is up (or fading out after the last show call).
function ns:IsOverlayArtShown(key)
	return shownKeys[key] == true
end

---------------------------------------------------------------------------------------------------
-- Data API. Operates on ns.db.overlays only. Record shape (Core.lua ADDON_LOADED):
-- [key] = { spellID = <number the user typed>, section = "overlays"|"hidden", layoutOrder = <n> },
-- plus position/scale once Phase 95's editor writes them.

local HIDDEN_SECTION = "hidden"
local MAX_SPELL_ID = 2147483647

-- Re-evaluates which overlays may draw: only the active section. Plan 94-02 extends it to
-- re-resolve presence. Safe before ADDON_LOADED (no ns.db yet).
function ns:RefreshOverlays()
	local overlays = ns.db and ns.db.overlays
	if not overlays then
		return
	end
	for key in pairs(shownKeys) do
		local entry = overlays[key]
		if not entry or entry.section ~= ns.OVERLAY_SECTION_KEY then
			ns:HideOverlayArt(key)
		else
			ns:ShowOverlayArt(key)
		end
	end
end

-- The next free layoutOrder in a section: one past the highest saved there.
function ns:NextOverlayLayoutOrder(section)
	local highest = 0
	local overlays = ns.db and ns.db.overlays
	if overlays then
		for _, entry in pairs(overlays) do
			local order = entry.layoutOrder
			if entry.section == section and type(order) == "number" and order > highest then
				highest = order
			end
		end
	end
	return highest + 1
end

-- Creates a user overlay for a typed spell ID. Returns ok, reason. The ID is stored exactly as
-- given and never rewritten afterwards.
function ns:AddOverlay(spellID)
	local overlays = ns.db and ns.db.overlays
	if not overlays then
		return false, "TerribleBuffTracker is not loaded yet"
	end
	if
		issecretvalue(spellID)
		or type(spellID) ~= "number"
		or spellID <= 0
		or spellID > MAX_SPELL_ID
		or spellID ~= math.floor(spellID)
	then
		return false, "Enter a spell ID"
	end
	local key = ns:TrackerKey(ns.KIND.USER_OVERLAY, spellID)
	if overlays[key] then
		return false, "Already an overlay for this spell"
	end
	overlays[key] = {
		spellID = spellID,
		section = ns.OVERLAY_SECTION_KEY,
		layoutOrder = ns:NextOverlayLayoutOrder(ns.OVERLAY_SECTION_KEY),
	}
	ns:RefreshOverlays()
	return true
end

function ns:RemoveOverlay(key)
	local overlays = ns.db and ns.db.overlays
	if not overlays or not overlays[key] then
		return
	end
	ns:HideOverlayArt(key)
	overlays[key] = nil
	overlayCDMTracked[key] = nil
	ns:RefreshOverlays()
end

-- Moves an overlay between the active section and Not Displayed; any other section is ignored.
function ns:SetOverlaySection(key, section)
	local entry = ns.db and ns.db.overlays and ns.db.overlays[key]
	if not entry or (section ~= ns.OVERLAY_SECTION_KEY and section ~= HIDDEN_SECTION) then
		return
	end
	entry.section = section
	if section == HIDDEN_SECTION then
		ns:HideOverlayArt(key)
	end
	ns:RefreshOverlays()
end

function ns:SetOverlayLayoutOrder(key, order)
	local entry = ns.db and ns.db.overlays and ns.db.overlays[key]
	if entry and type(order) == "number" then
		entry.layoutOrder = order
	end
end

-- Whether a CDM item frame tracks this overlay's spell. Plan 94-02 fills the table; until then it
-- answers false.
function ns:IsOverlayTrackedByCDM(key)
	return overlayCDMTracked[key] == true
end

---------------------------------------------------------------------------------------------------
-- Events. Registered through pcall: a capability check on the event, never a client check.

local overlayEventFrame = CreateFrame("Frame")
pcall(overlayEventFrame.RegisterEvent, overlayEventFrame, "CVAR_UPDATE")

overlayEventFrame:SetScript("OnEvent", function(_, event, name)
	if event == "CVAR_UPDATE" then
		-- Fires often; one compare, and nothing at all before the first overlay is drawn.
		if parentFrame and not issecretvalue(name) and (name == OPACITY_CVAR or name == OPACITY_CVAR_LOWER) then
			parentFrame:SetAlpha(OverlayOpacity())
		end
	end
end)
