-- A flight over the whole screen: ten views, the interface fades out and always comes back.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q = {}
H.loadModule("KaelUI_QoL", Q)
G.start({ version = 1 })
local db = K:GetDB("QoL")
check(#G.errors == 0 and not db.flights and db.view == "line", "it starts, switched off")
local function run(seconds) for _ = 1, seconds * 10 do G.now = G.now + 0.1 W.update(0.1) end end
local function alpha() return UIParent.alpha or 1 end
local function near(a, b) return math.abs(a - b) < 0.02 end
local function land() G.taxi = false G.tick() run(2) end

-- ---- each view, from the start to the landing ---------------------------------------------------------------------------
for key in pairs(Q.VIEWS) do
	db.view = key
	K:ShowFlight()
	check(Q.stage:IsShown(), key .. " begins")
	run(5)
	check(near(alpha(), 0) and not Minimap:IsShown(), key .. ": the interface is gone")
	run(12)
	check(not Q.stage:IsShown() and alpha() == 1 and Minimap:IsShown() and #G.errors == 0, key .. " ends by itself: " .. tostring(G.errors[1]))
end
local count = 0
for _ in pairs(Q.VIEWS) do count = count + 1 end
check(count == 10, "ten views")
K:ShowFlight()
run(2)
W.fireEvent("GLOBAL_MOUSE_DOWN", "LeftButton")
run(1.6)
check(not Q.stage:IsShown() and alpha() == 1, "a click ends the preview")

-- ---- a real flight, never flown before ----------------------------------------------------------------------------------
db.view = "line"
TakeTaxiNode(2)
G.taxi = true
G.tick() G.tick()
check(not (Q.stage and Q.stage:IsShown()), "switched off: nothing")
land()
K:GetShared("Flights")["Alpha > Beta"] = nil
db.flights = true
local told
local draw = Q.VIEWS.line.Draw
Q.VIEWS.line.Draw = function(f, own) told = own return draw(f, own) end
local spot = { 0.4, 0.2 }
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return unpack(spot) end } end
TakeTaxiNode(2)
G.taxi = true
G.tick() G.tick()
run(6)
check(#told.stops == 3 and told.stops[2].name == "Gamma" and told.to == "Beta", "by way of Gamma")
check(near(told.p, 0.3), "without a known time the place says how far: " .. told.p)
check(told.time:find("%d:%d%d"), "the time so far")
check(near(alpha(), 0), "the interface is gone")

-- ---- it comes back when wanted -------------------------------------------------------------------------------------------
G.mouse = { 30, 5 }
W.fireEvent("CHAT_MSG_WHISPER", "Hello", "Berta")
run(2)
check(near(alpha(), 0) and near(Q.stage.alpha, 1), "neither the mouse nor a whisper ends it")
W.fireEvent("READY_CHECK", "Berta", 30)
run(1)
check(near(alpha(), 1), "a question that needs an answer does")
run(12)
db.back = "whispers"
G.mouse = { 50, 5 }
run(1)
check(near(alpha(), 0), "whispers too: still not the mouse")
db.back = "mouse"
G.mouse = { 90, 5 }
run(0.6)
check(near(alpha(), 1) and near(Q.stage.alpha, 0) and Q.flight:IsShown(), "the mouse moved: the interface, with the small bar")
run(6)
check(near(alpha(), 0) and near(Q.stage.alpha, 1), "gone again")
W.fireEvent("CHAT_MSG_WHISPER", "Hello", "Berta")
run(5)
check(near(alpha(), 1), "a whisper stays readable")
run(9)
check(near(alpha(), 0), "for a while")
G.panel = "left"
run(20)
check(near(alpha(), 1), "as long as a window is open")
G.panel = nil
G.typing = {}
run(8)
check(near(alpha(), 1), "or while typing")
G.typing = nil
run(5)
check(near(alpha(), 0), "then no longer")
G.combat = true
W.fireEvent("PLAYER_REGEN_DISABLED")
run(1)
check(near(alpha(), 1), "never hidden in a fight")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
run(6)
check(Minimap:IsShown() == false, "after it as before")

-- ---- landing, loading screens, mistakes ------------------------------------------------------------------------------------
land()
check(alpha() == 1 and Minimap:IsShown() and not Q.stage:IsShown(), "landed: all is back")
TakeTaxiNode(3)
G.taxi = true
G.tick() G.tick()
run(3)
G.taxi = false
W.fireEvent("PLAYER_ENTERING_WORLD", false, false)
check(alpha() == 1 and not Q.stage:IsShown(), "a loading screen: at once")
G.tick()
G.noMap = true
TakeTaxiNode(2)
G.taxi = true
G.tick() G.tick()
run(3)
check(#told.stops == 2 and #G.errors == 0, "without a map, from and to only")
db.view = "map"
K:RedrawFlight()
check(alpha() == 1, "another view chosen on the way")
G.tick()
run(3)
check(near(alpha(), 0) and #G.errors == 0, "goes on with it")
db.flights = false
G.tick()
check(alpha() == 1 and not Q.stage:IsShown(), "switched off on the way")
db.flights = true
Q.VIEWS.map.Draw = function() error("broken") end
G.tick()
run(1)
check(alpha() == 1 and not Q.stage:IsShown() and #G.errors == 1, "a broken view never keeps the interface away")
G.tick()
run(1)
check(#G.errors == 1, "and is not tried again on this flight")
G.errors = {}
G.finish()
