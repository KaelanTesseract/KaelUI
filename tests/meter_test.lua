-- Damage, healing and threat in one window with the menu.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "meter.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Meter", M)
G.class = "SHAMAN"
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local panel, db = M.panel, K:GetDB("Meter")
local function near(a, b) return math.abs(a - b) < 0.01 end
local function text(font) return font.text or font.format:format(unpack((function() local t = {} for i, v in ipairs(font.args) do t[i] = H.reveal(v) end return t end)())) end
local function names(list) local t = {} for _, r in ipairs(list.rows) do if r:IsShown() then t[#t + 1] = H.reveal(r.name.text) end end return table.concat(t, " ") end
local function draw(event) W.fireEvent(event or "GROUP_ROSTER_UPDATE"); M.watch.scripts.OnUpdate(M.watch, 0.3) end

-- Beside each other
check(names(panel.fight) == "Brakka Kael Lunis Torvin Mirea" and panel.fight.rows[1].value.text == "48.2K", "damage, five rows at most")
check(names(panel.threat) == "Brakka Kael Lunis Torvin Mirea" and text(panel.threat.rows[2].value) == "84 %", "threat beside it, highest first")
check(near(panel.threat.rows[2].value.textColor[1], (K.Style.Color("warn"))), "close to pulling: a warning")
check(near(panel.fight.rows[2].bar.barColor[3], 0.87 + 0.13 * 0.18) and panel.fight.rows[2].bar.value == 41700 and panel.fight.rows[2].bar.high == 48200, "a line in the class's colour")
check(panel.time.text.text == "1:19" and not panel.heads[3]:IsShown(), "the fight's time")
check(panel.width == 392 and panel.point[2] == MainMenuBarBackpackButton and panel.strata == "BACKGROUND", "around the menu and under it")
panel.fight.scripts.OnMouseWheel(panel.fight, -1)
check(names(panel.fight) == "Kael Lunis Torvin Mirea Sechs", "the wheel goes on to the sixth")
panel.fight.scripts.OnMouseWheel(panel.fight, -1)
check(panel.fight.offset == 1, "and no further")
panel.fight.scripts.OnMouseWheel(panel.fight, 1)
local row = panel.fight.rows[1]
row.scripts.OnEnter(row)
check(G.tip[1] == "Brakka" and #G.tip == 4 and G.tip[4][2] == "29 %", "the tooltip has the share")
panel.heads[2]:Click()
check(names(panel.fight) == "Mirea" and G.asked[2] == 2, "a click shows healing")
panel.heads[1]:Click()
panel.time:Click()
check(db.overall and G.asked[1] == 0 and panel.time.text.text == "All fights", "all fights together")
panel.time:Click()

-- In a fight the numbers are secret.
G.enterCombat()
G.boss = true
G.threat.party1[2], G.threat.party4[2] = 90, 100
draw()
check(#G.errors == 0, "secret numbers: no error " .. tostring(G.errors[1]))
check(names(panel.fight) == "Brakka Kael Lunis Torvin Mirea" and H.isSecret(panel.fight.rows[1].bar.value), "shown all the same")
check(names(panel.threat) == "Kael Brakka Lunis Torvin Mirea" and text(panel.threat.rows[1].value) == "84 %", "threat in the group's order")
row.scripts.OnEnter(row)
check(#G.tip == 3, "no share yet")
G.seconds = 85
M.watch.scripts.OnUpdate(M.watch, 0.3)
check(panel.time.text.text == "1:19", "nothing new: nothing drawn")
M.watch.scripts.OnUpdate(M.watch, 0.8)
check(panel.time.text.text == "1:25", "but the time runs on")
G.boss = false
G.leaveCombat()
draw()

-- Whom it is about
G.threat.player = { true, 100 }
draw()
check(near(panel.threat.rows[1].value.textColor[1], (K.Style.Color("bad"))) or near(panel.threat.rows[2].value.textColor[1], (K.Style.Color("bad"))), "the enemy on us: red")
G.role = "TANK"
draw()
for _, r in ipairs(panel.threat.rows) do if r.entry.me then check(near(r.value.textColor[2], (select(2, K.Style.Color("ink")))), "not for a tank") end end
G.enemy = "targettarget"
draw("PLAYER_TARGET_CHANGED")
check(names(panel.threat):find("Kael"), "a friend as target: its enemy counts")
G.enemy = "nobody"
draw()
check(names(panel.threat) == "" and panel.threat.empty:IsShown(), "no enemy: it says so")
G.enemy, G.role = "target", "DAMAGER"

-- The other looks
db.view = "tabs"
K:RedrawMeter()
check(panel.width == 300 and panel.heads[3]:IsShown() and not panel.threat:IsShown(), "one list with tabs")
panel.heads[3]:Click()
check(panel.threat:IsShown() and not panel.fight:IsShown() and not panel.time:IsShown() and panel.threat.point[4] == 10, "threat instead of damage")
db.view = "full"
G.threat.player = { false, 84 }
K:RedrawMeter()
check(panel.fight:IsShown() and not panel.threat:IsShown() and panel.haze:IsShown(), "full bars, damage again")
db.ground = "card"
K:RedrawMeter()
check(panel.card:IsShown() and not panel.haze:IsShown(), "on a card")
db.ground = "none"
K:RedrawMeter()
check(not panel.card:IsShown() and not panel.haze:IsShown(), "or on nothing")
check(panel.fight.rows[1].bar.height == 22 and panel.own.bar.value == 84 and text(panel.own.value) == "84 %", "and our own threat")
G.enemy = "nobody"
K:RedrawMeter()
check(panel.own.bar.value == 0 and panel.own.value.text == "-", "none without an enemy")
G.menu = 330
K:RedrawMeter()
check(near(panel.width, 350), "a longer menu makes it wider")
G.menu = 1500
K:RedrawMeter()
check(panel.width == 300, "one moved elsewhere doesn't")
G.menu = nil

-- When
local tall = panel.height
db.show = "combat"
K:RedrawMeter()
check(not panel.meter:IsShown() and panel.height == 54 and tall > 150, "only in a fight: else just the menu's line")
G.enterCombat()
draw()
check(panel.meter:IsShown(), "there it is")
G.leaveCombat()
db.show, G.group = "group", false
draw()
check(not panel.meter:IsShown(), "only in a group")
db.show = "always"
panel.time:Click("RightButton")
check(panel.fight.empty:IsShown() and not db.overall, "a right click starts over")
db.rows, db.view = 5, "side"
check(K:MeterHeight() == 13 + 20 + 34 + 8 + 26 + 125, "the quest list knows its height")
K:RefreshStyle()
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
