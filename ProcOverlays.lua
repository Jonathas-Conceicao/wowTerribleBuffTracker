local _, ns = ...

-- Proc overlays (Phase 94, PROC-02/03/06/10): the Overlays tab's data, geometry and drawing.
--
-- A user overlay is a record in ns.db.overlays keyed userOverlay:<spellID> (Core.lua ns.KIND),
-- never in ns.db.trackedBuffs, so no buff, cooldown or reminder path ever sees one. This file
-- holds the data API the tab calls, Blizzard's SpellActivationOverlayFrame geometry, and the
-- TBT-owned frame at screen centre that draws an overlay with Blizzard's own
-- SpellActivationOverlayTemplate (fade in, pulse, fade out, sound), and the presence engine that
-- shows an overlay while the CDM holds its aura. Phase 96 adds Forever's class proc rows (ProcRow),
-- offered in the Overlays tab's Suggested section as meta overlays (metaOverlay:<spellID>).
--
-- Bound by MergeMode.lua's CDM rules 1-4: field reads only on a CDM frame, no Blizzard mixin
-- method called on one, no field written on one, nothing ever parented into one. Every value
-- that can be secret goes through issecretvalue() before any compare or concat. Every function
-- called from another file, or from a function declared above it, is defined on ns (the
-- file-local upvalue-order trap).

-- Filled by ns:ResolveOverlayCooldownIDs: [key] = true while an active CDM item frame tracks the
-- overlay's spell. Declared first so ns:IsOverlayTrackedByCDM can answer from the start.
local overlayCDMTracked = {}
-- Filled by the same resolve: [key] = true when the overlay matched a CDM item another overlay
-- had already claimed (first match wins), so its tile can say why it reads as untracked.
local overlayCDMShadowed = {}
-- Filled by the same resolve: [key] = true when every CDM entry (learned or not) matching the
-- overlay's spell reads isKnown false, the flag Blizzard's own settings grey a spell on. An overlay
-- with no CDM entry at all is never unlearned (fail open, as the tracker load rule).
local overlayCDMUnlearned = {}
-- [key] = true for this poll tick while a CDM item holds the overlay's aura. Wiped, never reassigned.
local presentNow = {}

-- Forever class proc rows (Phase 96, PROC-08), filled once at load by ProcRow below. PROC_ROWS is
-- the ordered list (the Suggested order); PROC_ROW_BY_SPELLID[spellID] = row. Declared here, above
-- every function that reads them (the upvalue-order trap); never reassigned.
local PROC_ROWS = {}
local PROC_ROW_BY_SPELLID = {}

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

-- The ProcRow a metaOverlay key names on this client, or nil: for a nil or non-string key, a
-- userOverlay key, or a meta key with no registered row (always on retail). Declared above every
-- accessor that reads it (the upvalue-order trap). Allocates nothing.
local function ProcRowForKey(key)
	local id = ns:KeyNumericID(key, ns.KIND.META_OVERLAY)
	return id and PROC_ROW_BY_SPELLID[id] or nil
end

-- Defaults resolved at read time, in this order: a valid record field, then (for a metaOverlay key
-- only) its ProcRow's value, then the global default. A meta overlay's row defaults are never
-- written to its record. key is optional: absent = no row defaults (the Phase 95 behaviour).

-- The spell a proc row's tooltip describes in place of its buff, or nil (hover-time only).
function ns:OverlayTooltipSpellID(key)
	local row = ProcRowForKey(key)
	return row and row.tooltipSpellID or nil
end

-- The record's position if it names a known one, else the row's, else the default.
function ns:OverlayPosition(entry, key)
	local position = entry and entry.position
	if type(position) == "string" and PARTS[position] then
		return position
	end
	local row = ProcRowForKey(key)
	if row and PARTS[row.position] then
		return row.position
	end
	return ns.OVERLAY_DEFAULT_POSITION
end

-- The record's scale if it is a positive finite number, else the row's, else the default.
function ns:OverlayScale(entry, key)
	local scale = entry and entry.scale
	if type(scale) == "number" and scale > 0 and scale < math.huge then
		return scale
	end
	local row = ProcRowForKey(key)
	if row and type(row.scale) == "number" and row.scale > 0 and row.scale < math.huge then
		return row.scale
	end
	return ns.OVERLAY_DEFAULT_SCALE
end

-- Appearance (Phase 95, PROC-04/05). Every field is optional on a record and absent until the user
-- sets it; every reader below resolves the default at read time and never writes the record. For a
-- metaOverlay key the default is its ProcRow's value first (Phase 96). Record shape additions: art = registry id, color = { r, g, b }, scale (fraction, 1 = Blizzard's
-- size), position = a PARTS key, indicator = "down" | "up" | "left" | "right".
ns.OVERLAY_SCALE_MIN = 0.5
ns.OVERLAY_SCALE_MAX = 2

local OVERLAY_TEXTURE_DIR = "Interface\\AddOns\\TerribleBuffTracker\\Media\\Textures\\"
local PLACEHOLDER_TEXTURE = "Interface\\Buttons\\WHITE8X8"

-- The art picker's data: one row per shipped texture, the picker lists whatever rows exist
-- (CDMTab.lua OVERLAY_ART_CHOICES is built from this table). The 12 file rows (Phase 96, PROC-09)
-- are Blizzard's retail spell-activation overlay textures as redistributed by
-- SpellActivationOverlay (MIT, https://github.com/ennvina/spellactivationoverlay), shipped
-- byte-identical under Media/Textures; scripts/overlay-art-check.js proves the rows, the files,
-- the proc rows and png2blp.js's SOURCELESS_BLPS agree.
ns.OVERLAY_ART = {
	{
		id = "placeholder",
		label = "Placeholder",
		path = PLACEHOLDER_TEXTURE,
		defaultColor = { r = 1, g = 0.82, b = 0 },
		defaultAlpha = 0.35,
	},
	{ id = "genericarc_05", label = "Generic Arc", file = "overlay_genericarc_05" },
	{ id = "arcane_missiles", label = "Arcane Missiles", file = "overlay_arcane_missiles" },
	{ id = "frozen_fingers", label = "Frozen Fingers", file = "overlay_frozen_fingers" },
	{ id = "hot_streak", label = "Hot Streak", file = "overlay_hot_streak" },
	{ id = "natures_grace", label = "Nature's Grace", file = "overlay_natures_grace" },
	{ id = "serendipity", label = "Serendipity", file = "overlay_serendipity" },
	{ id = "raging_blow", label = "Raging Blow", file = "overlay_raging_blow" },
	{ id = "daybreak", label = "Daybreak", file = "overlay_daybreak" },
	{ id = "white_tiger", label = "White Tiger", file = "overlay_white_tiger" },
	{ id = "maelstrom_weapon", label = "Maelstrom Weapon", file = "overlay_maelstrom_weapon" },
	{ id = "nightfall", label = "Nightfall", file = "overlay_nightfall" },
	{ id = "impact", label = "Impact", file = "overlay_impact" },
	-- Not from SpellActivationOverlay: retail's own texture for Overpowered Missiles (spell 1277009,
	-- SpellActivationOverlay.db2 row 5007, FileDataID 6160020), taken byte-identical from the retail
	-- client data (as listed on wago.tools) and shipped as-is like the rows above.
	{ id = "overpowered_missiles", label = "Overpowered Missiles", file = "overlay_overpowered_missiles" },
}
ns.OVERLAY_DEFAULT_ART = "placeholder"

local ART_BY_ID = {}
local ART_PATH = {}
for _, row in ipairs(ns.OVERLAY_ART) do
	ART_BY_ID[row.id] = row
	ART_PATH[row.id] = row.path or (OVERLAY_TEXTURE_DIR .. row.file)
end

