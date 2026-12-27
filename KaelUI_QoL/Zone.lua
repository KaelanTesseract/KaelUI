-- The name of the zone one walks into, over the world for a moment, in five looks. A place within the zone comes smaller and shorter.
-- The game's own words for it stay away meanwhile.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local COMES, GOES, WIDE = 0.9, 0.9, 760
local AGAIN = 30 -- (seconds before the same place within a zone is told once more: one often walks along a border)
local LOOKS = { -- where each belongs; small: how high the letters of a mere place are, against a zone's
	haze = { at = { "TOP", "TOP", 0, -170 }, high = 120, small = 0.6 },
	line = { at = { "TOP", "TOP", 0, -170 }, high = 120, small = 0.65 },
	card = { at = { "TOPRIGHT", "TOPRIGHT", -13, -247 }, wide = 240, high = 84, small = 1 },
	film = { at = { "BOTTOMLEFT", "BOTTOMLEFT", 70, 330 }, wide = 620, high = 90, small = 0.65 },
	band = { at = { "TOP", "TOP", 0, -170 }, high = 88, small = 0.7 },
}
local LANDS = { friendly = "rep", hostile = "bad", contested = "neutral", sanctuary = "mana", arena = "bad", combat = "bad" }
local EVENTS = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }
local holder, stage
local letters = {}
local now -- what is shown: { look, small, t, stays, wide }
local zone, place, told = nil, nil, {}
Q.zone = { letters = letters }

local function DB() return K:GetDB("Zone") end
local function Look() return LOOKS[DB().look] and DB().look or "haze" end

-- ---- the words -------------------------------------------------------------------------------------------------------------
-- Whose land it is: the words and their colour. (The game puts them in brackets.)
local function Land()
	local kind, _, faction = C_PvP.GetZonePVPInfo()
	local words
	if kind == "sanctuary" then words = SANCTUARY_TERRITORY
	elseif kind == "contested" then words = CONTESTED_TERRITORY
	elseif kind == "arena" then words = FREE_FOR_ALL_TERRITORY
	elseif kind == "combat" then words = COMBAT_ZONE
	elseif (kind == "friendly" or kind == "hostile") and faction and faction ~= "" then words = FACTION_CONTROLLED_TERRITORY:format(faction) end
	return words and words:gsub("^%((.*)%)$", "%1") or "", LANDS[kind] or "soft"
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------
local function Create()
	stage = CreateFrame("Frame", nil, holder)
	stage:SetAllPoints(holder)
	stage:Hide()
	stage.veil = UI.Shape(stage, "BACKGROUND", "soft_edge")
	stage.band = stage:CreateTexture(nil, "BACKGROUND")
	stage.band:SetColorTexture(1, 1, 1, 1)
	stage.back = UI.Shape(stage, "BACKGROUND", "card")
	stage.back:SetAllPoints(stage)
	stage.line = stage:CreateTexture(nil, "ARTWORK")
	stage.line:SetColorTexture(1, 1, 1, 1)
	stage.name, stage.place, stage.land = UI.Text(stage, "zone"), UI.Text(stage, "zoneNote"), UI.Text(stage, "zoneNote")
	for _, text in ipairs({ stage.name, stage.place, stage.land }) do text:SetWordWrap(false) end
	stage:SetScript("OnUpdate", function(_, elapsed) K.Safe(Q.ZoneStep, elapsed) end)
	Q.zone.stage = stage
end

local function Words(text, words, color, key, scale)
	Style.ApplyFont(text, key, scale, key == "zone" and "light" or nil)
	text.high = Style.Size(key) * (scale or 1) * 1.2 -- (what the game says of its height comes too late)
	text:SetText(words)
	text:SetTextColor(Style.Color(color))
	text:SetAlpha(1)
	text:SetShown(words ~= "")
end

-- A name letter by letter, so that they can glide together. (letters: the pool, kept by whose name it is)
function Q.Spell(letters, stage, words, scale)
	local n, wide = 0, 0
	for sign in words:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		n = n + 1
		local letter = letters[n] or UI.Text(stage, "zone")
		letters[n] = letter
		Words(letter, sign, "ink", "zone", scale)
		letter.x = wide
		wide = wide + (sign == " " and Style.Size("zone") * scale * 0.24 or letter:GetStringWidth())
	end
	for i = n + 1, #letters do letters[i]:Hide() end
	letters.shown = n
	return wide
end

function Q.Spread(letters, stage, wide, gap, y)
	local start = -(wide + gap * (letters.shown - 1)) / 2
	for i = 1, letters.shown do
		local letter = letters[i]
		letter:ClearAllPoints()
		letter:SetPoint("LEFT", stage, "TOP", start + letter.x + gap * (i - 1), y)
	end
end
Q.Words = Words

