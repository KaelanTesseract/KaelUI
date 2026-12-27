-- The bar under the character. Above: the skill and whether something gets away here, and a strip for how long the line stays out. Then what one can click, each with its words: the guide, the
-- cast, every lure and every food for fishing in the bags with what it adds, what can be opened, and the end. Below: how long lure and food last, and the catches.
local _, F = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local SIZE, CELL, GROUP, PAD = 38, 62, 13, 12
local TOP, WORDS, FOOT = 34, 32, 18
local HIGH = TOP + SIZE + WORDS + FOOT + PAD
local LEAST = 300
local KINDS = { "lures", "foods", "opens" }
local MOST = { lures = 4, foods = 3, opens = 1 }
local FISHING, WEAPONS = 136245, 132349
local POLE, BAUBLE = 6256, 6529 -- (things whose pictures stand for the kind)
local bar, guide, cast, stop, noLure
local tiles = { lures = {}, foods = {}, opens = {} }
local lines = {}
local laid

local function Note(text)
	local r, g, b = Style.Color("muted")
	GameTooltip:AddLine(text, r, g, b, true)
end

function F.Clock(seconds)
	return ("%d:%02d"):format(math.floor(seconds / 60), math.floor(seconds % 60))
end

-- ---- tooltips -----------------------------------------------------------------------------------------------------------------
local function GuideTip()
	GameTooltip:SetText(L["Fishing guide"])
	Note(L["Click: what bites where, and which waters suit you."])
end
local function CastTip()
	GameTooltip:SetText(F.skill and F.skill.name or L["Fishing"])
	Note(L["%s: cast, and press again at the splash."]:format(GetBindingText(F.DB().key)))
end
local function StopTip()
	GameTooltip:SetText(L["Stop fishing"])
	Note(L["Your weapons, the sound and the interface come back."])
end
local function NoLureTip()
	GameTooltip:SetText(L["Lure"])
	Note(L["There is no lure in your bags that you can use."])
end
local function ThingTip(tile)
	GameTooltip:SetItemByID(tile.thing.id)
	if tile.kind == "opens" then
		Note(L["Click: open it. Each click opens the next one."])
		return Note(L["Best while the line isn't out."])
	end
	Note(tile.kind == "lures" and L["Click: put it on the pole."] or L["Click: eat it. Stay seated for 10 seconds."])
end