-- Load-time only (Phase 96, PROC-08): builds one Forever class proc row and indexes it. spellID is
-- the ID a placed meta overlay matches against the CDM (its key is metaOverlay:<spellID>); art is an
-- ns.OVERLAY_ART id; position a PARTS key; scale a fraction of Blizzard's size; r, g, b are 0-255 so
-- a row reads like the research table (.planning/research/FOREVER-PROCS.md). Arguments are
-- load-time literals, never secret. This is the ONE point that keeps a row off a client: nothing
-- registers unless ns.CLIENT_IS_FOREVER (the one sanctioned client check), so retail has no rows
-- and Suggested under Overlays stays empty there (PROC-10 unchanged). A record has no per-overlay
-- alpha (only an art row's defaultAlpha), so SpellActivationOverlay's alpha-222 rows use the grey
-- 222, 222, 222 instead.
-- Procs whose two-sided art is split by stack count (user, 2026-12-01): the first side shows from
-- one stack, the second only at two. Fingers of Frost holds up to two charges.
local STACK_SPLIT_SPELLS = { [400670] = true }

-- Procs whose matched buff has no description, so the tile tooltip shows the talent that grants it
-- instead (user, 2026-12-01: only a name and "Instant"). Druid: Clearcasting 16870 -> Omen of
-- Clarity 16864; Nature's Grace 16886 -> the Nature's Grace talent 16880.
local TOOLTIP_SPELLS = { [16870] = 16864, [16886] = 16880 }

local function ProcRow(class, spellID, art, position, scale, r, g, b)
	if ns.CLIENT_IS_FOREVER ~= true then
		return
	end
	local row = {
		class = class,
		spellID = spellID,
		art = art,
		position = position,
		scale = scale,
		r = r / 255,
		g = g / 255,
		b = b / 255,
		-- Minted once here (Core.lua loads first) so the Suggested listing builds no string.
		key = ns:TrackerKey(ns.KIND.META_OVERLAY, spellID),
		stackSplit = STACK_SPLIT_SPELLS[spellID] == true,
		tooltipSpellID = TOOLTIP_SPELLS[spellID],
	}
	PROC_ROWS[#PROC_ROWS + 1] = row
	PROC_ROW_BY_SPELLID[spellID] = row
end

-- The Forever proc rows, in Suggested order (one row per proc, one texture per row, no per-stack
-- art). Presentation from Blizzard's retail SpellActivationOverlay data via SpellActivationOverlay's
-- classes/*.lua. Clearcasting matches on 11213, the ID the mage probe saw the CDM item track
-- (.planning/research/PROC-STACKS-PROBE.md); the buff itself is 12536.
ProcRow("MAGE", 11213, "arcane_missiles", "LeftRight", 1, 255, 255, 255) -- Mage: Clearcasting (buff 12536), the CDM item the mage probe proved present; arcane_missiles art (user, 2026-12-01)
ProcRow("MAGE", 400589, "overpowered_missiles", "Top", 1, 255, 255, 255) -- Mage: Missile Barrage, matches the talent 400588 CDM item; mage probe proved it present. Retail's Overpowered Missiles art (db2 row 5007, scale 1, white), placed Top rather than retail's Bottom (user, 2026-12-01)
ProcRow("MAGE", 400670, "frozen_fingers", "LeftRight", 1, 255, 255, 255) -- Mage: Fingers of Frost (unverified in game)
ProcRow("MAGE", 400625, "hot_streak", "LeftRight", 0.9, 255, 255, 255) -- Mage: Hot Streak (unverified in game)
ProcRow("DRUID", 16870, "natures_grace", "LeftRight", 1, 255, 255, 255) -- Druid: Omen of Clarity, natures_grace in every form, no form check; the user can change the art (unverified in game)
ProcRow("DRUID", 16886, "serendipity", "Top", 0.7, 255, 255, 255) -- Druid: Nature's Grace (unverified in game)
ProcRow("HUNTER", 415407, "raging_blow", "LeftRight", 1.2, 222, 222, 222) -- Hunter: Rapid Killing, alpha 222 as grey (unverified in game)
ProcRow("PALADIN", 53672, "daybreak", "LeftRight", 1, 255, 255, 255) -- Paladin: Infusion of Light, ID 53672 unverified (SAO "@todo check") (unverified in game)
ProcRow("PRIEST", 27828, "white_tiger", "LeftRight", 1.25, 32, 192, 255) -- Priest: Martyrdom (unverified in game)
ProcRow("ROGUE", 14143, "raging_blow", "LeftRight", 1.2, 222, 222, 222) -- Rogue: Remorseless Attacks, alpha 222 as grey (unverified in game)
ProcRow("SHAMAN", 16246, "genericarc_05", "LeftRight", 1, 255, 255, 255) -- Shaman: Elemental Focus (unverified in game)
ProcRow("SHAMAN", 408505, "maelstrom_weapon", "Top", 1, 255, 255, 255) -- Shaman: Maelstrom Weapon (unverified in game)
ProcRow("WARLOCK", 17941, "nightfall", "LeftRight", 1, 255, 255, 255) -- Warlock: Nightfall (unverified in game)
ProcRow("WARLOCK", 440873, "impact", "Top", 0.8, 255, 255, 255) -- Warlock: Decimation (unverified in game)

ns.OVERLAY_INDICATORS = {
	{ key = "none", label = "None" },
	{ key = "down", label = "Down" },
	{ key = "up", label = "Up" },
	{ key = "left", label = "Left" },
	{ key = "right", label = "Right" },
}
-- "none" is a picker choice only, never stored: absent = none.
local INDICATOR_STORED = { down = true, up = true, left = true, right = true }

-- Rotation of the art in quarter turns, clockwise (user, 2026-12-01). 0 is a picker choice only,
-- never stored: absent = no rotation. Applied through the texture coordinates, never SetRotation,
-- so the art stays inside its own frame; a quarter turn swaps the frame's width and height.
ns.OVERLAY_ROTATIONS = {
	{ key = 0, label = "None" },
	{ key = 90, label = "90°" },
	{ key = 180, label = "180°" },
	{ key = 270, label = "270°" },
}
local ROTATION_STORED = { [90] = true, [180] = true, [270] = true }

-- The record's art row if it names a known one, else the row's art, else the default art.
function ns:OverlayArt(entry, key)
	local id = entry and entry.art
	if type(id) == "string" and ART_BY_ID[id] then
		return ART_BY_ID[id]
	end
	local row = ProcRowForKey(key)
	if row and ART_BY_ID[row.art] then
		return ART_BY_ID[row.art]
	end
	return ART_BY_ID[ns.OVERLAY_DEFAULT_ART]
end

local function ValidUnit(v)
	return type(v) == "number" and v >= 0 and v <= 1
end

-- True for a table whose r, g, b are numbers in 0..1. CDMTab.lua's Colour field prefill calls it too.
function ns:IsValidOverlayColor(c)
	return type(c) == "table" and ValidUnit(c.r) and ValidUnit(c.g) and ValidUnit(c.b)
end

-- The colour shown while a record has none: the ProcRow's colour for a metaOverlay key with a
-- row, else the art row's defaultColor, else white. Three numbers, no allocation. Defined here,
-- below ART_BY_ID, because it reads it (the upvalue-order trap). CDMTab's Colour swatch calls it.
function ns:OverlayDefaultColor(key, artID)
	local row = ProcRowForKey(key)
	if row then
		return row.r, row.g, row.b
	end
	local art = artID and ART_BY_ID[artID]
	local d = art and art.defaultColor
	if d then
		return d.r, d.g, d.b
	end
	return 1, 1, 1
end

-- The record's colour if valid, else the default colour for the key and the resolved art.
function ns:OverlayColor(entry, key)
	local c = entry and entry.color
	if ns:IsValidOverlayColor(c) then
		return c.r, c.g, c.b
	end
	return ns:OverlayDefaultColor(key, ns:OverlayArt(entry, key).id)
end

function ns:OverlayRotation(entry)
	local v = entry and entry.rotation
	if type(v) == "number" and ROTATION_STORED[v] then
		return v
	end
	return 0
end

function ns:OverlayIndicator(entry)
	local v = entry and entry.indicator
	if type(v) == "string" and INDICATOR_STORED[v] then
		return v
	end
	return nil
end

local function IsFinite(v)
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

local function Clamp01(v)
	return math.min(1, math.max(0, v))
end

-- field name -> validator(value) returning ok, normalised. nil always means "clear to default".
local APPEARANCE_FIELDS = {
	art = function(v)
		if v == nil then
			return true, nil
		end
		return type(v) == "string" and ART_BY_ID[v] ~= nil, v
	end,
	color = function(v)
		if v == nil then
			return true, nil
		end
		if type(v) ~= "table" then
			return false
		end
		local r, g, b = v.r, v.g, v.b
		if issecretvalue(r) or issecretvalue(g) or issecretvalue(b) then
			return false
		end
		if not (IsFinite(r) and IsFinite(g) and IsFinite(b)) then
			return false
		end
		return true, { r = Clamp01(r), g = Clamp01(g), b = Clamp01(b) }
	end,
	scale = function(v)
		if v == nil then
			return true, nil
		end
		if not IsFinite(v) then
			return false
		end
		return true, math.min(ns.OVERLAY_SCALE_MAX, math.max(ns.OVERLAY_SCALE_MIN, v))
	end,
	position = function(v)
		if v == nil then
			return true, nil
		end
		return type(v) == "string" and PARTS[v] ~= nil, v
	end,
	indicator = function(v)
		if v == nil then
			return true, nil
		end
		return type(v) == "string" and INDICATOR_STORED[v] == true, v
	end,
	rotation = function(v)
		if v == nil or v == 0 then
			return true, nil
		end
		return type(v) == "number" and ROTATION_STORED[v] == true, v
	end,
	-- PROC-11: off is the default and is stored as absent; only the user's tick is saved (true).
	hideBuff = function(v)
		if v == nil or v == false then
			return true, nil
		end
		return v == true, true
	end,
}

-- Writes only the listed fields that are appearance fields; validates all first, writes nothing on
-- any failure. A nil value clears the field back to its default (an explicit user action).
function ns:SetOverlayAppearance(key, values, keys)
	local entry = ns.db and ns.db.overlays and ns.db.overlays[key]
	if not entry then
		return false, "Overlay not found"
	end
	values = values or {}
	local normalised = {}
	for _, name in ipairs(keys or {}) do
		local validate = APPEARANCE_FIELDS[name]
		if validate then
			local v = values[name]
			if issecretvalue(v) then
				return false, "Invalid " .. name
			end
			local ok, norm = validate(v)
			if not ok then
				return false, "Invalid " .. name
			end
			normalised[name] = { norm }
		end
	end
	for name, box in pairs(normalised) do
		entry[name] = box[1]
	end
	ns:RefreshOverlays()
	if ns.QueueMergeShownSlots then
		ns:QueueMergeShownSlots()
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- Drawing. One TBT-owned parent at screen centre, like Blizzard's SpellActivationOverlayFrame;
-- each overlay key owns up to two art frames (two for a complex position), created once and kept,
-- never reallocated per show.

local parentFrame
local artFrames = {}
local shownKeys = {}

-- Live edit preview: while the edit dialog is open on an overlay, draftEntry stands in for its saved
-- record wherever the overlay is drawn, so a change shows at once. Save writes the record; Cancel
-- just drops the draft. The draft is the dialog's own table and is never written to ns.db.
local draftKey, draftEntry = nil, nil

-- Blizzard's own opacity setting, followed while it is above 0. TBT overlays are user-created, so
-- turning Blizzard's alerts off does not turn TBT's off: displaySpellActivationOverlays is not
-- honoured, and an opacity of 0 draws at full opacity. On retail the "Spell Alert Opacity" slider
-- is the only alerts switch, and its 0 is "off" (it sets displaySpellActivationOverlays to false),
-- so honouring 0 would hide the art while the proc sound still played.
local OPACITY_CVAR = "spellActivationOverlayOpacity"
local OPACITY_CVAR_LOWER = OPACITY_CVAR:lower()

local function OverlayOpacity()
	local raw = GetCVar and GetCVar(OPACITY_CVAR)
	if raw == nil or issecretvalue(raw) then
		return 1
	end
	local value = tonumber(raw)
	if value and value > 0 and value <= 1 then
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

-- Sets a texture's coordinates for the art's flips and a clockwise quarter-turn rotation. A mirrored
-- half (exactly one axis flipped) turns the other way, so a complex position stays symmetric.
local function SetArtTexCoord(texture, flipH, flipV, rotation)
	local l, r, t, b = 0, 1, 0, 1
	if flipV then
		t, b = 1, 0
	end
	if flipH then
		l, r = 1, 0
	end
	if rotation ~= 0 and rotation ~= 180 and flipH ~= flipV then
		rotation = 360 - rotation
	end
	-- Corner order: upper-left, lower-left, upper-right, lower-right.
	if rotation == 90 then
		texture:SetTexCoord(l, b, r, b, l, t, r, t)
	elseif rotation == 180 then
		texture:SetTexCoord(r, b, r, t, l, b, l, t)
	elseif rotation == 270 then
		texture:SetTexCoord(r, t, l, t, r, b, l, b)
	else
		texture:SetTexCoord(l, r, t, b)
	end
end

local function PlaceArt(frame, simple, scale, rotation, path, r, g, b, a)
	local geo = SIMPLE[simple]
	frame:ClearAllPoints()
	frame:SetPoint(geo.point, parentFrame, geo.relPoint, geo.x, geo.y)
	if rotation == 90 or rotation == 270 then
		frame:SetSize(geo.h * scale, geo.w * scale)
	else
		frame:SetSize(geo.w * scale, geo.h * scale)
	end
	local flipH, flipV = H_FLIPPED[simple] == true, V_FLIPPED[simple] == true
	local texture = frame.texture
	SetArtTexCoord(texture, flipH, flipV, rotation)
	texture:SetTexture(path)
	if path ~= PLACEHOLDER_TEXTURE then
		-- A missing file: Forever returns true from SetTexture and nil from GetTexture.
		local set = texture:GetTexture()
		if not issecretvalue(set) and set == nil then
			path = PLACEHOLDER_TEXTURE
			texture:SetTexture(path)
		end
	end
	texture:SetVertexColor(r, g, b, a)
	frame.artR, frame.artG, frame.artB = r, g, b
	frame.artPath = path
	frame.artAlpha = a
	frame.flipH = flipH
	frame.flipV = flipV
	frame.artRotation = rotation
end

-- Duration indicator (PROC-05), drawn as liquid running out (user, 2026-12-01): the art's own
-- texture becomes a dim, grey copy in the background, and the coloured art on top empties in the
-- chosen direction as the aura runs down. Each art frame owns a lazily made StatusBar "shade" whose
-- invisible fill covers the ELAPSED part, and a clipping frame anchored from the fill's edge to the
-- far edge of the art: the coloured copy inside it shows only the time left. The engine does the
-- geometry, so no time value is ever computed with. The CDM item frame is read by field only
-- (cooldownID, auraDataCached); the secret expirationTime goes straight to SetMinMaxValues and is
-- never compared, summed or concatenated. No timer-duration, aura-duration, cooldown or curve call.
--
-- down = Reverse (the elapsed fill grows from the top, so the art empties downwards) is
-- user-verified in combat on Forever (PROC-STACKS-PROBE); up, left and right are inferred and
-- checked in Phase 102. One table, so a wrong guess is a one-line flip.
local DRAIN = {
	down = { vertical = true, reverse = true },
	up = { vertical = true, reverse = false },
	right = { vertical = false, reverse = false },
	left = { vertical = false, reverse = true },
}
-- The background copy: desaturated, this grey, at this fraction of the art's alpha.
local DRAIN_BG_GREY = 0.45
local DRAIN_BG_ALPHA = 0.6
local DRAIN_INTERVAL = 0.04
local PREVIEW_LOOP = 6
-- A unique sentinel stored in rangeByKey while the preview's constant 0..PREVIEW_LOOP range is applied.
local PREVIEW_RANGE = {}

-- All wiped, never reassigned. itemByKey: the CDM item frame matched to the overlay (a reference
-- only, nothing written on it); itemIDByKey: the cooldownID it was matched under; startByKey: t0;
-- cachedByKey: the last auraDataCached table reference; instanceByKey / expByKey: the last
-- auraInstanceID / expirationTime read while NOT secret (never a secret value); drainActive: keys
-- whose shade is drawing; rangeByKey: the auraDataCached table the shade's min/max was last set
-- from (nil: set it on the next tick; PREVIEW_RANGE: the preview's constant range is applied);
-- shadeFailed: keys whose range setter rejected the expiration, shade off until the next show.
local itemByKey = {}
local itemIDByKey = {}
local startByKey = {}
local cachedByKey = {}
local instanceByKey = {}
local expByKey = {}
local rangeByKey = {}
local shadeFailed = {}
local drainActive = {}
local previouslyPresent = {}
local drainCount = 0
local drainElapsed = 0
local previewing = false
local previewStart = 0
local drainFrame = CreateFrame("Frame")

-- The mirrored half inverts the fill direction on its flipped axis (art space, RESEARCH A3).
local function ShadeReverse(frame, indicator)
	local d = DRAIN[indicator]
	local reverse = d.reverse
	if d.vertical then
		if frame.flipV then
			reverse = not reverse
		end
	elseif frame.flipH then
		reverse = not reverse
	end
	return reverse
end

-- A draining art does not pulse: the template's pulse is a Scale animation on the art frame, and the
-- clip window does not scale with it, so the coloured copy slid and resized against the clip on every
-- beat (user, 2026-12-01: the preview's sizes and movement looked wrong). Hooked once per frame.
local function HoldPulseWhileDraining(pulse)
	local frame = pulse:GetParent()
	if frame.shadeWanted then
		pulse:Stop()
	end
end

-- The elapsed-fill StatusBar, the clipping frame and the coloured copy inside it, made once per art
-- frame. The coloured copy is a texture on a child frame of the clip (clipping is certain for child
-- frames), anchored to the art frame so it never moves as the clip shrinks.
local function EnsureShade(frame)
	local bar = frame.shade
	if not bar then
		bar = CreateFrame("StatusBar", nil, frame)
		bar:SetAllPoints(frame)
		bar:SetFrameLevel(frame:GetFrameLevel() + 1)
		bar:SetStatusBarTexture(PLACEHOLDER_TEXTURE)
		bar:GetStatusBarTexture():SetAlpha(0)
		frame.shade = bar
		local clip = CreateFrame("Frame", nil, frame)
		clip:SetFrameLevel(frame:GetFrameLevel() + 2)
		clip:SetClipsChildren(true)
		frame.drainClip = clip
		local holder = CreateFrame("Frame", nil, clip)
		holder:SetAllPoints(frame)
		local fullArt = holder:CreateTexture(nil, "ARTWORK")
		fullArt:SetAllPoints(holder)
		frame.drainArt = fullArt
		if frame.pulse and frame.pulse.HookScript then
			frame.pulse:HookScript("OnPlay", HoldPulseWhileDraining)
		end
	end
	return bar
end

-- Anchors the clip from the elapsed fill's inner edge to the art's far edge, so it holds exactly the
-- part still to run out. reverse: the fill grows from the top (vertical) or the right (horizontal).
local function AnchorDrainClip(frame, vertical, reverse)
	local clip = frame.drainClip
	local fill = frame.shade:GetStatusBarTexture()
	clip:ClearAllPoints()
	if vertical then
		if reverse then
			clip:SetPoint("TOPLEFT", fill, "BOTTOMLEFT")
			clip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
		else
			clip:SetPoint("TOPLEFT", frame, "TOPLEFT")
			clip:SetPoint("BOTTOMRIGHT", fill, "TOPRIGHT")
		end
	elseif reverse then
		clip:SetPoint("TOPLEFT", frame, "TOPLEFT")
		clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMLEFT")
	else
		clip:SetPoint("TOPLEFT", fill, "TOPRIGHT")
		clip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
	end
end

-- Called after PlaceArt, which set the art's colour. Without an indicator the art is drawn as is;
-- with one, the art's own texture becomes the dim background and the coloured copy drains on top,
-- full until the first drain tick sets the range.
local function ApplyShade(frame, indicator)
	frame.shadeWanted = indicator ~= nil
	local texture = frame.texture
	if not indicator then
		texture:SetDesaturated(false)
		if frame.shade then
			frame.shade:Hide()
			frame.drainClip:Hide()
			-- The indicator was just turned off on a shown art: give it its pulse back (unless the
			-- fade-in is still running, whose OnFinished starts the pulse itself).
			local pulse = frame.pulse
			if
				pulse
				and frame:IsShown()
				and not pulse:IsPlaying()
				and not (frame.animIn and frame.animIn:IsPlaying())
				and not (frame.animOut and frame.animOut:IsPlaying())
			then
				pulse:Play()
			end
		end
		return
	end
	local bar = EnsureShade(frame)
	if frame.pulse then
		frame.pulse:Stop()
	end
	local a = frame.artAlpha or 1
	texture:SetDesaturated(true)
	texture:SetVertexColor(DRAIN_BG_GREY, DRAIN_BG_GREY, DRAIN_BG_GREY, a * DRAIN_BG_ALPHA)
	local fullArt = frame.drainArt
	fullArt:SetTexture(frame.artPath)
	fullArt:SetVertexColor(frame.artR, frame.artG, frame.artB, a)
	SetArtTexCoord(fullArt, frame.flipH, frame.flipV, frame.artRotation or 0)
	local vertical = DRAIN[indicator].vertical
	bar:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
	local reverse = ShadeReverse(frame, indicator)
	if bar.SetFillStyle and Enum and Enum.StatusBarFillStyle then
		bar:SetFillStyle(reverse and Enum.StatusBarFillStyle.Reverse or Enum.StatusBarFillStyle.Standard)
	else
		bar:SetReverseFill(reverse)
	end
	AnchorDrainClip(frame, vertical, reverse)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	bar:Show()
	frame.drainClip:Show()
end

-- A drain with no usable range (no duration, or the range setter refused it) shows the art full:
-- nothing elapsed, so the coloured copy covers the whole art.
local function ShowDrainFull(shade)
	shade:SetMinMaxValues(0, 1)
	shade:SetValue(0)
end

-- Real presence wins over the preview. A key with a readable aura drains from t0 to the aura's
-- expiration; a recycled pool frame (cooldownID changed) never drives the wrong overlay.
local function DrainTick(_, elapsed)
	drainElapsed = drainElapsed + elapsed
	if drainElapsed < DRAIN_INTERVAL then
		return
	end
	drainElapsed = 0
	local now = GetTime()
	for key in pairs(drainActive) do
		local slots = artFrames[key]
		if slots then
			local item = itemByKey[key]
			if presentNow[key] and item then
				local cid = item.cooldownID
				if not issecretvalue(cid) and cid == itemIDByKey[key] then
					local cached = item.auraDataCached
					if not issecretvalue(cached) and ns:CanReadTable(cached) then
						-- The CDM swaps auraDataCached on every RefreshData (a stack spent, a layout
						-- pass, a target change), so a new table alone is no re-proc. t0 restarts only
						-- on a readable new instance or a readable later expiration; when both are
						-- secret it keeps t0 (a secret-only refresh is not seen, checked in Phase 102).
						if cached ~= cachedByKey[key] then
							cachedByKey[key] = cached
							local restart = false
							local inst = item.auraInstanceID
							if not issecretvalue(inst) and inst ~= nil then
								if instanceByKey[key] ~= nil and inst ~= instanceByKey[key] then
									restart = true
								end
								instanceByKey[key] = inst
							end
							local exp = cached.expirationTime
							if not issecretvalue(exp) and type(exp) == "number" then
								local last = expByKey[key]
								if last ~= nil and exp > last then
									restart = true
								end
								expByKey[key] = exp
							end
							if restart then
								startByKey[key] = now
							end
						end
						local expiration = cached.expirationTime
						if issecretvalue(expiration) or expiration ~= nil then
							local noDuration = false
							if not issecretvalue(expiration) then
								noDuration = expiration == 0 or expiration <= startByKey[key]
							end
							-- The range is set only when the aura table (and so t0 or the
							-- expiration) changed; each tick only moves the value. A secret
							-- expiration is proven accepted on Forever only, so the setter runs
							-- under pcall and a rejection shows the art full for this show.
							local apply = rangeByKey[key] ~= cached
							rangeByKey[key] = cached
							-- "Drain wanted" is the frame's shadeWanted flag, not the shade's
							-- visibility: a no-duration read shows the art full (nothing
							-- elapsed) and a later valid read (or the preview) drains it again.
							for i = 1, 2 do
								local frame = slots[i]
								local shade = frame and frame.shadeWanted and frame.shade
								if shade then
									if
										apply
										and not noDuration
										and not shadeFailed[key]
										and not pcall(shade.SetMinMaxValues, shade, startByKey[key], expiration)
									then
										shadeFailed[key] = true
									end
									if noDuration or shadeFailed[key] then
										ShowDrainFull(shade)
									else
										shade:SetValue(now)
									end
								end
							end
						end
					end
				end
			elseif previewing and not presentNow[key] then
				local previewApply = rangeByKey[key] ~= PREVIEW_RANGE
				for i = 1, 2 do
					local frame = slots[i]
					local shade = frame and frame.shadeWanted and frame.shade
					if shade then
						if previewApply then
							shade:SetMinMaxValues(0, PREVIEW_LOOP)
						end
						shade:SetValue((now - previewStart) % PREVIEW_LOOP)
					end
				end
				rangeByKey[key] = PREVIEW_RANGE
			end
		end
	end
end

local function UpdateDrain()
	if drainCount > 0 then
		if not drainFrame:GetScript("OnUpdate") then
			drainElapsed = DRAIN_INTERVAL
			drainFrame:SetScript("OnUpdate", DrainTick)
		end
	elseif drainFrame:GetScript("OnUpdate") then
		drainFrame:SetScript("OnUpdate", nil)
	end
end

local function SetDrainActive(key, on)
	if on then
		if not drainActive[key] then
			drainActive[key] = true
			drainCount = drainCount + 1
		end
	elseif drainActive[key] then
		drainActive[key] = nil
		drainCount = drainCount - 1
	end
	UpdateDrain()
end

-- Stack split (STACK_SPLIT_SPELLS): the second art frame of a two-sided position is drawn inside a
-- clipping "gate" that is open only at two stacks. The count is secret in combat, so it is never
-- compared: it goes straight to a StatusBar's SetValue over 0..2, and the gate is anchored from the
-- bar's midpoint to its fill's edge. The bar is twice the gate's width, its left half a dummy area,
-- so one stack fills exactly that half (gate zero wide) and two fill it all (gate covers the art
-- plus a margin for the pulse). The fill never sits at its minimum, where a StatusBar may hide it.
-- A count the bar refuses, or none (the preview), opens the gate: both sides show, as before.
local STACK_GATE_MAX = 2
local STACK_GATE_MARGIN = 32
local stackGated = {}

local function GateReleaseOverlay(_, overlay)
	overlay:Hide()
end

-- Keeps the drain's child frames above a frame whose level changed with its parent.
local function RelevelArtFrame(frame, level)
	frame:SetFrameLevel(level)
	if frame.shade then
		frame.shade:SetFrameLevel(level + 1)
		frame.drainClip:SetFrameLevel(level + 2)
	end
end

local function UpdateStackGate(key, bar)
	local item = presentNow[key] and itemByKey[key]
	local cached = item and item.auraDataCached
	if cached ~= nil and not issecretvalue(cached) and ns:CanReadTable(cached) then
		local apps = cached.applications
		if issecretvalue(apps) then
			if pcall(bar.SetValue, bar, apps) then
				return
			end
		elseif type(apps) == "number" and apps >= 1 then
			bar:SetValue(apps >= STACK_GATE_MAX and STACK_GATE_MAX or 1)
			return
		end
	end
	bar:SetValue(STACK_GATE_MAX)
end

local function ApplyStackGate(key, frame)
	local gate = frame.stackGate
	local bar = frame.stackBar
	if not gate then
		bar = CreateFrame("StatusBar", nil, parentFrame)
		bar:SetStatusBarTexture(PLACEHOLDER_TEXTURE)
		bar:GetStatusBarTexture():SetAlpha(0)
		bar:SetOrientation("HORIZONTAL")
		bar:SetMinMaxValues(0, STACK_GATE_MAX)
		gate = CreateFrame("Frame", nil, parentFrame)
		gate:SetClipsChildren(true)
		-- The template's fade-out hands the frame to its parent's ReleaseOverlay.
		gate.ReleaseOverlay = GateReleaseOverlay
		gate:SetPoint("TOPLEFT", frame, "TOPLEFT", -STACK_GATE_MARGIN, STACK_GATE_MARGIN)
		gate:SetPoint("BOTTOMRIGHT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
		frame.stackGate = gate
		frame.stackBar = bar
	end
	-- The frame's size is set by PlaceArt from plain numbers, so it is readable here.
	local span = frame:GetWidth() + 2 * STACK_GATE_MARGIN
	bar:ClearAllPoints()
	bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", STACK_GATE_MARGIN, STACK_GATE_MARGIN)
	bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -STACK_GATE_MARGIN - span, -STACK_GATE_MARGIN)
	if frame:GetParent() ~= gate then
		frame:SetParent(gate)
		RelevelArtFrame(frame, gate:GetFrameLevel() + 1)
	end
	bar:Show()
	gate:Show()
	stackGated[key] = bar
	UpdateStackGate(key, bar)
end

local function ClearStackGate(key, frame)
	stackGated[key] = nil
	if frame and frame.stackGate then
		if frame:GetParent() ~= parentFrame then
			frame:SetParent(parentFrame)
			RelevelArtFrame(frame, parentFrame:GetFrameLevel() + 1)
		end
		frame.stackGate:Hide()
		frame.stackBar:Hide()
	end
end

-- Draws the overlay at its position and scale. Plays Blizzard's proc sound once per key on the
-- not-shown -> shown edge unless silent (one sound for both halves of a complex position). Safe to
-- call again while shown: it re-applies the geometry and makes no sound.
function ns:ShowOverlayArt(key, silent)
	local entry = ns.db and ns.db.overlays and ns.db.overlays[key]
	if not entry then
		return
	end
	if key == draftKey then
		entry = draftEntry
	end
	EnsureParent()
	local parts = PARTS[ns:OverlayPosition(entry, key)]
	local scale = ns:OverlayScale(entry, key)
	local row = ns:OverlayArt(entry, key)
	local path = ART_PATH[row.id]
	local r, g, b = ns:OverlayColor(entry, key)
	local a = row.defaultAlpha or 1
	local slots = SlotsFor(key)
	local indicator = ns:OverlayIndicator(entry)
	local rotation = ns:OverlayRotation(entry)
	for i = 1, 2 do
		local simple = parts[i]
		local frame = slots[i]
		if simple then
			if not frame then
				frame = NewArtFrame(parentFrame)
				slots[i] = frame
			end
			PlaceArt(frame, simple, scale, rotation, path, r, g, b, a)
			ApplyShade(frame, indicator)
			if frame.animOut then
				-- In case it is fading out: Blizzard stops the fade and shows it again. The fade
				-- paused the pulse, so a frame still on screen resumes it.
				frame.animOut:Stop()
				if frame:IsShown() and frame.pulse.IsPaused and frame.pulse:IsPaused() then
					frame.pulse:Play()
				end
			end
			frame:Show()
		elseif frame then
			-- The unused half of a simple position: the drain leaves it alone.
			frame.shadeWanted = false
			if frame:IsShown() then
				if frame.pulse then
					frame.pulse:Stop()
				end
				if frame.animOut then
					frame.animOut:Stop()
				end
				if frame.shade then
					frame.shade:Hide()
				end
				frame:Hide()
			end
		end
	end
	local procRow = ProcRowForKey(key)
	if procRow and procRow.stackSplit and parts[2] and slots[2] then
		ApplyStackGate(key, slots[2])
	else
		ClearStackGate(key, slots[2])
	end
	-- ApplyShade reset the range; the next drain tick sets it again. A new show retries a range the
	-- last one rejected.
	rangeByKey[key] = nil
	shadeFailed[key] = nil
	SetDrainActive(key, indicator ~= nil)
	-- Set the range now rather than on the next tick: ApplyShade showed the art full, and an edit
	-- re-applies it on every slider step, which flashed the full art between ticks.
	if indicator then
		DrainTick(nil, DRAIN_INTERVAL)
	end
	if not shownKeys[key] then
		shownKeys[key] = true
		if not silent and SOUNDKIT and SOUNDKIT.UI_POWER_AURA_GENERIC then
			PlaySound(SOUNDKIT.UI_POWER_AURA_GENERIC)
		end
	end
end

-- Blizzard's HideOverlays: pause the pulse and fade out; the fade's OnFinished hides the frame
-- through TBTProcOverlayFrame:ReleaseOverlay. A fallback frame just hides.
function ns:HideOverlayArt(key)
	shownKeys[key] = nil
	SetDrainActive(key, false)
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

---------------------------------------------------------------------------------------------------
-- Presence (PROC-02, PROC-10). An overlay shows while a CDM item frame for its spell holds an
-- aura instance. The proof is .planning/research/PROC-STACKS-PROBE.md (in combat, Forever).
--
-- The walk over the four viewers' item frames is the one generic-container call MergeMode.lua
-- admits (viewer.itemFramePool:EnumerateActive, argued above ns:RefreshMergeShownSlots). On an
-- item frame TBT reads two fields and nothing else: item.cooldownID and item.auraInstanceID. No
-- method is called on an item frame, no field is written on one, nothing is parented into one,
-- and the item's aura spell field is never read at all (secret in combat): the spell match goes
-- through C_CooldownViewer's cooldown info, whose spell fields stay readable.
--
-- Presence is "auraInstanceID is non-nil OR secret"; a secret instance is never compared.
--
-- Event wiring: the CDM writes auraInstanceID in its own UNIT_AURA handler and TBT cannot order
-- itself after it, so presence is a light 10 Hz poll, run only while an overlay sits in the
-- active section. The spell -> cooldownID match is cached by cooldownID (so the pool recycling
-- frames on layout never invalidates it) and re-resolved lazily, at the start of the next tick,
-- after a CDM data/layout event, an overlay add/remove/section change, or a cooldownID the cache
-- has never seen turning up in a pool. In combat an existing mapping is kept and the resolve waits
-- for PLAYER_REGEN_ENABLED (see ns:ResolveOverlayCooldownIDs).

local VIEWER_NAMES =
	{ "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer" }
local POLL_INTERVAL = 0.1

-- All module-level, wiped and never reassigned. cooldownIDToKey: [cooldownID] = overlay key.
-- seenCooldownIDs: every readable cooldownID the last resolve walked, matched or not.
-- presentNow: [key] = true for this tick. previousTracked: overlayCDMTracked before a resolve,
-- so the CDM tab is refreshed only when the tile status actually changed.
local cooldownIDToKey = {}
local seenCooldownIDs = {}
local previousTracked = {}
-- previousUnlearned: overlayCDMUnlearned before a resolve, for the same change test.
-- overlayKnownScratch: [key] = true once a matching CDM entry is known, false while only unknown
-- ones matched; the resolve's working table for overlayCDMUnlearned.
local previousUnlearned = {}
local overlayKnownScratch = {}

local resolveDirty = true
local pollActive = false
local pollElapsed = 0
local pollFrame = CreateFrame("Frame")

-- resolveRetry: the last resolve left a cooldownID unmatched while its info was unreadable or one
-- of its spell fields was secret, so that "no match" proves nothing. It is retried once a second
-- out of combat, and at PLAYER_REGEN_ENABLED. infoHadSecret is the per-info flag the match sets.
local RETRY_INTERVAL = 1
local resolveRetry = false
local retryElapsed = 0
local infoHadSecret = false

-- A tile refresh the resolve could not run because a drag owned the panel. A cancelled drop
-- refreshes nothing, so the poll keeps retrying it until the drag is over.
local tileRefreshPending = false

-- Secret-safe equality: a secret never matches, and is noted so the resolve retries later.
local function SpellFieldMatches(value, spellID)
	if value == nil then
		return false
	end
	if issecretvalue(value) then
		infoHadSecret = true
		return false
	end
	return value == spellID
end

local function InfoMatches(info, spellID)
	if
		SpellFieldMatches(info.spellID, spellID)
		or SpellFieldMatches(info.overrideSpellID, spellID)
		or SpellFieldMatches(info.overrideTooltipSpellID, spellID)
	then
		return true
	end
	-- ns:CanReadTable (BuffEngine.lua): a restricted table type-checks as a table but throws when
	-- indexed or measured, so it is skipped like a secret.
	local linked = info.linkedSpellIDs
	if issecretvalue(linked) then
		infoHadSecret = true
	elseif ns:CanReadTable(linked) then
		for i = 1, #linked do
			if SpellFieldMatches(linked[i], spellID) then
				return true
			end
		end
	elseif type(linked) == "table" then
		infoHadSecret = true
	end
	return false
end

-- Whether two key sets differ: the resolve's "did any tile status change" test.
local function KeySetChanged(current, previous)
	for key in pairs(current) do
		if not previous[key] then
			return true
		end
	end
	for key in pairs(previous) do
		if not current[key] then
			return true
		end
	end
	return false
end

-- Fills overlayCDMUnlearned from every CDM entry, learned or not, as Blizzard's settings list them
-- (GetCooldownViewerCategorySet with unlearned allowed). Part of the resolve, so out of combat and
-- only when something marked the mapping stale. A secret, unreadable or missing isKnown is skipped:
-- that entry then proves nothing, and the overlay stays learned (fail open).
local function ResolveOverlayUnlearned(overlays, getInfo)
	local getSet = C_CooldownViewer.GetCooldownViewerCategorySet
	local categories = Enum and Enum.CooldownViewerCategory
	if not getSet or not categories then
		return
	end
	wipe(overlayKnownScratch)
	for _, category in pairs(categories) do
		local ok, ids = pcall(getSet, category, true)
		if ok and ns:CanReadTable(ids) then
			for i = 1, #ids do
				local cooldownID = ids[i]
				if not issecretvalue(cooldownID) then
					local okInfo, info = pcall(getInfo, cooldownID)
					if
						okInfo
						and ns:CanReadTable(info)
						and not issecretvalue(info.isKnown)
						and type(info.isKnown) == "boolean"
					then
						local known = info.isKnown
						for key, entry in pairs(overlays) do
							if overlayKnownScratch[key] ~= true and InfoMatches(info, entry.spellID) then
								overlayKnownScratch[key] = known
							end
						end
					end
				end
			end
		end
	end
	for key, known in pairs(overlayKnownScratch) do
		if known == false then
			overlayCDMUnlearned[key] = true
		end
	end
	-- A class proc row for another class can never be known by this character, and that class's
	-- spell is not in this character's CDM to say so: unlearned (user, 2026-12-01, mage procs
	-- previewing on a druid). A user overlay has no class and is left to the CDM.
	local _, classFile = UnitClass("player")
	if not issecretvalue(classFile) and type(classFile) == "string" then
		for key in pairs(overlays) do
			local row = ProcRowForKey(key)
			if row and row.class ~= classFile then
				overlayCDMUnlearned[key] = true
			end
		end
	end
end

-- Refreshes the Overlays tab's tiles when that tab is on screen. Never mid-drag: the drag owns the
-- panel's OnUpdate, so the refresh is left pending for the next poll tick. A tab that is not on
-- screen needs nothing, as the panel's OnShow and the tab switch refresh the sections themselves.
-- The refresh also restarts the buff preview timers while the CDM window is open, which is
-- cosmetic only.
local function RefreshOverlayTiles()
	local panel = ns.tbtPanel
	if
		not ns.RefreshTBTSections
		or ns.tbtActiveCategory ~= ns.OVERLAY_SECTION_KEY
		or not panel
		or not panel:IsShown()
	then
		tileRefreshPending = false
		return
	end
	if panel:GetScript("OnUpdate") then
		tileRefreshPending = true
		return
	end
	tileRefreshPending = false
	ns:RefreshTBTSections()
end

-- Re-reads which CDM item matches which overlay. Runs only from the poll tick after something
-- marked it dirty, never per tick in steady state, so the info tables it receives are fine.
-- Every overlay is matched, Not Displayed ones too, so the tab's tile status is right for them.
--
-- In combat a mapping that already exists is kept: spell fields may be secret there, and a resolve
-- would wipe a good mapping for one it cannot rebuild. resolveDirty stays set, and
-- PLAYER_REGEN_ENABLED wakes the poll to resolve then. An empty mapping has nothing to lose, so a
-- login or reload in combat still resolves at once.
function ns:ResolveOverlayCooldownIDs()
	if next(cooldownIDToKey) ~= nil and InCombatLockdown() then
		return
	end
	resolveDirty = false
	resolveRetry = false
	retryElapsed = 0
	wipe(previousTracked)
	for key in pairs(overlayCDMTracked) do
		previousTracked[key] = true
	end
	wipe(previousUnlearned)
	for key in pairs(overlayCDMUnlearned) do
		previousUnlearned[key] = true
	end
	wipe(cooldownIDToKey)
	wipe(seenCooldownIDs)
	wipe(overlayCDMTracked)
	wipe(overlayCDMShadowed)
	wipe(overlayCDMUnlearned)

	local overlays = ns.db and ns.db.overlays
	local getInfo = C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo
	if overlays and getInfo and next(overlays) then
		for i = 1, #VIEWER_NAMES do
			local viewer = _G[VIEWER_NAMES[i]]
			local pool = viewer and viewer.itemFramePool
			if pool and pool.EnumerateActive then
				for item in pool:EnumerateActive() do
					local cooldownID = item.cooldownID
					if cooldownID ~= nil and not issecretvalue(cooldownID) and not seenCooldownIDs[cooldownID] then
						seenCooldownIDs[cooldownID] = true
						-- Guarded like MergeMode.lua's read of the same API: the combat-readable
						-- proof is Forever-only, so an inaccessible table is skipped, never indexed.
						local ok, info = pcall(getInfo, cooldownID)
						if ok and ns:CanReadTable(info) then
							infoHadSecret = false
							for key, entry in pairs(overlays) do
								-- First match wins when two overlays name the same CDM item: an item
								-- drives one overlay, and the other reads as not tracked on its tile,
								-- marked shadowed so the tile can say another overlay took the entry.
								if InfoMatches(info, entry.spellID) then
									if cooldownIDToKey[cooldownID] == nil then
										cooldownIDToKey[cooldownID] = key
										overlayCDMTracked[key] = true
									else
										overlayCDMShadowed[key] = true
									end
								end
							end
							if infoHadSecret and cooldownIDToKey[cooldownID] == nil then
								resolveRetry = true
							end
						elseif ok and type(info) == "table" then
							-- Unreadable (restricted) info: unmatched for now, retried later.
							resolveRetry = true
						end
					end
				end
			end
		end
		ResolveOverlayUnlearned(overlays, getInfo)
	end

	-- The Overlays tab's tiles follow, only on a real change (mid-drag it is left pending).
	if KeySetChanged(overlayCDMTracked, previousTracked) or KeySetChanged(overlayCDMUnlearned, previousUnlearned) then
		RefreshOverlayTiles()
		if ns.QueueMergeShownSlots then
			ns:QueueMergeShownSlots()
		end
	end
end

local function PollTick(_, elapsed)
	pollElapsed = pollElapsed + elapsed
	if pollElapsed < POLL_INTERVAL then
		return
	end
	if resolveRetry and not resolveDirty then
		retryElapsed = retryElapsed + pollElapsed
		if retryElapsed >= RETRY_INTERVAL and not InCombatLockdown() then
			resolveDirty = true
		end
	end
	pollElapsed = 0

	if resolveDirty then
		ns:ResolveOverlayCooldownIDs()
	end
	if tileRefreshPending then
		RefreshOverlayTiles()
	end
	if not pollActive then
		-- Woken only to resolve (tile status with no overlay in the active section); kept running
		-- while a tile refresh waits for a drag to end.
		if not tileRefreshPending then
			pollFrame:SetScript("OnUpdate", nil)
		end
		return
	end

	local overlays = ns.db and ns.db.overlays
	if not overlays then
		return
	end

	wipe(presentNow)
	for i = 1, #VIEWER_NAMES do
		local viewer = _G[VIEWER_NAMES[i]]
		local pool = viewer and viewer.itemFramePool
		if pool and pool.EnumerateActive then
			for item in pool:EnumerateActive() do
				local cooldownID = item.cooldownID
				if cooldownID ~= nil and not issecretvalue(cooldownID) then
					local key = cooldownIDToKey[cooldownID]
					if key then
						local instance = item.auraInstanceID
						if issecretvalue(instance) or instance ~= nil then
							presentNow[key] = true
							itemByKey[key] = item
							itemIDByKey[key] = cooldownID
						end
					elseif not seenCooldownIDs[cooldownID] then
						-- A cooldownID the last resolve never saw: the CDM's pool changed.
						resolveDirty = true
					end
				end
			end
		end
	end

	-- Presence edges: a key newly present restarts t0; a key no longer present drops its item state.
	local now = GetTime()
	for key in pairs(presentNow) do
		if not previouslyPresent[key] then
			startByKey[key] = now
			cachedByKey[key] = nil
			instanceByKey[key] = nil
			expByKey[key] = nil
			rangeByKey[key] = nil
			shadeFailed[key] = nil
		end
	end
	for key in pairs(previouslyPresent) do
		if not presentNow[key] then
			itemByKey[key] = nil
			itemIDByKey[key] = nil
			startByKey[key] = nil
			cachedByKey[key] = nil
			instanceByKey[key] = nil
			expByKey[key] = nil
			rangeByKey[key] = nil
			shadeFailed[key] = nil
		end
	end
	wipe(previouslyPresent)
	for key in pairs(presentNow) do
		previouslyPresent[key] = true
	end

	local activeSection = ns.OVERLAY_SECTION_KEY
	for key, entry in pairs(overlays) do
		-- The overlay being edited previews from any section, so a Not Displayed one can be judged.
		-- An overlay is drawn only while its spell is known, exactly as a tracker that is not loaded
		-- is never drawn: an unlearned one shows neither on a proc nor in the preview, even while
		-- being edited. The CDM's Show Unlearned option only decides whether its tile is listed.
		local wanted = not overlayCDMUnlearned[key]
			and (entry.section == activeSection or key == draftKey)
			and (presentNow[key] == true or previewing)
		if wanted then
			if not shownKeys[key] then
				ns:ShowOverlayArt(key, previewing and not presentNow[key])
			end
		elseif shownKeys[key] then
			ns:HideOverlayArt(key)
		end
	end
	for key, bar in pairs(stackGated) do
		UpdateStackGate(key, bar)
	end
end

-- Runs the OnUpdate while an overlay is active, or once more to resolve a dirty cache for the tile
-- status; a player with no overlays pays nothing.
local function UpdatePoll()
	local overlays = ns.db and ns.db.overlays
	local wanted = pollActive or tileRefreshPending or (resolveDirty and overlays ~= nil and next(overlays) ~= nil)
	if wanted then
		if not pollFrame:GetScript("OnUpdate") then
			pollElapsed = POLL_INTERVAL
			pollFrame:SetScript("OnUpdate", PollTick)
		end
	else
		pollFrame:SetScript("OnUpdate", nil)
	end
end

-- Preview (PROC-07): while on, every overlay in the active section shows in its current look with a
-- looping fake drain and no sound. The CDM settings window drives it. Not ns.previewTimers, which
-- belongs to the buff trackers.
function ns:SetOverlayPreview(on)
	on = on and true or false
	if on == previewing then
		return
	end
	previewing = on
	previewStart = GetTime()
	ns:RefreshOverlays()
end

-- The edit dialog calls this on every change with its draft (art, color, scale, position,
-- indicator, as Save would write them). A new key refreshes once; a change to the same key only
-- redraws that overlay, so dragging the Size slider never re-resolves the CDM items.
function ns:SetOverlayEditDraft(key, draft)
	if key ~= draftKey then
		draftKey, draftEntry = key, draft
		ns:RefreshOverlays()
		return
	end
	draftEntry = draft
	if shownKeys[key] then
		ns:ShowOverlayArt(key, true)
	end
end

-- Drops the draft: every overlay is drawn from its saved record again (Cancel reverts, Save has
-- already written). Nothing to do when no draft is set.
function ns:ClearOverlayEditDraft()
	if draftKey == nil then
		return
	end
	draftKey, draftEntry = nil, nil
	ns:RefreshOverlays()
end

-- Marks the cooldownID cache stale; the next tick re-resolves it.
function ns:MarkOverlayResolveDirty()
	resolveDirty = true
	UpdatePoll()
end

---------------------------------------------------------------------------------------------------
-- Data API. Operates on ns.db.overlays only. Record shape (Core.lua ADDON_LOADED):
-- [key] = { spellID = <number the user typed>, section = "overlays"|"hidden", layoutOrder = <n> },
-- plus position/scale once Phase 95's editor writes them.

local HIDDEN_SECTION = "hidden"
local MAX_SPELL_ID = 2147483647

-- Phase 96: the Suggested proc list, wiped and refilled per call, never reassigned; and
-- [spellID] = true once ns:SpellPreview answered non-nil (spell data does not disappear within a
-- session; a negative answer is not stored and is asked again next listing).
local procSuggestionKeys = {}
local procSpellResolves = {}

-- Review WR-01: true when either overlay kind already holds this spell. A userOverlay and a
-- metaOverlay for one spell would both match the same CDM item, and ns:ResolveOverlayCooldownIDs
-- would hand it to whichever pairs() reached first. Guards new records only: a saved pair that
-- already exists is kept as it is. On ns because CDMTab.lua calls it too.
function ns:OverlaySpellTaken(spellID)
	local overlays = ns.db and ns.db.overlays
	if not overlays then
		return false
	end
	if overlays[ns:TrackerKey(ns.KIND.USER_OVERLAY, spellID)] ~= nil then
		return true
	end
	return overlays[ns:TrackerKey(ns.KIND.META_OVERLAY, spellID)] ~= nil
end

-- The metaOverlay keys the Overlays tab's Suggested section offers (Phase 96, PROC-08): Forever
-- only, the player's class only, spells that resolve only, never a spell already held by either
-- overlay kind (in Overlays or Not Displayed). Empty on retail. Called on the CDM tab's render
-- path (each refresh, not per frame): at most a handful of rows per class, and the only garbage is
-- ns:OverlaySpellTaken's two key strings per row of the player's class.
function ns:ProcSuggestionKeys()
	wipe(procSuggestionKeys)
	local overlays = ns.db and ns.db.overlays
	if ns.CLIENT_IS_FOREVER ~= true or not overlays then
		return procSuggestionKeys
	end
	local _, classToken = UnitClass("player")
	if issecretvalue(classToken) or type(classToken) ~= "string" then
		return procSuggestionKeys
	end
	for _, row in ipairs(PROC_ROWS) do
		if row.class == classToken and not ns:OverlaySpellTaken(row.spellID) then
			local resolves = procSpellResolves[row.spellID]
			if not resolves and ns:SpellPreview(row.spellID) ~= nil then
				resolves = true
				procSpellResolves[row.spellID] = true
			end
			if resolves then
				procSuggestionKeys[#procSuggestionKeys + 1] = row.key
			end
		end
	end
	return procSuggestionKeys
end

-- Re-evaluates which overlays may draw (only the active section, PROC-06), marks the presence
-- cache stale, and starts or stops the poll. Safe before ADDON_LOADED (no ns.db yet).
function ns:RefreshOverlays()
	resolveDirty = true
	local overlays = ns.db and ns.db.overlays
	if not overlays then
		pollActive = false
		UpdatePoll()
		return
	end
	-- Clearing a field during pairs is allowed; ns:HideOverlayArt only clears shownKeys[key].
	for key in pairs(shownKeys) do
		local entry = overlays[key]
		if not entry or (entry.section ~= ns.OVERLAY_SECTION_KEY and key ~= draftKey) then
			ns:HideOverlayArt(key)
		else
			-- Re-applies position and scale to art already up.
			ns:ShowOverlayArt(key, true)
		end
	end
	local anyActive = draftKey ~= nil and overlays[draftKey] ~= nil
	for _, entry in pairs(overlays) do
		if entry.section == ns.OVERLAY_SECTION_KEY then
			anyActive = true
			break
		end
	end
	pollActive = anyActive
	UpdatePoll()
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
	if ns:OverlaySpellTaken(spellID) then
		return false, "Already an overlay for this spell"
	end
	local key = ns:TrackerKey(ns.KIND.USER_OVERLAY, spellID)
	overlays[key] = {
		spellID = spellID,
		section = ns.OVERLAY_SECTION_KEY,
		layoutOrder = ns:NextOverlayLayoutOrder(ns.OVERLAY_SECTION_KEY),
	}
	ns:RefreshOverlays()
	return true
end

-- Places a Forever class proc from the Overlays tab's Suggested section (Phase 96, PROC-08): the
-- only producer of metaOverlay keys (typed input stays ns:AddOverlay, userOverlay). Accepts only a
-- metaOverlay key whose spell has a registered ProcRow on this client (retail has none) and only
-- the two overlay sections. Writes a bare { spellID, section, layoutOrder } record: art, position,
-- scale and colour come from the row at read time and are never stamped, so re-placing after
-- Remove restores the row defaults. A key already placed (a stale tile) is moved instead of
-- duplicated. Returns ok.
function ns:AddSuggestedOverlay(key, section)
	local overlays = ns.db and ns.db.overlays
	if not overlays or not ns:IsMetaOverlayKey(key) then
		return false
	end
	local spellID = ns:OverlayKeySpellID(key)
	if not spellID or not PROC_ROW_BY_SPELLID[spellID] then
		return false
	end
	if section ~= ns.OVERLAY_SECTION_KEY and section ~= HIDDEN_SECTION then
		return false
	end
	if overlays[key] then
		ns:SetOverlaySection(key, section)
		return true
	end
	-- Review WR-01: a typed userOverlay already holds this spell.
	if ns:OverlaySpellTaken(spellID) then
		return false
	end
	overlays[key] = {
		spellID = spellID,
		section = section,
		layoutOrder = ns:NextOverlayLayoutOrder(section),
	}
	ns:RefreshOverlays()
	if ns.QueueMergeShownSlots then
		ns:QueueMergeShownSlots()
	end
	return true
end

function ns:RemoveOverlay(key)
	local overlays = ns.db and ns.db.overlays
	if not overlays or not overlays[key] then
		return
	end
	ns:HideOverlayArt(key)
	stackGated[key] = nil
	itemByKey[key] = nil
	itemIDByKey[key] = nil
	startByKey[key] = nil
	cachedByKey[key] = nil
	instanceByKey[key] = nil
	expByKey[key] = nil
	rangeByKey[key] = nil
	shadeFailed[key] = nil
	previouslyPresent[key] = nil
	overlays[key] = nil
	overlayCDMTracked[key] = nil
	overlayCDMShadowed[key] = nil
	overlayCDMUnlearned[key] = nil
	ns:RefreshOverlays()
	if ns.QueueMergeShownSlots then
		ns:QueueMergeShownSlots()
	end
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
	if ns.QueueMergeShownSlots then
		ns:QueueMergeShownSlots()
	end
end

function ns:SetOverlayLayoutOrder(key, order)
	local entry = ns.db and ns.db.overlays and ns.db.overlays[key]
	if entry and type(order) == "number" then
		entry.layoutOrder = order
	end
end

-- Whether an active CDM item frame tracks this overlay's spell, as of the last resolve. The
-- Overlays tab's tile warning reads it; a change refreshes the tab.
function ns:IsOverlayTrackedByCDM(key)
	return overlayCDMTracked[key] == true
end

-- Whether the CDM lists the overlay's spell only as unlearned for this character, as of the last
-- resolve. The Overlays tab greys such a tile and, with Show Unlearned off, leaves it out, exactly
-- as the tracker tabs do with ns:IsTrackerUnlearned.
function ns:IsOverlayUnlearned(key)
	return overlayCDMUnlearned[key] == true
end

-- Whether the overlay matched a CDM item that another overlay claimed first, as of the last
-- resolve. The tile tooltip names that case only when it is true.
function ns:IsOverlayShadowedInCDM(key)
	return overlayCDMShadowed[key] == true
end

-- PROC-11: whether the overlay matched to this CDM item asks for the buff's own icon or bar to be
-- left out of Merge Mode's display: off unless the user ticked it (hideBuff == true). Read by the
-- event-driven publish pass in MergeMode.lua, never per frame; allocates nothing. Before the first
-- resolve the map is empty and this answers false.
function ns:IsCooldownIDHiddenByOverlay(cooldownID)
	if cooldownID == nil or issecretvalue(cooldownID) then
		return false
	end
	local key = cooldownIDToKey[cooldownID]
	local entry = key and ns.db and ns.db.overlays and ns.db.overlays[key]
	return entry ~= nil and entry ~= false and entry.hideBuff == true and entry.section == ns.OVERLAY_SECTION_KEY
end

---------------------------------------------------------------------------------------------------
-- Events. Registered through pcall: a capability check on the event, never a client check.

local overlayEventFrame = CreateFrame("Frame")
pcall(overlayEventFrame.RegisterEvent, overlayEventFrame, "CVAR_UPDATE")

-- Events after which the CDM's spell -> cooldownID mapping may have changed. Each only marks the
-- cache stale; the resolve itself runs at the next poll tick, never inside the handler.
local RESOLVE_EVENTS = {
	"COOLDOWN_VIEWER_DATA_LOADED",
	"COOLDOWN_VIEWER_TABLE_HOTFIXED",
	"COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED",
	"PLAYER_SPECIALIZATION_CHANGED",
	"TRAIT_CONFIG_UPDATED",
	"SPELLS_CHANGED",
}
local resolveEvents = {}
for i = 1, #RESOLVE_EVENTS do
	local name = RESOLVE_EVENTS[i]
	if pcall(overlayEventFrame.RegisterEvent, overlayEventFrame, name) then
		resolveEvents[name] = true
	end
end
-- Login and every loading screen: ns.db exists by now, so this also starts the poll.
pcall(overlayEventFrame.RegisterEvent, overlayEventFrame, "PLAYER_ENTERING_WORLD")
-- Combat end: runs a resolve deferred in combat, or retries one that met a secret field.
pcall(overlayEventFrame.RegisterEvent, overlayEventFrame, "PLAYER_REGEN_ENABLED")

overlayEventFrame:SetScript("OnEvent", function(_, event, name)
	if event == "CVAR_UPDATE" then
		-- Fires often; one compare, and nothing at all before the first overlay is drawn.
		if parentFrame and not issecretvalue(name) and (name == OPACITY_CVAR or name == OPACITY_CVAR_LOWER) then
			parentFrame:SetAlpha(OverlayOpacity())
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		ns:RefreshOverlays()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if resolveDirty or resolveRetry then
			ns:MarkOverlayResolveDirty()
		end
	elseif resolveEvents[event] then
		ns:MarkOverlayResolveDirty()
	end
end)

-- The CDM settings window's own data change (a spell added, moved or removed), its open and its
-- close. The open re-resolves so the Overlays tab's tiles start from the CDM's current entries: an
-- entry that left the pools without one of the events above is only noticed by a resolve.
-- Registering an EventRegistry callback is neither a frame method call nor a mixin call on a CDM
-- frame. The owner is overlayEventFrame: CallbackRegistry keeps one callback per owner per event,
-- and ns and MergeMode.lua's frame already own these events elsewhere.
if EventRegistry then
	EventRegistry:RegisterCallback("CooldownViewerSettings.OnDataChanged", function()
		ns:MarkOverlayResolveDirty()
	end, overlayEventFrame)
	EventRegistry:RegisterCallback("CooldownViewerSettings.OnShow", function()
		ns:MarkOverlayResolveDirty()
	end, overlayEventFrame)
	EventRegistry:RegisterCallback("CooldownViewerSettings.OnHide", function()
		ns:SetOverlayPreview(false)
		ns:MarkOverlayResolveDirty()
	end, overlayEventFrame)
end
