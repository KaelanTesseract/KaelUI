local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
G.crewed()
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local window, L = M.ready, K.L
local function counts() local t = {} for i, part in ipairs(window.parts) do if part.number:IsShown() then t[#t + 1] = part.number:GetText() end end return table.concat(t, " ") end
local function names() local t = {} for _, text in ipairs(window.names) do if text:IsShown() then t[#t + 1] = text:GetText() end end return table.concat(t, ",") end
local function crew(...) G.crew = {} for i, state in ipairs({ ... }) do G.crew[i] = { name = "P" .. i, class = "PRIEST", state = state } end end
local function answer(unit, i, yes) G.crew[i].state = yes and "ready" or "notready" W.fireEvent("READY_CHECK_CONFIRM", unit, yes) end

crew("waiting", "ready", "waiting", "waiting")
ShowReadyCheck("P2", 30)
check("ours opens, the game's is unseen", window:IsShown() and ReadyCheckFrame.alpha == 0)
check("who asks", window.about.format == READY_CHECK_MESSAGE and window.about.args[1] == "P2")
check("one ready, none not, three open", counts() == "1 0 3", counts())
check("all by name", names() == "P1,P2,P3,P4", names())
check("one must answer: buttons, no cross", window.yes:IsShown() and window.no:IsShown() and not window.cross:IsShown())
check("the game's buttons lie over ours", ReadyCheckFrameYesButton.allPoints == window.yes or ReadyCheckFrameYesButton.point and ReadyCheckFrameYesButton.point[1] ~= "BOTTOM")
G.crew[1].state = "ready"
ReadyCheckFrameYesButton:Click()
check("the game's own button answers", G.calls[#G.calls] == "ready Yes")
check("the window stays, without buttons", window:IsShown() and not window.yes:IsShown() and window.cross:IsShown())
W.fireEvent("READY_CHECK_CONFIRM", "player", true)
answer("party2", 3, false)
check("counted as they answer", counts() == "2 1 1", counts())
for _, one in ipairs(G.crew) do one.state = nil end -- (the game forgets them)
W.fireEvent("READY_CHECK_FINISHED", false)
check("who never answered", counts() == "2 1 1" and window.parts[3].number:IsShown() and window.about:GetText() == L["Not everyone is ready."], counts())
G.time = G.time + 11
window:GetScript("OnUpdate")(window)
check("goes away by itself", not window:IsShown())

crew("ready", "ready")
ShowReadyCheck("P1", 30, true)
check("one's own question: nothing to answer", window:IsShown() and not window.yes:IsShown())
W.fireEvent("READY_CHECK_FINISHED", true)
check("all ready", window:IsShown() and window.about:GetText() == L["Everyone is ready."])
window.cross:Click()
check("closed", not window:IsShown())

G.inRaid = true
local many = {}
for i = 1, 40 do many[i] = i == 7 and "notready" or "waiting" end
crew(unpack(many))
ShowReadyCheck("P1", 30)
check("a whole raid", counts() == "0 1 39" and window.names[40]:IsShown(), counts())
K:GetDB("Windows").ready = "short"
K:RedrawWindows()
check("only who isn't ready", names() == "P7", names())
W.fireEvent("READY_CHECK_FINISHED", true)
check("called off: gone", not window:IsShown())
ShowReadyCheck("P1", 30)
W.fireEvent("GROUP_LEFT")
check("left the group: gone", not window:IsShown())
K:GetDB("Windows").ready = "game"
K:RedrawWindows()
ShowReadyCheck("P1", 30)
check("the game's if one wants it", not window:IsShown() and ReadyCheckFrame.alpha == 1 and ReadyCheckFrameYesButton:GetWidth() == 119)
K:GetDB("Windows").ready = "card"
K:RedrawWindows()
K:ShowReadyExample()
check("an example to look at alone", window:IsShown() and counts() == "6 1 3", counts())
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
