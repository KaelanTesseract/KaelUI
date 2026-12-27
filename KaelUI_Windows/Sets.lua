-- The equipment sets, in a panel of its own beside the character: the sets on top, below them everything that belongs to the
-- chosen one and where it is, or the pictures to choose from.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, PAD, GAP = 352, 14, 6
local ACROSS, STEP, HIGH = 5, 65, 62 -- (the sets)
local ROW, TILE, TILES = 25, 39, 8 -- (what is in one; the pictures)
local FOOT = 46
local STATES = { -- (word, colour)
	missing = { "Missing", "bad" }, bank = { "In the bank", "warn" }, bags = { "In the bags", "warn" }, off = { "Comes off", "warn" },
	worn = { "Worn", "rep" }, alone = { "Left alone", "muted" },
}
local window, sets
local chosen -- (the set shown)
local asked -- (what was asked about: a second click does it)
local renaming
local picking -- (the pictures are shown: "own", "things" or "spells")
local list, across, high = {}, 1, ROW -- (what is shown below: parts or pictures, how many in a line, how high a line is)
local first, seen = 0, 0 -- (lines above the first one shown; lines there is room for)

-- Deleting and saving over a set can't be taken back.
local function Sure(what)
	if asked == what then
		asked = nil
		return true
	end
	asked = what
	M.DrawSets()
end

local function Edge(parent)
	local edge = parent:CreateTexture(nil, "OVERLAY")
	edge:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
	edge:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
	edge:SetHeight(2)
	edge:SetColorTexture(1, 1, 1, 1)
	UI.OnStyle(function() UI.Paint(edge, "highlight", 1) end)
	return edge
end

-- ---- the sets --------------------------------------------------------------------------------------------------------------------------
local function CreateSet()
	local tile = CreateFrame("Button", nil, sets)
	tile:SetSize(STEP - 4, HIGH - 4)
	tile:RegisterForDrag("LeftButton")
	local back = UI.Shape(tile, "BACKGROUND", "button")
	back:SetAllPoints(tile)
	tile.icon = tile:CreateTexture(nil, "ARTWORK")
	tile.icon:SetSize(30, 30)
	tile.icon:SetPoint("TOP", tile, "TOP", 0, -5)
	tile.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	tile.name = UI.Text(tile, "quest")
	tile.name:SetWordWrap(false)
	tile.name:SetJustifyH("CENTER")
	tile.name:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 2, 5)
	tile.name:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -2, 5)
	tile.edge = Edge(tile)
	function tile.Paint()
		local on = tile.own.id == chosen
		UI.Paint(back, "ink", tile.hover and 0.14 or on and 0.1 or 0.03)
		tile.name:SetTextColor(Style.Color(on and "ink" or "muted"))
		tile.edge:SetShown(on)
	end
	tile:SetScript("OnEnter", function()
		tile.hover = true
		tile.Paint()
		GameTooltip:SetOwner(tile, "ANCHOR_RIGHT")
		GameTooltip:SetText(tile.own.name)
		GameTooltip:AddLine(tile.own.says, Style.Color("ink"))
		GameTooltip:AddLine(L["Drag it onto an action bar for a button"], Style.Color("muted"))
		GameTooltip:Show()
	end)
	tile:SetScript("OnLeave", function()
		tile.hover = false
		tile.Paint()
		GameTooltip:Hide()
	end)
	tile:SetScript("OnClick", function() M.ChooseSet(tile.own.id) end)
	tile:SetScript("OnDragStart", function() C_EquipmentSet.PickupEquipmentSet(tile.own.id) end)
	return tile
end

-- ---- what is in it, and the pictures -----------------------------------------------------------------------------------------------------
local function CreateRow()
	local row = CreateFrame("Button", nil, sets.area)
	row:SetSize(WIDTH - 2 * PAD, ROW - 1)
	local back = UI.Shape(row, "BACKGROUND", "button")
	back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(20, 20)
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.says = UI.Text(row, "quest")
	row.says:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name = UI.Text(row, "note")
	row.name:SetWordWrap(false)
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
	row.name:SetPoint("RIGHT", row.says, "LEFT", -8, 0)
	function row.Paint() UI.Paint(back, "ink", row.hover and 0.1 or 0) end
	function row.Dress(own)
		row.own = own
		row.icon:SetShown(own.texture ~= nil)
		if own.texture then row.icon:SetTexture(own.texture) end
		row.icon:SetDesaturated(own.state == "missing" or own.state == "bank")
		row.name:SetText(own.name or own.label)
		if own.name then M.NameColor(row.name, own.quality) else row.name:SetTextColor(Style.Color("muted")) end
		row.says:SetText(L[STATES[own.state][1]])
		row.says:SetTextColor(Style.Color(STATES[own.state][2]))
		row.Paint()
	end
	row:SetScript("OnEnter", function()
		row.hover = true
		row.Paint()
		local own = row.own
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		if own.state == "bags" then
			GameTooltip:SetBagItem(own.bag, own.slot)
		elseif own.state == "worn" or own.state == "off" then
			GameTooltip:SetInventoryItem("player", own.worn or own.id)
		elseif own.link then
			GameTooltip:SetHyperlink(own.link)
		else
			GameTooltip:SetText(own.label)
		end
		if own.state == "bags" then GameTooltip:AddLine(L["Click: put it on"], Style.Color("muted")) end
		if own.state == "alone" then GameTooltip:AddLine(L["The set does not touch this place"], Style.Color("muted")) end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		row.hover = false
		row.Paint()
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function()
		local own = row.own
		if IsModifiedClick() then return own.link and HandleModifiedItemClick(own.link) end
		if own.state == "bags" then M.PutOn(own, own.id) end
	end)
	return row
