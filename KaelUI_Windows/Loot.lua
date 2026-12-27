-- Loot: a small list at the mouse (card), only pictures at the mouse (side), or lines at their own place that fade (haze).
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, TINY = 12, 0.01
local WAIT, STAY = 0.6, 4 -- (seconds: before what taking everything left over is shown; how long the lines stay)
local LOOKS = { card = { width = 230, row = 36, icon = 28, top = 38 }, side = { icon = 38, gap = 6 }, haze = { width = 240, row = 32, icon = 24, top = 0 } }
local window
local slots, visit, open = {}, 0, false

local function Name()
	local look = M.DB().loot
	return LOOKS[look] and look or "card"
end

-- ---- what lies there ----------------------------------------------------------------------------------------------------
local function Read(slot)
	local texture, name, count, currency, quality, locked, isQuest, quest = GetLootSlotInfo(slot)
	if currency then name, texture, count, quality = CurrencyContainerUtil.GetCurrencyContainerInfo(currency, count, name, texture, quality) end
	if not texture then return end
	return { slot = slot, kind = GetLootSlotType(slot), texture = texture, name = (name or ""):gsub("\n", " "), count = count or 1, quality = quality or 1, locked = locked, quest = isQuest or quest ~= nil }
end

local function Left()
	for _, thing in ipairs(slots) do if not thing.gone then return true end end
	return false
end

function M.TakeAll()
	for i = #slots, 1, -1 do -- (from the back: what is left keeps its number)
		if not slots[i].gone then LootSlot(slots[i].slot) end
	end
end

local function Click(row)
	local thing = row.thing
	if thing.gone or not open then return end
	if IsModifiedClick() and thing.kind == Enum.LootSlotType.Item and HandleModifiedItemClick(GetLootSlotLink(thing.slot)) then return end
	LootSlot(thing.slot)
end

local function Tip(row)
	local thing = row.thing
	if thing.gone or not open then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	if thing.kind == Enum.LootSlotType.Item then
		GameTooltip:SetLootItem(thing.slot)
	elseif thing.kind == Enum.LootSlotType.Currency then
		GameTooltip:SetLootCurrency(thing.slot)
	else
		GameTooltip:SetText(thing.name)
		GameTooltip:Show()
	end
end

-- ---- drawing --------------------------------------------------------------------------------------------------------------
local function CreateRow()
	local row = CreateFrame("Button", nil, window)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.under = row:CreateTexture(nil, "OVERLAY") -- (the quality, under a picture without a name)
	row.under:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMLEFT", 0, -3)
	row.under:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 0, -3)
	row.under:SetHeight(2)
	row.name = UI.Text(row, "note")
	row.name:SetWordWrap(false)
	row.count = UI.Text(row, "bagCount")
	function row.Paint() UI.Paint(row.back, "ink", row.hover and not row.thing.gone and 0.1 or 0) end
	row:SetScript("OnEnter", function()
		row.hover = true
		row.Paint()
		K.Safe(Tip, row)
	end)
	row:SetScript("OnLeave", function()
		row.hover = false
		row.Paint()
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function() Click(row) end)
	return row
end

local function DrawRow(row, thing, name, look)
	row.thing = thing
	for _, piece in ipairs({ row.icon, row.name, row.count }) do piece:ClearAllPoints() end
	local pictures = name == "side"
	row.icon:SetSize(look.icon, look.icon)
	row.icon:SetTexture(thing.texture)
	row.icon:SetVertexColor(1, thing.locked and 0.35 or 1, thing.locked and 0.35 or 1)
	row.name:SetShown(not pictures)
	row.under:SetShown(pictures)
	row.count:SetText(thing.count > 1 and thing.count or "")
	if pictures then
		row:SetSize(look.icon, look.icon)
		row.icon:SetPoint("CENTER", row, "CENTER", 0, 0)
		row.count:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", -2, 1)
		local r, g, b = Style.Color(thing.quest and "neutral" or "muted")
		if thing.quality > 1 and not thing.quest then r, g, b = C_Item.GetItemQualityColor(thing.quality) end
		row.under:SetColorTexture(r, g, b, 1)
	else
		row:SetSize(look.width - 2 * PAD + 8, look.row)
		row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
		row.count:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 9, 0)
		row.name:SetPoint("RIGHT", row.count, "LEFT", -6, 0)
		row.name:SetText(thing.name)
		if thing.quest then row.name:SetTextColor(Style.Color("neutral")) else M.NameColor(row.name, thing.quality) end
	end
	-- Taken: the place stays, so the next click doesn't meet something else.
	row:SetAlpha(not thing.gone and 1 or name == "haze" and 0.45 or 0)
	row:EnableMouse(not thing.gone and open)
	row.Paint()
	row:Show()
end