local function Put(text, point, x, y)
	text:ClearAllPoints()
	text:SetWidth(0)
	text:SetPoint(point, stage, point, x, y)
end

local function Show(name, under, land, color, small)
	if not stage then Create() end
	local look = Look()
	local style = LOOKS[look]
	local scale = style.small ~= 1 and small and style.small or 1
	now = { look = look, small = small, t = 0, stays = DB().stays * (small and 0.6 or 1) }
	if not DB().land then land = "" end
	for _, part in ipairs({ stage.veil, stage.band, stage.back, stage.line, stage.name, stage.place, stage.land }) do part:Hide() end
	Q.Spell(letters, stage, "", 1)
	Words(stage.place, under, "soft", "zoneNote")
	Words(stage.land, land, color, "zoneNote")
	if look == "haze" then
		now.wide = Q.Spell(letters, stage, name, scale)
		stage.veil:Show()
		UI.Paint(stage.veil, "night", 0.5)
		stage.veil:ClearAllPoints()
		stage.veil:SetPoint("CENTER", stage, "TOP", 0, small and -34 or -48)
		stage.veil:SetSize(now.wide + 320, small and 96 or 170)
	elseif look == "card" then
		Words(stage.name, name, "ink", small and "zoneNote" or "zone", small and 1.15 or 0.5)
		stage.back:Show()
		UI.Paint(stage.back, "menu", 0.96)
	else
		Words(stage.name, name, "ink", "zone", scale)
	end
	if look == "card" or look == "film" then
		local left = look == "card" and 14 or 18
		local first = look == "film" and stage.place or stage.name -- (a film's title stands under the place)
		local rest = look == "film" and { stage.name, stage.land } or { stage.place, stage.land }
		local y = look == "card" and -9 or 0
		local function Next(text)
			if not text:IsShown() then return end
			Put(text, "TOPLEFT", left, y)
			text.x, text.y = left, y
			y = y - text.high
		end
		Next(first) Next(rest[1]) Next(rest[2])
		now.high = -y
		if look == "card" then
			local most = 0
			for _, text in ipairs({ stage.name, stage.place, stage.land }) do
				if text:IsShown() then most = math.max(most, text:GetStringWidth()) end
			end
			stage.back:ClearAllPoints()
			stage.back:SetPoint("TOPRIGHT", stage, "TOPRIGHT", 0, 0)
			stage.back:SetSize(math.max(200, most + 28), now.high + 8)
			for _, text in ipairs({ stage.name, stage.place, stage.land }) do -- (they keep to the card, which grows to the left)
				text.x = style.wide - stage.back:GetWidth() + left
			end
		end
	else
		local name_y, under_y = -34, small and -60 or -82
		if look == "band" then name_y, under_y = -32, -66 end
		if look ~= "haze" then
			stage.name:ClearAllPoints()
			stage.name:SetPoint("CENTER", stage, "TOP", 0, name_y)
		end
		-- the place and whose land it is: beside each other in the band, else one under the other
		stage.place:ClearAllPoints()
		stage.land:ClearAllPoints()
		if look == "band" and stage.place:IsShown() and stage.land:IsShown() then
			local a, b = stage.place:GetStringWidth(), stage.land:GetStringWidth()
			stage.place:SetPoint("LEFT", stage, "TOP", -(a + b + 18) / 2, under_y)
			stage.land:SetPoint("LEFT", stage, "TOP", -(a + b + 18) / 2 + a + 18, under_y)
		else
			stage.place:SetPoint("CENTER", stage, "TOP", 0, under_y)
			stage.land:SetPoint("CENTER", stage, "TOP", 0, stage.place:IsShown() and under_y - 22 or under_y)
		end
	end
	if look == "line" or look == "film" then
		stage.line:Show()
		stage.line:SetVertexColor(Style.Color(color))
		stage.line:ClearAllPoints()
		if look == "film" then stage.line:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, -2)
		else stage.line:SetPoint("CENTER", stage, "TOP", 0, small and -57 or -66) end
		now.line = look == "film" and now.high - 4 or math.max(160, stage.name:GetStringWidth() * 0.8)
	elseif look == "band" then
		stage.band:Show()
		UI.Paint(stage.band, "panel", 0.82)
		stage.band:ClearAllPoints()
		stage.band:SetPoint("CENTER", stage, "TOP", 0, small and -34 or -45)
		stage.band:SetWidth(UIParent:GetWidth() / holder:GetScale() * 3) -- (it reaches over both sides, wherever it was moved)
	end
	stage:Show()
	Q.ZoneStep(0)
end