-- The catches of this time, over the number.
local function CatchTip()
	local list = {}
	for id, count in pairs(F.session.items) do list[#list + 1] = { id, count } end
	table.sort(list, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
	GameTooltip:SetText(L["Caught this time"])
	for _, one in ipairs(list) do GameTooltip:AddDoubleLine(F.ItemName(one[1]), one[2], 1, 1, 1, 1, 1, 1) end
	Note(L["%d casts, %d with a catch"]:format(F.session.casts, F.session.seen))
end

-- ---- the tiles -----------------------------------------------------------------------------------------------------------------
-- A picture with two lines of words under it.
local function Tile(tip, onClick)
	local tile = UI.Tile(bar, SIZE, tip, onClick or function() end)
	tile.word, tile.under = UI.Text(tile, "note"), UI.Text(tile, "tileWord", "muted")
	tile.word:SetPoint("TOP", tile, "BOTTOM", 0, -3)
	tile.under:SetPoint("TOP", tile, "BOTTOM", 0, -18)
	for _, text in ipairs({ tile.word, tile.under }) do
		text:SetWidth(CELL + 2)
		text:SetWordWrap(false)
		text:SetJustifyH("CENTER")
	end
	return tile
end

-- The secure button that does it lies over the tile and passes the mouse on.
local function Cover(tile, button)
	button:SetAllPoints(tile)
	button:SetFrameLevel(tile:GetFrameLevel() + 5)
	button:SetScript("OnEnter", function() tile:GetScript("OnEnter")(tile) end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
function F.PlaceCast() Cover(cast, F.cast) end

local function Thing(kind, i)
	local tile = Tile(ThingTip)
	tile.kind = kind
	tile.use = CreateFrame("Button", nil, tile, "SecureActionButtonTemplate")
	tile.use:RegisterForClicks("AnyUp")
	tile.use:SetAttribute("useOnKeyDown", false)
	tile.use:SetAttribute("type", "item")
	if kind == "lures" then tile.use:SetAttribute("target-slot", tostring(INVSLOT_MAINHAND)) end
	Cover(tile, tile.use)
	tiles[kind][i] = tile
	return tile
end

-- Puts everything side by side; only when something came or went. (Never in a fight: the bar is gone then.)
local function Lay()
	local key = {}
	for _, kind in ipairs(KINDS) do
		for i = 1, math.min(#F[kind], MOST[kind]) do key[#key + 1] = F[kind][i].id .. "@" .. (F[kind][i].place or "") end
		key[#key + 1] = "|"
	end
	key = table.concat(key, " ")
	if key == laid or InCombatLockdown() then return end
	laid = key
	local groups = { { guide, cast }, {}, {}, {}, { stop } }
	for at, kind in ipairs(KINDS) do
		for i = 1, MOST[kind] do
			local thing = F[kind][i]
			local tile = tiles[kind][i] or thing and Thing(kind, i)
			if tile then tile:SetShown(thing ~= nil) end
			if thing then
				tile.thing = thing
				tile.use:SetAttribute("item", thing.place or "item:" .. thing.id)
				table.insert(groups[at + 1], tile)
			end
		end
	end
	noLure:SetShown(#groups[2] == 0)
	if #groups[2] == 0 then groups[2][1] = noLure end
	local cells, gaps = 0, -1
	for _, group in ipairs(groups) do
		cells = cells + #group
		if #group > 0 then gaps = gaps + 1 end
	end
	local wide = cells * CELL + gaps * GROUP
	local whole = math.max(LEAST, wide + 2 * PAD - (CELL - SIZE) / 2)
	bar:SetSize(whole, HIGH)
	local x, line = (whole - wide) / 2, 0
	for _, group in ipairs(groups) do
		if #group > 0 then
			if line > 0 then
				lines[line]:ClearAllPoints()
				lines[line]:SetPoint("TOP", bar, "TOPLEFT", x - GROUP / 2, -TOP - 4)
				lines[line]:Show()
			end
			line = line + 1
			for _, tile in ipairs(group) do
				tile:ClearAllPoints()
				tile:SetPoint("TOPLEFT", bar, "TOPLEFT", x + (CELL - SIZE) / 2, -TOP)
				x = x + CELL
			end
			x = x + GROUP
		end
	end
	for i = line, #lines do if i > 0 then lines[i]:Hide() end end
end

function F.CreateBar()
	bar = CreateFrame("Frame", "KaelUI_FishBar", UIParent)
	F.bar = bar
	bar:Hide()
	bar:SetSize(LEAST, HIGH)
	bar:SetFrameStrata("MEDIUM")
	local back = UI.Shape(bar, "BACKGROUND", "card")
	back:SetAllPoints(bar)
	bar.skill, bar.fits = UI.Text(bar, "body"), UI.Text(bar, "note")
	bar.skill:SetPoint("TOPLEFT", bar, "TOPLEFT", PAD, -7)
	bar.fits:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -PAD, -8)
	bar.track, bar.done = bar:CreateTexture(nil, "ARTWORK"), bar:CreateTexture(nil, "OVERLAY")
	for _, strip in ipairs({ bar.track, bar.done }) do
		strip:SetColorTexture(1, 1, 1, 1)
		strip:SetHeight(4)
		strip:SetPoint("TOPLEFT", bar, "TOPLEFT", PAD, -27)
	end
	bar.track:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -PAD, -27)
	for i = 1, 4 do
		lines[i] = bar:CreateTexture(nil, "ARTWORK")
		lines[i]:SetColorTexture(1, 1, 1, 1)
		lines[i]:SetSize(1, SIZE + 22)
		lines[i]:Hide()
	end

	guide = Tile(GuideTip, function() K:ToggleFishGuide() end)
	guide.Set(C_Item.GetItemIconByID(POLE))
	guide.word:SetText(L["Guide"])
	guide.under:SetText(L["What bites"])
	cast = Tile(CastTip)
	cast.Set(FISHING)
	cast.word:SetText(L["Cast out"])
	stop = Tile(StopTip, function() F.Stop() end)
	stop.Set(WEAPONS)
	stop.word:SetText(L["Finish"])
	stop.under:SetText(L["Weapons back"])
	noLure = Tile(NoLureTip)
	noLure.Set(C_Item.GetItemIconByID(BAUBLE))
	noLure.icon:SetDesaturated(true)
	noLure.icon:SetAlpha(0.35)
	noLure.word:SetText(L["Lure"])
	noLure.under:SetText(L["None in the bags"])
	bar.guide, bar.cast, bar.stop, bar.noLure, bar.tiles = guide, cast, stop, noLure, tiles

	bar.lure, bar.food = UI.Text(bar, "note", "muted"), UI.Text(bar, "note", "muted")
	bar.lure:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", PAD, PAD - 3)
	bar.food:SetPoint("LEFT", bar.lure, "RIGHT", 14, 0)
	bar.caught = CreateFrame("Frame", nil, bar)
	bar.caught:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -PAD, PAD - 6)
	bar.caught:SetSize(90, 22)
	bar.caught:EnableMouse(true)
	bar.count = UI.Text(bar.caught, "note")
	bar.count:SetPoint("BOTTOMRIGHT", bar.caught, "BOTTOMRIGHT", 0, 3)
	bar.caught:SetScript("OnEnter", function()
		GameTooltip:SetOwner(bar.caught, "ANCHOR_RIGHT")
		CatchTip()
		GameTooltip:Show()
	end)
	bar.caught:SetScript("OnLeave", function() GameTooltip:Hide() end)
	UI.OnStyle(function()
		UI.Paint(back, "card", 0.94)
		UI.Paint(bar.track, "ink", 0.1)
		UI.Paint(bar.done, "rep", 0.9)
		for _, line in ipairs(lines) do UI.Paint(line, "ink", 0.12) end
	end)
	bar:SetScript("OnUpdate", function() K.Safe(F.DrawLine) end)
	K:RegisterMover(bar, "fishing", L["Fishing"], { "CENTER", "CENTER", 0, -204 }, function() return F.DB().size end)
end

function F.ShowBar(on)
	K:AfterCombat(function() bar:SetShown(F.on == true) end)
	if on then F.DrawBar() end
end

-- ---- what it says ----------------------------------------------------------------------------------------------------------------
local COLOR = { none = "bad", some = "warn", all = "rep" }
local function Fits(how)
	return how == "none" and L["Too hard here"] or how == "some" and L["Some get away"] or L["Nothing gets away"]
end

local function Left(text, seconds, on, off)
	text:SetText(seconds > 0 and on:format(F.Clock(seconds)) or off)
	text:SetTextColor(Style.Color(seconds > 0 and "rep" or "muted"))
end

-- The strip: how long the line stays out yet; the last seconds in another colour.
local SOON = 5
local function DrawLine()
	local share, left = F.LineLeft()
	bar.done:SetShown(share ~= nil)
	if not share then return end
	bar.done:SetWidth(math.max(1, (bar:GetWidth() - 2 * PAD) * share))
	UI.Paint(bar.done, left <= SOON and "warn" or "rep", 0.9)
end
F.DrawLine = DrawLine

function F.DrawBar()
	if not bar:IsShown() or not F.skill then return end
	Lay()
	local skill = F.skill
	-- "Fishing 379 (+75/+18)/300": all of it, then what pole and lure add, then the food.
	local fed, food = F.FoodLeft()
	food = math.min(food or 0, math.max(0, skill.all - skill.rank))
	local gear = skill.all - skill.rank - food
	local more = food > 0 and (" (+%d/+%d)"):format(gear, food) or gear > 0 and (" (+%d)"):format(gear) or ""
	bar.skill:SetText(("%s %d%s/%d"):format(skill.name, skill.all, more, skill.most))
	DrawLine()
	local zone = F.zones[F.Here() or 0]
	local how = zone and F.Fits(zone, skill.all)
	bar.fits:SetText(how and Fits(how) or "")
	if how then bar.fits:SetTextColor(Style.Color(COLOR[how])) end
	cast.under:SetText(GetBindingText(F.DB().key))
	cast.icon:SetDesaturated(F.Step() == "wait")
	for _, kind in ipairs(KINDS) do
		for i, tile in ipairs(tiles[kind]) do
			local thing = F[kind][i]
			if thing and tile:IsShown() then
				tile.thing = thing
				tile.Set(C_Item.GetItemIconByID(thing.id), thing.count)
				tile.word:SetText(thing.adds and "+" .. thing.adds or L["Open it"])
				tile.under:SetText(kind == "lures" and L["Lure"] or kind == "foods" and L["Food"] or L["Catch"])
			end
		end
	end
	Left(bar.lure, F.LureLeft(), L["Lure %s"], L["No lure on"])
	Left(bar.food, fed, L["Food %s"], #F.foods > 0 and L["Not fed"] or "")
	bar.count:SetText(L["Caught: %d"]:format(F.session.seen))
end
