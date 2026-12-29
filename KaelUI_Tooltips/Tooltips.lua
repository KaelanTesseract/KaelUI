-- The game's tooltips in our looks. The game still fills and places them; we only lay our own background under the text,
-- choose the font and colour a line: attitude for creatures and players, rarity for things.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local NAMES = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2",
	"EmbeddedItemTooltip", "GameNoHeaderTooltip", "GameSmallHeaderTooltip" }
local FONTS = { GameTooltipHeaderText = "tipTitle", GameTooltipText = "tip", GameTooltipTextSmall = "tip" }
-- grow: how far the background reaches beyond the tooltip.
local LOOKS = {
	card = { shape = "card", alpha = 0.95, grow = 0 },
	line = { shape = "tip_flat", alpha = 0.95, grow = 0, line = true },
	haze = { shape = "tip_haze", alpha = 0.92, grow = 22 },
}
local ARRANGE = { [Enum.TooltipDataType.Item] = M.ArrangeItem, [Enum.TooltipDataType.Spell] = M.ArrangeSpell, [Enum.TooltipDataType.Unit] = M.ArrangeUnit }
local plans = {} -- tooltip -> what is to be written instead of the game's lines, while it is being filled
local art = {} -- tooltip -> { back = { look -> texture }, line }

local function Look()
	if UI.Framed() then return LOOKS.card end
	return LOOKS[K:GetDB("Tooltips").look] or LOOKS.line
end

local function Known(value) return value ~= nil and not issecretvalue(value) end

local function PaintLine(tooltip, r, g, b)
	local own = art[tooltip]
	if own then own.line:SetVertexColor(r, g, b, 1) end
end
local function Plain(tooltip)
	local r, g, b = Style.Color("muted")
	PaintLine(tooltip, r, g, b)
end

local function UnitColor(unit)
	if UnitIsTapDenied(unit) then return Style.Color("muted") end
	local reaction = UnitReaction(unit, "player")
	if not Known(reaction) then return Style.Color("muted") end
	return Style.Color(reaction <= 3 and "bad" or reaction == 4 and "neutral" or "rep")
end

local function OnUnit(tooltip, data)
	if not art[tooltip] then return end
	local unit = Known(data.guid) and UnitTokenFromGUID(data.guid) or nil
	if not Known(unit) then unit = UnitExists("mouseover") and "mouseover" or nil end
	if not unit then return end
	PaintLine(tooltip, UnitColor(unit))
	K.Safe(M.AddSkin, tooltip, unit, data)
end

-- What a thing gives, in few words. (The game lays the tooltip out afterwards, so it becomes smaller by itself.)
local function Shorten(tooltip)
	local name = tooltip:GetName()
	for i = 2, tooltip:NumLines() do
		local line = _G[name .. "TextLeft" .. i]
		local text = line and line:GetText()
		local short = Known(text) and K.ShortLine(text)
		if short then line:SetText(short) end
	end
end

-- Before the game writes: put what it has to say in order. Then, line by line: ours at the first one, the game's own never.
local function Plan(tooltip, data)
	plans[tooltip] = nil
	if not art[tooltip] or K:GetDB("Tooltips").order ~= "tiles" or tooltip:NumLines() > 0 or issecretvalue(data.type) then return end
	local arrange = ARRANGE[data.type]
	plans[tooltip] = arrange and data.lines and arrange(tooltip, data) or nil
end

