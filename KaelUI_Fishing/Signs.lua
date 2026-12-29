-- The spots on the world map: a small hook each. Green: caught there oneself; light: told by two others or more, or in our list; faint: by one only.
local _, F = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local LEVEL, SIZE, LINES = 2090, 24, 8 -- (just under the flight points)
local layer
local signs = {}
local drawn = {} -- { map, size, wide }

local function Tip(sign)
	local spot = sign.spot
	GameTooltip:SetOwner(sign, "ANCHOR_RIGHT")
	GameTooltip:SetText(L["Fishing spot"])
	local list = {}
	local r, g, b = Style.Color("muted")
	local from = spot
	if spot.seen == 0 then -- (only the place is known: what bites in the whole area)
		from = F.CATCHES[drawn.map] or { seen = 1, items = {} }
		GameTooltip:AddLine(L["What bites in this area:"], r, g, b)
	end
	for id, count in pairs(from.items) do list[#list + 1] = { id, count } end
	table.sort(list, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
	for i = 1, math.min(#list, LINES) do
		GameTooltip:AddDoubleLine(F.ItemName(list[i][1]), ("%d %%"):format(list[i][2] / from.seen * 100 + 0.5), 1, 1, 1, 1, 1, 1)
	end
	if spot.seen > 0 then GameTooltip:AddLine(L["%d catches, %d of them yours"]:format(spot.seen, spot.own), r, g, b) end
	if spot.people > 0 then
		if F.SpotSure(spot) then
			GameTooltip:AddLine(L["Players who told of it: %d"]:format(spot.people), r, g, b)
		else
			r, g, b = Style.Color("warn")
			GameTooltip:AddLine(L["Unconfirmed: only one player told of it"], r, g, b)
		end
	end
	if K.LeadTo then
		r, g, b = Style.Color("muted")
		GameTooltip:AddLine(L["Click: the arrow leads there."], r, g, b)
	end
	GameTooltip:Show()
end

local function Sign(n)
	local sign = signs[n]
	if sign then return sign end
	sign = CreateFrame("Button", nil, layer)
	sign.back, sign.hook = UI.Shape(sign, "BACKGROUND", "dot"), UI.Shape(sign, "ARTWORK", "map_fish")
	sign.back:SetAllPoints(sign)
	sign.hook:SetPoint("TOPLEFT", sign, "TOPLEFT", 3, -3)
	sign.hook:SetPoint("BOTTOMRIGHT", sign, "BOTTOMRIGHT", -3, 3)
	sign:SetScript("OnEnter", function() Tip(sign) end)
	sign:SetScript("OnLeave", function() GameTooltip:Hide() end)
	sign:SetScript("OnClick", function()
		if K.LeadTo then K:LeadTo("fishspot" .. drawn.map .. ":" .. sign.spot.key, L["Fishing spot"], drawn.map, sign.spot.x, sign.spot.y) end
	end)
	signs[n] = sign
	return sign
end

local function Draw(map, size, wide, tall)
	local spots = F.Spots(map)
	for i, spot in ipairs(spots) do
		local sign = Sign(i)
		sign.spot = spot
		sign:SetSize(size, size)
		sign:ClearAllPoints()
		sign:SetPoint("CENTER", layer, "TOPLEFT", spot.x * wide, -spot.y * tall)
		UI.Paint(sign.back, "card", 0.85)
		UI.Paint(sign.hook, spot.own > 0 and "rep" or "ink", F.SpotSure(spot) and 1 or 0.45)
		sign:Show()
	end
	for i = #spots + 1, #signs do signs[i]:Hide() end
end

local function Look()
	local child, map = WorldMapFrame.ScrollContainer.Child, WorldMapFrame:GetMapID()
	if not F.DB().spots then
		drawn.map = nil
		for _, sign in ipairs(signs) do sign:Hide() end
		return
	end
	local wide, tall, scale = child:GetWidth(), child:GetHeight(), child:GetEffectiveScale()
	if not map or wide <= 0 or scale <= 0 then return end
	local size = SIZE * Style.Scale() * UIParent:GetEffectiveScale() / scale -- (the same however far the map is zoomed)
	if drawn.map == map and drawn.size == size and drawn.wide == wide then return end
	drawn.map, drawn.size, drawn.wide = map, size, wide
	Draw(map, size, wide, tall)
end

-- Something came or went, or looks different.
function F.SpotsChanged()
	drawn.map = nil
	if layer and layer:IsVisible() then K.Safe(Look) end
	if F.DrawGuide then F.DrawGuide() end
end

function F.CreateSigns()
	local child = WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
	if not child then return end
	layer = CreateFrame("Frame", nil, child)
	layer:SetAllPoints(child)
	layer:SetFrameLevel(LEVEL)
	F.signs, F.signLayer = signs, layer
	local rest = 0
	layer:SetScript("OnUpdate", function(_, elapsed)
		rest = rest - elapsed
		if rest > 0 then return end
		rest = 0.1
		K.Safe(Look)
	end)
	layer:SetScript("OnShow", function() rest = 0 end)
	UI.OnStyle(function() F.SpotsChanged() end)
end
