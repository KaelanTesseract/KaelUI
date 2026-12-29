-- The game decides who stands where, in combat too: one header for the party, one for each of a raid's eight groups. We only
-- say how big and in which order, and draw on the buttons they make.
local _, GR = ...
local K = KaelUI
local Style = K.Style

local GROUPS, MEMBERS = 8, 5
local headers = {} -- kind -> list
local PET = { partypet = "party", raidpet = "raid" } -- (the pets' own frames: they look as those of their masters do)
local MASTERS = { both = "HUNTER,WARLOCK", hunter = "HUNTER", warlock = "WARLOCK" }
local PET_COLUMNS = 3 -- (of a raid's pets, as far as the place to move them goes; there can be more)
GR.PETS = PET
GR.holders = {}

-- (runs on the game's side when it makes a button)
local SETUP = [[
	local header = self:GetParent()
	self:SetWidth(header:GetAttribute("cellWidth"))
	self:SetHeight(header:GetAttribute("cellHeight"))
	self:SetAttribute("useOnKeyDown", false)
	for i = 1, header:GetAttribute("clicks") or 0 do
		self:SetAttribute(header:GetAttribute("clickname" .. i), header:GetAttribute("clickvalue" .. i))
	end
]]

local function Look(kind)
	local name = K:GetDB("Group")[PET[kind] or kind]
	if not GR.LOOKS[name] then name = "tiles" end
	return name, GR.LOOKS[name]
end
GR.Look = Look

local function Prepare(button, kind)
	if button.kaelCell then return end
	local cell = GR.NewCell(button)
	cell.kind, cell.pet = PET[kind] or kind, PET[kind] ~= nil
	button.kaelCell = cell
	GR.NoteClicks(button)
	K.Safe(GR.CreateEffects, cell)
	GR.Dress(cell, (Look(kind)))
	K:AfterCombat(function() button:RegisterForClicks("AnyUp") end)
	if ClickCastFrames then ClickCastFrames[button] = true end -- (addons that cast by click find our buttons here)
	button:HookScript("OnAttributeChanged", function(_, name, value) if name == "unit" then K.Safe(GR.Follow, cell, value) end end)
	GR.Follow(cell, button:GetAttribute("unit"))
end

local function NewHeader(kind, holder, group)
	local header = CreateFrame("Frame", "KaelUI_" .. kind .. (group or ""), holder, PET[kind] and "SecureGroupPetHeaderTemplate" or "SecureGroupHeaderTemplate")
	-- (not the game's unit button: that one allows target and menu only on the clicks its own settings name)
	header:SetAttribute("template", "SecureActionButtonTemplate")
	header:SetAttribute("initialConfigFunction", SETUP)
	if (PET[kind] or kind) == "party" then
		header:SetAttribute("showParty", true)
		header:SetAttribute("showPlayer", true)
		header:SetAttribute("showSolo", true) -- (whether it's there at all is said below)
	else
		header:SetAttribute("showRaid", true)
		if group then header:SetAttribute("groupFilter", tostring(group)) end
	end
	if kind == "raidpet" then
		header:SetAttribute("unitsPerColumn", MEMBERS)
		header:SetAttribute("maxColumns", GROUPS)
		header:SetAttribute("columnAnchorPoint", "LEFT")
		header:SetAttribute("columnSpacing", GR.COLUMN)
	end
	header:HookScript("OnAttributeChanged", function(_, name, value)
		if name:match("^child%d+$") and value then K.Safe(Prepare, value, kind) end
	end)
	return header
end

function GR.EachHeader(use)
	for _, list in pairs(headers) do
		for _, header in ipairs(list) do use(header) end
	end
end

function GR.CreateHeaders()
	for _, kind in ipairs({ "party", "raid", "partypet", "raidpet" }) do
		local holder = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
		holder:Hide()
		GR.holders[kind] = holder
		headers[kind] = {}
		for i = 1, kind == "raid" and GROUPS or 1 do headers[kind][i] = NewHeader(kind, holder, kind == "raid" and i or nil) end
	end
end

function GR.Spread(kind)
	local _, look = Look(kind)
	local w, h = look[kind][1], look[kind][2]
	local way = K:GetDB("Group").partyWay
	local row = (PET[kind] or kind) == "party" and (way == "row" or way ~= "column" and look.row) or false
	return w, h, look.gap, row
end

-- Where a raid's group stands: so many beside each other, the rest below.
function GR.GroupPlace(group)
	local w, h, gap = GR.Spread("raid")
	local columns = K:GetDB("Group").raidColumns
	return (group - 1) % columns * (w + GR.COLUMN), -math.floor((group - 1) / columns) * (MEMBERS * (h + gap) - gap + GR.BELOW)
end

-- Whose pets are shown: a list for the game, or nil for none.
function GR.PetsOf(kind) return MASTERS[K:GetDB("Group")[PET[kind] .. "Pets"]] end

-- Out of combat only.
local function Arrange(kind)
	local name = Look(kind)
	local w, h, gap, row = GR.Spread(kind)
	local holder = GR.holders[kind]
	if row then
		holder:SetSize(MEMBERS * (w + gap) - gap, h)
	else
		local columns = kind == "raid" and K:GetDB("Group").raidColumns or kind == "raidpet" and PET_COLUMNS or 1
		local lines = kind == "raid" and math.ceil(GROUPS / columns) or 1
		holder:SetSize(columns * (w + GR.COLUMN) - GR.COLUMN, lines * (MEMBERS * (h + gap) - gap + GR.BELOW) - GR.BELOW)
	end
	for i, header in ipairs(headers[kind]) do
		header:ClearAllPoints()
		header:SetPoint("TOPLEFT", holder, "TOPLEFT", GR.GroupPlace(i))
		header:SetAttribute("_ignore", "all at once")
		header:SetAttribute("cellWidth", w)
		header:SetAttribute("cellHeight", h)
		if PET[kind] then header:SetAttribute("groupFilter", GR.PetsOf(kind) or "NONE") end
		local n = 1
		while header:GetAttribute("child" .. n) do
			local button = header:GetAttribute("child" .. n)
			button:ClearAllPoints()
			button:SetSize(w, h)
			if button.kaelCell then
				GR.Dress(button.kaelCell, name)
				GR.Follow(button.kaelCell, button:GetAttribute("unit"))
			end
			n = n + 1
		end
		header:SetAttribute("xOffset", gap)
		header:SetAttribute("yOffset", -gap)
		header:SetAttribute("_ignore", nil)
		header:SetAttribute("point", row and "LEFT" or "TOP")
		header:Show()
	end
end

function GR.Apply()
	local db = K:GetDB("Group")
	for kind, holder in pairs(GR.holders) do
		Arrange(kind)
		local when = "hide"
		if db.on and not GR.example and (not PET[kind] or GR.PetsOf(kind)) then
			if (PET[kind] or kind) == "raid" then when = "[group:raid]show;hide" else when = "[group:raid]hide;[group:party]show;" .. (db.solo and "show" or "hide") end
		end
		UnregisterStateDriver(holder, "visibility")
		RegisterStateDriver(holder, "visibility", when)
	end
end

-- Blizzard's own party and raid frames. Its panel at the left edge (marks, ready check) stays.
local gone = false
function GR.HideBlizzard()
	if gone then return end
	gone = true
	local attic = CreateFrame("Frame")
	attic:Hide()
	for _, frame in ipairs({ PartyFrame or false, CompactRaidFrameContainer or false }) do
		if frame then
			frame:UnregisterAllEvents()
			frame:SetParent(attic)
		end
	end
end