function M.DrawLoot()
	if not window or not window:IsShown() then return end
	local name = Name()
	local look = LOOKS[name]
	for i, thing in ipairs(slots) do
		local row = window.rows[i] or CreateRow()
		window.rows[i] = row
		DrawRow(row, thing, name, look)
		row:ClearAllPoints()
		if name == "side" then
			row:SetPoint("TOPLEFT", window, "TOPLEFT", 6 + (i - 1) * (look.icon + look.gap), -6)
		else
			row:SetPoint("TOPLEFT", window, "TOPLEFT", PAD - 4, -look.top - 4 - (i - 1) * look.row)
		end
	end
	for i = #slots + 1, #window.rows do window.rows[i]:Hide() end
	window.head:SetShown(name == "card")
	window.all:SetShown(name == "card" and #slots > 1)
	window.cross:SetShown(name ~= "haze")
	window.cross:ClearAllPoints()
	if name == "side" then
		window:SetSize(12 + #slots * (look.icon + look.gap) + 18, look.icon + 14)
		window.cross:SetPoint("RIGHT", window, "RIGHT", 0, 0)
	else
		window:SetSize(look.width, look.top + 10 + math.max(1, #slots) * look.row)
		window.cross:SetPoint("TOPRIGHT", window, "TOPRIGHT", -5, -7)
	end
	window.empty:SetShown(#slots == 0)
	window.ground.Set(name == "side" and "card" or name)
end

-- The first thing comes under the mouse. The lines have a place of their own instead (/kui move).
local function Place()
	if Name() == "haze" then
		window:SetFrameStrata("MEDIUM")
		window:SetClampedToScreen(false)
		window:SetScale(Style.Scale(M.DB().scale))
		window:ClearAllPoints()
		window:SetPoint("TOPLEFT", M.lines, "TOPLEFT", 0, 0)
		return
	end
	window:SetFrameStrata("DIALOG")
	window:SetClampedToScreen(true)
	window:SetScale(Style.Scale(M.DB().scale))
	local x, y = GetCursorPosition()
	local scale = window:GetEffectiveScale()
	window:ClearAllPoints()
	window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale - 26, y / scale + (Name() == "card" and 58 or 24))
end

local function Show()
	Place()
	window:Show()
	M.DrawLoot()
end

local function Opened(auto)
	visit, open, slots = visit + 1, true, {}
	for slot = 1, GetNumLootItems() do slots[#slots + 1] = Read(slot) end
	local now = visit
	if Name() == "haze" then
		if #slots > 0 then Show() end
	elseif not auto then
		Show()
	else -- (the game takes everything itself: only what stays is worth a window)
		window:Hide()
		C_Timer.After(WAIT, function()
			if open and now == visit and Left() then K.Safe(Show) end
		end)
	end
end

local function Closed()
	if not open then return end
	open = false
	GameTooltip:Hide()
	if Name() ~= "haze" then return window:Hide() end
	-- The lines stay for a moment, those left behind too would be wrong: only what was taken.
	local taken = {}
	for _, thing in ipairs(slots) do if thing.gone then taken[#taken + 1] = thing end end
	slots = taken
	if #slots == 0 then return window:Hide() end
	M.DrawLoot()
	local now = visit
	C_Timer.After(STAY, function() if now == visit then window:Hide() end end)
end

local on = {
	LOOT_OPENED = Opened,
	LOOT_CLOSED = Closed,
	LOOT_SLOT_CLEARED = function(slot)
		for _, thing in ipairs(slots) do if thing.slot == slot then thing.gone = true end end
		M.DrawLoot()
	end,
	LOOT_SLOT_CHANGED = function(slot)
		for i, thing in ipairs(slots) do if thing.slot == slot then slots[i] = Read(slot) or thing end end
		M.DrawLoot()
	end,
}

-- The game's own window stays open, unseen: without it the game would end the looting. Escape closes it.
local function Unsee()
	local ours = M.DB().loot ~= "game"
	LootFrame:SetScale(ours and TINY or 1)
	LootFrame:SetAlpha(ours and 0 or 1)
end

function M.FollowLoot()
	Unsee()
	if M.DB().loot == "game" then
		open = false
		window:Hide()
	elseif window:IsShown() then
		Show()
	end
end

function M.StartLoot()
	M.lines = CreateFrame("Frame", nil, UIParent)
	M.lines:SetSize(LOOKS.haze.width, 150)
	K:RegisterMover(M.lines, "loot", L["Loot"], { "RIGHT", "RIGHT", -330, 120 }, function() return M.DB().scale end)

	window = CreateFrame("Frame", nil, UIParent)
	M.loot = window
	window:Hide()
	window.ground = M.Ground(window)
	window.rows = {}
	window.head = CreateFrame("Frame", nil, window)
	window.head:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
	window.head:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	window.head:SetHeight(LOOKS.card.top)
	window.name = UI.Text(window.head, "body")
	window.name:SetPoint("TOPLEFT", window.head, "TOPLEFT", PAD, -10)
	window.name:SetText(L["Loot"])
	window.all = UI.Chip(window.head, L["Take all"], function() M.TakeAll() end)
	window.all:SetPoint("TOPRIGHT", window.head, "TOPRIGHT", -30, -6)
	window.cross = M.Cross(window, function() CloseLoot() end)
	window.empty = UI.Text(window, "note", "muted")
	window.empty:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -LOOKS.card.top - 8)
	window.empty:SetText(L["Empty"])

	LootFrame:HookScript("OnShow", function() K.Safe(Unsee) end)
	local watch = CreateFrame("Frame")
	for event in pairs(on) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, ...)
		if M.DB().loot ~= "game" then K.Safe(on[event], ...) end
	end)
end
