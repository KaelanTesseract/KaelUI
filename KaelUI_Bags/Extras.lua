-- The slots for bags, folding out over a window to be swapped, and the keys at the lower right.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local SIZE, GAP, PAD = 34, 6, 10
B.STRIP = SIZE + 14 -- (the room it takes inside the side panel)

-- One slot for a bag. of: { bag, take() for a click or drag with or without something on the mouse, tip() -> whether the
-- tooltip is filled, picture(), locked() }.
local function Pocket(strip, of)
	local pocket = CreateFrame("Button", nil, strip)
	pocket:SetSize(SIZE, SIZE)
	local back = UI.Shape(pocket, "BACKGROUND", "button")
	back:SetAllPoints(pocket)
	UI.Paint(back, "ink", 0.07)
	pocket.icon = pocket:CreateTexture(nil, "ARTWORK")
	pocket.icon:SetAllPoints(pocket)
	pocket.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	pocket.count = Style.Font(pocket:CreateFontString(nil, "OVERLAY"), "bagCount")
	pocket.count:SetPoint("BOTTOMRIGHT", pocket, "BOTTOMRIGHT", -2, 2)
	pocket.plus = UI.Text(pocket, "title", "muted")
	pocket.plus:SetPoint("CENTER", pocket, "CENTER", 0, 0)
	pocket.plus:SetText("+")
	pocket:RegisterForClicks("LeftButtonUp")
	pocket:RegisterForDrag("LeftButton")
	pocket:SetScript("OnClick", of.take)
	pocket:SetScript("OnDragStart", of.take)
	pocket:SetScript("OnReceiveDrag", of.take)
	pocket:SetScript("OnEnter", function()
		B.onlyBag = of.bag
		B.Shade()
		GameTooltip:SetOwner(pocket, "ANCHOR_TOP")
		if of.locked() then
			GameTooltip:SetText(L["Click: buy in the game's own bank window"])
		elseif not of.tip() then
			GameTooltip:SetText(L["Place for a bag"])
		end
		GameTooltip:Show()
	end)
	pocket:SetScript("OnLeave", function()
		B.onlyBag = nil
		B.Shade()
		GameTooltip:Hide()
	end)
	function pocket.Draw()
		local locked = of.locked()
		local picture, size = not locked and of.picture() or nil, not locked and C_Container.GetContainerNumSlots(of.bag) or 0
		pocket.icon:SetShown(picture ~= nil)
		if picture then pocket.icon:SetTexture(picture) end
		pocket.count:SetText(size > 0 and size or "")
		pocket.plus:SetShown(locked)
	end
	return pocket
end

-- The card with a window's bag slots.
function B.NewStrip(window, list)
	local strip = CreateFrame("Frame", nil, window)
	strip:Hide()
	strip:EnableMouse(true)
	strip.card = UI.Shape(strip, "BACKGROUND", "card")
	strip.card:SetAllPoints(strip)
	UI.OnStyle(function() UI.Paint(strip.card, "menu", 0.96) end)
	strip.pockets = {}
	for i, of in ipairs(list) do
		strip.pockets[i] = Pocket(strip, of)
		strip.pockets[i]:SetPoint("LEFT", strip, "LEFT", PAD + (i - 1) * (SIZE + GAP), 0)
	end
	strip:SetSize(2 * PAD + #list * (SIZE + GAP) - GAP, SIZE + 2 * PAD)
	-- below: how far down the window it stands in the side panel
	function strip.Draw(open, below)
		local side = K:GetDB("Bags").look == "side"
		strip:SetShown(open)
		strip.card:SetShown(not side)
		strip:ClearAllPoints()
		if side then
			strip:SetPoint("TOPRIGHT", window, "TOPRIGHT", -6, -below)
		else
			strip:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", 0, 6)
		end
		for _, pocket in ipairs(strip.pockets) do pocket.Draw() end
	end
	return strip
end

-- As with the game's own bag buttons: what hangs on the mouse goes in, a bag takes the bag's place; an empty hand takes it.
local function Worn(bag)
	local inventory = C_Container.ContainerIDToInventoryID(bag)
	return { bag = bag, locked = function() return false end,
		take = function()
			if CursorHasItem() then PutItemInBag(inventory) else PickupBagFromSlot(inventory) end
		end,
		tip = function() return GameTooltip:SetInventoryItem("player", inventory) end,
		picture = function() return GetInventoryItemTexture("player", inventory) end }
end

function B.CreateExtras()
	local window, list = B.window, {}
	for bag = 1, NUM_BAG_SLOTS do list[#list + 1] = Worn(bag) end
	if Enum.BagIndex.ReagentBag then list[#list + 1] = Worn(Enum.BagIndex.ReagentBag) end
	B.strip = B.NewStrip(window, list)
	B.pockets = B.strip.pockets

	window.keys = B.Symbol(window, "bag_key", 16, function()
		if CursorHasItem() then return PutKeyInKeyRing() end
		local db = K:GetDB("Bags")
		db.keys = not db.keys
		B.Draw()
	end, function() return L["Keys"], L["Click: show or hide"] end)
	window.keys:SetScript("OnReceiveDrag", function() PutKeyInKeyRing() end)
	window.keys:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -12, 8)
end

function B.DrawExtras()
	local window = B.window
	window.slots.on, window.keys.on = B.slotsOpen, K:GetDB("Bags").keys
	window.vault.on = B.bank:IsShown()
	window.vault.Draw()
	window.slots.Draw()
	window.keys.Draw()
	B.strip.Draw(B.slotsOpen == true, 66)

	local keys = B.HasKeys()
	window.keys:SetShown(keys)
	window.money:ClearAllPoints()
	if keys then
		window.money:SetPoint("RIGHT", window.keys, "LEFT", -6, 0)
	else
		window.money:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -16, 12)
	end
end
