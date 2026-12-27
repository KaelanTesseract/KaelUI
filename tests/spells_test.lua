-- The spellbook and the talents in a window of our own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "spells" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Windows", M)
local later = PlayerSpellsFrame
PlayerSpellsFrame = nil -- (the game loads it with the first opening)
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
PlayerSpellsFrame = later
W.fireEvent("ADDON_LOADED", "Blizzard_PlayerSpells")
local db, window, caster = K:GetDB("Windows"), M.spells, M.caster
local function names() local n = {} for _, row in ipairs(window.rows) do if row:IsShown() then n[#n + 1] = row.spell.name .. (row.spell.rank ~= "" and " " .. row.spell.rank or "") end end return table.concat(n, ", ") end
local function said(text) for _, c in ipairs(G.calls) do if c == text then return true end end return false end

G.open("SpellBookFrame")
check(window:IsShown() and later.alpha == 0 and later:IsShown(), "ours opens with the game's, which stays unseen")
check(names() == "Angriff, Zähigkeit, Blitzschlag Rang 2, Welle der Heilung Rang 1, Knurren Rang 1", "the best rank of what is known: " .. names())
window.ranks:Click()
window.future:Click()
check(names():find("Blitzschlag Rang 1", 1, true) and names():find("Kettenblitz", 1, true) and db.ranks and db.future, "all ranks, and what is still to learn")
window.ranks:Click()
window.future:Click()
M.SpellPart("Elementar")
check(names() == "Blitzschlag Rang 2", "one part of the book")
M.SpellPart("all")
M.SearchSpells(" HEIL")
check(names() == "Welle der Heilung Rang 1", "searching")
M.SearchSpells("xyz")
check(names() == "" and window.nothing:IsShown(), "nothing found")
M.SearchSpells("")

-- Casting: one secure button, over the spell under the mouse.
local function row(name) for _, r in ipairs(window.rows) do if r:IsShown() and r.spell.name == name then return r end end end
local function rect(f, l, b, w, h) function f:GetLeft() return l end function f:GetBottom() return b end function f:GetRight() return l + w end function f:GetTop() return b + h end end
rect(window.pane, 0, 100, 900, 400)
for i, r in ipairs(window.rows) do rect(r, 10, 460 - i * 40, 200, 38) end
local bolt = row("Blitzschlag")
bolt.scripts.OnEnter(bolt)
check(caster:IsShown() and caster.attrs.type == "spell" and caster.attrs.spell == 529 and caster.attrs.useOnKeyDown == false, "ready to cast this rank")
check(GameTooltip.book == "Blitzschlag", "with the game's tooltip")
caster.scripts.OnDragStart(caster)
check(said("pick Blitzschlag"), "dragged to a bar")
caster.scripts.OnLeave(caster)
check(not caster:IsShown() and not bolt.hover, "and gone with the mouse")
local growl = row("Knurren")
growl.scripts.OnEnter(growl)
check(caster.attrs.spell == "Knurren" and caster.attrs.type2 == "macro" and caster.attrs.macrotext2 == "/petautocasttoggle Knurren", "the pet's: by name, right click: by itself")
M.LetGo()
local tough = row("Zähigkeit")
tough.scripts.OnEnter(tough)
check(not caster:IsShown(), "nothing to cast on what is passive")
tough.scripts.OnLeave(tough)
bolt.scripts.OnEnter(bolt)
W.fireEvent("PLAYER_REGEN_DISABLED")
check(not caster:IsShown(), "a fight begins: the secure button is out of the way")
G.enterCombat()
bolt.scripts.OnEnter(bolt)
check(not caster:IsShown() and (W.blockedMessages or 0) == 0, "and stays so")
bolt.scripts.OnLeave(bolt)
window.cross:Click()
check(not window:IsShown() and later:IsShown(), "closed in a fight: ours")
G.leaveCombat()
G.tick()
check(not later:IsShown() and #G.errors == 0, "the game's follows: " .. tostring(G.errors[1]))

-- Talents.
G.open("TalentsFrame")
local function node(id) for _, b in ipairs(M.nodes) do if b:IsShown() and b.node.ID == id then return b end end end
check(node(1) and node(6) and names() == "" and window.free.text == K.L["Points left: %d"]:format(2), "the trees instead of the spells")
local function x(id) return node(id).points[1][4] end
local function y(id) return node(id).points[1][5] end
check(math.abs((x(2) - x(1)) - 2 * (x(5) - x(4))) < 0.01 and y(3) < y(1) and y(1) == y(4), "each in its column and row")
check(M.trees[1].spent.text == 6 and node(1).count.text == "5/5" and node(3).count.text == "1/3", "points")
node(6):Click("LeftButton")
check(G.talents[6][5] == 1 and node(6).count.text == "1/5" and window.undo:IsShown() and not said("apply"), "a point laid out, not yet applied")
node(5):Click("LeftButton")
check(G.talents[5][5] == 0, "nothing on what is locked")
node(1):Click("RightButton")
check(G.talents[1][5] == 5, "what is applied cannot be taken back")
node(6):Click("RightButton")
check(G.talents[6][5] == 0 and not window.undo:IsShown(), "taken back")
node(6):Click("LeftButton")
window.undo:Click()
check(G.talents[6][5] == 0 and G.free == 2, "undone")
node(6):Click("LeftButton")
G.enterCombat()
M.DrawSpellWindow()
window.apply:Click()
check(not said("apply") and window.free.text == "Not in a fight", "not in a fight, and it says so")
G.leaveCombat()
M.DrawSpellWindow()
window.apply:Click()
check(said("apply") and not window.undo:IsShown(), "applied")
local tip = {}
GameTooltip.AddLine = function(_, text) tip[#tip + 1] = text end
node(5).scripts.OnEnter(node(5))
tip = table.concat(tip, "|")
check(tip:find("Talent 905", 1, true) and tip:find("5 more points", 1, true) and tip:find(K.L["Needs the talent before it."], 1, true), "what it does and what is missing: " .. tip)
node(5).scripts.OnLeave(node(5))
M.TalentGroup(2)
check(window.use:IsShown() and not window.apply:IsShown() and node(1).count.text == "0/5", "the second set, to look at")
window.use:Click()
check(said("use 2"), "and to change to")
M.TalentGroup(1)

-- Looks.
for _, look in ipairs({ "side", "tiles", "card" }) do
	db.spells = look
	K:RedrawWindows()
	for _, page in ipairs({ "spells", "talents" }) do M.SpellTab(page) end
	check(#G.errors == 0 and window:IsShown(), look .. ": " .. tostring(G.errors[1]))
end
db.spells = "side"
K:RedrawWindows()
check(node(1) and not node(6), "at the edge: the tree with the most points")
M.TalentTree(3)
check(node(6) and not node(1), "another")
db.spells = "tiles"
K:RedrawWindows()
node(1).scripts.OnEnter(node(1))
check(window.words:IsShown() and window.words.name.text == "Talent 901" and window.words.text.text:find("5 times", 1, true), "the words beside the pictures")
G.inspecting = true
K:RedrawWindows()
check(not window:IsShown() and later.alpha == 1, "another player's talents: the game's window")
G.inspecting = false
db.spells = "game"
K:RedrawWindows()
check(not window:IsShown() and later.alpha == 1, "the game's, if wished")
G.finish()
