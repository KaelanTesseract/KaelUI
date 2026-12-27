-- The trade window, dressed piece by piece. It stays the game's own: the field for one's money is closed to addons, and only the
-- game's button may accept. So the game's pictures go, ours come, and a few parts move a little.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local ROWS, ENCHANT = 7, 7
local SIDES = { -- (x: where the half starts; both are as wide)
	Player = { x = 8, unit = "player", name = "TradeFramePlayerNameText", label = "TradeFramePlayerEnchantText", info = "GetTradePlayerItemInfo" },
	Recipient = { x = 176, unit = "NPC", name = "TradeFrameRecipientNameText", label = "TradeFrameRecipientEnchantText", info = "GetTradeTargetItemInfo" },
}
local WIDTH, TOP, BOTTOM = 160, 52, 414 -- (a half: from 52 below the window's top to 414)
local GONE = { "TradeRecipientItemsInset", "TradeRecipientEnchantInset", "TradeRecipientMoneyInset", "TradeRecipientMoneyBg", "TradePlayerItemsInset",
	"TradePlayerEnchantInset", "TradePlayerInputMoneyInset", "TradeHighlightPlayer", "TradeHighlightRecipient", "TradeHighlightPlayerEnchant", "TradeHighlightRecipientEnchant" }
local dressed = false

-- Every picture on a frame that is not ours, but for those in `keep`.
local function Bare(frame, keep)
	for _, region in ipairs({ frame:GetRegions() }) do
		if not region:IsForbidden() and region:GetObjectType() == "Texture" and not M.own[region] and not (keep and keep[region]) then region:SetAlpha(0) end
	end
end

local function Place(region, ...)
	region:ClearAllPoints()
	region:SetPoint(...)
end

local function Row(side, i)
	local item = _G["Trade" .. side .. "Item" .. i]
	local button = _G["Trade" .. side .. "Item" .. i .. "ItemButton"]
	local name = _G["Trade" .. side .. "Item" .. i .. "Name"]
	for _, region in ipairs({ item:GetRegions() }) do
		if region:GetObjectType() == "Texture" then
			-- (the flask in the last row says what the row is for)
			if i == ENCHANT and region:GetDrawLayer() == "ARTWORK" then region:SetDesaturated(true) region:SetAlpha(0.45) else region:SetAlpha(0) end
		end
	end
	local back = M.Add(item, "BACKGROUND", -6, "button", "ink", 0.05)
	back:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
	back:SetPoint("BOTTOMRIGHT", button, "BOTTOMLEFT", WIDTH - 10, -2)
	Style.Font(name, "note")
	Place(name, "LEFT", button, "RIGHT", 8, 0)
	name:SetWidth(WIDTH - 60)
	name:SetJustifyH("LEFT")
	Bare(button, { [button.icon] = true, [button.IconOverlay or 0] = true })
	button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local ring = M.Add(button, "OVERLAY", 1, "slot_ring", "highlight", 0.25)
	ring:SetAllPoints(button)
	M.Add(button, "HIGHLIGHT", 0, "button", "ink", 0.12):SetAllPoints(button)
	return ring
end

-- What an item is worth, told by the ring around it.
local function Quality(side, i)
	local ring = SIDES[side].rings and SIDES[side].rings[i]
	if not ring then return end
	local _, texture, _, quality = _G[SIDES[side].info](i)
	if texture and quality and quality > 1 then
		local r, g, b = C_Item.GetItemQualityColor(quality)
		ring:SetVertexColor(r, g, b, 1)
	else
		UI.Paint(ring, "highlight", texture and 0.5 or 0.25)
	end
end

local function Accept(side, yes)
	local own = SIDES[side]
	UI.Paint(own.ground, yes and "rep" or "ink", yes and 0.16 or 0.035)
	own.state:SetShown(yes)
end

local function Names()
	for _, own in pairs(SIDES) do
		local _, class = UnitClass(own.unit)
		local color = class and not issecretvalue(class) and RAID_CLASS_COLORS[class]
		if color then _G[own.name]:SetTextColor(color.r, color.g, color.b) else _G[own.name]:SetTextColor(Style.Color("ink")) end
	end
end

local function Side(frame, side, own)
	own.ground = M.Add(frame, "BACKGROUND", -7, "card", "ink", 0.035)
	own.ground:SetPoint("TOPLEFT", frame, "TOPLEFT", own.x, -TOP)
	own.ground:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", own.x + WIDTH, -BOTTOM)
	local name = _G[own.name]
	Style.Font(name, "body")
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	name:SetSize(WIDTH - 28, 20)
	Place(name, "TOPLEFT", frame, "TOPLEFT", own.x + 6, -10)
	own.state = UI.Text(frame, "note", "rep")
	own.state:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -1)
	own.state:SetText(L["Agrees"])
	Style.Font(_G[own.label], "note")
	_G[own.label]:SetTextColor(Style.Color("muted"))
	Place(_G[own.label], "TOPLEFT", frame, "TOPLEFT", own.x + 6, -354)
	own.rings = {}
	for i = 1, ROWS do own.rings[i] = Row(side, i) end
