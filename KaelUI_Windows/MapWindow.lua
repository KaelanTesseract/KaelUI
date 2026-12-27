-- The map and the quest log in one window. The map itself (its zones, pins and clicks) stays the game's: it is only made to fit
-- into our frame, by its scale and its place. Its own size, its fields and its functions are never touched.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, HEAD = M.PAD, 46
local LOOKS = {
	list = { map = 760, list = 270 },
	cover = { map = 1000, float = 262 },
	book = { map = 520, list = 270, page = 280 },
}
local window, front, float, pill, seat, strip
local menu -- (a list of maps)
local crumbs, arrows = {}, {}
local placing = false
local seen = { shown = true, rest = 0, alpha = 1 } -- (the list on the map comes and goes)

local function Name()
	local look = M.DB().map
	return LOOKS[look] and look or "list"
end
local function Ours() return M.DB().map ~= "game" end

-- ---- the game's map in our frame ------------------------------------------------------------------------------------------------
-- x, y, width: where the picture of the map goes, in units of our window. Returns its height.
local function PlaceMap(x, y, width)
	local map, picture = WorldMapFrame, WorldMapFrame.ScrollContainer
	local w, h = picture:GetSize()
	if not w or w < 1 or h < 1 then return width / 1.5 end
	local own = window:GetScale()
	local scale = width * own / w
	if not (InCombatLockdown() and map:IsProtected()) then
		local left, top = picture:GetLeft(), picture:GetTop()
		local dx, dy = 2, 67 -- (where the picture lies in the game's frame)
		if left and map:GetLeft() then dx, dy = left - map:GetLeft(), map:GetTop() - top end
		placing = true
		window.SetScale(map, scale) -- (a plain frame's: the map's own are watched below)
		window.ClearAllPoints(map)
		window.SetPoint(map, "TOPLEFT", window, "TOPLEFT", x * own / scale - dx, dy - y * own / scale)
		window.SetFrameStrata(map, "DIALOG")
		placing = false
	end
	return h * scale / own
end

local sign
local QUIET -- the pieces of the game's frame that ours replaces
local function Quiet()
	local map = WorldMapFrame
	local border = map.BorderFrame
	QUIET = QUIET or { border.NineSlice, border.PortraitContainer, border.TitleContainer, border.Bg, border.TopTileStreaks, border.InsetBorderTop, border.Tutorial,
		border.MaximizeMinimizeFrame, map.BlackoutFrame, map.NavBar, map.SidePanelToggle, map.QuestLog or QuestMapFrame }
	local ours = Ours()
	for i = 1, 12 do
		local piece = QUIET[i]
		if piece then
			piece:SetAlpha(ours and 0 or 1)
			if piece.GetScale and piece ~= map.BlackoutFrame then piece:SetScale(ours and 0.01 or 1) end
		end
	end
	map.BlackoutFrame:EnableMouse(not ours)
	map:EnableMouse(not ours)
	border:EnableMouse(not ours)
	border:EnableMouseWheel(not ours)
	map:SetClampedToScreen(not ours and seat.clamped)
	local close = border.CloseButton
	for _, name in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		local texture = close[name](close)
		if texture then texture:SetAlpha(ours and 0 or 1) end
	end
	close:SetFrameStrata(ours and "FULLSCREEN" or "HIGH")
	close:ClearAllPoints()
	if ours then
		close:SetPoint("CENTER", window.cross, "CENTER", 0, 0)
		close:SetFrameLevel(front:GetFrameLevel() + 20)
	else
		close:SetPoint("TOPRIGHT", border, "TOPRIGHT", 0, 0)
	end
	local filter = map.WorldMapTrackingOptionsButton
	if filter then
		filter:ClearAllPoints()
		if ours then filter:SetPoint("TOPRIGHT", map.ScrollContainer, "TOPRIGHT", -4, Name() == "cover" and -44 or -4)
		else filter:SetPoint("LEFT", map.NavBar, "RIGHT", 10, -2) end
		filter:SetFrameStrata(ours and "FULLSCREEN" or "HIGH")
		if not filter.Icon then return end
		local bright = filter:GetHighlightTexture() -- (the game's sign once more, under the mouse)
		if bright then bright:SetAlpha(ours and 0 or 1) end
		if not sign then -- (our own sign on the game's button)
			sign = { UI.Shape(filter, "BACKGROUND", "button"), UI.Shape(filter, "ARTWORK", "map_track") }
			sign[1]:SetAllPoints(filter)
			sign[2]:SetSize(18, 18)
			sign[2]:SetPoint("CENTER", filter, "CENTER", 0, 0)
			UI.Paint(sign[1], "menu", 0.88)
			UI.Paint(sign[2], "ink", 0.85)
			filter:HookScript("OnEnter", function() UI.Paint(sign[2], "highlight", 1) end)
			filter:HookScript("OnLeave", function() UI.Paint(sign[2], "ink", 0.85) end)
		end
		filter.Icon:SetAlpha(ours and 0 or 1)
		for _, piece in ipairs(sign) do piece:SetShown(ours) end
	end
end

-- ---- which map ------------------------------------------------------------------------------------------------------------------
-- The game opens its map itself when asked this way; in a fight it may not be asked.
local function Go(id)
	if id and id > 0 and not InCombatLockdown() and id ~= WorldMapFrame:GetMapID() then C_Map.OpenWorldMap(id) end
end

function M.ShowQuestOnMap(id)
	C_SuperTrack.SetSuperTrackedQuestID(id) -- (its area is drawn on the map)
	Go(GetQuestUiMapID(id))
end

-- The maps below one, by name, those the game offers in its own lists.
local function Below(id)
	local list = {}
	for _, info in ipairs(id and C_Map.GetMapChildrenInfo(id) or {}) do
		if C_Map.IsMapValidForNavBarDropdown(info.mapID) then list[#list + 1] = { id = info.mapID, name = info.name } end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

local function Way()
	local way, id = {}, WorldMapFrame:GetMapID()
	while id and id > 0 and #way < 8 do
		local info = C_Map.GetMapInfo(id)
		if not info or info.mapType == Enum.UIMapType.Cosmic then break end
		table.insert(way, 1, { id = id, name = info.name, list = Below(info.parentMapID) })
		id = info.parentMapID
	end
	return way
end

-- The list of maps under a word of the way, in as many columns as it needs.
local ROW, DOWN = 25, 16
local function OpenList(chip, list, now)
	if menu:IsShown() and menu.from == chip then return menu:Hide() end
	local fight = InCombatLockdown()
	menu.from = chip
	menu.note:SetShown(fight)
	if fight then list = {} end
	local widest = fight and menu.note:GetStringWidth() + 14 or 90
	for i, own in ipairs(list) do
		menu.chips[i] = menu.chips[i] or UI.Chip(menu, "", function(entry)
			menu:Hide()
			Go(entry.map)
		end)
		local entry = menu.chips[i]
		entry.map = own.id
		entry.Set(own.name, own.id == now)
		entry.text:ClearAllPoints()
		entry.text:SetPoint("LEFT", entry, "LEFT", 8, 0)
		widest = math.max(widest, entry:GetWidth() + 4)
	end
	for i, entry in ipairs(menu.chips) do
		entry:SetShown(i <= #list)
		entry:SetWidth(widest)
		entry:SetPoint("TOPLEFT", menu, "TOPLEFT", 6 + math.floor((i - 1) / DOWN) * (widest + 4), -6 - (i - 1) % DOWN * ROW)
	end
	local columns = math.max(1, math.ceil(#list / DOWN))
	menu:SetSize(12 + columns * (widest + 4) - 4, 11 + math.max(1, math.min(#list, DOWN)) * ROW)
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", chip, "BOTTOMLEFT", 0, -4)
	menu:Show()
end

local function CreateList()
	menu = CreateFrame("Frame", nil, front)
	menu:Hide()
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	menu.chips = {}
	menu.note = UI.Text(menu, "note", "muted")
	menu.note:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -10)
	menu.note:SetText(L["In a fight: click on the map itself."])
	local back = UI.Shape(menu, "BACKGROUND", "card")
	back:SetAllPoints(menu)
	UI.OnStyle(function() UI.Paint(back, "card", 0.98) end)
	menu:SetScript("OnShow", function() menu:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
	menu:SetScript("OnHide", function() menu:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
	menu:SetScript("OnEvent", function() if not menu:IsMouseOver() and not menu.from:IsMouseOver() then menu:Hide() end end)
end

-- ---- moving it ------------------------------------------------------------------------------------------------------------------
-- By its upper edge, and by all that lies there: a click still does what it did.
local dragged = false
local function Stop()
	if not dragged then return end
	dragged = false
	window.head:GetScript("OnDragStop")(window.head)
end
local function Movable(piece)
	piece:RegisterForDrag("LeftButton")
	piece:SetScript("OnDragStart", function()
		if InCombatLockdown() and window:IsProtected() then return end
		menu:Hide()
		dragged = true
		window.head:GetScript("OnDragStart")(window.head)
	end)
	piece:SetScript("OnDragStop", Stop)
end

-- A small arrow behind a word (drawn: the font has none).
local function Arrow(n)
	local arrow = arrows[n]
	if arrow then return arrow end
	arrow = CreateFrame("Button", nil, front)
	arrow:SetSize(20, 24)
	local lines = {}
	for i = 0, 3 do
		local line = arrow:CreateTexture(nil, "ARTWORK")
		line:SetColorTexture(1, 1, 1, 1)
		line:SetSize(8 - 2 * i, 1)
		line:SetPoint("CENTER", arrow, "CENTER", 0, 1 - i)
		lines[i + 1] = line
	end
	local function Draw(color) for _, line in ipairs(lines) do UI.Paint(line, color, 0.9) end end
	UI.OnStyle(function() Draw("muted") end)
	arrow:SetScript("OnEnter", function() Draw("ink") end)
	arrow:SetScript("OnLeave", function() Draw("muted") end)
	arrow:SetScript("OnClick", function() OpenList(arrow, arrow.list, arrow.now) end)
	Movable(arrow)
	arrows[n] = arrow
	return arrow
end

-- The way to this map, each step to click, with a list of the maps beside it; the first ones are left out when there is no room.
local function DrawWay(x, y, room)
	local way = Way()
	local here = way[#way]
	local under = here and Below(here.id) or {}
	if #under > 0 then way[#way + 1] = { name = L["Choose a zone"], list = under, open = true } end
	local first
	repeat
		first = first and first + 1 or 1
		local width = 0
		for i = first, #way do
			local n = i - first + 1
			if not crumbs[n] then
				crumbs[n] = UI.Chip(front, "", function(chip)
					if chip.map then return Go(chip.map) end
					OpenList(chip, chip.list)
				end)
				Movable(crumbs[n])
			end
			crumbs[n].map, crumbs[n].list = way[i].id, way[i].list
			crumbs[n].Set(way[i].name, way[i] == here)
			local arrow = Arrow(n)
			arrow.list, arrow.now = way[i].list, way[i].id
			arrow:SetShown(way[i].open or #way[i].list > 1)
			width = width + crumbs[n]:GetWidth() + (arrow:IsShown() and 22 or 4)
		end
	until width <= room or first >= #way
	local start = x
	for n = 1, #way - first + 1 do
		crumbs[n]:SetPoint("TOPLEFT", front, "TOPLEFT", x, -y)
		crumbs[n]:Show()
		x = x + crumbs[n]:GetWidth()
		if arrows[n]:IsShown() then
			arrows[n]:SetPoint("TOPLEFT", front, "TOPLEFT", x - 4, -y)
			x = x + 18
		end
		x = x + 4
	end
	for n = math.max(0, #way - first + 1) + 1, #crumbs do
		crumbs[n]:Hide()
		arrows[n]:Hide()
	end
	return x - start
end

-- ---- drawing --------------------------------------------------------------------------------------------------------------------
-- Large: as wide as the screen allows.
local function MapWidth(look)
	if not M.DB().mapLarge then return look.map end
	local whole = window:GetScale()
	local w, h = UIParent:GetWidth() / whole, UIParent:GetHeight() / whole
	local beside = look.float and 0 or (look.list and look.list + 16 or 0) + 2 * PAD
	local under = look.float and 0 or HEAD + PAD + (look.page or 0)
	return math.max(look.map, math.floor(math.min(w - beside - 40, (h - under - 40) * 1.5)))
end

local function Search(x, y, width)
	window.search:ClearAllPoints()
	window.search:SetPoint("TOPLEFT", front, "TOPLEFT", x, -y)
	window.search:SetWidth(width)
	window.search:Show()
end

-- The list, or the quest that was clicked, in the same place. Returns the height it needs.
local function DrawSide(x, y, width, height)
	local quest = M.ChosenQuest()
	window.back:SetShown(quest ~= nil)
	window.count:SetShown(quest == nil)
	if quest then
		window.search:Hide()
		M.HideQuestList()
		window.back:SetPoint("TOPLEFT", front, "TOPLEFT", x - 7, -y)
		M.PlaceQuestPage(x, y + 36, width, height - 36)
	else
		M.HideQuestPage()
		Search(x, y, width - 74)
		window.count:SetPoint("TOPRIGHT", front, "TOPLEFT", x + width, -y - 5)
		local count, high = M.PlaceQuestList(x, y + 34, width, height - 34)
		window.count:SetText(count)
		return high + 34
	end
	return height
end

local function DrawAll()
	local look, name = LOOKS[Name()], Name()
	local cover, book = name == "cover", name == "book"
	window.Lay(400, 300) -- (its scale first)
	local wide = MapWidth(look)
	local x = cover and 0 or book and PAD + look.list + 16 or PAD
	local y = cover and 0 or HEAD
	local high = PlaceMap(x, y, wide)
	local width = cover and wide or wide + look.list + 16 + 2 * PAD
	local height = cover and high or HEAD + high + PAD + (book and look.page or 0)
	window:SetSize(width, height)
	if not (InCombatLockdown() and window:IsProtected()) then -- (half of it may leave the screen, its upper edge may not)
		window:SetClampRectInsets(width / 2 - 60, 60 - width / 2, 0, height - 60)
	end
	strip:SetHeight(cover and 20 or HEAD - 6) -- (thin on the map: what lies there can still be clicked)
	Quiet()
	float:SetShown(cover)
	pill:SetShown(cover)
	window.size.Set(M.DB().mapLarge and L["Smaller"] or L["Larger"], false)
	window.size:SetPoint("TOPRIGHT", front, "TOPRIGHT", -PAD - 26, -9)
	window.crossBack:SetShown(cover)
	if cover then
		local reach = DrawWay(20, 10, wide - 280)
		pill:SetWidth(reach + 14)
		seat:SetPoint("TOPLEFT", front, "TOPLEFT", 12, -48)
		seat:SetSize(look.float + 20, DrawSide(24, 58, look.float - 8, high - 116) + 20)
	elseif book then
		DrawWay(x - 7, 11, wide - 130)
		Search(PAD, 10, look.list - 74)
		window.count:SetPoint("TOPRIGHT", front, "TOPLEFT", PAD + look.list, -15)
		window.count:Show()
		window.back:Hide()
		window.count:SetText((M.PlaceQuestList(PAD, HEAD, look.list, high + look.page)))
		M.PlaceQuestPage(x, HEAD + high + 14, wide, look.page - 14)
	else
		DrawWay(PAD - 7, 11, wide - 20)
		DrawSide(PAD + wide + 16, HEAD, look.list, high)
	end
end

function M.DrawMap()
	if not window or not window:IsShown() or dragged then return end
	DrawAll()
end

function M.FollowMap()
	if not window then return end
	local open = Ours() and WorldMapFrame:IsShown()
	if open and not window:IsShown() then
		seen.shown, seen.rest, seen.alpha = true, 3, 1
		float:SetAlpha(1)
	end
	window:SetShown(open)
	if open then
		if not dragged then DrawAll() end -- (else it would jump back; drawn when it is let go)
		return
	end
	if not Ours() and M.mapTaken then -- (chosen away: the game's frame as it was)
		M.mapTaken = false
		Quiet()
		window.SetScale(WorldMapFrame, 1)
	end
end

-- ---- the place under the mouse ---------------------------------------------------------------------------------------------------
-- The game has such a word too, but it lies under its map in our window. Another map there (a zone, a city): its name and its
-- levels; else the part of this zone, which the game only tells where the player has been.
local place
local function PlaceAt(id, x, y)
	local info = C_Map.GetMapInfoAtPosition(id, x, y)
	if info and info.mapID ~= id then
		local low, high = C_Map.GetMapLevels(info.mapID)
		if not low or low < 1 or high < 1 then return info.name end
		local level = UnitLevel("player")
		return info.name, low == high and tostring(low) or low .. "–" .. high, level < low and "bad" or level > high and "rep" or "warn"
	end
	local parts = C_MapExplorationInfo.GetExploredAreaIDsAtPosition(id, CreateVector2D(x, y))
	return parts and parts[1] and C_Map.GetAreaInfo(parts[1])
end

local function ShowPlace(name, levels, color)
	place:SetShown(name ~= nil)
	if not name or place.name:GetText() == name and place.of == levels then return end
	place.of = levels
	place.name:SetText(name)
	place.levels:SetText(levels or "")
	if color then place.levels:SetTextColor(Style.Color(color)) end
	place:SetWidth(place.name:GetStringWidth() + (levels and place.levels:GetStringWidth() + 8 or 0) + 28)
end

local function FollowMouse(elapsed)
	place.rest = place.rest - elapsed
	if place.rest > 0 then return end
	place.rest = 0.05
	local map = WorldMapFrame
	if dragged or not map:IsCanvasMouseFocusOrPinFocus() then return ShowPlace(nil) end
	ShowPlace(PlaceAt(map:GetMapID(), map:GetNormalizedCursorPosition()))
end

local function CreatePlace()
	place = CreateFrame("Frame", nil, front)
	place.rest = 0
	place:SetHeight(30)
	place:SetPoint("BOTTOM", WorldMapFrame.ScrollContainer, "BOTTOM", 0, 12)
	place:Hide()
	local under = UI.Shape(place, "BACKGROUND", "button")
	under:SetAllPoints(place)
	UI.OnStyle(function() UI.Paint(under, "menu", 0.88) end)
	place.name = UI.Text(place, "body")
	place.name:SetPoint("LEFT", place, "LEFT", 14, 0)
	place.levels = UI.Text(place, "body")
	place.levels:SetPoint("LEFT", place.name, "RIGHT", 8, 0)
	window.place = place
end

-- ---- the start ------------------------------------------------------------------------------------------------------------------
-- The list on the map: there while the mouse is on it, gone a moment later.
local function Fade(elapsed)
	if Name() ~= "cover" then
		if seen.alpha < 1 or not front.side:IsShown() then
			seen.alpha = 1
			front.side:Show()
			front.side:SetAlpha(1)
		end
		return
	end
	local over = seat:IsMouseOver() or pill:IsMouseOver() or window.search:HasFocus()
	if over then seen.rest = 1.5 end
	seen.shown = over
	if UI.FadeStep(seen, elapsed, 0) then
		front.side:SetAlpha(seen.alpha)
		front.side:SetShown(seen.alpha > 0)
	end
end

local function Create()
	window = M.Window("map", function() return "card" end, function() M.FollowMap() end, function() end)
	M.map = window
	front = CreateFrame("Frame", nil, window)
	front:SetAllPoints(window)
	front:SetFrameStrata("FULLSCREEN")
	UI.Frame(front)
	front.side = CreateFrame("Frame", nil, front) -- (what fades on the map)
	front.side:SetAllPoints(front)
	seat = CreateFrame("Frame", nil, front)
	seat.clamped = WorldMapFrame:IsClampedToScreen()
	float = CreateFrame("Frame", nil, front.side)
	float:SetAllPoints(seat)
	float:SetFrameLevel(front.side:GetFrameLevel()) -- (under everything that stands on it)
	float:EnableMouse(true)
	local back = UI.Shape(float, "BACKGROUND", "card")
	back:SetAllPoints(float)
	pill = CreateFrame("Frame", nil, front)
	pill:SetPoint("TOPLEFT", front, "TOPLEFT", 12, -8)
	pill:SetHeight(28)
	pill:SetFrameLevel(front:GetFrameLevel())
	pill:EnableMouse(true)
	Movable(pill)
	strip = CreateFrame("Frame", nil, front)
	strip:SetPoint("TOPLEFT", front, "TOPLEFT", 0, 0)
	strip:SetPoint("TOPRIGHT", front, "TOPRIGHT", 0, 0)
	strip:SetFrameLevel(front:GetFrameLevel())
	strip:EnableMouse(true)
	Movable(strip)
	window.strip = strip
	local under = UI.Shape(pill, "BACKGROUND", "button")
	under:SetAllPoints(pill)
	window.crossBack = UI.Shape(front, "BACKGROUND", "button")
	window.crossBack:SetSize(104, 28)
	window.crossBack:SetPoint("TOPRIGHT", front, "TOPRIGHT", -8, -8)
	UI.OnStyle(function()
		UI.Paint(back, "menu", 0.88)
		UI.Paint(under, "menu", 0.88)
		UI.Paint(window.crossBack, "menu", 0.88)
	end)
	window.name:Hide()
	window.cross:SetParent(front)
	window.cross:EnableMouse(false) -- (the game's own button lies on it, unseen: only the game may close its map at any time)
	local close, cross = WorldMapFrame.BorderFrame.CloseButton, window.cross
	close:HookScript("OnEnter", function() cross:GetScript("OnEnter")(cross) end)
	close:HookScript("OnLeave", function() cross:GetScript("OnLeave")(cross) end)

	window.search = UI.Field(front.side, L["Search"], function(text) K.Safe(M.SearchQuests, text) end)
	window.search:SetHeight(26)
	local above = CreateFrame("Frame", nil, front.side) -- (over the ground of the list)
	above:SetAllPoints(front.side)
	window.count = UI.Text(above, "note", "muted")
	window.count:SetJustifyH("RIGHT")
	window.back = UI.Chip(front.side, L["All quests"], function() M.ReadQuestOf(nil) end)
	window.size = UI.Chip(front, "", function()
		M.DB().mapLarge = not M.DB().mapLarge
		M.DrawMap()
	end)
	Movable(window.size)
	CreatePlace()
	CreateList()
	M.CreateQuests(front.side)
	window.arrows, window.menu = arrows, menu
	window.crumbs, window.float, window.front, window.seat, window.Fade = crumbs, float, front, seat, Fade
	window:HookScript("OnUpdate", function(_, elapsed)
		Fade(elapsed)
		FollowMouse(elapsed)
	end)
	window:HookScript("OnHide", function()
		Stop()
		place:Hide()
		M.CalmQuest()
		GameTooltip:Hide()
		window.search:ClearFocus()
		menu:Hide()
	end)
end

function M.StartMap()
	Create()
	local waiting = false
	local function Soon()
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0.05, function()
			waiting = false
			K.Safe(M.DrawMap)
		end)
	end
	local function Follow() K.Safe(M.FollowMap) end
	local function Again()
		if placing or not Ours() or not WorldMapFrame:IsShown() then return end
		M.mapTaken = true
		Follow()
	end
	WorldMapFrame:HookScript("OnShow", Again)
	WorldMapFrame:HookScript("OnHide", Follow)
	WorldMapFrame.ScrollContainer:HookScript("OnSizeChanged", Again)
	for _, name in ipairs({ "SetPoint", "SetScale", "SetFrameStrata" }) do hooksecurefunc(WorldMapFrame, name, Again) end
	hooksecurefunc(WorldMapFrame, "SetAlpha", function(_, alpha) if Ours() then window:SetAlpha(alpha) end end) -- (pale while walking)
	hooksecurefunc(WorldMapFrame, "OnMapChanged", Soon)
	hooksecurefunc("QuestMapFrame_ShowQuestDetails", function(id) if Ours() then K.Safe(M.ReadQuestOf, id) end end) -- (a pin, or the list on the screen)
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_DATA_LOAD_RESULT", "GET_ITEM_INFO_RECEIVED", "GROUP_ROSTER_UPDATE", "PLAYER_LEVEL_UP",
		"PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	watch:RegisterEvent("QUEST_REMOVED")
	watch:SetScript("OnEvent", function(_, event, id)
		if event == "QUEST_REMOVED" and id == M.ChosenQuest() then return K.Safe(M.ReadQuestOf, nil) end
		Soon()
	end)
end
