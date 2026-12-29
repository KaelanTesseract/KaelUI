-- The rares: one that comes in sight (its nameplate, the target, the mouse, or the game's own mark on the minimap) is told with a
-- card that shows it in 3D, a sound, a sign over its head and the arrow of Way.lua. From the settings or the map the arrow also
-- leads to where a rare can stand, from one of its places to the next until it is seen.
-- Its places: the list's own (RareList.lua), those of QuestieDB if that addon is there (asked in the game, nothing is copied), and
-- where one has seen it oneself.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local OFTEN, AGAIN, GONE = 1, 600, 180 -- (seconds: between two looks, until the same one is told again, until the card of one out of sight goes)
local NEAR, CLOSE, THERE, KNOWN, OWN = 25, 10, 30, 60, 6 -- (yards: no arrow closer than this with it in sight and without, a place counts as looked at, a known place counts as its own; places kept)
local APART = 4 -- (percent of a map: closer places count as one)
local WIDE, HIGH, BODY, PAD = 390, 150, 126, 12
local card, runner, sign
local spots = {} -- id -> places { map, x, y }
local told = {} -- GUID -> when it was last in sight
local found -- { id, guid, name, unit, at, place = { cont, n, w }, led }
local hunt -- { id, name, been = { place -> true }, to }
local demo
local due = 0
local rares = { watchers = {} }
Q.rares = rares

local function DB() return K:GetDB("Rares") end
local function Plain(value) return value ~= nil and not issecretvalue(value) and value or nil end
local function Seen() return K:GetShared("rares") end -- id -> { at, dead, name, places = { { map, x, y } } }
local function Changed() for _, fn in ipairs(rares.watchers) do fn() end end

-- ---- where they stand ------------------------------------------------------------------------------------------------------
local function Ask(field, id)
	local all = NpcDB
	if type(all) ~= "table" or type(all[field]) ~= "function" then return end
	local fine, value = pcall(all[field], id)
	return fine and value or nil
end

local function Put(list, map, x, y)
	for _, spot in ipairs(list) do
		if spot[1] == map and (spot[2] - x) ^ 2 + (spot[3] - y) ^ 2 < APART ^ 2 then return end
	end
	list[#list + 1] = { map, x, y }
end

function rares.Spots(id)
	if spots[id] then return spots[id] end
	local list, own, seen = {}, Q.RARES[id], Seen()[id]
	for _, spot in ipairs(own and own[4] or {}) do Put(list, unpack(spot)) end
	local others = Ask("spawns", id)
	for area, places in pairs(type(others) == "table" and others or {}) do
		local map = Q.AREAS[area]
		for _, spot in ipairs(map and places or {}) do
			if spot[1] and spot[2] and spot[1] > 0 and spot[2] > 0 then Put(list, map, spot[1], spot[2]) end
		end
	end
	for _, spot in ipairs(seen and seen.places or {}) do Put(list, unpack(spot)) end -- (the last: it is only where one stood oneself)
	spots[id] = list
	return list
end

function rares.Name(id)
	local seen = Seen()[id]
	return seen and seen.name or Ask("name", id) or Q.RARES[id] and Q.RARES[id][1] or L["Rare"]
end

function rares.Rank(id, elite)
	local low, high = Ask("minLevel", id), Ask("maxLevel", id)
	local kind = elite and L["Rare elite"] or L["Rare"]
	if not low or low <= 0 then return kind end
	return kind .. "  –  " .. L["Level"] .. " " .. (high and high > low and low .. "–" .. high or low)
end

local function Far(spot, n, w, cont)
	if n and spot and spot.cont == cont then return math.sqrt((spot.n - n) ^ 2 + (spot.w - w) ^ 2) end
end

-- The nearest place, how far it is, and its number; without `been` of those not yet looked at.
function rares.Where(id, been)
	local n, w, cont = Q.way.Me()
	local best, least, number
	for i, at in ipairs(rares.Spots(id)) do
		local spot = not (been and been[i]) and Q.way.Spot(at[1], at[2] / 100, at[3] / 100)
		local far = spot and Far(spot, n, w, cont)
		if far and (not least or far < least) then best, least, number = spot, far, i end
	end
	return best, least, number
end

-- ---- the card --------------------------------------------------------------------------------------------------------------
local function Create()
	card = CreateFrame("Frame", nil, UIParent)
	rares.card = card
	card:Hide()
	card:SetSize(WIDE, HIGH)
	card:SetFrameStrata("MEDIUM")
	card:EnableMouse(true)
	local back = UI.Shape(card, "BACKGROUND", "card")
	back:SetAllPoints(card)
	card.body = CreateFrame("PlayerModel", nil, card)
	card.body:SetSize(BODY, BODY)
	card.body:SetPoint("LEFT", card, "LEFT", PAD, 0)
	local turned = 0
	card.body:SetScript("OnUpdate", function(body, elapsed)
		turned = (turned + elapsed * 0.6) % (2 * math.pi)
		body:SetRotation(turned)
	end)
	local wide = WIDE - BODY - 3 * PAD
	card.head, card.name = UI.Text(card, "note", "highlight"), UI.Text(card, "body")
	card.rank, card.note = UI.Text(card, "note", "muted"), UI.Text(card, "note", "muted")
	local y = -PAD - 2
	for _, text in ipairs({ card.head, card.name, card.rank, card.note }) do
		text:SetPoint("TOPLEFT", card, "TOPLEFT", BODY + 2 * PAD, y)
		text:SetWidth(wide)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		y = y - (text == card.name and 21 or 19)
	end
	card.go = UI.Button(card, L["Show me the way"], function() rares.Lead() end, true)
	card.go:SetSize(wide - 84, 26)
	card.go:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", BODY + 2 * PAD, PAD)
	card.off = UI.Button(card, L["Close"], function() rares.Close() end)
	card.off:SetSize(76, 26)
	card.off:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -PAD, PAD)
	UI.OnStyle(function() UI.Paint(back, "card", 0.95) end)
	K:RegisterMover(card, "rares", L["Rare found"], { "TOP", "TOP", 0, -150 }, function() return DB().size end)
end

-- Over the head of the one in sight.
local function CreateSign()
	sign = CreateFrame("Frame", nil, UIParent)
	rares.sign = sign
	sign:Hide()
	sign:SetSize(44, 44)
	local picture = UI.Shape(sign, "OVERLAY", "arrow")
	picture:SetAllPoints(sign)
	local hop = sign:CreateAnimationGroup()
	hop:SetLooping("BOUNCE")
	local up = hop:CreateAnimation("Translation")
	up:SetOffset(0, 12)
	up:SetDuration(0.45)
	sign:SetScript("OnShow", function() hop:Play() end)
	sign:SetScript("OnHide", function() hop:Stop() end)
	UI.OnStyle(function() UI.Paint(picture, "highlight") end)
end

local function Mark(unit)
	local plate = unit and DB().sign and unit:find("^nameplate") and C_NamePlate.GetNamePlateForUnit(unit)
	if not plate or plate:IsForbidden() then return sign:Hide() end
	if sign.plate == plate and sign:IsShown() then return end
	sign.plate = plate
	sign:SetParent(plate)
	sign:ClearAllPoints()
	sign:SetPoint("BOTTOM", plate, "TOP", 0, 14)
	sign:Show()
end

-- The look: from the list, else from the one in sight, else what the game knows by its number.
local function Body(id, unit)
	local own = Q.RARES[id]
	card.body:ClearModel()
	if own then card.body:SetDisplayInfo(own[2]) elseif unit then card.body:SetUnit(unit) else card.body:SetCreature(id) end
end

-- ---- one in sight ----------------------------------------------------------------------------------------------------------
local function Key(id) return "rare" .. id end

local function Units()
	local list = { "target", "mouseover" }
	for i = 1, 40 do list[#list + 1] = "nameplate" .. i end
	return list
end
local units = Units()

local function Here(guid, unit) return UnitExists(unit) and Plain(UnitGUID(unit)) == guid end

-- Which unit is it now? (A nameplate comes and goes, its number changes.)
local function Unit(guid)
	if found.unit and found.unit:find("^nameplate") and Here(guid, found.unit) then return found.unit end
	for i = #units, 1, -1 do
		if Here(guid, units[i]) then return units[i] end
	end
end

local function Remember(id, name)
	local all = Seen()
	all[id] = all[id] or { places = {} }
	local it = all[id]
	it.at, it.name = time(), name
	local map = C_Map.GetBestMapForUnit("player")
	local at = map and C_Map.GetPlayerMapPosition(map, "player")
	if at then
		local info = C_Map.GetMapInfo(map)
		if info and info.mapType == Enum.UIMapType.Zone then
			local x, y = at:GetXY()
			Put(it.places, map, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10)
			if #it.places > OWN then table.remove(it.places, 1) end
		end
	end
	spots[id] = nil
end

-- Where to lead: a place it is known to stand at if that is close (`sure`), else where one stood when it was last in sight.
local function Place()
	local n, w, cont = Q.way.Me()
	return n and { cont = cont, n = n, w = w } or nil
end

local function Arrow(spot) Q.way.Own({ key = Key(found.id), name = found.name, cont = spot.cont, n = spot.n, w = spot.w }) end

local function Fill()
	card.head:SetText(found.unit and L["Rare in sight!"] or L["Rare found"])
	card.name:SetText(found.name)
	card.rank:SetText(found.rank)
	local far = found.place and Far(found.place, Q.way.Me())
	card.note:SetText(found.unit and L["Look for the sign over its head."] or far and L["%d yd"]:format(far + 0.5) or "")
	card.go:SetShown(far ~= nil and not found.unit and not Q.way.Leads(Key(found.id)))
end

local function End()
	if not found then return end
	Q.way.Own(nil, Key(found.id))
	found = nil
	sign:Hide()
end

function rares.Close()
	demo = nil
	End()
	rares.Look()
end

function rares.Lead()
	if demo or not found then return rares.Close() end
	found.led = true
	rares.Look()
end

-- Tells of one: unit for one in sight, place for one the game marks on the map.
function rares.Tell(id, guid, name, elite, unit, place)
	local now = GetTime()
	local last = told[guid]
	told[guid] = now
	if found and found.guid == guid then
		found.unit, found.at = unit or found.unit, now
		if place then found.place, found.sure = place, true end
		return
	end
	if last and now - last < AGAIN then return end
	if hunt and hunt.id == id then
		Q.way.Own(nil, Key(id))
		hunt = nil
	end
	End()
	local known, far = rares.Where(id)
	if place or known and far <= KNOWN then known = place or known else known = nil end
	Remember(id, name)
	demo = nil
	found = { id = id, guid = guid, name = name, rank = rares.Rank(id, elite), unit = unit, at = now, place = known or Place(), sure = known ~= nil, led = DB().arrow }
	Body(id, unit)
	if DB().sound == "game" then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
	K:Print(L["Rare found"] .. ": " .. name)
	Changed()
	runner:Show()
	rares.Look()
end

local function Check(unit)
	if not DB().on or not UnitExists(unit) then return end
	local kind = Plain(UnitClassification(unit))
	if kind ~= "rare" and kind ~= "rareelite" then return end
	local guid, name = Plain(UnitGUID(unit)), Plain(UnitName(unit))
	if not guid or not name or Plain(UnitIsDead(unit)) or Plain(UnitPlayerControlled(unit)) then return end -- (a hunter's pet can be a rare)
	local id = tonumber(guid:match("^Creature%-.-%-.-%-.-%-.-%-(%d+)%-") or guid:match("^Vehicle%-.-%-.-%-.-%-.-%-(%d+)%-"))
	if id then rares.Tell(id, guid, name, kind == "rareelite", unit) end
end

-- The game's own marks on the minimap reach farther than nameplates, and tell the place.
local function Marks()
	if not DB().on then return end
	local map = C_Map.GetBestMapForUnit("player")
	for _, mark in ipairs(map and C_VignetteInfo.GetVignettes() or {}) do
		local info = C_VignetteInfo.GetVignetteInfo(mark)
		local guid = info and not Plain(info.isDead) and Plain(info.objectGUID)
		local id = guid and tonumber(guid:match("^%a+%-.-%-.-%-.-%-.-%-(%d+)%-"))
		if id and Q.RARES[id] then
			local at = C_VignetteInfo.GetVignettePosition(mark, map)
			local place = at and Q.way.Spot(map, at.x, at.y)
			rares.Tell(id, guid, Plain(info.name) or rares.Name(id), Q.RARES[id][3], nil, place)
		end
	end
end

local function Watch()
	local unit = Unit(found.guid)
	found.unit = unit
	if unit then
		found.at, told[found.guid] = GetTime(), GetTime()
		if Plain(UnitIsDead(unit)) then
			local it = Seen()[found.id]
			if it then it.dead = time() end
			Changed()
			return End()
		end
		if not found.sure then found.place = Place() end
	elseif GetTime() - found.at > GONE then
		return End()
	end
	Mark(unit)
	local far = Far(found.place, Q.way.Me())
	if found.led and far and far > (unit and NEAR or CLOSE) then
		Arrow(found.place)
	else
		Q.way.Own(nil, Key(found.id))
		if found.led and not unit and far then found.led = false end -- (there, and it is not in sight)
	end
	Fill()
end

-- ---- looking for one -------------------------------------------------------------------------------------------------------
local function Next()
	local spot, far, number = rares.Where(hunt.id, hunt.been)
	if not spot then return end
	hunt.to = number
	Q.way.Own({ key = Key(hunt.id), name = hunt.name, cont = spot.cont, n = spot.n, w = spot.w })
	return far
end

local function Search()
	if not Q.way.Leads(Key(hunt.id)) then -- (the player chose something else)
		hunt = nil
		return Changed()
	end
	local at = rares.Spots(hunt.id)[hunt.to]
	local spot = at and Q.way.Spot(at[1], at[2] / 100, at[3] / 100)
	local far = spot and Far(spot, Q.way.Me())
	if not far or far > THERE then return end
	hunt.been[hunt.to] = true
	Q.way.Own(nil, Key(hunt.id))
	if Next() then return end
	K:Print(L["%s is not here right now. The arrow has led you to all known places."]:format(hunt.name))
	hunt = nil
	Changed()
end

-- The arrow leads to the places of a rare, or no longer. False: none can be reached from here.
function K:GoToRare(id)
	if hunt and hunt.id == id then
		Q.way.Own(nil, Key(id))
		hunt = nil
		Changed()
		return true
	end
	local was = hunt
	hunt = { id = id, name = rares.Name(id), been = {} }
	if not Next() then
		hunt = was
		return false
	end
	runner:Show()
	Changed()
	return true
end

function rares.NoWay(id) K:Print(L["There is no way from here to %s: it is on another continent, or you are in a dungeon."]:format(rares.Name(id))) end

function rares.Look()
	due = OFTEN
	if demo then
		sign:Hide()
		return card:Show()
	end
	if hunt then Search() end
	if found then Watch() end
	card:SetShown(found ~= nil)
	runner:SetShown(found ~= nil or hunt ~= nil)
end

K:RegisterModule("Rares", {
	defaults = { on = true, arrow = true, sign = true, map = true, sound = "game", size = 1 },
	OnEnable = function()
		Create()
		CreateSign()
		runner = CreateFrame("Frame")
		rares.runner = runner
		runner:Hide()
		runner:SetScript("OnUpdate", function(_, elapsed)
			due = due - elapsed
			if due <= 0 then K.Safe(rares.Look) end
		end)
		local watch = CreateFrame("Frame")
		local events = { NAME_PLATE_UNIT_ADDED = Check, PLAYER_TARGET_CHANGED = function() Check("target") end, UPDATE_MOUSEOVER_UNIT = function() Check("mouseover") end,
			NAME_PLATE_UNIT_REMOVED = function(unit)
				if found and found.unit == unit then
					found.unit, sign.plate = nil, nil
					sign:Hide()
				end
			end,
			VIGNETTES_UPDATED = Marks, VIGNETTE_MINIMAP_UPDATED = Marks }
		for event in pairs(events) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event, ...) K.Safe(events[event], ...) end)
		rares.ready = true
		if Q.CreateRareSigns then Q.CreateRareSigns() end
	end,
})

function K:RedrawRares()
	if not rares.ready then return end
	K:NudgePosition("rares", 0, 0)
	if not DB().on then End() end
	rares.Look()
	Changed()
end
function K:ShowRareExample()
	if demo then return rares.Close() end
	End()
	demo = true
	local id = 14431
	Body(id)
	card.head:SetText(L["Rare in sight!"])
	card.name:SetText(rares.Name(id))
	card.rank:SetText(rares.Rank(id, false))
	card.note:SetText(L["Look for the sign over its head."])
	card.go:Show()
	rares.Look()
end

-- All of them with a place for the settings: the nearest first.
function K:ListRares()
	local list, seen, count = {}, Seen(), 0
	local had = {}
	local function Add(id)
		if had[id] then return end
		had[id] = true
		local at = rares.Spots(id)[1]
		if not at then return end
		local _, far, number = rares.Where(id)
		at = number and rares.Spots(id)[number] or at
		local info = C_Map.GetMapInfo(at[1])
		local it, own = seen[id], Q.RARES[id]
		if it then count = count + 1 end
		list[#list + 1] = { id = id, name = rares.Name(id), rank = rares.Rank(id, own and own[3]), zone = info and info.name or "", far = far, seen = it ~= nil, dead = it and it.dead,
			leads = hunt ~= nil and hunt.id == id }
	end
	for id in pairs(Q.RARES) do Add(id) end
	for id in pairs(seen) do Add(id) end
	table.sort(list, function(a, b)
		if a.leads ~= b.leads then return a.leads end
		if (a.far or math.huge) ~= (b.far or math.huge) then return (a.far or math.huge) < (b.far or math.huge) end
		return a.id < b.id
	end)
	return list, count
end
function K:HasRareData() return type(NpcDB) == "table" and type(NpcDB.spawns) == "function" end
function K:NoWayToRare(id) rares.NoWay(id) end
function K:WatchRares(fn) rares.watchers[#rares.watchers + 1] = fn end
