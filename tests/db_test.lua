-- The saved data: defaults, damage, and what gets written.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
local check = G.check
local K = G.load()
local DEFAULTS = { size = 10, on = true, bar = { height = 7, color = "ink" } }
K:RegisterModule("Test", { defaults = DEFAULTS })

G.start(nil)
check(KaelUIDB.version == 1 and type(KaelUIDB.profiles.Standard) == "table", "no saved data: the Standard profile is made")
check(K:GetDB("Test").size == 10 and K:GetDB("Test").bar.height == 7, "defaults show through, nested too")
check(K:GetDB("Unknown") ~= nil, "an unregistered name still gets a table")

G.start("broken")
check(type(KaelUIDB) == "table" and K:GetDB("Test").size == 10, "a saved value that is no table is replaced")

G.start({ version = 1, extra = { keep = 1 }, profiles = "broken", addons = { p = 1 } })
check(KaelUIDB.extra.keep == 1 and KaelUIDB.addons.p == 1, "unknown and valid parts survive a damaged one")
check(type(KaelUIDB.profiles.Standard) == "table", "the damaged part is made anew")

G.start({ version = 1, profileByChar = { ["Player-1-A"] = "Gone" },
	profiles = { Standard = { Test = { size = "wide", on = false, bar = 5, future = 3 }, Other = 1 } } })
local db = K:GetDB("Test")
check(db.size == 10, "a value of the wrong type falls back to its default")
check(db.on == false, "a saved false isn't mistaken for missing")
check(db.bar.height == 7, "a damaged nested table falls back")
check(db.future == 3, "a setting this version doesn't know survives")
check(K:GetProfile() == "Standard", "a profile that no longer exists: back to Standard")

G.start(nil)
db = K:GetDB("Test")
local _ = db.bar.color
db.bar.height = 9
G.W.fireEvent("PLAYER_LOGOUT")
local saved = KaelUIDB.profiles.Standard.Test
check(rawget(saved, "size") == nil and rawget(saved, "on") == nil, "defaults aren't written")
check(rawget(saved.bar, "height") == 9 and rawget(saved.bar, "color") == nil, "only the change is written")
check(DEFAULTS.bar.height == 7, "the defaults themselves stay untouched")

G.start({ version = 99, profiles = { Standard = { Test = { size = 20 } } } })
check(KaelUIDB.version == 99 and K:GetDB("Test").size == 20, "data from a newer version is used, not reset")
G.finish()
