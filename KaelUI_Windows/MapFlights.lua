-- The flight points on the map, those of the other faction left out; the known ones are green. Away from a flight master the
-- game doesn't say reliably which are known, so we note it for each character: all of them when a flight map opens, and one when it is discovered.
local _, M = ...
local K = KaelUI
local L = K.L
local Style = K.Style

local LEVEL = 2100 -- (among the game's signs, which begin at 2000)
local layer
local signs = {}
local drawn = {} -- { map, size, wide }

local function Known()
	local all, guid = K:GetShared("Flights"), UnitGUID("player")
	if type(all[guid]) ~= "table" then all[guid] = {} end
	return all[guid]
end

local function Ours(node)
	local side = UnitFactionGroup("player")
	if node.name:sub(1, 2):lower() == "zz" then return false end -- (the game's own leftovers)
	return node.faction == Enum.FlightPathFaction.Neutral or side == (node.faction == Enum.FlightPathFaction.Horde and "Horde" or "Alliance")
end

-- The continent a map lies on.
local function Land(map)
	for _ = 1, 6 do
		local info = map and map > 0 and C_Map.GetMapInfo(map)
		if not info or info.mapType <= Enum.UIMapType.Continent then return info and info.mapType == Enum.UIMapType.Continent and map or nil end
		map = info.parentMapID
	end
end

-- ---- which are known ------------------------------------------------------------------------------------------------------------
local function ReadMaster() -- (the flight map is open)
	local map, known, any = GetTaxiMapID(), Known(), false
	for _, node in ipairs(map and C_TaxiMap.GetAllTaxiNodes(map) or {}) do
		if node.state == Enum.FlightPathState.Current or node.state == Enum.FlightPathState.Reachable then known[node.nodeID], any = true, true end
	end
	if any then
		if type(known.read) ~= "table" then known.read = {} end
		known.read[Land(map) or map] = true
	end
	drawn.map = nil
end

local function ReadDiscovery() -- (the nearest one)
	local map = C_Map.GetBestMapForUnit("player")
	local at = map and C_Map.GetPlayerMapPosition(map, "player")
	if not at then return end
	local x, y = at:GetXY()
	local best, near
	for _, node in ipairs(C_TaxiMap.GetTaxiNodesForMap(map) or {}) do
		local nx, ny = node.position:GetXY()
		local far = ((nx - x) * 1.5) ^ 2 + (ny - y) ^ 2
		if Ours(node) and (not near or far < near) then best, near = node, far end
	end
	if best then Known()[best.nodeID] = true end
	drawn.map = nil
end

-- The map itself marks points as not discovered. Whether that can be believed shows only by its marks: some of ours must have it, and none
-- that we know better. Noted as known.tells.
local function Believe(nodes, known)
	if known.tells == false then return false end
	for _, node in ipairs(nodes) do
		if Ours(node) and node.isUndiscovered then
			known.tells = not known[node.nodeID]
			if not known.tells then return false end
		end
	end
	return known.tells == true
end

-- ---- drawing --------------------------------------------------------------------------------------------------------------------
local function Sign(n)
	local sign = signs[n]
	if sign then return sign end
	sign = CreateFrame("Button", nil, layer)
	-- The game's winged boot, which it has in green and in grey.
	sign.boot = sign:CreateTexture(nil, "ARTWORK")
	sign.boot:SetAllPoints(sign)
	sign.shine = sign:CreateTexture(nil, "OVERLAY") -- (under the mouse)
	sign.shine:SetAllPoints(sign)
	sign.shine:SetBlendMode("ADD")
	sign.shine:SetAlpha(0)
	sign:SetScript("OnEnter", function()
		local node = sign.node
		sign.shine:SetAlpha(0.45)
		GameTooltip:SetOwner(sign, "ANCHOR_RIGHT")
		GameTooltip:SetText(node.name, Style.Color("ink"))
		local r, g, b = Style.Color(sign.known and "rep" or "muted")
		GameTooltip:AddLine(sign.known and L["Known"] or L["Not known yet"], r, g, b)
		local read = Known().read
		if not sign.known and not Known().tells and not (read and read[Land(drawn.map) or 0]) then
			r, g, b = Style.Color("muted")
			GameTooltip:AddLine(L["Talk to a flight master once on each continent, then KaelUI knows yours."], r, g, b, true)
		end
		if K.LeadTo then
			r, g, b = Style.Color("muted")
			GameTooltip:AddLine(L["Click: the arrow leads there, or no longer"], r, g, b)
		end
		GameTooltip:Show()
	end)
	sign:SetScript("OnLeave", function()
		sign.shine:SetAlpha(0)
		GameTooltip:Hide()
	end)
	sign:SetScript("OnClick", function()
		if not K.LeadTo then return end
		local x, y = sign.node.position:GetXY()
		K:LeadTo("flight" .. sign.node.nodeID, sign.node.name, drawn.map, x, y)
	end)
	signs[n] = sign
	return sign
end

-- The game's own signs for them: unseen under ours.
local function Theirs(alpha)
	for pin in WorldMapFrame:EnumeratePinsByTemplate("FlightPointPinTemplate") do pin:SetAlpha(alpha) end
end

local function Draw(map, size, wide, tall)
	local used, known = 0, Known()
	local nodes = C_TaxiMap.GetTaxiNodesForMap(map) or {}
	local believe = Believe(nodes, known)
	for _, node in ipairs(nodes) do
		local x, y = node.position:GetXY()
		if x > 0 and x < 1 and y > 0 and y < 1 and Ours(node) then
			used = used + 1
			local sign = Sign(used)
			sign.node, sign.known = node, known[node.nodeID] == true or believe and node.isUndiscovered == false
			sign:SetSize(size, size)
			sign:ClearAllPoints()
			sign:SetPoint("CENTER", layer, "TOPLEFT", x * wide, -y * tall)
			local atlas = sign.known and "Taxi_Frame_Green" or "Taxi_Frame_Gray"
			sign.boot:SetAtlas(atlas)
			sign.shine:SetAtlas(atlas)
			sign:Show()
		end
	end
	for i = used + 1, #signs do signs[i]:Hide() end
end

local function Look()
	local child, map = WorldMapFrame.ScrollContainer.Child, WorldMapFrame:GetMapID()
	if M.DB().flights == "game" then
		if drawn.map then
			drawn.map = nil
			for _, sign in ipairs(signs) do sign:Hide() end
			Theirs(1)
		end
		return
	end
	local wide, tall, scale = child:GetWidth(), child:GetHeight(), child:GetEffectiveScale()
	if not map or wide <= 0 or scale <= 0 then return end
	Theirs(0) -- (each time: the game gives them out anew)
	local size = 28 * Style.Scale() * UIParent:GetEffectiveScale() / scale -- (the same however far the map is zoomed)
	if drawn.map == map and drawn.size == size and drawn.wide == wide then return end
	drawn.map, drawn.size, drawn.wide = map, size, wide
	Draw(map, size, wide, tall)
end
function M.DrawFlights()
	drawn.map = drawn.map and 0 -- (0: none, so it is drawn anew)
	if layer and layer:IsVisible() then K.Safe(Look) end
end

function M.StartFlights()
	local child = WorldMapFrame.ScrollContainer.Child
	layer = CreateFrame("Frame", nil, child)
	layer:SetAllPoints(child)
	layer:SetFrameLevel(LEVEL)
	M.flights, M.flightSigns = layer, signs
	local rest = 0
	layer:SetScript("OnUpdate", function(_, elapsed)
		rest = rest - elapsed
		if rest > 0 then return end
		rest = 0.1
		K.Safe(Look)
	end)
	layer:SetScript("OnShow", function() rest = 0 end)
	local ear = CreateFrame("Frame")
	ear:RegisterEvent("TAXIMAP_OPENED")
	ear:RegisterEvent("UI_INFO_MESSAGE")
	ear:SetScript("OnEvent", function(_, event, _, text)
		if event == "TAXIMAP_OPENED" then
			K.Safe(ReadMaster)
			C_Timer.After(0.5, function() K.Safe(ReadMaster) end) -- (in case the game wasn't ready)
		elseif not issecretvalue(text) and text == ERR_NEWTAXIPATH then K.Safe(ReadDiscovery) end
	end)
end
