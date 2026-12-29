-- The fishing spots: noted, drawn on the map, and shared with guild and group.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
dofile(lib .. "supplies.lua")(G)
dofile(lib .. "fishing.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local F = {}
H.loadModule("KaelUI_Fishing", F)
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local f = G.fish
local function db() return K:GetDB("Fishing") end
local function ticks(n) for _ = 1, n do G.tick() end end
local led
K.LeadTo = function(_, key, name, map, x, y) led = { key, name, map, x, y } end
C_Item.GetItemInfoInstant = function(what)
	local id = tonumber(what) or tonumber(tostring(what):match("item:(%d+)"))
	return id and id < 900000 and id or nil
end

local function catch(x, y, ...)
	f.at = x and { x, y }
	f.loot = {}
	for _, id in ipairs({ ... }) do f.loot[#f.loot + 1] = { id, 1 } end
	f.channel = 7731
	W.fireEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
	f.channel = nil
	W.fireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
	W.fireEvent("LOOT_READY")
end
local function count(list) local n = 0 for _ in pairs(list or {}) do n = n + 1 end return n end

-- ---- noted ---------------------------------------------------------------------------------------------------------
catch(0.5, 0.5, 6303)
catch(0.505, 0.505, 6303, 6289)
local own = KaelUIDB.FishSpots[1411]
local key = F.SpotKey(0.5, 0.5)
check(count(own) == 1 and own[key].seen == 2 and own[key].items[6303] == 2 and own[key].items[6289] == 1, "two catches close together are one spot")
catch(0.7, 0.2, 6303)
check(count(own) == 2, "further away: another one")
local x, y = F.SpotPlace(key)
check(x == 0.5 and y == 0.5, "the place is in its key")
catch(nil, nil, 6303)
check(count(own) == 2 and #G.errors == 0, "no place told: no spot, no error")
f.at, f.face = { 0.5, 0.5 }, math.pi / 2
F.AimSpot(1411)
local west = F.NoteSpot(1411, {})
local wx, wy = F.SpotPlace(west)
check(math.abs(wx - 0.485) < 0.002 and math.abs(wy - 0.5) < 0.002, "looking west: the spot is where the bobber lies: " .. wx .. " " .. wy)
f.face = 0
F.AimSpot(1411)
wx, wy = F.SpotPlace(F.NoteSpot(1411, {}))
check(wy < 0.49 and math.abs(wx - 0.5) < 0.002, "north is up: " .. wx .. " " .. wy)
f.face = nil
own[west], own[F.SpotKey(wx, wy)] = nil, nil
ticks(3)
check(#f.said == 0 and not f.prefix, "nothing is sent unasked")

-- ---- hearing nothing while off -----------------------------------------------------------------------------------------
local A, B = "aaaa1111", "bbbb2222"
local function hear(text, way, who, prefix) W.fireEvent("CHAT_MSG_ADDON", prefix or "KaelUIFish", text, way or "GUILD", who or "Ann", "", 0, 0, "", 0) end
local far = F.SpotKey(0.3, 0.8)
local function spot(mark, at, seen, items, map) return table.concat({ 1, "S", mark, map or 1411, at, seen, items }, ";") end
hear(spot(A, far, 4, "6303:3"))
check(count(K:GetShared("FishOthers")) == 0, "off: nothing is taken either")

-- ---- telling ----------------------------------------------------------------------------------------------------------
db().share = true
K:RedrawFishing()
check(f.prefix == "KaelUIFish", "on")
ticks(5)
local mine = KaelUIDB.FishShare.mark
check(mine:find("^%x%x%x%x%x%x%x%x$") ~= nil, "a mark drawn by lot")
check(f.said[1][2] == "1;H;" .. mine and f.said[1][3] == "GUILD", "hello to the guild")
check(#f.said == 3 and f.said[2][2] == ("1;S;%s;1411;%d;2;6303:2,6289:1"):format(mine, key), "then every spot, the best first: " .. tostring(f.said[2] and f.said[2][2]))
for _, one in ipairs(f.said) do check(not one[2]:find(UnitName("player"), 1, true), "no name in it") end
ticks(5)
check(#f.said == 3, "once")
catch(0.5, 0.5, 6303)
catch(0.5, 0.5, 6303)
ticks(3)
check(#f.said == 4 and f.said[4][2]:find(";4;6303:4,6289:1", 1, true), "new catches: one message with the whole count: " .. f.said[#f.said][2])

-- Held back, not lost.
f.answer = 3
catch(0.5, 0.5, 6303)
ticks(4)
f.answer = nil
G.combat = true
ticks(2)
G.combat = false
f.locked = true
ticks(2)
f.locked, f.inside = false, true
ticks(2)
check(#f.said == 4, "not while the game refuses, in a fight or in a dungeon")
f.inside = false
ticks(2)
check(#f.said == 5, "but after")
f.group = "PARTY"
W.fireEvent("GROUP_ROSTER_UPDATE")
ticks(5)
check(#f.said == 8 and f.said[6][3] == "PARTY" and f.said[8][3] == "PARTY", "a new group is told too")
W.fireEvent("GROUP_ROSTER_UPDATE")
ticks(3)
check(#f.said == 8, "but not at every change in it")
f.group = nil
W.fireEvent("GROUP_ROSTER_UPDATE")
f.guild = false
catch(0.5, 0.5, 6303)
ticks(4)
check(#f.said == 8, "nobody there: nothing said")
f.guild = true
for id = 7001, 7060 do catch(0.9, 0.9, id) end
ticks(4)
check(#f.said == 9 and #f.said[9][2] <= 250, "a long list is cut to what fits")

-- ---- hearing -----------------------------------------------------------------------------------------------------------
local others = K:GetShared("FishOthers")
hear(spot(A, far, 4, "6303:3,6289:1"))
check(others[A].maps[1411][far].seen == 4 and others[A].maps[1411][far].items[6303] == 3, "taken")
hear(spot(A, far, 4, "6303:3,6289:1"))
hear(spot(A, far, 2, "6303:2"))
check(others[A].maps[1411][far].seen == 4, "told twice or late: nothing changes")
hear(spot(A, far, 6, "6303:5,6289:1"))
check(others[A].maps[1411][far].seen == 6, "a newer count takes its place")
local before = count(others[A].maps[1411])
for _, bad in ipairs({
	spot(A, key, 0, "6303:1"), spot(A, key, 3, "6303:4"), spot(A, key, 999999, "6303:1"), spot(A, key, 3, ""), spot(A, key, 3, "x:y"), spot(A, key, 3, "999999:1"),
	spot(A, -5, 3, "6303:1"), spot(A, 99999999, 3, "6303:1"), spot(A, 0, 3, "6303:1"), spot(A, "1e3", 3, "6303:1"), "2;S;" .. A .. ";1411;5;3;6303:1", "1;S", "", ";;;;;;", "1;S;" .. A,
}) do hear(bad) end
check(count(others[A].maps[1411]) == before and #G.errors == 0, "what can't be true is thrown away: " .. tostring(G.errors[1]))
hear(spot(B, far, 3, "6303:3"), "GUILD", "Ann")
check(not others[B], "nobody speaks for two")
hear(spot(mine, far, 3, "6303:3"), "GUILD", "Me")
check(not others[mine], "one's own words come back: not counted")
hear(spot(B, far, 3, "6303:3"), "WHISPER", "Bob")
hear(spot(B, far, 3, "6303:3"), "GUILD", "Bob", "Other")
check(not others[B], "only from guild and group, only our own")
for i = 1, 100 do hear(spot(A, F.SpotKey(0.1, i / 101), 1, "6303:1")) end
check(count(others[A].maps[1411]) == 80, "no more than 80 spots a map from one")

-- ---- on the map ----------------------------------------------------------------------------------------------------------
K:ForgetFishOthers()
check(count(others) == 0, "all of it thrown away")
hear(spot(A, far, 6, "6303:5,6289:1"))
local function find(at) for _, one in ipairs(F.Spots(1411)) do if one.key == at then return one end end end
check(find(far).people == 1 and not F.SpotSure(find(far)), "told by one: not sure")
WorldMapFrame:Show()
W.update(0.3)
local function sign(at) for _, one in ipairs(F.signs) do if one:IsShown() and one.spot.key == at then return one end end end
check(sign(far) and sign(key) and sign(key).spot.own > 0, "a hook for each")
sign(far).scripts.OnEnter(sign(far))
sign(key).scripts.OnEnter(sign(key))
sign(far):Click()
check(led[1] == "fishspot1411:" .. far and led[4] == 0.3 and led[5] == 0.8, "a click: the arrow leads there")
hear(spot(B, F.SpotKey(0.302, 0.802), 2, "6303:2"), "PARTY", "Bob")
check(find(far).people == 2 and F.SpotSure(find(far)) and find(far).seen == 8, "told by two: sure, and one spot")
f.map = 1440
W.update(0.3)
check(not sign(far), "another map: none")
f.map = 1411
local listed
for map, keys in pairs(F.PLACES) do
	check(C_Map ~= nil and F.CATCHES[map] ~= nil, "a listed map has catches: " .. map)
	for _, at in ipairs(keys) do
		local px, py = F.SpotPlace(at)
		check(px > 0 and px < 1 and py > 0 and py < 1, "a place on the map: " .. at)
	end
end
W.update(0.3)
for _, at in ipairs(F.PLACES[1411]) do listed = listed or find(at) and find(at).seen == 0 and at end
check(listed and F.SpotSure(find(listed)) and find(listed).own == 0, "a spot of our list: sure, but not our own")
check(sign(listed), "it has a hook")
local lines = {}
local add = GameTooltip.AddDoubleLine
GameTooltip.AddDoubleLine = function(_, name, share) lines[#lines + 1] = share end
sign(listed).scripts.OnEnter(sign(listed))
GameTooltip.AddDoubleLine = add
check(lines[1] == "94 %", "it tells what bites in the area: " .. tostring(lines[1]))
local before = #F.Spots(1411)
hear(spot(B, listed, 2, "6303:2"), "PARTY", "Bob")
check(#F.Spots(1411) == before and find(listed).listed and find(listed).people == 1 and find(listed).seen == 2, "told of one in the list: still one spot")
db().spots = false
K:RedrawFishing()
W.update(0.3)
check(not sign(far) and not sign(key), "switched off")
db().spots = true

-- ---- the guide and the settings --------------------------------------------------------------------------------------------
f.skill = { 130, 150, 25 }
K:ToggleFishGuide()
check(F.guide.based.text:find("From guild and group: 10.", 1, true), "the guide counts them apart: " .. F.guide.based.text)
local people, spots = K:FishOthers()
check(people == 2 and spots == 3, "how many told something")
db().share = false
K:RedrawFishing()
local said = #f.said
catch(0.2, 0.2, 6303)
hear(spot(A, key, 6, "6303:5"))
ticks(4)
check(#f.said == said and count(others[A].maps[1411]) == 1, "off again: not a word, neither way")
local O = H.loadModule("KaelUI_Options", {})
O.Show("fishing")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