-- One moment of it: coming, staying, going.
function Q.ZoneStep(elapsed)
	now.t = now.t + elapsed
	local look, left = now.look, COMES + now.stays + GOES - now.t
	if left <= 0 then return stage:Hide() end
	local come, go = Q.Ease(now.t / COMES), Q.Ease(left / GOES)
	local both = math.min(come, go)
	stage:SetAlpha(look == "band" and 1 or both)
	if look == "haze" then
		Q.Spread(letters, stage, now.wide, 4 + 14 * (1 - come), -34)
	elseif look == "line" then
		stage.line:SetSize(math.max(1, now.line * come), 1.5)
	elseif look == "band" then
		stage.band:SetHeight(math.max(1, (now.small and 56 or 92) * both))
		local words = math.max(0, both * 2 - 1) -- (only once it is open far enough)
		for _, text in ipairs({ stage.name, stage.place, stage.land }) do text:SetAlpha(words) end
	else
		local x, y = 0, 0
		if look == "film" then
			x = -46 * (1 - come)
			stage.line:SetSize(2.5, math.max(1, now.line * come))
		else
			y = 22 * (1 - both)
			stage.back:SetPoint("TOPRIGHT", stage, "TOPRIGHT", 0, y)
		end
		for _, text in ipairs({ stage.name, stage.place, stage.land }) do
			if text:IsShown() then text:SetPoint("TOPLEFT", stage, "TOPLEFT", text.x + x, text.y + y) end
		end
	end
end

-- ---- walking ---------------------------------------------------------------------------------------------------------------
local function Where()
	local area, spot = GetZoneText() or "", GetSubZoneText() or ""
	return area, spot ~= area and spot or ""
end

local waits
local function Arrive()
	waits = nil
	local db, area, spot = DB(), Where()
	if area == "" or not db.on then return end
	-- the game's own messages at this height (a new level, a discovery) go first
	local toasts = EventToastManagerFrame
	if LOOKS[Look()].at[2] == "TOP" and toasts and toasts:IsCurrentlyToasting() then
		waits = true
		return C_Timer.After(1, function() K.Safe(Arrive) end)
	end
	local far, near = area ~= zone, spot ~= place
	zone, place = area, spot
	if far then
		told = { [spot] = GetTime() }
		local land, color = Land()
		Show(area, spot, land, color)
	elseif near and spot ~= "" and db.places and not UnitOnTaxi("player") and not (told[spot] and GetTime() - told[spot] < AGAIN) then
		if stage and stage:IsShown() and not now.small then return end -- (the zone's name is still there)
		told[spot] = GetTime()
		local _, color = Land()
		Show(spot, "", "", color, true)
	end
end
local function Walk()
	if waits or not holder then return end
	waits = true -- (several events come at once)
	C_Timer.After(0.2, function() K.Safe(Arrive) end)
end
for _, event in ipairs(EVENTS) do Q.On(event, nil, Walk) end
Q.On("PLAYER_ENTERING_WORLD", nil, function(_, reload)
	if reload then zone, place = Where() end -- (one has not gone anywhere)
	Walk()
end)

-- ---- the game's own words ------------------------------------------------------------------------------------------------------
local taken
local function GameWords()
	local on = DB().on
	if on == (taken or false) or not ZoneTextFrame then return end
	taken = on
	for _, event in ipairs(EVENTS) do
		if on then ZoneTextFrame:UnregisterEvent(event) else ZoneTextFrame:RegisterEvent(event) end
	end
end

-- ---- the module ------------------------------------------------------------------------------------------------------------------
local placed
local function Settle()
	local look = Look()
	local style = LOOKS[look]
	holder:SetSize(style.wide or WIDE, style.high)
	holder:SetFrameStrata(look == "card" and "HIGH" or "MEDIUM") -- (the card lies over the list of quests)
	if placed == look then return K:NudgePosition("zone", 0, 0) end
	placed = look
	K:RegisterMover(holder, "zone", L["Zone names"], style.at, function() return DB().size end)
end

K:RegisterModule("Zone", {
	defaults = { on = true, look = "haze", stays = 3, places = true, land = true, size = 1 },
	OnEnable = function()
		holder = CreateFrame("Frame", nil, UIParent)
		Q.zone.holder = holder
		Settle()
		GameWords()
	end,
	OnStyle = function() K:RedrawZone() end,
})

function K:RedrawZone()
	if not holder then return end
	if stage then stage:Hide() end
	Settle()
	GameWords()
end

-- Another look belongs elsewhere: it starts at its own place.
function K:MoveZoneHome() if holder then self:ResetPosition("zone") end end

function K:ShowZoneExample(small)
	if not holder or not DB().on then return end
	if small then return Show(L["Example chapel"], "", "", "neutral", true) end
	Show(L["Example highlands"], L["Example chapel"], (CONTESTED_TERRITORY:gsub("^%((.*)%)$", "%1")), "neutral")
end
