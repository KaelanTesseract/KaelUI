-- The places of the rares on the world map: a star each; a click sends the arrow. Green: one has seen it.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local LEVEL, SIZE = 2089, 20 -- (just under the fishing spots)
local rares = Q.rares
local layer
local signs, drawn, byMap = {}, {}, nil

-- map -> { { id, x, y } }; made once, when the map is first opened, and anew when one was seen.
local function Places(map)
	if not byMap then
		byMap = {}
		local had = {}
		local function Add(id)
			if had[id] then return end
			had[id] = true
			for _, at in ipairs(rares.Spots(id)) do
				byMap[at[1]] = byMap[at[1]] or {}
				table.insert(byMap[at[1]], { id, at[2] / 100, at[3] / 100 })
			end
		end
		for id in pairs(Q.RARES) do Add(id) end
		for id in pairs(K:GetShared("rares")) do Add(id) end
	end
	return byMap[map] or {}
end

local function Tip(one)
	local id = one.id
	local own = Q.RARES[id]
	GameTooltip:SetOwner(one, "ANCHOR_RIGHT")
	GameTooltip:SetText(rares.Name(id))
	local r, g, b = Style.Color("muted")
	GameTooltip:AddLine(rares.Rank(id, own and own[3]), r, g, b)
	if K:GetShared("rares")[id] then GameTooltip:AddLine(L["You have seen it."], r, g, b) end
	GameTooltip:AddLine(L["Click: the arrow leads there."], r, g, b)
	GameTooltip:Show()
end

local function Sign(n)
	local one = signs[n]
	if one then return one end
	one = CreateFrame("Button", nil, layer)
	one.back, one.star = UI.Shape(one, "BACKGROUND", "dot"), UI.Shape(one, "ARTWORK", "map_rare")
	one.back:SetAllPoints(one)
	one.star:SetPoint("TOPLEFT", one, "TOPLEFT", 3, -3)
	one.star:SetPoint("BOTTOMRIGHT", one, "BOTTOMRIGHT", -3, 3)
	one:SetScript("OnEnter", function() Tip(one) end)
	one:SetScript("OnLeave", function() GameTooltip:Hide() end)
	one:SetScript("OnClick", function()
		if not K:GoToRare(one.id) then rares.NoWay(one.id) end
	end)
	signs[n] = one
	return one
end

local function Look()
	local child, map = WorldMapFrame.ScrollContainer.Child, WorldMapFrame:GetMapID()
	local db = K:GetDB("Rares")
	if not (db.on and db.map) then
		drawn.map = nil
		for _, one in ipairs(signs) do one:Hide() end
		return
	end
	local wide, tall, scale = child:GetWidth(), child:GetHeight(), child:GetEffectiveScale()
	if not map or wide <= 0 or scale <= 0 then return end
	local size = SIZE * Style.Scale() * UIParent:GetEffectiveScale() / scale -- (the same however far the map is zoomed)
	if drawn.map == map and drawn.size == size and drawn.wide == wide then return end
	drawn.map, drawn.size, drawn.wide = map, size, wide
	local list, seen = Places(map), K:GetShared("rares")
	for i, at in ipairs(list) do
		local one = Sign(i)
		one.id = at[1]
		one:SetSize(size, size)
		one:ClearAllPoints()
		one:SetPoint("CENTER", layer, "TOPLEFT", at[2] * wide, -at[3] * tall)
		UI.Paint(one.back, "card", 0.85)
		UI.Paint(one.star, seen[at[1]] and "rep" or "highlight")
		one:Show()
	end
	for i = #list + 1, #signs do signs[i]:Hide() end
end

function Q.CreateRareSigns()
	local child = WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
	if not child then return end
	layer = CreateFrame("Frame", nil, child)
	layer:SetAllPoints(child)
	layer:SetFrameLevel(LEVEL)
	rares.signs, rares.signLayer = signs, layer
	local rest = 0
	layer:SetScript("OnUpdate", function(_, elapsed)
		rest = rest - elapsed
		if rest > 0 then return end
		rest = 0.1
		K.Safe(Look)
	end)
	layer:SetScript("OnShow", function() rest = 0 end)
	UI.OnStyle(function() drawn.map = nil end)
	K:WatchRares(function() byMap, drawn.map = nil, nil end)
end
