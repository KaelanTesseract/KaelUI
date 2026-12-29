-- The windows for the bags and the bank. As a shelf a window is a card where small groups stand beside each other; as a side
-- panel it takes an edge of the screen like the menu (bags right, bank left), with a line for each group.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, GAP, TITLE, HEAD, FOOT = 16, 4, 20, 78, 34
local APART, LINE = 14, 10 -- between groups beside and under each other
local LABEL, FADE, DARK = 112, 160, 0.94 -- (the side panel's)
local TALLEST = 1050
local MORE, LEAST = 4, 300 -- the bank's further columns; the least width

local VIEWS = { "groups", "bags", "all" }
local VIEW_NAMES = { groups = "By kind", bags = "By bag", all = "All together" }

-- ---- pieces -----------------------------------------------------------------------------------------------------
-- A small symbol. tip() returns its tooltip's lines.
function B.Symbol(parent, shape, size, onClick, tip)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(size + 8, size + 8)
	button.icon = UI.Shape(button, "ARTWORK", shape)
	button.icon:SetSize(size, size)
	button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
	function button.Draw()
		UI.Paint(button.icon, (button.hover or button.on) and "ink" or "muted")
	end
	local function Tip()
		GameTooltip:SetOwner(button, "ANCHOR_TOP")
		local head, line = tip()
		GameTooltip:SetText(head)
		if line then GameTooltip:AddLine(line, 1, 1, 1) end
		GameTooltip:Show()
	end
	button:SetScript("OnEnter", function() button.hover = true; button.Draw(); Tip() end)
	button:SetScript("OnLeave", function() button.hover = false; button.Draw(); GameTooltip:Hide() end)
	button:SetScript("OnClick", function(...)
		onClick(...)
		button.Draw()
		if button.hover then Tip() end
	end)
	UI.OnStyle(button.Draw)
	return button
end

local function NextView()
	local view = K:GetDB("Bags").view
	for i, name in ipairs(VIEWS) do
		if name == view then return VIEWS[i % #VIEWS + 1] end
	end
	return VIEWS[1]
end

function B.DrawMoney() B.window.money:SetText(UI.Coins(GetMoney())) end

-- ---- where they stand -------------------------------------------------------------------------------------------
local function Place(window, fit)
	local db = K:GetDB("Bags")
	window:SetScale(Style.Scale(fit))
	window:ClearAllPoints()
	if db.look == "side" then
		local edge = window.bank and "LEFT" or "RIGHT"
		window:SetPoint("TOP" .. edge, UIParent, "TOP" .. edge, 0, 0)
		window:SetPoint("BOTTOM" .. edge, UIParent, "BOTTOM" .. edge, 0, 0)
	elseif window.bank then -- beside the bags, on the side with more room
		local bags = (db.columns * (db.size + GAP) - GAP + 2 * PAD) * db.scale
		if bags / 2 - db.x < UIParent:GetWidth() / Style.Scale() / 2 then
			window:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", (db.x - bags - 10) / fit, db.y / fit)
		else
			window:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMRIGHT", (db.x + 10) / fit, db.y / fit)
		end
	else
		window:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", db.x / fit, db.y / fit)
	end
end

local function DragStart()
	if K:GetDB("Bags").look ~= "side" then B.window:StartMoving() end
end

local function DragStop()
	local window, db = B.window, K:GetDB("Bags")
	window:StopMovingOrSizing()
	if db.look == "side" then return end
	local own, whole = window:GetEffectiveScale(), UIParent:GetEffectiveScale()
	local unit = Style.Scale() * whole -- (one of Style's units)
	db.x = math.floor((window:GetRight() * own - UIParent:GetRight() * whole) / unit + 0.5)
	db.y = math.floor((window:GetBottom() * own - UIParent:GetBottom() * whole) / unit + 0.5)
	B.Draw()
end

-- ---- laying out -------------------------------------------------------------------------------------------------
local function Title(window, index)
	local titles = window.titles
	if not titles[index] then
		local title = CreateFrame("Button", nil, window)
		title:SetHeight(TITLE)
		title.text = UI.Text(title, "bag", "highlight")
		title.text:SetWordWrap(false)
		title:SetScript("OnClick", function()
			if title.key == "new" then
				B.ForgetNew()
				B.Draw()
			end
		end)
		title:SetScript("OnEnter", function()
			if title.key ~= "new" then return end
			GameTooltip:SetOwner(title, "ANCHOR_TOP")
			GameTooltip:SetText(L["Click: sort them into their groups"])
			GameTooltip:Show()
		end)
		title:SetScript("OnLeave", function() GameTooltip:Hide() end)
		titles[index] = title
	end
	return titles[index]
end

-- The tile for all free slots: a thing dropped on it goes into the first.
local function FreeTile(window, index, section, size)
	local tile = window.tiles[index]
	if not tile then
		tile = CreateFrame("Button", nil, window)
		local back = UI.Shape(tile, "BACKGROUND", "button")
		back:SetAllPoints(tile)
		UI.Slot(tile, tile, back)
		tile.text = UI.Text(tile, "bag", "muted")
		tile.text:SetPoint("CENTER", tile, "CENTER", 0, 0)
		local function Drop()
			if CursorHasItem() and tile.hole then C_Container.PickupContainerItem(tile.hole.bag, tile.hole.slot) end
		end
		tile:SetScript("OnReceiveDrag", Drop)
		tile:SetScript("OnClick", Drop)
		window.tiles[index] = tile
	end
	tile.hole = section.hole and not section.hole.saved and section.hole or nil
	tile:SetSize(size, size)
	tile.text:SetText(section.free)
	tile:Show()
	return tile
end

-- Places the sections; returns the height they take.
local function LayOut(window, sections, side, top, columns)
	local size, tiles = K:GetDB("Bags").size, 0
	local cell = size + GAP
	local whole = columns * cell - GAP
	local left = PAD
	local x, y, deepest = 0, 0, 0
	for index, section in ipairs(sections) do
		local things = section.free and 1 or #section.items
		local across, down = math.min(things, columns), math.ceil(things / columns)
		local title = Title(window, index)
		title.key = section.key
		title:SetShown(section.name ~= nil)
		local ox, oy = 0, 0 -- the first slot, from the section's corner
		if section.name then
			title.text:SetFormattedText(section.free and "%s" or "%s |cff6d747d%d|r", section.name, #section.items)
			title.text:ClearAllPoints()
			title:ClearAllPoints()
			if side then
				title.text:SetAllPoints(title)
				title.text:SetJustifyH("RIGHT")
				title:SetWidth(LABEL - APART)
				ox = LABEL
			else
				title.text:SetPoint("LEFT", title, "LEFT", 0, 0)
				title.text:SetJustifyH("LEFT")
				title:SetWidth(title.text:GetStringWidth())
				oy = TITLE
			end
		end
		local width = math.max(across * cell - GAP, not side and section.name and title:GetWidth() or 0)
		if x > 0 and (side or x + width > whole) then -- a new line
			x, y, deepest = 0, y + deepest + (side and GAP + 2 or LINE), 0
		end
		if section.name then title:SetPoint("TOPLEFT", window, "TOPLEFT", left + x, -(top + y + (side and (size - TITLE) / 2 or 0))) end
		local function Put(button, n)
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", window, "TOPLEFT", left + x + ox + (n - 1) % columns * cell, -(top + y + oy + math.floor((n - 1) / columns) * cell))
		end
		if section.free then
			tiles = tiles + 1
			Put(FreeTile(window, tiles, section, size), 1)
		end
		for n, item in ipairs(section.items) do Put(B.Slot(item, size), n) end
		deepest = math.max(deepest, oy + down * cell - GAP)
		x = x + width + APART
	end
	for index = #sections + 1, #window.titles do window.titles[index]:Hide() end
	return y + deepest, whole + (side and LABEL or 0)
end

-- Draws a window's sections. strip: the bag slots are open.
function B.DrawSections(window, sections, strip)
	local db = K:GetDB("Bags")
	local side = db.look == "side"
	B.HideSlots(window)
	for _, tile in ipairs(window.tiles) do tile:Hide() end
	local top = window.top + (side and strip and B.STRIP or 0)
	local high, wide = LayOut(window, sections, side, top, db.columns + (window.bank and MORE or 0))
	local height = top + high + window.foot + PAD / 2
	window:SetWidth(math.max(wide + 2 * PAD, LEAST))
	if not side then window:SetHeight(height) end
	Place(window, db.scale * math.min(1, TALLEST / (height * db.scale)))
	local framed = UI.Framed() -- (then with its frame at the screen's edge too)
	window.card:SetShown(not side or framed)
	window.panel:SetShown(side and not framed)
	window.fade:SetShown(side and not framed)
end

function B.DrawFree(window, found)
	window.free:SetFormattedText(L["%d of %d free"], found.free, found.total)
	window.free:SetTextColor(Style.Color(found.total > 0 and found.free == 0 and "bad" or "muted"))
end

-- Whether the stacks of a thing stand together: not while things are sold, sent or traded.
function B.Together() return K:GetDB("Bags").together and next(B.trading) == nil end

function B.Draw()
	local window, db = B.window, K:GetDB("Bags")
	if window:IsShown() then
		local found = B.Scan()
		local sections = B.Sections(found, db.view, B.Together())
		if db.keys and B.HasKeys() then sections[#sections + 1] = B.KeySection() end
		B.DrawSections(window, sections, B.slotsOpen)
		B.DrawFree(window, found)
		if found.soonest then B.DrawAfter(found.soonest) end
		window.views.icon:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\bag_" .. db.view)
		B.DrawExtras()
		B.DrawMoney()
		B.dust.DrawSymbol()
	end
	B.DrawBank()
	B.DrawOther()
	B.Shade()
end

-- ---- building ---------------------------------------------------------------------------------------------------
-- The shell both windows share: ground, name, free slots, close.
function B.NewWindow(name, bank, close)
	local window = CreateFrame("Frame", nil, UIParent)
	window.bank, window.titles, window.tiles, window.top, window.foot = bank, {}, {}, HEAD, FOOT
	window:Hide()
	window:SetFrameStrata("HIGH")
	window:EnableMouse(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window.card = UI.Shape(window, "BACKGROUND", "card")
	window.card:SetAllPoints(window)
	window.panel = window:CreateTexture(nil, "BACKGROUND")
	window.panel:SetAllPoints(window)
	window.fade = window:CreateTexture(nil, "BACKGROUND")
	local inner, outer = bank and "LEFT" or "RIGHT", bank and "RIGHT" or "LEFT"
	window.fade:SetPoint("TOP" .. inner, window, "TOP" .. outer, 0, 0)
	window.fade:SetPoint("BOTTOM" .. inner, window, "BOTTOM" .. outer, 0, 0)
	window.fade:SetWidth(FADE)
	window.fade:SetColorTexture(1, 1, 1, 1)
	UI.OnStyle(function()
		local r, g, b = Style.Color("menu")
		UI.Paint(window.card, "menu", 0.96)
		window.panel:SetColorTexture(r, g, b, DARK)
		window.fade:SetGradient("HORIZONTAL", CreateColor(r, g, b, bank and DARK or 0), CreateColor(r, g, b, bank and 0 or DARK))
	end)

	local head = CreateFrame("Frame", nil, window)
	head:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	head:SetHeight(40)
	window.head = head
	window.name = UI.Text(head, "title")
	window.name:SetText(name)
	UI.Dress(window, window.card, { sign = bank and "bag_bank" or "menu_bag", side = function() return K:GetDB("Bags").look == "side" end, place = function(shift)
		window.name:SetPoint("TOPLEFT", head, "TOPLEFT", PAD + shift, -12)
	end })
	window.free = UI.Text(head, "note")
	window.free:SetPoint("BOTTOMLEFT", window.name, "BOTTOMRIGHT", 10, 1)
	window.close = B.Symbol(head, "close", 14, close, function() return L["Close"] end)
	window.close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -PAD + 6, -10)
	return window
end

function B.Beside(button, other)
	button:SetPoint("RIGHT", other, "LEFT", -2, 0)
	return button
end

function B.Create()
	local window = B.NewWindow(L["Bags"], false, function() B.Close() end)
	B.window = window
	window.head:EnableMouse(true)
	window.head:RegisterForDrag("LeftButton")
	window.head:SetScript("OnDragStart", DragStart)
	window.head:SetScript("OnDragStop", DragStop)

	window.sort = B.Symbol(window, "bag_sort", 16, function() C_Container.SortBags() end, function() return L["Clean up the bags"] end)
	window.sort:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD + 4, -43)
	window.slots = B.Beside(B.Symbol(window, "menu_bag", 18, function()
		B.slotsOpen = not B.slotsOpen
		B.Draw()
	end, function() return L["Bag slots"], L["Shows the bags you wear, to swap them."] end), window.sort)
	window.views = B.Beside(B.Symbol(window, "bag_groups", 16, function()
		K:GetDB("Bags").view = NextView()
		B.Draw()
	end, function() return L[VIEW_NAMES[K:GetDB("Bags").view]], L["Click: %s"]:format(L[VIEW_NAMES[NextView()]]) end), window.slots)
	window.vault = B.Beside(B.Symbol(window, "bag_bank", 16, function() B.ToggleBank() end,
		function() return L["Bank"], L["Shows your bank, from anywhere."] end), window.views)

	window.people = B.Beside(B.Symbol(window, "menu_group", 16, function() B.ToggleOther() end,
		function() return L["All characters"], L["Shows what your other characters and your guild bank have."] end), window.vault)

	window.dust = B.Beside(B.dust.Create(window), window.people)
	window.search = UI.Field(window, L["Search"], function(text)
		text = K.Lower(strtrim(text))
		B.search = text ~= "" and text or nil
		B.Shade()
	end)
	window.search:SetHeight(26)
	window.search:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -42)
	window.search:SetPoint("RIGHT", window.people, "LEFT", -6, 0)

	window.money = UI.Text(window, "body")
	window.money:SetJustifyH("RIGHT")
	B.CreateExtras()
	B.CreateBank()
	B.CreateOther()
	window:SetScript("OnHide", function()
		B.onlyBag = nil
		window.search:SetText("")
		window.search:ClearFocus()
		B.HideBank()
		B.HideOther()
		B.dust.Hide()
	end)
end
