-- The game's trade window (Blizzard_UIPanels_Game/Mainline/TradeFrame), as far as we touch it. After world.lua.
-- G.trade.mine / G.trade.theirs: [slot] = { name, texture, count, quality }.
return function(G)
	G.trade = { mine = {}, theirs = {}, class = "WARRIOR" }
	local function Tex(f, art, layer, key, w, h)
		local t = f:CreateTexture(nil, layer or "BACKGROUND")
		t:SetTexture(art)
		if w then t:SetSize(w, h) t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0) else t:SetAllPoints(f) end
		if key then f[key] = t end
		return t
	end
	local function Text(f, name, text, x, y, w)
		local t = f:CreateFontString(nil, "ARTWORK")
		t:SetFont("FRIZQT", 12, "")
		t:SetTextColor(1, 0.82, 0)
		t:SetText(text)
		if w then t:SetWidth(w) end
		t:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
		if name then _G[name] = t end
		return t
	end
	local function Box(name, parent, x, y, w, h, kind)
		local f = CreateFrame(kind or "Frame", name, parent)
		f:SetSize(w, h)
		f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
		return f
	end
	local f = CreateFrame("Frame", "TradeFrame", UIParent)
	f:SetSize(344, 446)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	f:Hide()
	Tex(f, "Interface\\Common\\White", "BACKGROUND", "leftBorderBar")
	for _, key in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer", "RecipientOverlay" }) do f[key] = Box(nil, f, 0, 0, 60, 60) Tex(f[key], "Interface\\Common\\Gold") end
	f.CloseButton = Box(nil, f, 318, -4, 22, 22, "Button")
	Tex(f.CloseButton, "Interface\\Common\\Red")
	local high = Box(nil, f, 0, 0, 344, 446)
	Text(high, "TradeFramePlayerNameText", "", 65, -5, 100)
	Text(high, "TradeFrameRecipientNameText", "", 230, -5, 80)
	Text(f, "TradeFramePlayerEnchantText", "Will not be traded", 15, -360)
	Text(f, "TradeFrameRecipientEnchantText", "Will not be traded", 181, -360)
	for _, name in ipairs({ "TradeRecipientItemsInset", "TradeRecipientEnchantInset", "TradeRecipientMoneyInset", "TradeRecipientMoneyBg", "TradePlayerItemsInset", "TradePlayerEnchantInset",
		"TradePlayerInputMoneyInset", "TradeHighlightPlayer", "TradeHighlightRecipient", "TradeHighlightPlayerEnchant", "TradeHighlightRecipientEnchant" }) do Tex(Box(name, f, 0, 0, 160, 60), "Interface\\Common\\Gold") end
	for side, x in pairs({ Player = 14, Recipient = 182 }) do
		for i = 1, 7 do
			local base = "Trade" .. side .. "Item" .. i
			local item = Box(base, f, x, -89 - (i - 1) * 44 - (i == 7 and 21 or 0), 153, 37)
			Tex(item, "Interface\\Buttons\\UI-EmptySlot", "BACKGROUND", "SlotTexture", 64, 64)
			if i == 7 then Tex(item, "Interface\\TradeFrame\\UI-TradeFrame-EnchantIcon", "ARTWORK", "flask", 37, 37) end
			Text(item, base .. "Name", "", 50, 0, 90)
			local b = Box(base .. "ItemButton", item, 0, 0, 37, 37, "Button")
			for _, key in ipairs({ "icon", "IconBorder", "IconOverlay", "Normal" }) do Tex(b, "Interface\\Common\\Gold", "ARTWORK", key) end
			b.icon:Hide() b.IconOverlay:Hide()
		end
	end
	for name, text in pairs({ TradeFrameTradeButton = "Trade", TradeFrameCancelButton = "Cancel" }) do
		local b = Box(name, f, 0, 0, 85, 22, "Button")
		Tex(b, "Interface\\Common\\Red")
		b.fontString = Text(b, nil, text, 25, -5)
		b:SetScript("OnClick", function() G.trade.clicked = name end)
	end
	Tex(TradeFrameTradeButton, "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew", "ARTWORK", "WarningIcon", 18, 18):Hide()
	local money = Box("TradePlayerInputMoneyFrame", f, 11, -61, 160, 18)
	money.forbidden = true
	for i, coin in ipairs({ "Gold", "Silver", "Copper" }) do
		local box = Box("TradePlayerInputMoneyFrame" .. coin, money, ({ 2, 76, 121 })[i], 0, ({ 62, 35, 35 })[i], 18)
		Tex(box, "Interface\\Common\\Common-Input-Border", "BACKGROUND", "left")
		Tex(box, "Interface\\MoneyFrame\\Coin", "OVERLAY", "texture", 13, 13)
		box.forbidden = G.trade.closed
	end
	local function Info(list) return function(i)
		local one = list[i]
		if not one then return nil, nil, 0, nil end
		return one[1], one[2], one[3], one[4]
	end end
	GetTradePlayerItemInfo, GetTradeTargetItemInfo = Info(G.trade.mine), Info(G.trade.theirs)
	local function Update(side, info) return function(i)
		local name, texture = info(i)
		local b = _G["Trade" .. side .. "Item" .. i .. "ItemButton"]
		_G["Trade" .. side .. "Item" .. i .. "Name"]:SetText(name or "")
		b.icon:SetTexture(texture)
		b.icon:SetShown(texture ~= nil)
	end end
	TradeFrame_UpdatePlayerItem, TradeFrame_UpdateTargetItem = Update("Player", GetTradePlayerItemInfo), Update("Recipient", GetTradeTargetItemInfo)
	function TradeFrame_SetAcceptState() end
	function TradeFrame_Update()
		TradeFramePlayerNameText:SetText("Kael Stone")
		TradeFrameRecipientNameText:SetText("Sarg Leben")
		for i = 1, 7 do TradeFrame_UpdateTargetItem(i) TradeFrame_UpdatePlayerItem(i) end
	end
	local class = UnitClass
	function UnitClass(unit) if unit == "NPC" then return "Class", G.trade.class end return class(unit) end
	C_Item = C_Item or {}
	C_Item.GetItemQualityColor = C_Item.GetItemQualityColor or function(q) local c = ({ { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 } })[q] or { 0.6, 0.6, 0.6 } return c[1], c[2], c[3] end
	RAID_CLASS_COLORS = RAID_CLASS_COLORS or {}
	RAID_CLASS_COLORS.WARRIOR = RAID_CLASS_COLORS.WARRIOR or { r = 0.78, g = 0.61, b = 0.43 }
	function G.openTrade() f:Show() TradeFrame_Update() end -- (the game shows it first, then fills it)
end
