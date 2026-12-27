local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local window, L = M.trainer, K.L
local function names() local t = {} for _, row in ipairs(window.rows) do if row:IsShown() then t[#t + 1] = (row.name:GetText():gsub(" ?|c.*", "")) end end return table.concat(t, ",") end
local function row(name) for _, own in ipairs(window.rows) do if own:IsShown() and own.name:GetText():find(name, 1, true) == 1 then return own end end end
local function calls() local n = 0 for _, own in ipairs(G.calls) do if own:find("^learn") then n = n + 1 end end return n end
local function last() return G.calls[#G.calls] end
local function settle() for _ = 1, 12 do G.tick() end end
function UnitLevel() return 40 end
function GetProfessions() return 1, G.second end

G.money = 5000
G.lessons = { { "Chain Heal", "available", 2000, 40, "Restoration", "Rank 1" }, { "Purge", "unavailable", 9000, 52, "Enhancement", nil, nil, abilities = { { "Purge I", true }, { "Shock", false } } },
	{ "Water Shield", "available", 1000, 38, "Restoration" }, { "Lightning Bolt", "used", 10, 1, "Elemental" }, { "Mining", "available", 10, 5, "Crafts", nil, true }, { "Earth Shock", "available", 2500, 40, "Elemental" } }
G.openTrainer()
check("opens with the trainer, whose own window is unseen", window:IsShown() and ClassTrainerFrame.alpha == 0)
check("what can be learned first, then the rest by kind", names() == table.concat({ L["You can learn this now"], "Chain Heal", "Water Shield", "Mining", "Earth Shock", "Enhancement", "Purge" }, ","), names())
check("what is missing is named", row("Purge").needs:GetText():find("52", 1, true) and row("Purge").needs:GetText():find("Shock", 1, true), row("Purge").needs:GetText())
check("dear ones don't count into all", window.all.label.text:find("2", 1, true) and window.all.label.text:find("3", 1, true), window.all.label.text)
row("Purge"):Click()
window.learn:Click()
check("what can't be learned isn't", calls() == 0)
row("Mining"):Click()
window.learn:Click()
check("a new profession asks first", calls() == 0 and window.learn.label.text == L["Really? You can only have two"], window.learn.label.text)
window.learn:Click()
check("then it is learned", last() == "learn Mining", last())
settle()
G.money = 3100
row("Chain Heal"):Click()
window.all:Click()
settle()
check("all at once, the cheapest first, as far as the gold goes", calls() == 3 and last() == "learn Chain Heal" and G.money == 100, tostring(last()) .. " " .. G.money)
check("only the dear one is left", names() == table.concat({ L["You can learn this now"], "Earth Shock", "Enhancement", "Purge" }, ","), names())
G.money = 9000
W.fireEvent("PLAYER_MONEY")
settle()
check("later gold isn't spent by itself", calls() == 3)
G.lessons[7], G.lessons[8] = { "Totem", "available", 100, 1, "Elemental" }, { "Herbs", "available", 10, 5, "Crafts", nil, true }
G.refuse, G.second = true, 2
W.fireEvent("TRAINER_UPDATE")
settle()
window.all:Click()
settle()
for _ = 1, 5 do W.fireEvent("TRAINER_UPDATE") settle() end
check("a refused one isn't asked for again and again", calls() == 5, calls())
row("Herbs"):Click()
window.learn:Click()
window.learn:Click()
check("no third profession", calls() == 5 and row("Herbs").needs:GetText():find(L["You already have two professions."], 1, true))
window.chips[3]:Click()
settle()
check("the known ones by choice", row("Lightning Bolt") ~= nil and row("Lightning Bolt").price:GetText() == L["known"])
row("Totem"):GetScript("OnEnter")(row("Totem"))
check("its tooltip", G.tip[1]:find("^lesson"))
G.refuse = false
row("Totem"):GetScript("OnDoubleClick")(row("Totem"))
check("a double click learns", last() == "learn Totem")
settle()
G.trainerType, G.lessons = 3, { { "Claw", "available", 4, 10, "", "Rank 2" }, { "Bite", "available", 8, 10, "" } }
W.fireEvent("TRAINER_UPDATE")
settle()
check("a pet pays with its points", not window.all:IsShown() and row("Claw").price:GetText() == L["%d points"]:format(4) and window.gold:GetText() == L["%d training points"]:format(6), window.gold:GetText())
row("Bite"):Click()
window.learn:Click()
check("and only as far as they go", last() == "learn Totem")
G.combat = true
window.cross:Click()
check("in a fight only ours closes", not window:IsShown() and ClassTrainerFrame:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("the game's follows after it", not ClassTrainerFrame:IsShown())
G.openTrainer()
window.game:Click()
check("the game's own window", not window:IsShown() and ClassTrainerFrame.alpha == 1)
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
