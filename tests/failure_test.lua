-- One part of the unit frames failing: the rest works, and the error is reported.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
local H, check = G.H, G.check
G.load()
local UF = H.loadModule("KaelUI_UnitFrames", {})
local create = CreateFrame
function CreateFrame(kind, ...)
	if kind == "AuraContainer" then error("no containers today") end
	return create(kind, ...)
end
G.start(nil)
G.tick()
check(#G.errors == 1 and G.errors[1]:find("no containers", 1, true), "the error is reported, once")
check(H.reveal(UF.frames.player.health.value) == 100 and UF.castBars.target ~= nil, "displays and cast bars work without the effects")
check(not PlayerFrame:IsVisible(), "and Blizzard's are away")
G.target({ health = 5, max = 10, name = "A", reaction = 2 })
KaelUI:RefreshStyle()
G.tick()
check(H.reveal(UF.frames.target.health.value) == 5 and #G.errors == 1, "and go on working")
G.finish()
