-- The minimap: square with round corners; place, coordinates and time in its lower edge, small symbols in the upper one.
-- Map and buttons stay the game's (clicks and menus are its own); they only move onto our frame and lose their pictures.
local _, M = ...
local K = KaelUI
local Style, UI = K.Style, K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
M.WIDTH, M.MARGIN, M.ROW = 200, 13, 26 -- (1/1080 of the screen's height; ROW: the line under the map)
local EDGE, SYMBOL = 9, 16

local painted = {} -- our textures -> colour, alpha
local holder, top

local function Paint(texture, color, alpha)
	painted[texture] = { color, alpha }
	return texture
end

local function Symbol(button, shape, color)
	UI.Discard(button.StateTexture, button.AddTexture, button.MailIcon)
	for layer, tint in pairs({ ARTWORK = color or "ink", HIGHLIGHT = "highlight" }) do
		local symbol = button:CreateTexture(nil, layer)
		symbol:SetTexture(MEDIA .. shape)
		symbol:SetSize(SYMBOL, SYMBOL)
		symbol:SetPoint("CENTER", button, "CENTER", 0, 0)
		Paint(symbol, tint, layer == "ARTWORK" and 0.85 or 1)
	end
end

local function Put(frame, point, relative, relativePoint, x, y)
	if not frame then return end
	if frame:GetParent() ~= top then frame:SetParent(top) end
	frame:SetFrameLevel(top:GetFrameLevel() + 1)
	frame:ClearAllPoints()
	frame:SetPoint(point, relative, relativePoint, x, y)
end

-- The game moves its pieces back when Edit Mode or the map's turning changes.
local function Place()
	local cluster = MinimapCluster
	Minimap:ClearAllPoints()
	Minimap:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	Minimap:SetSize(M.WIDTH, M.WIDTH)
	Minimap:SetMaskTexture(MEDIA .. "map_mask")
	Put(TimeManagerClockButton, "BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", -EDGE + 4, 7)
	Put(cluster.MinimapContainer.PlayerCoords, "BOTTOMLEFT", Minimap, "BOTTOMLEFT", EDGE, 24)
	Put(cluster.ZoneTextButton, "BOTTOMLEFT", Minimap, "BOTTOMLEFT", 0, 5)
	Put(cluster.IndicatorFrame, "TOPLEFT", Minimap, "TOPLEFT", EDGE - 8, -5)
	Put(cluster.Tracking, "TOPRIGHT", Minimap, "TOPRIGHT", -EDGE, -EDGE)
	Put(GameTimeFrame, "TOPRIGHT", Minimap, "TOPRIGHT", -EDGE - 21, -EDGE + 3)
	Put(AddonCompartmentFrame, "TOPRIGHT", Minimap, "TOPRIGHT", -EDGE - 45, -EDGE + 3)
end

local function PaintZone() MinimapZoneText:SetTextColor(Style.Color("ink")) end

function M.PaintMap()
	holder:SetScale(Style.Scale() * UIParent:GetEffectiveScale()) -- (it doesn't follow the cluster's size)
	for texture, look in pairs(painted) do UI.Paint(texture, look[1], look[2]) end
	Style.ApplyFont(MinimapZoneText, "map")
	Style.ApplyFont(MinimapCluster.MinimapContainer.PlayerCoords.CoordText, "quest")
	MinimapCluster.MinimapContainer.PlayerCoords.CoordText:SetTextColor(Style.Color("muted"))
	if TimeManagerClockTicker then
		Style.ApplyFont(TimeManagerClockTicker, "map")
		TimeManagerClockTicker:SetTextColor(Style.Color("ink"))
		TimeManagerClockTicker:ClearAllPoints()
		TimeManagerClockTicker:SetPoint("RIGHT", TimeManagerClockButton, "RIGHT", -4, 0)
	end
	if AddonCompartmentFrame.Text then Style.ApplyFont(AddonCompartmentFrame.Text, "quest") end
	PaintZone()
	Place()
end

function M.CreateMap()
	local cluster = MinimapCluster
	holder = CreateFrame("Frame", nil, cluster) -- (hidden wherever the game hides its map)
	holder.ignoreInLayout = true
	holder:SetIgnoreParentScale(true)
	holder:SetSize(M.WIDTH, M.WIDTH)
	holder:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -M.MARGIN, -M.MARGIN)
	M.holder = holder
	cluster:EnableMouse(false)

	local edge = Paint(holder:CreateTexture(nil, "BACKGROUND"), "menu", 0.8)
	edge:SetTexture(MEDIA .. "map_mask")
	edge:SetPoint("TOPLEFT", holder, "TOPLEFT", -1.5, 1.5)
	edge:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 1.5, -1.5)

	local zoom = Minimap:GetZoom()
	Minimap:SetParent(holder)
	Minimap:SetFrameLevel(holder:GetFrameLevel() + 1)
	UI.Discard(MinimapCompassTexture, MinimapCompassTextureUnderlay)
	Minimap:SetArchBlobRingScalar(0) -- (rings are drawn for a round map)
	Minimap:SetQuestBlobRingScalar(0)
	for _, key in ipairs({ "ZoomIn", "ZoomOut" }) do -- (the wheel zooms)
		Minimap[key]:SetAlpha(0)
		Minimap[key]:EnableMouse(false)
	end
	if cluster.DielFrame then cluster.DielFrame:SetAlpha(0) end

	top = CreateFrame("Frame", nil, holder)
	top:SetAllPoints(holder)
	M.top = top
	top:SetFrameLevel(holder:GetFrameLevel() + 12)
	local shade = Paint(top:CreateTexture(nil, "BACKGROUND"), "menu", 0.9)
	shade:SetTexture(MEDIA .. "map_shade")
	shade:SetAllPoints(top)

	UI.Discard(cluster.ZoneTextButton.StateTexture, cluster.ZoneTextButton.AddTexture, cluster.Tracking.Background)
	cluster.ZoneTextButton:SetSize(150, 20)
	MinimapZoneText:SetSize(140, 18)
	MinimapZoneText:SetJustifyH("LEFT")
	MinimapZoneText:SetWordWrap(false)
	MinimapZoneText:ClearAllPoints()
	MinimapZoneText:SetPoint("LEFT", cluster.ZoneTextButton, "LEFT", EDGE, 0)
	local coords = cluster.MinimapContainer.PlayerCoords
	coords:SetSize(80, 14)
	coords.CoordText:SetJustifyH("LEFT")
	Symbol(cluster.Tracking.Button, "map_track")
	Symbol(GameTimeFrame, "map_calendar")
	Symbol(cluster.IndicatorFrame.MailFrame, "map_mail", "cast")
	UI.Discard(AddonCompartmentFrame.StateTexture, AddonCompartmentFrame.AddTexture)

	hooksecurefunc(cluster, "SetHeaderUnderneath", Place)
	hooksecurefunc(cluster, "UpdateMinimapConfig", Place)
	hooksecurefunc("MiniMapIndicatorFrame_UpdatePosition", Place)
	hooksecurefunc("Minimap_Update", PaintZone)
	M.PaintMap()
	Minimap:SetZoom(zoom > 0 and zoom - 1 or 1) -- (the map takes its new size only with a new zoom)
	Minimap:SetZoom(zoom)
end

-- After entering the world the picture of the ground can stay empty: our mask once more and another zoom for a moment make
-- the game draw it. (Not in one go: it may only look at the last zoom.)
function M.WakeMap()
	Minimap:SetMaskTexture(MEDIA .. "map_mask")
	local zoom = Minimap:GetZoom()
	local other = zoom > 0 and zoom - 1 or 1
	Minimap:SetZoom(other)
	C_Timer.After(0.1, function() if Minimap:GetZoom() == other then Minimap:SetZoom(zoom) end end) -- (else the wheel was turned)
end

-- Other addons ask this for the places of their buttons around the map.
function GetMinimapShape() return "SQUARE" end
