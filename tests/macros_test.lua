-- The macro window: nothing written gets lost, nothing is written into the wrong macro, nothing is changed in a fight.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "macros" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check("it starts", #G.errors == 0, G.errors[1])
function M.Book() return { { { icon = 50 }, { icon = 50 }, { icon = 51 } } } end
local window = M.macros
local function names() local n = {} for _, r in ipairs(window.rows) do if r:IsShown() then n[#n + 1] = r.name.text end end return table.concat(n, ",") end
local function write(text) window.body:SetFocus() window.body.text = text window.body.scripts.OnTextChanged(window.body, true) end
local function body(list, name) for _, m in ipairs(list) do if m[1] == name then return m[3] end end end

G.openMacros()
check("ours opens with the game's, which is unseen", window:IsShown() and MacroFrame.alpha == 0 and names() == "Heal,Mount", names())
check("the first is chosen", window.title:GetText() == "Heal" and window.body:GetText() == "/cast Heal")
write("/cast Heal 2")
window.rows[2]:Click()
check("choosing another keeps what was written", body(G.general, "Heal") == "/cast Heal 2" and body(G.general, "Mount") == "/use Wolf" and window.body:GetText() == "/use Wolf")
write("/use Bear")
G.tick()
check("so does waiting", body(G.general, "Mount") == "/use Bear" and window.body:GetText() == "/use Bear")
window.title:SetFocus()
window.title:SetText("Alpha")
window.title:ClearFocus()
check("a new name moves it, and it stays chosen", names() == "Alpha,Heal" and window.rows[1].on and not window.rows[2].on, names())
write("/use Cat")
window.body:ClearFocus()
check("and the text goes into the right one", body(G.general, "Alpha") == "/use Cat" and body(G.general, "Heal") == "/cast Heal 2")

-- New, delete, move
window.new:Click()
check("a new one, chosen", names() == "Alpha,Heal,New macro" and window.title:GetText() == "New macro" and window.title:HasFocus(), names())
window.drop:Click()
check("deleting asks first", #G.general == 3)
window.drop:Click()
check("then does it, and the next is chosen", names() == "Alpha,Heal" and window.title:GetText() == "Heal", names())
window.move:Click()
check("over to this character", names() == "Heal,Totem" and #G.general == 1 and body(G.special, "Heal") == "/cast Heal 2" and window.title:GetText() == "Heal", names())
window.move:Click()
check("and back", names() == "Alpha,Heal" and #G.special == 1, names())
G.special = { { "A", 1, "" }, { "B", 1, "" }, { "C", 1, "" } }
window.move:Click()
check("not where there is no room", #G.special == 3 and #G.general == 2)
window.mine:Click()
check("the list of this character", names() == "A,B,C" and window.title:GetText() == "A", names())
window.new:Click()
check("full is full", #G.special == 3)
window.all:Click()

-- Symbols
window.symbol:Click()
check("one's own spells first, each once, after the question mark", window.cells[1].icon_ == 134400 and window.cells[2].icon_ == 50 and window.cells[3].icon_ == 51 and not window.cells[4]:IsShown() and not window.paper:IsShown())
window.sources[2]:Click()
window.scripts.OnMouseWheel(window, -1)
check("the wheel goes on", window.cells[1].icon_ and window.cells[1].icon_ > 1001, window.cells[1].icon_)
local wanted = window.cells[5].icon_
window.cells[5]:Click()
check("taken", G.general[1][2] == wanted and window.paper:IsShown() and not window.cells[1]:IsShown() and body(G.general, "Alpha") == "/use Cat")

-- Shift-click
window.body:SetFocus()
window.body:SetText("")
window.body.cursor = 0
ChatFrameUtil.InsertLink("|cff71d5ff|Hspell:1|h[Riptide]|h|r")
check("a spell by shift-click", window.body:GetText() == "/cast Riptide\n", window.body:GetText())
window.body:ClearFocus()
check("is kept", body(G.general, "Alpha") == "/cast Riptide\n")
ChatFrameUtil.InsertLink("[Other]")
check("only while writing", window.body:GetText() == "/cast Riptide\n")
window.rows[2].scripts.OnDragStart(window.rows[2])
check("dragging takes it up", G.picked == 2)

-- A fight
write("/cast X")
G.combat = true
window.rows[2]:Click()
check("in a fight nothing is lost and nothing changed", window.body:GetText() == "/cast X" and body(G.general, "Alpha") == "/cast Riptide\n" and #G.errors == 0, G.errors[1])
window.cross:Click()
check("closing hides ours alone", not window:IsShown() and MacroFrame:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("after it, it is kept", body(G.general, "Alpha") == "/cast X")
check("and the game's is closed", not MacroFrame:IsShown())

-- Looks
for _, look in ipairs({ "side", "haze", "card" }) do
	M.DB().macros = look
	G.openMacros()
	K:RedrawWindows()
	check("look " .. look, window:IsShown() and #G.errors == 0, G.errors[1])
end
write("/cast Y")
MacroFrame:Hide()
check("Escape keeps it as well", body(G.general, "Alpha") == "/cast Y" and not window:IsShown())
G.general = {}
G.openMacros()
check("none at all", window.none:IsShown() and not window.drop:IsShown() and #G.errors == 0, G.errors[1])
M.DB().macros = "game"
K:RedrawWindows()
check("or the game's own", not window:IsShown() and MacroFrame.alpha == 1)
G.finish()
