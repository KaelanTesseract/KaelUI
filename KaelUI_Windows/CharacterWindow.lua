-- The character: a card with the figure between the things worn, a list at the edge, or a list on haze. Next to it the
-- standing with others, the skills, titles and more; the equipment sets have a panel beside it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, HEAD = M.PAD, M.HEAD
local FOOT = 46
local SLOT, STEP = 38, 43
local LINE, GEAR = 29, 34 -- (GEAR: a thing worn, with its enchantment below the name)
local LOW = 0.25 -- (below this a thing is about to break)
local WORDS, HANDS = 128, 108 -- (room beside a thing worn for what it is enchanted with; the hands have less)
local LOOKS = {
	card = { width = 784, body = 9 * STEP, gear = 502, doll = true, figures = 236 },
	side = { width = 340, gear = 308, columns = 1 },
	haze = { width = 800, body = 9 * GEAR + 6, gear = 514, columns = 2, figures = 236 },
}
M.GEAR_LOOKS = LOOKS
local OURS = { PaperDollFrame = "gear", ReputationFrame = "standing", SkillsFrame = "skills", TokenFrame = "currencies", StatisticsFrame = "statistics", PVPRankFrame = "rank" }
local PAGES = { standing = M.Standings, skills = M.Skills, currencies = M.Currencies, statistics = M.Statistics, titles = M.Titles, rank = M.Rank }
local window, sheet, stats, model, fits
local tab = "gear"
local head = HEAD -- (higher if the pages need two lines)
local flipped = false -- (closed or opened by us in a fight, when the game's window may not be touched)

local function Name()
	local look = M.DB().character
	return LOOKS[look] and look or "card"
end

-- ---- pieces -------------------------------------------------------------------------------------------------------------------
function M.Pool(create)
	local pool = { n = 0 }
	function pool.Next()
		pool.n = pool.n + 1
		pool[pool.n] = pool[pool.n] or create()
		pool[pool.n]:Show()
		return pool[pool.n]
	end
	function pool.Rest()
		for i = pool.n + 1, #pool do pool[i]:Hide() end
	end
	return pool
end

-- An oil, a stone or an enchantment waits for the thing it goes on. Only the game's secure buttons may give it one: such a button
-- lies over the slot under the mouse as long as something waits. It has no action of its own and does nothing otherwise.
local giver
local function Waits() return SpellCanTargetItem() or SpellCanTargetItemID() end
local function LetSlot()
	if giver and giver.slot and not InCombatLockdown() then
		local slot = giver.slot
		giver.slot = nil
		giver:Hide()
		slot.over.leave()
	end
end
local function OverSlot(slot)
	if not Waits() or InCombatLockdown() then return end
	if not giver then
		giver = CreateFrame("Button", "KaelUI_SlotGiver", UIParent, "SecureActionButtonTemplate")
		giver:SetFrameStrata("DIALOG")
		giver:RegisterForClicks("AnyUp")
		giver:SetAttribute("useOnKeyDown", false)
		giver:SetScript("OnEnter", function() if giver.slot then giver.slot.over.enter() end end)
		giver:SetScript("OnLeave", LetSlot)
		giver:SetScript("OnUpdate", function() if not giver:IsMouseOver() or not Waits() or giver.slot and not giver.slot:IsVisible() then LetSlot() end end)
		giver:SetScript("OnEvent", LetSlot) -- (this comes just before the fight locks it)
		giver:RegisterEvent("PLAYER_REGEN_DISABLED")
		M.giver = giver
	end
	giver.slot = slot
	giver:SetScale(window:GetScale()) -- (it hangs on the screen: what a secure button hangs on may not be moved in a fight)
	giver:ClearAllPoints()
	giver:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", slot:GetLeft(), slot:GetBottom())
	giver:SetSize(slot:GetWidth(), slot:GetHeight())
	giver:SetAttribute("target-slot", slot.own.id)
	giver:Show()
end

-- Taking up or laying down a thing. While something waits for one the game would refuse it.
local function Take(slot)
	if SpellIsTargeting() then
		if InCombatLockdown() then return K:Print(L["Not possible in a fight."]) end
		return OverSlot(slot)
	end
	PickupInventoryItem(slot.own.id)
end

local function SlotClick(slot, button)
	local own = slot.own
	if IsModifiedClick() then return own.link and HandleModifiedItemClick(own.link, ItemLocation:CreateFromEquipmentSlot(own.id)) end
	if button == "RightButton" then return M.ShowFitting(slot) end
	fits:Hide()
	Take(slot)
end

-- A thing worn. unit(): by whom; more(slot): the last lines of its tooltip.
function M.GearSlot(parent, unit, more)
	local slot = CreateFrame("Button", nil, parent)
	slot.back = UI.Shape(slot, "BACKGROUND", "button")
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	slot.edge = slot:CreateTexture(nil, "OVERLAY") -- (in the colour of its quality)
	local function Rest()
		slot.edge:SetPoint("TOPLEFT", slot.icon, "BOTTOMLEFT", 0, 2)
		slot.edge:SetPoint("BOTTOMRIGHT", slot.icon, "BOTTOMRIGHT", 0, 0)
	end
	Rest()
	UI.Slot(slot, slot.icon, nil, slot.edge, Rest)
	slot.level = UI.Text(slot, "bagCount")
	slot.name = UI.Text(slot, "note")
	slot.name:SetWordWrap(false)
	slot.charm = UI.Text(slot, "quest", "rep") -- (what it is enchanted with)
	function slot.Paint() UI.Paint(slot.back, "ink", slot.hover and 0.16 or slot.listed and 0 or 0.06) end
	slot:SetScript("OnEnter", function()
		slot.hover = true
		slot.Paint()
		GameTooltip:SetOwner(slot, "ANCHOR_RIGHT")
		if not slot.own.link or not GameTooltip:SetInventoryItem(unit(), slot.own.id) then GameTooltip:SetText(slot.own.label) end
		local says = M.EnchantmentTip(slot.own)
		if says then
			local r, g, b = Style.Color("rep")
			GameTooltip:AddLine(slot.own.charm .. ": " .. says, r, g, b, true)
		end
		more(slot)
		GameTooltip:Show()
	end)
	slot:SetScript("OnLeave", function()
		slot.hover = false
		slot.Paint()
		GameTooltip:Hide()
	end)
	return slot
end

local slots = M.Pool(function()
	local slot = M.GearSlot(sheet, function() return "player" end, function() GameTooltip:AddLine(L["Right-click: what fits here"], Style.Color("muted")) end)
	slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	slot:RegisterForDrag("LeftButton")
	slot:SetScript("OnClick", SlotClick)
	slot:SetScript("OnDragStart", function() Take(slot) end)
	slot:SetScript("OnReceiveDrag", function() Take(slot) end)
	slot.over = { enter = slot:GetScript("OnEnter"), leave = slot:GetScript("OnLeave") }
	slot:HookScript("OnEnter", OverSlot)
	return slot
end)

local lines = M.Pool(function() -- (a faction, a skill, or the header above them)
	local line = CreateFrame("Button", nil, sheet)
	line:SetHeight(LINE)
	line.back = UI.Shape(line, "BACKGROUND", "button")
	line.back:SetAllPoints(line)
	line.name = UI.Text(line, "note")
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(20, 20)
	line.icon:SetPoint("LEFT", line, "LEFT", 7, 2)
	line.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	line.name:SetWordWrap(false)
	line.says = UI.Text(line, "quest", "muted")
	line.says:SetPoint("RIGHT", line, "RIGHT", -7, 2)
	line.bar = CreateFrame("StatusBar", nil, line)
	line.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	line.bar:SetMinMaxValues(0, 1)
	line.bar:SetPoint("BOTTOMLEFT", line, "BOTTOMLEFT", 7, 3)
	line.bar:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT", -7, 3)
	line.bar:SetHeight(2)
	line.bar.under = line.bar:CreateTexture(nil, "BACKGROUND")
	line.bar.under:SetAllPoints(line.bar)
	line.bar.under:SetColorTexture(1, 1, 1, 1)
	function line.Paint() UI.Paint(line.back, "ink", line.hover and 0.1 or line.own.marked and 0.07 or 0) end
	line:SetScript("OnEnter", function()
		line.hover = true
		line.Paint()
		if line.own.header then return end
		GameTooltip:SetOwner(line, "ANCHOR_RIGHT")
		if line.own.fill then
			K.Safe(line.own.fill)
			return GameTooltip:Show()
		end
		GameTooltip:SetText(line.own.name)
		if line.own.tip and line.own.tip ~= "" then GameTooltip:AddLine(line.own.tip, 1, 1, 1, true) end
		if line.own.war then GameTooltip:AddLine(L["At war"], Style.Color("bad")) end
		if line.own.hint then GameTooltip:AddLine(line.own.hint, Style.Color("muted")) end
		GameTooltip:Show()
	end)
	line:SetScript("OnLeave", function()
		line.hover = false
		line.Paint()
		GameTooltip:Hide()
	end)
	line:SetScript("OnClick", function()
		if IsModifiedClick() and line.own.link then return HandleModifiedItemClick(line.own.link) end
		local act = line.own.turn or line.own.act
		if act then act() end
	end)
	return line
end)

local titles = M.Pool(function() return UI.Text(stats, "quest", "muted") end)

local figures = {} -- (by the name of the figure; the game writes into them)
local function Figure(key)
	if figures[key] then return figures[key] end
	local row = CreateFrame("Frame", nil, stats)
	row:SetHeight(21)
	row:EnableMouse(true)
	row.Label = UI.Text(row, "note", "muted")
	row.Label:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.Value = UI.Text(row, "note")
	row.Value:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row:SetScript("OnEnter", function() K.Safe(row.onEnterFunc or PaperDollStatTooltip, row) end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	figures[key] = row
	return row
end

-- ---- what fits a place --------------------------------------------------------------------------------------------------------------
local function CreateFits()
	fits = CreateFrame("Frame", nil, window)
	fits:SetFrameStrata("DIALOG")
	fits:EnableMouse(true)
	local back = UI.Shape(fits, "BACKGROUND", "card")
	back:SetAllPoints(fits)
	UI.OnStyle(function() UI.Paint(back, "card", 0.98) end)
	fits.none = UI.Text(fits, "note", "muted")
	fits.none:SetPoint("CENTER", fits, "CENTER", 0, 0)
	fits.none:SetText(L["Nothing in the bags fits here"])
	fits.tiles = M.Pool(function()
		return UI.Tile(fits, 34, function(tile) GameTooltip:SetBagItem(tile.own.bag, tile.own.slot) end, function(tile)
			fits:Hide()
			M.PutOn(tile.own, fits.id)
		end)
	end)
	fits:Hide()
end

function M.ShowFitting(slot)
	local id = slot.own.id
	if fits:IsShown() and fits.id == id then return fits:Hide() end
	fits.id = id
	local list = M.Fitting(id)
	fits.tiles.n = 0
	for i = 1, math.min(#list, 24) do
		local tile = fits.tiles.Next()
		tile.own = list[i]
		tile.Set(list[i].texture)
		tile.count:SetText(list[i].level > 0 and list[i].level or "")
		M.NameColor(tile.count, list[i].quality)
		tile:ClearAllPoints()
		tile:SetPoint("TOPLEFT", fits, "TOPLEFT", 8 + (i - 1) % 6 * 38, -8 - math.floor((i - 1) / 6) * 38)
	end
	fits.tiles.Rest()
	fits.none:SetShown(#list == 0)
	local n = math.min(#list, 24)
	if n == 0 then fits:SetSize(fits.none:GetStringWidth() + 24, 40) else fits:SetSize(12 + math.min(n, 6) * 38, 12 + math.ceil(n / 6) * 38) end
	fits:ClearAllPoints()
	fits:SetPoint("TOPLEFT", slot, "BOTTOMLEFT", 0, -4)
	GameTooltip:Hide()
	fits:Show()
end

-- ---- drawing -----------------------------------------------------------------------------------------------------------------------
local function DressSlot(slot, own, listed)
	slot.own, slot.listed = own, listed
	local broken = own.part and own.part < LOW
	slot.icon:SetTexture(own.texture)
	slot.icon:SetAlpha(own.link and 1 or 0.35)
	if broken then slot.icon:SetVertexColor(1, 0.35, 0.35) else slot.icon:SetVertexColor(1, 1, 1) end
	slot.edge:SetShown(own.link ~= nil and not listed)
	if own.link then
		local r, g, b = C_Item.GetItemQualityColor(own.quality or 1)
		slot.edge:SetColorTexture(r, g, b, 1)
	end
	slot.level:SetText(own.level or "")
	slot.level:SetTextColor(Style.Color(listed and "muted" or "ink"))
	slot.name:SetShown(listed)
	slot.charm:SetShown(own.charm ~= nil)
	slot.charm:ClearAllPoints()
	slot.charm:SetWordWrap(not listed)
	slot.charm:SetMaxLines(listed and 1 or 3)
	slot.charm:SetJustifyH(not listed and own.where == "right" and "RIGHT" or "LEFT")
	slot.charm:SetText(listed and own.charm or own.charm and own.charm:gsub(", ", "\n") or "") -- (each bonus on a line of its own)
	slot.icon:ClearAllPoints()
	slot.back:ClearAllPoints()
	slot.back:SetAllPoints(slot)
	slot.level:ClearAllPoints()
	if listed then
		slot.icon:SetSize(22, 22)
		slot.icon:SetPoint("LEFT", slot, "LEFT", 4, 0)
		slot.level:SetPoint("RIGHT", slot, "RIGHT", -6, 0)
		slot.name:ClearAllPoints()
		slot.name:SetPoint("LEFT", slot.icon, "RIGHT", 8, own.charm and 7 or 0)
		slot.name:SetPoint("RIGHT", slot, "RIGHT", -38, own.charm and 7 or 0)
		slot.charm:SetPoint("LEFT", slot.icon, "RIGHT", 8, -8)
		slot.charm:SetPoint("RIGHT", slot, "RIGHT", -38, -8)
		slot.name:SetText(own.name and (broken and ("%s  %d %%"):format(own.name, own.part * 100) or own.name) or own.label)
		if broken then slot.name:SetTextColor(Style.Color("bad")) elseif own.name then M.NameColor(slot.name, own.quality) else slot.name:SetTextColor(Style.Color("muted")) end
	else
		slot.icon:SetAllPoints(slot)
		slot.charm:SetWidth(own.where == "hands" and HANDS or WORDS)
		if own.where == "right" then slot.charm:SetPoint("RIGHT", slot, "LEFT", -7, 0) else slot.charm:SetPoint("LEFT", slot, "RIGHT", 7, 0) end
		slot.level:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 3)
	end
	slot.Paint()
end

-- Around the figure: eight on the left, eight on the right, the hands below, each with room for its words.
local function PutDoll(on, look, worn)
	local sheet = on.sheet
	local n, hands = { left = 0, right = 0 }, {}
	for _, own in ipairs(worn) do
		local slot = on.slots.Next()
		slot:SetSize(SLOT, SLOT)
		slot:SetFrameLevel(on.model:GetFrameLevel() + 2) -- (the words stand over the figure)
		slot:ClearAllPoints()
		DressSlot(slot, own, false)
		if own.where == "hands" then
			hands[#hands + 1] = slot
		else
			slot:SetPoint("TOPLEFT", sheet, "TOPLEFT", own.where == "left" and 0 or look.gear - SLOT, -n[own.where] * STEP)
			n[own.where] = n[own.where] + 1
		end
	end
	local each = SLOT + HANDS + 7
	for i, slot in ipairs(hands) do -- (ammunition, the fourth, is never enchanted)
		slot:SetPoint("TOPLEFT", sheet, "TOPLEFT", i == 4 and look.gear - SLOT or (i - 1) * each, -8 * STEP)
	end
	return 9 * STEP
end

local function PutList(on, look, worn)
	local sheet = on.sheet
	local list = {}
	for _, own in ipairs(worn) do
		if own.link or not own.showy then list[#list + 1] = own end
	end
	local each = math.ceil(#list / look.columns)
	local wide = (look.gear - (look.columns - 1) * 14) / look.columns
	for i, own in ipairs(list) do
		local slot = on.slots.Next()
		slot:SetSize(wide, GEAR - 1)
		slot:ClearAllPoints()
		DressSlot(slot, own, true)
		slot:SetPoint("TOPLEFT", sheet, "TOPLEFT", math.floor((i - 1) / each) * (wide + 14), -((i - 1) % each) * GEAR)
	end
	return each * GEAR
end

-- on: { slots, sheet, model }. Returns the height.
function M.PutGear(on, look, worn) return (look.doll and PutDoll or PutList)(on, look, worn) end

local function PutFigures(parent, y, width, whole, worn)
	local function Put(row)
		row:SetParent(parent)
		row:SetWidth(width)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
		row:Show()
		y = y + 21
	end
	local groups = M.Figures(Figure)
	for _, row in pairs(figures) do row:Hide() end
	local _, level = GetAverageItemLevel()
	local item, whole_ = Figure("level"), Figure("whole")
	item.Label:SetText(L["Item level"])
	item.Value:SetText(("%.1f"):format(level))
	item.tooltip = L["Item level"]
	Put(item)
	local score, quality = M.GearScore(worn, (select(2, UnitClass("player"))))
	local points = Figure("score")
	points.Label:SetText(L["Gear score"])
	points.Value:SetText(score or "...")
	local r, g, b = Style.Color("muted")
	if score then r, g, b = C_Item.GetItemQualityColor(quality) end
	points.Value:SetTextColor(r, g, b)
	points.tooltip, points.tooltip2 = L["Gear score"], L["From the level, quality and slot of everything you wear. The same number as in TacoTip and GearScore."]
	Put(points)
	if whole then
		whole_.Label:SetText(L["Durability"])
		whole_.Value:SetText(("%d %%"):format(whole * 100))
		whole_.Value:SetTextColor(Style.Color(whole < LOW and "bad" or whole < 0.5 and "warn" or "ink"))
		whole_.tooltip = L["Durability"]
		Put(whole_)
	end
	local function Group(name, rows)
		local title = titles.Next()
		title:SetParent(parent)
		title:ClearAllPoints()
		title:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y - 9)
		title:SetText(name)
		y = y + 27
		for _, row in ipairs(rows) do Put(row) end
	end
	for _, group in ipairs(groups) do Group(group.name, group.rows) end
	return y
end

local function PutLines(width, list)
	for i, own in ipairs(list) do
		local line = lines.Next()
		line.own = own
		line:SetWidth(width)
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, -(i - 1) * (LINE + 1))
		line.name:SetText(own.header or own.name)
		line.name:SetTextColor(Style.Color((own.header or own.quiet) and "muted" or own.war and "bad" or "ink"))
		line.says:SetText(own.header and (own.open and "-" or own.open == false and "+" or "") or own.says)
		line.icon:SetShown(own.icon ~= nil)
		if own.icon then line.icon:SetTexture(own.icon) end
		line.name:ClearAllPoints()
		line.name:SetPoint("LEFT", line, "LEFT", (own.icon and 35 or 7) + (own.depth or 0) * 14, own.color and 2 or 0)
		line.name:SetPoint("RIGHT", line.says, "LEFT", -8, 0)
		line.bar:SetShown(own.color ~= nil)
		if own.color then
			line.bar:SetValue(own.part)
			line.bar:SetStatusBarColor(Style.Color(own.color))
			UI.Paint(line.bar.under, "ink", 0.1)
		end
		line.Paint()
	end
	return #list * (LINE + 1)
end

-- How much there is to see, and a thin line at the right while there is more.
local function Room(scroll, child, x, width, seen, all)
	child:SetSize(width, math.max(1, all))
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", window, "TOPLEFT", x, -head)
	scroll:SetSize(width, seen)
	scroll.seen, scroll.all = seen, all
	if scroll:GetVerticalScroll() > math.max(0, all - seen) then scroll:SetVerticalScroll(math.max(0, all - seen)) end
	scroll.Mark()
end

local function Marked(scroll)
	local mark = window:CreateTexture(nil, "ARTWORK")
	mark:SetColorTexture(1, 1, 1, 1)
	mark:Hide()
	UI.OnStyle(function() UI.Paint(mark, "ink", 0.25) end)
	scroll.mark = mark
	function scroll.Mark()
		local more = scroll:IsShown() and scroll.all > scroll.seen
		mark:SetShown(more)
		if not more then return end
		mark:SetSize(3, scroll.seen * scroll.seen / scroll.all)
		mark:ClearAllPoints()
		mark:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, -scroll.seen * scroll:GetVerticalScroll() / scroll.all)
	end
	scroll:HookScript("OnMouseWheel", function()
		fits:Hide()
		scroll.Mark()
	end)
end

-- At the edge it stands beside the vendor or whoever talks, not on them.
local function Beside()
	local db, x = M.DB(), 0
	for key, other in pairs({ vendor = M.vendor, talk = M.talk }) do
		if db[key] == "side" and other:IsShown() then x = x + other:GetWidth() end
	end
	if x == 0 then return end
	local right = db.edge == "right"
	window:ClearAllPoints()
	window:SetPoint(right and "TOPRIGHT" or "TOPLEFT", UIParent, right and "TOPRIGHT" or "TOPLEFT", right and -x or x, 0)
end

function M.DrawCharacter()
	if not window or not window:IsShown() then return end
	local name = Name()
	local look = LOOKS[name]
	local gear = tab == "gear"
	local first, second = UnitName("player")
	window.name:SetText(second and second ~= "" and first .. " " .. second or first)
	window.sub:SetPoint("LEFT", window.name, "LEFT", window.name:GetStringWidth() + 10, -1)
	window.sub:SetText(L["Level %d %s"]:format(UnitLevel("player"), (UnitClass("player"))))
	local x = PAD - 7
	head = HEAD
	for _, chip in ipairs(window.tabs) do
		chip.Set(chip.word, chip.key == tab)
		if x + chip:GetWidth() > look.width - PAD + 7 then x, head = PAD - 7, head + 25 end
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, 32 - head)
		x = x + chip:GetWidth() + 2
	end
	local body = look.body or 1080 / M.DB().scale - head - FOOT
	window.Lay(look.width, head + body + FOOT)
	if name == "side" then Beside() end
	window.wear:SetShown(gear)
	if not gear then window.sets:Hide() end
	M.DrawSets()

	slots.n, lines.n, titles.n = 0, 0, 0
	model:SetShown(gear and look.doll or false)
	stats.scroll:SetShown(gear and look.figures ~= nil)
	stats.scroll.mark:Hide()
	local full = look.width - 2 * PAD
	if gear then
		local worn, whole = M.Worn()
		local y = M.PutGear({ slots = slots, sheet = sheet, model = model }, look, worn)
		if look.figures then
			Room(stats.scroll, stats, look.width - PAD - look.figures, look.figures, body, PutFigures(stats, 0, look.figures, whole, worn))
		else
			y = PutFigures(sheet, y + 10, look.gear, whole, worn)
		end
		Room(window.scroll, sheet, PAD, look.gear, body, y)
	else
		for _, row in pairs(figures) do row:Hide() end
		Room(window.scroll, sheet, PAD, full, body, PutLines(full, PAGES[tab]()))
	end
	slots.Rest() lines.Rest() titles.Rest()
end

function M.CharacterTab(key)
	if key == tab then return end
	tab = key
	fits:Hide()
	window.scroll:SetVerticalScroll(0)
	M.DrawCharacter()
end

-- ---- open and closed ---------------------------------------------------------------------------------------------------------------
local function Close()
	if not CharacterFrame:IsShown() then
		flipped = false
	elseif InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		flipped = true
	else
		return HideUIPanel(CharacterFrame)
	end
	M.FollowCharacter()
end

-- A figure that turns when one drags it. .Turn(): as it was turned, after another one was put in
function M.TurnModel(parent, kind)
	local model = CreateFrame(kind or "PlayerModel", nil, parent)
	model:EnableMouse(true)
	local turned, from = 0.3, nil
	model:SetScript("OnMouseDown", function() from = GetCursorPosition() end)
	model:SetScript("OnMouseUp", function() from = nil end)
	model:SetScript("OnUpdate", function()
		if not from then return end
		local x = GetCursorPosition()
		turned, from = turned + (x - from) * 0.012, x
		model:SetRotation(turned)
	end)
	function model.Turn()
		from = nil
		model:SetRotation(turned)
	end
	return model
end

function M.GearModel(sheet)
	local model = M.TurnModel(sheet)
	model:SetPoint("TOPLEFT", sheet, "TOPLEFT", SLOT + 6, 0)
	model:SetSize(LOOKS.card.gear - 2 * SLOT - 12, 8 * STEP - 8)
	function model.Dress(unit)
		local there = model:SetUnit(unit or "player")
		model.Turn()
		return there
	end
	return model
end

local function Create()
	window = M.Window("character", Name, function() M.DrawCharacter() end, Close)
	M.character = window
	window.sub = UI.Text(window, "note", "muted")
	window.scroll = UI.Scroller(window)
	sheet = CreateFrame("Frame", nil, window.scroll)
	window.scroll:SetScrollChild(sheet)
	local scroll = UI.Scroller(window)
	stats = CreateFrame("Frame", nil, scroll)
	stats.scroll = scroll
	scroll:SetScrollChild(stats)
	CreateFits()
	Marked(window.scroll)
	Marked(scroll)
	model = M.GearModel(sheet)
	window.tabs = {}
	for i, own in ipairs({ { "gear", L["Equipment"] }, { "standing", L["Reputation"] }, { "skills", L["Skills"] }, { "currencies", L["Currencies"] }, { "statistics", L["Statistics"] }, { "titles", L["Titles"] }, { "rank", L["PvP"] } }) do
		local chip = UI.Chip(window, own[2], function() M.CharacterTab(own[1]) end)
		chip.key, chip.word = own[1], own[2]
		window.tabs[i] = chip
	end
	window.wear = UI.SmallButton(window, L["Equipment sets"], function()
		fits:Hide()
		M.ToggleSets()
	end)
	window.wear:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	M.CreateSets(window)
	window:HookScript("OnHide", function()
		fits:Hide()
		window.sets:Hide()
		GameTooltip:Hide()
	end)
	window.slots, window.lines, window.figures, window.fits, window.model, window.stats = slots, lines, figures, fits, model, stats
end

function M.FollowCharacter()
	local open = CharacterFrame:IsShown()
	local ours = M.DB().character ~= "game"
	UI.Unseen(CharacterFrame, ours)
	local show = ours and open ~= flipped
	if show and not window:IsShown() then
		window:Show()
		model.Dress()
	elseif not show then
		window:Hide()
	end
	M.DrawCharacter()
end

function M.StartCharacter()
	Create()
	local function Follow() K.Safe(M.FollowCharacter) end
	local known = {}
	local function Know() -- (the game may load one of its pages later)
		for name, key in pairs(OURS) do
			if _G[name] and not known[name] then
				known[name] = true
				_G[name]:HookScript("OnShow", function() K.Safe(M.CharacterTab, key) end)
				_G[name]:HookScript("OnHide", function() C_Timer.After(0, Follow) end) -- (another page may follow)
			end
		end
	end
	Know()
	CharacterFrame:HookScript("OnShow", Follow)
	CharacterFrame:HookScript("OnHide", Follow)
	for _, other in ipairs({ M.vendor, M.talk }) do
		for _, script in ipairs({ "OnShow", "OnHide" }) do
			other:HookScript(script, function() C_Timer.After(0, function() K.Safe(M.DrawCharacter) end) end) -- (once it has its width)
		end
	end
	local waiting = false
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_DURABILITY", "COMBAT_RATING_UPDATE", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "UPDATE_FACTION", "CURRENCY_DISPLAY_UPDATE", "CRITERIA_UPDATE", "EQUIPMENT_SETS_CHANGED", "EQUIPMENT_SWAP_FINISHED", "ADDON_LOADED", "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "KNOWN_TITLES_UPDATE", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	for _, event in ipairs({ "UNIT_NAME_UPDATE", "UNIT_STATS", "UNIT_AURA", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_ATTACK_POWER", "UNIT_DAMAGE", "UNIT_RESISTANCES", "UNIT_MODEL_CHANGED" }) do watch:RegisterUnitEvent(event, "player") end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" and flipped and CharacterFrame:IsShown() then
			flipped = false
			return K.Safe(HideUIPanel, CharacterFrame)
		end
		if not window:IsShown() then return end
		if event == "UNIT_MODEL_CHANGED" then return K.Safe(model.Dress) end
		if waiting or event == "CRITERIA_UPDATE" and tab ~= "statistics" then return end -- (it comes with every other blow)
		waiting = true
		C_Timer.After(0.1, function()
			waiting = false
			K.Safe(M.DrawCharacter)
		end)
	end)
end