end

local function Button(button, keep)
	Bare(button, keep)
	M.Piece.button(button)
end

-- One's own money: should the game leave its three fields open to us they get our look, else they keep the game's.
local function Money()
	for _, coin in ipairs({ "Gold", "Silver", "Copper" }) do
		local box = _G["TradePlayerInputMoneyFrame" .. coin]
		if box and not box:IsForbidden() then
			Bare(box, { [box.texture or 0] = true })
			M.Piece.field(box)
		end
	end
end

local function Build(frame)
	Bare(frame)
	for _, part in ipairs({ frame.NineSlice or false, frame.PortraitContainer or false, frame.TitleContainer or false, frame.RecipientOverlay or false, frame.Inset or false }) do
		if part then part:SetAlpha(0) end
	end
	for _, name in ipairs(GONE) do if _G[name] then _G[name]:SetAlpha(0) end end
	M.Piece.window(frame)
	for side, own in pairs(SIDES) do Side(frame, side, own) end
	local theirs = M.Add(frame, "BACKGROUND", -6, "button", "ink", 0.05)
	theirs:SetPoint("TOPLEFT", frame, "TOPLEFT", SIDES.Recipient.x + 4, -58)
	theirs:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", SIDES.Recipient.x + WIDTH - 4, -82)
	if frame.CloseButton then
		Bare(frame.CloseButton)
		M.Piece.close(frame.CloseButton)
	end
	local trade, cancel = TradeFrameTradeButton, TradeFrameCancelButton
	Button(trade, { [trade.WarningIcon or 0] = true })
	Button(cancel)
	trade:SetSize(WIDTH / 2 - 2, 24)
	cancel:SetSize(WIDTH / 2 - 2, 24)
	Place(trade, "TOPLEFT", frame, "TOPLEFT", SIDES.Recipient.x, -BOTTOM - 4)
	Place(cancel, "TOPLEFT", trade, "TOPRIGHT", 4, 0)
	K.Safe(Money)
	hooksecurefunc("TradeFrame_UpdatePlayerItem", function(i) Quality("Player", i) end)
	hooksecurefunc("TradeFrame_UpdateTargetItem", function(i) Quality("Recipient", i) end)
	hooksecurefunc("TradeFrame_SetAcceptState", function(mine, theirs_) Accept("Player", mine == 1) Accept("Recipient", theirs_ == 1) end)
	hooksecurefunc("TradeFrame_Update", function() Names() Accept("Player", false) Accept("Recipient", false) end)
end

M.OWN = { TradeFrame = function(frame)
	if not dressed then
		dressed = true
		Build(frame)
	end
	Names()
	for side in pairs(SIDES) do
		Accept(side, false)
		for i = 1, ROWS do Quality(side, i) end
	end
end }
