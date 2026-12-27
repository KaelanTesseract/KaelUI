-- One slot's button. It is the game's own kind of bag button, so that using, selling, splitting and dragging stay the game's
-- business, in combat too. It knows its bag from its parent's number and its slot from its own: both are set once and never
-- change, and nothing is ever written into its fields. What is only remembered of the bank gets a plain button to look at.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PALE, UNSOUGHT = 0.45, 0.15
local holders, buttons, looks = {}, {}, {} -- buttons[bag][slot]; looks[button] = our pieces, the window and the item
local remembered = {} -- likewise, for the bank from afar

local function Holder(bag)
	if not holders[bag] then
		local window = B.WindowOf(bag)
		holders[bag] = CreateFrame("Frame", nil, window)
		holders[bag]:SetID(bag)
		holders[bag]:SetAllPoints(window)
		buttons[bag] = {}
	end
	return holders[bag]
end

local function Create(bag, slot)
	local button = CreateFrame("ItemButton", nil, Holder(bag), "ContainerFrameItemButtonTemplate")
	button:SetID(slot)
	UI.HideButtonArt(button)
	-- (The game's own glows: the shop's is there from the start, until the mouse was on the button.)
	button.BattlepayItemTexture:Hide()
	button.NewItemTexture:Hide()
	buttons[bag][slot] = button
	return button
end

local function CreatePlain(bag, slot)
	local button = CreateFrame("Button", nil, B.WindowOf(bag))
	button.icon = button:CreateTexture(nil, "BORDER")
	button:SetScript("OnEnter", function()
		local info = looks[button].item.info
		if not info then return end
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(info.hyperlink)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:SetScript("OnClick", function() -- (Shift: into the chat)
		local info = looks[button].item.info
		if info and IsModifiedClick() then HandleModifiedItemClick(info.hyperlink) end
	end)
	remembered[bag] = remembered[bag] or {}
	remembered[bag][slot] = button
	return button
end

local function Dress(button, window)
	local look = { window = window }
	look.back = UI.Shape(button, "BACKGROUND", "button")
	look.back:SetAllPoints(button)
	button.icon:ClearAllPoints()
	button.icon:SetAllPoints(button)
	button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	look.line = button:CreateTexture(nil, "OVERLAY")
	local function Rest()
		look.line:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 2, -1)
		look.line:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, -1)
		look.line:SetHeight(2)
	end
	Rest()
	UI.Slot(button, button, look.back, look.line, Rest)
	look.light = button:CreateTexture(nil, "HIGHLIGHT")
	look.light:SetAllPoints(button)
	look.light:SetColorTexture(1, 1, 1, 0.15)
	look.glow = UI.Shape(button, "OVERLAY", "bag_glow")
	look.glow:SetPoint("TOPLEFT", button, "TOPLEFT", -6, 6)
	look.glow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 6, -6)
	UI.OnStyle(function() -- (a new thing: light around it, or a star at its corner)
		local design = UI.Design()
		look.glow:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\" .. (design and design.new or "bag_glow"))
		UI.Paint(look.glow, "highlight")
	end)
	look.count = Style.Font(button:CreateFontString(nil, "OVERLAY"), "bagCount")
	look.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
	look.bind = Style.Font(button:CreateFontString(nil, "OVERLAY"), "bagBind")
	look.bind:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -1)
	look.plate = button:CreateTexture(nil, "ARTWORK", nil, 1) -- (dark, for bright icons)
	look.plate:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	look.plate:SetPoint("BOTTOMRIGHT", look.bind, "BOTTOMRIGHT", 3, 0)
	UI.OnStyle(function()
		look.bind:SetTextColor(Style.Color("warn"))
		local r, g, b = Style.Color("menu")
		look.plate:SetColorTexture(r, g, b, 0.8)
	end)
	looks[button] = look
	return look
end

-- Bound once somebody wears it, and nobody has yet. (A bank remembered long ago doesn't tell: nothing then.)
local function BindsWhenWorn(info)
	return info ~= nil and info.isBound == false and select(14, C_Item.GetItemInfo(info.hyperlink or info.itemID)) == Enum.ItemBind.OnEquip
end

local function DrawCooldown(button, item)
	if item.saved then return end
	if not item.info then return button.Cooldown:Hide() end
	local start, duration = C_Container.GetContainerItemCooldown(item.bag, item.slot)
	if issecretvalue(duration) then return end
	if duration and duration > 0 then
		button.Cooldown:SetCooldown(start, duration)
		button.Cooldown:Show()
	else
		button.Cooldown:Hide()
	end
end

local function DrawLine(line, item)
	local quality = item.info and item.info.quality
	line:SetShown(item.quest or quality ~= nil and quality > 0)
	if item.quest then
		line:SetColorTexture(Style.Color("neutral"))
	elseif quality == 1 then
		local r, g, b = Style.Color("muted")
		line:SetColorTexture(r, g, b, 0.4)
	elseif quality then
		local r, g, b = C_Item.GetItemQualityColor(quality)
		line:SetColorTexture(r, g, b, 1)
	end
end

function B.Slot(item, size)
	local button
	if item.saved then
		button = remembered[item.bag] and remembered[item.bag][item.slot] or CreatePlain(item.bag, item.slot)
	else
		Holder(item.bag)
		button = buttons[item.bag][item.slot] or Create(item.bag, item.slot)
	end
	local look, info = looks[button] or Dress(button, B.WindowOf(item.bag)), item.info
	look.item = item
	button:SetSize(size, size)
	button.icon:SetShown(info ~= nil)
	if info then
		button.icon:SetTexture(info.iconFileID)
		button.icon:SetDesaturated(info.isLocked or info.quality == 0)
	end
	local count = info and (item.total or info.stackCount) or 0
	look.count:SetText(count > 1 and count or "")
	local binds = K:GetDB("Bags").binds and BindsWhenWorn(info)
	look.bind:SetText(binds and L["BoE"] or "")
	look.plate:SetShown(binds)
	look.glow:SetShown(item.fresh == true)
	DrawLine(look.line, item)
	DrawCooldown(button, item)
	button:Show()
	return button
end

-- What isn't searched for, or isn't in the bag the mouse is on, steps back.
function B.Shade()
	local words = B.search
	for button, look in pairs(looks) do
		local item = look.item
		if button:IsShown() and item then
			local hit = (not words or item.info and item.words:find(words, 1, true) ~= nil) and (not B.onlyBag or item.bag == B.onlyBag)
			button:SetAlpha(not hit and UNSOUGHT or item.info and item.info.quality == 0 and PALE or 1)
		end
	end
end

function B.HideSlots(window)
	for button, look in pairs(looks) do
		if look.window == window then button:Hide() end
	end
end

function B.DrawCooldowns()
	for button, look in pairs(looks) do
		if button:IsShown() then DrawCooldown(button, look.item) end
	end
end
