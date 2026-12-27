-- Being away: five views, what begins and ends them, what the day has brought.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q = {}
H.loadModule("KaelUI_QoL", Q)
local afk = false
function UnitIsAFK() return afk end
G.start({ version = 1 })
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
MovieFrame:Hide() -- (as in the game, until there is a film)
local db = K:GetDB("Away")
check(#G.errors == 0 and db.on and db.look == "fire", "it starts: " .. tostring(G.errors[1]))
local function run(seconds) for _ = 1, seconds * 10 do G.now = G.now + 0.1 W.update(0.1) end end
local function alpha() return UIParent.alpha or 1 end
local function shown() return Q.awayStage ~= nil and Q.awayStage:IsShown() end
local function flag(on) afk = on W.fireEvent("PLAYER_FLAGS_CHANGED", "player") end

-- ---- each view ----
local count = 0
for key in pairs(Q.AWAY) do
	count = count + 1
	db.look = key
	flag(true)
	check(shown(), key .. " begins with being away")
	run(4)
	check(alpha() < 0.02 and not Minimap:IsShown() and #G.errors == 0, key .. ": the interface is gone: " .. tostring(G.errors[1]))
	run(1900)
	flag(false)
	run(1)
	check(not shown() and alpha() == 1 and Minimap:IsShown() and #G.errors == 0, key .. " ends with it: " .. tostring(G.errors[1]))
end
check(count == 5, "five views")
check(G.pose == 97, "the character sits by the fire")
check((G.turning or 0) == 0, "the camera stands still again")

-- ---- what ends it ----
db.look = "film"
G.mouse = { 10, 10 }
flag(true) run(3)
check(G.turning == 1, "the camera turns in the film")
G.mouse = { 60, 10 }
run(1)
check(not shown() and alpha() == 1 and G.turning == 0, "the mouse ends it")
W.fireEvent("PLAYER_FLAGS_CHANGED", "player") run(1)
check(not shown(), "it does not come back while still away")
flag(false)
db.mouse = false
flag(true) run(3)
G.mouse = { 90, 10 }
run(1)
check(shown(), "not the mouse, if so chosen")
Q.awayStage:GetScript("OnKeyDown")(Q.awayStage, "PRINTSCREEN") run(1)
check(shown(), "nor a picture taken")
Q.awayStage:GetScript("OnKeyDown")(Q.awayStage, "W") run(1)
check(not shown(), "but a key")
for _, event in ipairs({ "READY_CHECK", "PARTY_INVITE_REQUEST", "PLAYER_CAMPING", "CONFIRM_SUMMON" }) do
	flag(false) flag(true) run(3)
	W.fireEvent(event, "Berta") run(1)
	check(not shown() and alpha() == 1, event .. " ends it")
end
flag(false) flag(true) run(3)
W.fireEvent("PLAYER_REGEN_DISABLED")
check(not shown() and alpha() == 1, "a fight ends it at once")
flag(false)
db.on = false
flag(true) run(1)
check(not shown(), "switched off: nothing")
flag(false)
db.on = true
afk = H.secret(true)
W.fireEvent("PLAYER_FLAGS_CHANGED", "player") run(1)
check(not shown() and #G.errors == 0, "nothing where the game keeps it to itself")
afk = false
flag(true) W.fireEvent("PLAYER_FLAGS_CHANGED", "party1") run(1)
check(shown(), "others' flags do not matter")

-- ---- whispers, and secret ones ----
local told
local words = Q.AWAY.film.Words
Q.AWAY.film.Words = function(f, own) told = own return words(f, own) end
W.fireEvent("CHAT_MSG_WHISPER", "Hello", "Berta") run(1.2)
check(told.whispers == 1 and told.last[1] == "Berta" and told.last[2] == "Hello", "a whisper is shown")
W.fireEvent("CHAT_MSG_WHISPER", H.secret("Hello"), H.secret("Berta")) run(1.2)
check(told.whispers == 2 and told.last == nil and #G.errors == 0, "a secret one only counts")
flag(false) run(1) flag(true) run(1)
check(told.whispers == 0, "and they begin anew")
flag(false) run(1)

-- ---- something goes wrong ----
Q.AWAY.film.Draw = function() error("broken") end
flag(true) run(1)
check(not shown() and alpha() == 1 and #G.errors > 0, "a mistake gives the interface back")
G.errors = {}

-- ---- the day ----
db.failed = nil
W.fireEvent("ENCOUNTER_END", 5, "Balnazzar", 1, 5, 1)
W.fireEvent("ENCOUNTER_END", 5, "Balnazzar", 1, 5, 0)
W.fireEvent("ENCOUNTER_END", 6, H.secret("Baron"), 1, 5, 1)
W.fireEvent("PLAYER_LEVEL_UP", 60)
W.fireEvent("CHAT_MSG_SYSTEM", "You are now Honored with Argent Dawn.")
W.fireEvent("CHAT_MSG_SYSTEM", H.secret("x"))
W.fireEvent("CHAT_MSG_LOOT", H.secret("x"))
C_Item.GetItemQualityByID = function() return 4 end
C_Item.GetItemQualityColor = function() return 0.64, 0.21, 0.93 end
W.fireEvent("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format("|Hitem:1|h[Hammer]|h"))
for i = #G.errors, 1, -1 do if G.errors[i]:find("lib/bags.lua", 1, true) then table.remove(G.errors, i) end end -- (the loot list asks for a piece unknown here)
local day = Q.Day()
check(day.list[5] and day.list[5].text == "Hammer" and day.list[5].kind == "item4", "a good piece")
check(day.bosses == 2 and #day.list == 5, "a won fight, a level, a standing: " .. day.bosses .. " " .. #day.list)
check(day.list[4].text == "Argent Dawn", "with whom")
for i = 1, 100 do W.fireEvent("ENCOUNTER_END", i, "Boss " .. i, 1, 5, 1) end
local rows = Q.DayRows()
check(#day.list <= 60 and #rows == 5 and rows[1].kind == "login", "never more than fits")
for i = 3, #rows do check(rows[i].at >= rows[i - 1].at, "in their order") end
W.fireEvent("PLAYER_ENTERING_WORLD", false, true)
check(Q.Day() == day, "a reload keeps the day")
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
check(#Q.Day().list == 1, "a login begins a new one")

-- ---- the preview ----
db.look = "day"
K:ShowAway() run(3)
check(shown(), "the preview, without being away")
Q.awayStage:GetScript("OnMouseDown")(Q.awayStage) run(1)
check(not shown() and #G.errors == 0, "a click ends it: " .. tostring(G.errors[1]))
G.finish()
