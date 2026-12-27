-- The message at login.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local case = ...
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local W, check = G.W, G.check
local K = G.load()
G.addons({ { "KaelUI", true }, { "Solo", false }, { "Boss", true } })
local function saved(quiet)
	return { version = 1, addons = { quiet = quiet, chars = { ["Player-1-A"] = { name = "Kael Stone" } }, profiles = { Raid = { Solo = true, Boss = true } }, pending = { ["Kael Stone"] = "Raid" } } }
end
local function enter(login)
	W.frames[#W.frames + 1] = nil
	W.fireEvent("PLAYER_ENTERING_WORLD", login, not login)
end
G.combat = true
G.start(saved(false))
enter(true)
check(K.State.Assigned() == "Raid", "an imported assignment is taken up")
check(not K.loginMessage, "nothing during a fight")
G.leaveCombat()
local m = K.loginMessage
check(m and m.shown and m.title.args[1] == "Raid" and m.text.args[1] == 1 and m.text.args[2] == 0, "after it, one message with the numbers")
m.later:Click()
check(not m.shown and not G.enabled.Solo and not G.reloaded, "later: nothing changes")
enter(true)
check(not m.shown, "not again on entering another zone")
m:Show()
G.combat = true
m.apply:Click()
check(not G.enabled.Solo and not G.reloaded and G.said("Not in combat"), "refused in a fight")
G.combat = false
m.apply:Click()
check(G.enabled.Solo and G.reloaded == 1, "apply: switched, then reloaded")
check(#G.errors == 0, "no errors (" .. table.concat(G.errors, "; ") .. ")")

-- The cases without a message, each with a fresh addon.
for name, setup in pairs({
	["switched off"] = function() return saved(true), true end,
	["after a /reload"] = function() return saved(false), false end,
	["nothing differs"] = function() G.enabled.Solo = true; return saved(false), true end,
	["no profile"] = function() return { version = 1, addons = {} }, true end,
}) do
	G.enabled.Solo = false
	for _, f in ipairs(W.frames) do f.events = {} end
	K = G.load()
	local db, login = setup()
	G.start(db)
	enter(login)
	check(not K.loginMessage, "no message: " .. name)
end
G.finish()