end

local function CreatePicture()
	local tile = UI.Tile(sets.area, TILE - 5, function() GameTooltip:SetText(L["Click: take this symbol"]) end, function(tile)
		local set = sets.own
		picking = nil
		M.ChangeSet(set.id, set.name, tile.own)
		M.DrawSets()
	end)
	tile.edge = Edge(tile)
	function tile.Dress(own)
		tile.own = own
		tile.Set(M.Icon(own))
		tile.edge:SetShown(own == sets.own.icon)
	end
	return tile
end

-- Only what there is room for is made; the wheel and the line at the right change what it shows.
local function Fill()
	local rows = math.ceil(#list / across)
	first = math.max(0, math.min(first, rows - seen))
	local pool, other = picking and sets.pictures or sets.parts, picking and sets.parts or sets.pictures
	local n = 0
	for i = first * across + 1, math.min(#list, (first + seen) * across) do
		n = n + 1
		pool[n] = pool[n] or (picking and CreatePicture or CreateRow)()
		pool[n]:ClearAllPoints()
		pool[n]:SetPoint("TOPLEFT", sets.area, "TOPLEFT", (n - 1) % across * TILE, -math.floor((n - 1) / across) * high)
		pool[n].Dress(list[i])
		pool[n]:Show()
	end
	for i = n + 1, #pool do pool[i]:Hide() end
	for i = 1, #other do other[i]:Hide() end
	local rail = sets.rail
	rail:SetShown(rows > seen)
	if rows <= seen then return end
	local all = seen * high
	local long = math.max(24, all * seen / rows)
	rail.mark:SetHeight(long)
	rail.mark:ClearAllPoints()
	rail.mark:SetPoint("TOP", rail, "TOP", 0, -(all - long) * first / (rows - seen))
end

local function Move(to)
	first = to
	GameTooltip:Hide()
	Fill()
end

local function CreateArea()
	local area = CreateFrame("Frame", nil, sets)
	sets.area = area
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, delta) Move(first - delta * (picking and IsShiftKeyDown() and seen or 2)) end)
	local rail = CreateFrame("Button", nil, sets)
	sets.rail = rail
	rail:SetWidth(12)
	rail:SetPoint("TOPLEFT", area, "TOPRIGHT", 0, 0)
	rail:SetPoint("BOTTOMLEFT", area, "BOTTOMRIGHT", 0, 0)
	rail.mark = rail:CreateTexture(nil, "ARTWORK")
	rail.mark:SetWidth(4)
	rail.mark:SetColorTexture(1, 1, 1, 1)
	UI.OnStyle(function() UI.Paint(rail.mark, "ink", 0.3) end)
	local function Pull()
		local top = rail:GetTop()
		if not top then return end
		local _, y = GetCursorPosition()
		local part = (top - y / rail:GetEffectiveScale()) / rail:GetHeight()
		local to = math.floor(part * math.ceil(#list / across) - seen / 2 + 0.5)
		if to ~= first then Move(to) end
	end
	rail:SetScript("OnMouseDown", function() rail:SetScript("OnUpdate", Pull) end)
	rail:SetScript("OnMouseUp", function() rail:SetScript("OnUpdate", nil) end)
	rail:SetScript("OnHide", function() rail:SetScript("OnUpdate", nil) end)
end

-- ---- names -----------------------------------------------------------------------------------------------------------------------------
local function Quiet()
	renaming = nil
	sets.field:SetText("")
	sets.field:ClearFocus()
end

local function Named()
	local name = strtrim(sets.field:GetText())
	if name == "" then return sets.field:SetFocus() end
	if renaming then
		if not M.ChangeSet(renaming, name) then return K:Print(L["Another set has this name."]) end
		Quiet()
		return M.DrawSets()
	end
	local same = C_EquipmentSet.GetEquipmentSetID(name)
	if same then
		if not Sure("new" .. same) then return sets.add.Word(L["Overwrite?"]) end
		M.SaveSet(same)
	elseif not M.NewSet(name) then
		return K:Print(L["There is no room for another set."])
	end
	chosen = C_EquipmentSet.GetEquipmentSetID(name) or chosen
	Quiet()
	M.DrawSets()
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------------------
-- To the right of the window, or to the left of it if there is no room.
local function Place()
	local right, edge = window:GetRight(), UIParent:GetRight()
	local left = right and edge and (right + GAP + WIDTH) * window:GetEffectiveScale() > edge * UIParent:GetEffectiveScale()
	sets:ClearAllPoints()
	if left then sets:SetPoint("TOPRIGHT", window, "TOPLEFT", -GAP, 0) else sets:SetPoint("TOPLEFT", window, "TOPRIGHT", GAP, 0) end
	sets:SetHeight(window:GetHeight())
end

local function DrawChosen(own, y)
	local head = sets.head
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", sets, "TOPLEFT", PAD, -y)
	head:SetPoint("RIGHT", sets, "RIGHT", -PAD, 0)
	head.icon.Set(own.icon)
	head.name:SetText(own.name)
	head.says:SetText(own.says)
	head.says:SetTextColor(Style.Color(own.worn and "rep" or own.lost and "bad" or "muted"))
	head.wear.SetUsable(not own.worn)
	head.symbol.Set(L["Symbol"], picking ~= nil)
	head.save.Set(asked == "save" .. own.id and L["Really?"] or L["Save"], asked == "save" .. own.id)
	head.rename.Set(L["Rename"], renaming == own.id)
	head.delete.Set(asked == "delete" .. own.id and L["Really?"] or L["Delete"], asked == "delete" .. own.id)
	for kind, chip in pairs(sets.kinds) do
		chip:SetShown(picking ~= nil)
		chip.Set(chip.word, picking == kind)
	end
end

function M.DrawSets()
	if not sets or not sets:IsShown() then return end
	Place()
	local all = M.Sets()
	local own
	for _, set in ipairs(all) do if set.id == chosen then own = set end end
	if not own then -- (the first time, or it was deleted)
		own, picking, first = all[1], nil, 0
		for _, set in ipairs(all) do if set.worn then own = set break end end
		chosen = own and own.id
	end
	if renaming and renaming ~= chosen then Quiet() end
	sets.own = own
	for i, set in ipairs(all) do
		sets.tiles[i] = sets.tiles[i] or CreateSet()
		local tile = sets.tiles[i]
		tile.own = set
		tile.icon:SetTexture(set.icon)
		tile.name:SetText(set.name)
		tile:SetPoint("TOPLEFT", sets, "TOPLEFT", PAD + (i - 1) % ACROSS * STEP, -42 - math.floor((i - 1) / ACROSS) * HIGH)
		tile.Paint()
		tile:Show()
	end
	for i = #all + 1, #sets.tiles do sets.tiles[i]:Hide() end
	sets.none:SetShown(not own)
	sets.head:SetShown(own ~= nil)
	sets.area:SetShown(own ~= nil)
	sets.add.Word(renaming and L["Rename"] or L["Save"])
	if not own then
		for _, chip in pairs(sets.kinds) do chip:Hide() end
		return sets.rail:Hide()
	end
	local y = 42 + math.ceil(#all / ACROSS) * HIGH + 6
	DrawChosen(own, y)
	y = y + 78 + (picking and 28 or 0)
	local room = sets:GetHeight() - y - FOOT
	across, high = picking and TILES or 1, picking and TILE or ROW
	seen = math.max(1, math.floor(room / high))
	sets.area:ClearAllPoints()
	sets.area:SetPoint("TOPLEFT", sets, "TOPLEFT", PAD, -y)
	sets.area:SetSize(WIDTH - 2 * PAD, seen * high)
	if not picking then
		list = M.Parts(own.id)
	elseif list.kind ~= picking then -- (thousands: read once)
		list = M.Icons(picking, own.id)
		list.kind = picking
	end
	Fill()
end

function M.ChooseSet(id)
	chosen, asked, picking, first = id, nil, nil, 0
	M.DrawSets()
end

local function Pick(kind)
	picking, asked, first = kind, nil, 0
	M.DrawSets()
end

function M.ToggleSets()
	asked, picking, chosen, first = nil, nil, nil, 0
	Quiet()
	sets:SetShown(not sets:IsShown())
	M.DrawSets()
end

local function CreateHead()
	local head = CreateFrame("Frame", nil, sets)
	sets.head = head
	head:SetHeight(74)
	local function Symbol() Pick(not picking and "own" or nil) end
	head.icon = UI.Tile(head, 38, function() GameTooltip:SetText(L["Click: choose another symbol"]) end, Symbol)
	head.icon:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
	head.wear = UI.SmallButton(head, L["Put on"], function() M.WearSet(sets.own.id) end, true)
	head.wear:SetPoint("TOPRIGHT", head, "TOPRIGHT", 0, -6)
	head.name = UI.Text(head, "body")
	head.name:SetWordWrap(false)
	head.name:SetPoint("TOPLEFT", head.icon, "TOPRIGHT", 10, -1)
	head.name:SetPoint("RIGHT", head.wear, "LEFT", -8, 0)
	head.says = UI.Text(head, "quest")
	head.says:SetPoint("BOTTOMLEFT", head.icon, "BOTTOMRIGHT", 10, 1)
	head.symbol = UI.Chip(head, L["Symbol"], Symbol)
	head.save = UI.Chip(head, L["Save"], function()
		local id = sets.own.id
		if not Sure("save" .. id) then return end
		M.SaveSet(id)
		M.DrawSets()
	end)
	head.rename = UI.Chip(head, L["Rename"], function()
		if renaming then Quiet() else
			renaming = sets.own.id
			sets.field:SetText(sets.own.name)
			sets.field:SetFocus()
		end
		M.DrawSets()
	end)
	head.delete = UI.Chip(head, L["Delete"], function()
		local id = sets.own.id
		if Sure("delete" .. id) then C_EquipmentSet.DeleteEquipmentSet(id) end
	end)
	head.symbol:SetPoint("TOPLEFT", head, "TOPLEFT", -7, -46)
	head.save:SetPoint("LEFT", head.symbol, "RIGHT", 2, 0)
	head.rename:SetPoint("LEFT", head.save, "RIGHT", 2, 0)
	head.delete:SetPoint("LEFT", head.rename, "RIGHT", 2, 0)
	sets.kinds = {}
	local last
	for _, own in ipairs({ { "own", L["From my things"] }, { "things", L["All things"] }, { "spells", L["All spells"] } }) do
		local chip = UI.Chip(sets, own[2], function() Pick(own[1]) end)
		chip.word = own[2]
		if last then chip:SetPoint("LEFT", last, "RIGHT", 2, 0) else chip:SetPoint("TOPLEFT", head, "BOTTOMLEFT", -7, -2) end
		sets.kinds[own[1]], last = chip, chip
	end
end

function M.CreateSets(owner)
	window = owner
	sets = CreateFrame("Frame", nil, window)
	sets:Hide()
	sets:SetFrameStrata("DIALOG")
	sets:SetClampedToScreen(true)
	sets:EnableMouse(true)
	sets:SetWidth(WIDTH)
	local back = UI.Shape(sets, "BACKGROUND", "card")
	back:SetAllPoints(sets)
	UI.OnStyle(function() UI.Paint(back, "card", 0.97) end)
	local title = UI.Text(sets, "body")
	title:SetPoint("TOPLEFT", sets, "TOPLEFT", PAD, -12)
	title:SetText(L["Equipment sets"])
	local cross = M.Cross(sets, function() sets:Hide() end)
	cross:SetPoint("TOPRIGHT", sets, "TOPRIGHT", -PAD + 6, -9)
	sets.none = UI.Text(sets, "note", "muted")
	sets.none:SetPoint("TOPLEFT", sets, "TOPLEFT", PAD, -46)
	sets.none:SetText(L["No sets yet. Give what you wear a name."])
	sets.add = UI.SmallButton(sets, L["Save"], Named, true)
	sets.add:SetPoint("BOTTOMRIGHT", sets, "BOTTOMRIGHT", -PAD, 12)
	sets.field = UI.Field(sets, L["Name for a new set"], function()
		if type(asked) == "string" and asked:find("^new") then -- (another name: the question about overwriting is off)
			asked = nil
			M.DrawSets()
		end
	end, Named)
	sets.field:SetHeight(26)
	sets.field:SetMaxLetters(16)
	sets.field:SetPoint("BOTTOMLEFT", sets, "BOTTOMLEFT", PAD, 12)
	sets.field:SetPoint("RIGHT", sets.add, "LEFT", -8, 0)
	Style.Font(sets.field, "note")
	Style.Font(sets.field.hint, "note")
	CreateHead()
	CreateArea()
	sets.tiles, sets.parts, sets.pictures = {}, {}, {}
	window.sets = sets
end