local function Instead(tooltip)
	local plan = plans[tooltip]
	if not plan then return end
	if not plan.written then
		plan.written = true
		if not K.Safe(M.Write, tooltip, plan) and tooltip:NumLines() == 0 then plans[tooltip] = nil return end -- (then the game's own)
	end
	return true
end

function M.Font(text, key) Style.ApplyFont(text, key, Style.Scale(K:GetDB("Tooltips").size), K:GetDB("Tooltips").weight) end

local function OnItem(tooltip, data)
	if not art[tooltip] then return end
	if not plans[tooltip] and K:GetDB("Tooltips").short then K.Safe(Shorten, tooltip) end
	if not plans[tooltip] then -- (the game's own order: it only names the price of the stack)
		local each, count = K.VendorPrice(data)
		if each and count > 1 then tooltip:AddDoubleLine(L["Vendor, for 1"], K.UI.Coins(each), 1, 1, 1, 1, 1, 1) end
	end
	if not plans[tooltip] then
		for i, own in ipairs(M.Owners(tooltip, data)) do
			if i == 1 then tooltip:AddLine(" ") end
			local r, g, b = 1, 1, 1
			if own.color.r then r, g, b = own.color.r, own.color.g, own.color.b end
			tooltip:AddDoubleLine(own.text, own.right, r, g, b, 1, 1, 1)
		end
	end
	local item = Known(data.hyperlink) and data.hyperlink or Known(data.id) and data.id
	local quality = item and C_Item.GetItemQualityByID(item)
	if Known(quality) then
		local r, g, b = C_Item.GetItemQualityColor(quality)
		PaintLine(tooltip, r, g, b)
	end
end

local function Lay(texture, tooltip, grow)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", tooltip, "TOPLEFT", -grow, grow)
	texture:SetPoint("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", grow, -grow)
end

local function Dress(tooltip)
	local own = { back = {} }
	tooltip.NineSlice:SetAlpha(0) -- (the game shows and colours it again each time, but never touches this)
	for name, look in pairs(LOOKS) do
		local back = UI.Shape(tooltip, "BACKGROUND", look.shape)
		Lay(back, tooltip, look.grow)
		own.back[name] = back
	end
	own.line = tooltip:CreateTexture(nil, "BORDER")
	own.line:SetTexture("Interface\\Buttons\\WHITE8X8")
	own.line:SetHeight(2)
	art[tooltip] = own
	tooltip:HookScript("OnTooltipCleared", function()
		Plain(tooltip)
		M.Clear(tooltip)
	end)
	Plain(tooltip)
	local bar = tooltip.StatusBar
	if bar then -- (health: a fine line inside the tooltip)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMLEFT", tooltip, "BOTTOMLEFT", 10, 4)
		bar:SetPoint("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", -10, 4)
		bar:SetHeight(2)
		local function Green() bar:SetStatusBarColor(Style.Color("rep")) end
		bar:HookScript("OnValueChanged", Green)
		Green()
	end
end

-- Effects have a tooltip of their own, closed to addons: the game lets us choose only its background.
local function DressEffects(look)
	if not AuraContainerInbound then return end
	local design = UI.Design()
	local r, g, b = Style.Color(design and design.ground and design.ground.menu or "menu")
	local corner = UI.Corner(look.shape)
	AuraContainerInbound.SetTooltipTextureSlice({
		asset = "Interface\\AddOns\\KaelUI\\media\\ui\\" .. (UI.Framed() and look.shape == "card" and UI.Design().card or look.shape),
		sliceMargins = { left = corner, top = corner, right = corner, bottom = corner },
		sliceMode = Enum.UITextureSliceMode.Stretched,
		color = CreateColor(r, g, b, look.alpha),
		anchorOffsets = { left = -look.grow, top = look.grow, right = look.grow, bottom = -look.grow },
	})
end

-- Where the game would use its corner of the screen: at the mouse instead, if wanted. (Before it is filled, so nothing is lost.)
local function ToMouse(tooltip, parent)
	if K:GetDB("Tooltips").place ~= "mouse" or not parent or tooltip:IsForbidden() then return end
	tooltip:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", 22, 10)
end

function K:RedrawTooltips()
	local look = Look()
	for tooltip, own in pairs(art) do
		for name, back in pairs(own.back) do
			back:SetShown(LOOKS[name] == look)
			UI.Paint(back, "menu", LOOKS[name].alpha)
		end
		local framed = UI.Framed()
		own.line:SetShown(look.line == true or framed)
		local x, y = framed and 9 or 0, framed and -3 or 0 -- (there within the rim)
		own.line:ClearAllPoints()
		own.line:SetPoint("TOPLEFT", tooltip, "TOPLEFT", x, y)
		own.line:SetPoint("TOPRIGHT", tooltip, "TOPRIGHT", -x, y)
	end
	for font, key in pairs(FONTS) do
		if _G[font] then M.Font(_G[font], key) end
	end
	M.Redraw()
	K.Safe(DressEffects, look)
end

K:RegisterModule("Tooltips", {
	defaults = { look = "card", size = 1, place = "game", short = true, owners = true, order = "tiles", weight = "light", skinning = "own" },
	OnEnable = function()
		for _, name in ipairs(NAMES) do
			local tooltip = _G[name]
			if tooltip and tooltip.NineSlice then K.Safe(Dress, tooltip) end
		end
		hooksecurefunc("GameTooltip_SetDefaultAnchor", function(...) K.Safe(ToMouse, ...) end)
		TooltipDataProcessor.AddTooltipPreCall(TooltipDataProcessor.AllTypes, function(...) K.Safe(Plan, ...) end)
		TooltipDataProcessor.AddLinePreCall(TooltipDataProcessor.AllTypes, Instead)
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(...) K.Safe(OnUnit, ...) end)
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(...) K.Safe(OnItem, ...) end)
		K:RedrawTooltips()
	end,
	OnStyle = function() K:RedrawTooltips() end,
})
