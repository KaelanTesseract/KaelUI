local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
G.crewed()
for i = 1, 5 do G.crew[i] = { name = "P" .. i, class = "PRIEST" } end
function UnitGroupRolesAssigned(unit) return ({ player = "HEALER", party1 = "TANK", party2 = "DAMAGER", party3 = "DAMAGER", party4 = "DAMAGER" })[unit] or "NONE" end
function GetRaidTargetIndex() return G.marked end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
local panel, small, game = M.party, M.partySmall, CompactRaidFrameManager
local marks = game.displayFrame.raidMarkers
local function settle() for _ = 1, 3 do G.tick() end end
local function on(button) local _, face = button:GetPoint() return face end
settle()
check("alone there is nothing", not panel:IsShown() and not small:IsShown())
G.grouped(true) settle()
check("in a group a small tab with the number", small:IsShown() and not panel:IsShown() and small.count:GetText() == "5/5")
check("the game's panel is unseen and lets the mouse through", game.alpha == 0)
game.toggleButtonForward:Click() settle()
check("the game's button opens ours", panel:IsShown() and not small:IsShown() and panel.name:GetText() == "Party")
check("who is what", panel.roles.tank.count:GetText() == 1 and panel.roles.damage.count:GetText() == 3)
check("marks keep their colours without a target", marks.raidMarker1.markerTexture.desaturated == false and panel.marks[1]:IsShown() and panel.marks[1].icon.atlas == "GM-raidMarker1")
check("and it says what is missing", panel.hint:IsShown() and not panel.reset:IsShown())
check("the game's mark lies over ours", on(marks.raidMarker1) == panel.marks[1])
check("not the leader: only what one may", not on(game.displayFrame.readyCheckButton):IsShown() and on(game.displayFrame.editMode):IsShown())
G.markable, G.marked = true, 8
CompactRaidFrameManager_UpdateRaidIcons() settle()
check("the target's mark stands out", panel.marks[1].on and not panel.marks[2].on and panel.off:IsShown() and panel.reset:IsShown() and not panel.hint:IsShown())
G.lead = true
CompactRaidFrameManager_UpdateShown() settle()
local face = on(game.displayFrame.readyCheckButton)
check("the leader has more, laid over again after the game moved it", face ~= game.displayFrame and face:IsShown() and face.label:GetText() == "Ready Check")
game.displayFrame.readyCheckButton:Click()
check("the game does it", G.calls[#G.calls] == "readyCheckButton")
check("leaving", on(CompactRaidFrameManagerLeavePartyButton):IsShown() and not on(CompactRaidFrameManagerLeaveInstanceGroupButton):IsEnabled())
G.floor[4] = true
marks.raidMarkerGroundTab:Click() settle()
check("marks on the ground", panel.floor.on and not panel.unit.on and panel.marks[2].on and not panel.marks[1].on and not panel.off:IsShown())
G.heads = "4/5"
CompactRaidFrameManager_UpdateHeaderInfo()
check("somebody died", panel.count:GetText() == "4/5")
G.inRaid = true
G.lead = false
CompactRaidFrameManager_UpdateShown() settle()
check("a raid without a say: no marks", panel.name:GetText() == "Raid" and not panel.marks[1]:IsShown() and not panel.unit:IsShown())
game.toggleButtonBack:Click() settle()
check("closed again", small:IsShown() and not panel:IsShown())
K:GetDB("Windows").party = "game"
K:RedrawWindows() settle()
check("the game's if one wants it, its buttons back", game.alpha == 1 and not small:IsShown() and on(game.displayFrame.editMode) == game.displayFrame)
G.markable = false
marks.activeTab = marks.raidMarkerUnitTab
CompactRaidFrameManager_UpdateRaidIcons()
check("its marks keep their colours too", marks.raidMarker3.markerTexture.desaturated == false)
K:GetDB("Windows").party = "haze"
K:RedrawWindows() settle()
G.grouped(false) settle()
check("left the group: nothing", not small:IsShown() and not panel:IsShown())
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
