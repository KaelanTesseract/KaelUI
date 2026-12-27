-- Moving: saved per profile, reset, nudged, snapped, and over when combat starts.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
local W, check = G.W, G.check
local cursor = { 0, 0 }
function GetCursorPosition() return cursor[1], cursor[2] end
local K = G.load()
G.start(nil)
local function at(f, x, y) return f.point and f.point[4] == x and f.point[5] == y end

local a = W.CreateFrame("Frame", nil, UIParent, "SecureUnitButtonTemplate")
a:SetSize(100, 20)
K:RegisterMover(a, "a", "Part A", { "CENTER", "CENTER", 10, 20 })
check(at(a, 10, 20), "starts at its default")
K:NudgePosition("a", 1, 0)
check(at(a, 11, 20) and KaelUIDB.profiles.Standard.Mover.a[3] == 11, "a step of 1, saved in the profile")
K:SetProfile("Other")
check(at(a, 10, 20), "another profile: its own position")
K:SetProfile("Standard")
check(at(a, 11, 20), "and back")
K:ResetPosition("a")
check(at(a, 10, 20) and rawget(K:GetDB("Mover"), "a") == nil, "reset forgets the position")
K:GetDB("Mover").a = { "CENTER", 5 }
K:RefreshStyle()
check(at(a, 10, 20), "a damaged position is ignored")
K:ResetPosition("a")

check(K.SnapShift({ 0, 50 }, { 54 }) == 4 and K.SnapShift({ 0 }, { 6 }) == 6, "snaps within 6")
check(K.SnapShift({ 0 }, { 7 }) == 0 and K.SnapShift({ 0 }, { 5, -2 }) == -2, "not beyond, and to the nearest")

local big = W.CreateFrame("Frame", nil, UIParent)
K:RegisterMover(big, "big", "Big", { "CENTER", "CENTER", 100, 0 }, function() return 2 end)
check(at(big, 50, 0) and math.abs(big.scale - 2 * 768 / 1080) < 0.001, "a bigger part stands at the same place")

SlashCmdList.KAELUI("move")
local handle = W.findByText("Part A").parent
check(K:IsMoving() and handle:IsVisible(), "/kui move shows the handles")
handle.scripts.OnDragStart(handle)
cursor = { 768 / 1080 * 200, 0 }
W.update()
check(math.abs(a.point[4] - 210) < 0.001, "dragging follows the cursor")
handle.scripts.OnDragStop(handle)
cursor = { 0, 0 }
W.update()
check(math.abs(a.point[4] - 210) < 0.001, "and stops with the button")
local keys = handle.parent
keys.scripts.OnKeyDown(keys, "UP")
check(a.point[5] == 21, "an arrow key moves the chosen part")
handle.scripts.OnDragStart(handle)
G.enterCombat()
check(not K:IsMoving() and not handle:IsVisible() and not handle.scripts.OnUpdate, "combat ends it, mid-drag too")
check(math.abs(rawget(K:GetDB("Mover"), "a")[3] - 210) < 0.001, "the position stays saved")
SlashCmdList.KAELUI("move")
check(not K:IsMoving() and G.said("combat"), "and it can't start in combat")
G.leaveCombat()
SlashCmdList.KAELUI("move")
handle.scripts.OnClick(handle, "RightButton")
check(at(a, 10, 20), "right-click resets")
SlashCmdList.KAELUI("move")
local before = #W.frames
K:RegisterMover(a, "a", "A", { "CENTER", "CENTER", 10, 20 })
SlashCmdList.KAELUI("move")
check(#W.frames == before, "registered again: no second handle")
G.finish()
