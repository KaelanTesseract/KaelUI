-- The addon manager's logic.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local check = G.check
local K = G.load()
local S = K.State
G.start(nil)
local function has(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
local function on(name) return G.enabled[name] end

G.addons({
	{ "KaelUI", true }, { "KaelUI_UnitFrames", true, deps = { "KaelUI" }, group = "KaelUI" },
	{ "Boss", false, title = "|cffff0000Boss|r Mods" }, { "Boss-Raid", false, deps = { "boss" }, group = "Boss" },
	{ "Boss-Raid2", false, deps = { "Boss-Raid" }, group = "Boss" },
	{ "LoopA", false, deps = { "LoopB" } }, { "LoopB", false, deps = { "LoopA" } },
	{ "Broken", true, deps = { "Gone" } }, { "Solo", true },
})
local list = S.List()
local groups = S.Groups(list)
check(#list == 9 and #groups == 6, "addons in groups")
check(groups[1].title:find("Boss") and groups[1].state == "off" and groups[1].members[1].name == "Boss", "sorted without colour codes, the main addon first")
G.enabled["Boss-Raid"] = true
check(S.Groups(S.List())[1].state == "mixed", "a group partly on")
G.enabled["Boss-Raid"] = false

local names, missing = S.WithDependencies("Boss-Raid2", list)
check(#names == 3 and has(names, "Boss") and #missing == 0, "needs over three steps, whatever the case")
names, missing = S.WithDependencies("LoopA", list)
check(#names == 2, "a circle ends")
names, missing = S.WithDependencies("Broken", list)
check(#names == 1 and missing[1] == "Gone", "a missing one is named")
check(#S.Dependents("Boss", list) == 2 and #S.Dependents("Solo", list) == 0, "who needs it")

local suite = { { name = "DBM-Core", title = "<DBM Core> Main", deps = {}, group = "DBM-Core" }, { name = "DBM-Raids-Vanilla", title = "x", deps = {}, group = "DBM-Raids-Vanilla" },
	{ name = "Other-Thing", title = " Other", deps = {}, group = "Other-Thing" } }
local merged = S.Groups(suite)
check(#merged == 2 and merged[1].title == "DBM" and #merged[1].members == 2 and merged[2].sort == "other", "a suite without a common group becomes one")

-- ---- apply and undo -----------------------------------------------------------------------------------------------
G.combat = true
local ok, why = S.Apply({ Solo = false })
check(not ok and why and on("Solo"), "refused in combat")
G.combat = false
S.Apply({ KaelUI = false, KaelUI_UnitFrames = false, Boss = true })
check(on("KaelUI") and not on("KaelUI_UnitFrames") and on("Boss") and G.savedAddons == 1, "KaelUI stays on, its modules don't have to")
check(G.lastCharacter == "Player-1-A", "for this character only")
check(S.Undo() and on("KaelUI_UnitFrames") and not on("Boss") and on("Solo"), "undo brings back exactly what was")
check(not S.Undo() and not S.CanUndo(), "once")

-- ---- profiles -----------------------------------------------------------------------------------------------------
check(S.SaveProfile(" Raid ") and KaelUIDB.addons.profiles.Raid.Solo == true, "save the present state")
check(not S.SaveProfile("Raid") and not S.SaveProfile("  "), "a taken or empty name is refused")
S.Assign("Player-1-A", "Raid")
S.Apply({ Solo = false })
check(KaelUIDB.addons.profiles.Raid.Solo == false, "Apply also changes the character's profile")
local d = S.Diff("Raid", S.List())
check(#d.enable + #d.disable == 0, "so it matches")
S.Undo()
check(KaelUIDB.addons.profiles.Raid.Solo == true and on("Solo"), "undo restores the profile too")

G.addons({ { "KaelUI", true }, { "Solo", false }, { "New", true }, { "Boss", true } })
KaelUIDB.addons.profiles.Raid.KaelUI = false
d = S.Diff("Raid", S.List())
check(#d.enable == 1 and d.enable[1] == "Solo" and #d.disable == 1 and d.disable[1] == "Boss", "what a profile would change; never KaelUI")
check(#d.unknown == 1 and d.unknown[1] == "New" and has(d.missing, "Broken"), "new and uninstalled ones are listed")
S.SetExempt("Boss", true)
check(#S.Diff("Raid", S.List()).disable == 0, "an exempt addon is left alone")
S.Apply(S.DiffChanges(S.Diff("Raid", S.List())))
check(on("Solo") and on("New"), "an unknown one stays as it is")

check(S.CopyProfile("Raid", "Solo play") and #S.Profiles() == 2, "copy")
KaelUIDB.addons.profiles["Solo play"].Solo = false
check(KaelUIDB.addons.profiles.Raid.Solo == true, "a copy of its own")
check(not S.RenameProfile("Raid", "Solo play"), "renaming to a taken name is refused")
check(S.RenameProfile("Raid", "Raids") and S.Assigned() == "Raids", "rename keeps the assignment")
S.SeeCharacter()
KaelUIDB.addons.chars["Player-1-B"] = { name = "Other", class = "DRUID" }
S.Assign("Player-1-B", "Raids")
S.DeleteProfile("Raids")
check(S.Assigned() == nil and KaelUIDB.addons.assign["Player-1-B"] == nil, "delete clears the assignments")

-- ---- a profile chosen together with the changes -------------------------------------------------------------------
S.SaveProfile("Night")
S.Apply({ Solo = false }, "Night")
check(S.Assigned() == "Night" and KaelUIDB.addons.profiles.Night.Solo == false, "Apply assigns the chosen profile and keeps the change in it")
S.Undo()
check(S.Assigned() == nil and KaelUIDB.addons.profiles.Night.Solo == true and on("Solo"), "undo takes both back")
S.Assign("Player-1-A", "Night")
S.Apply({}, false)
check(S.Assigned() == nil, "Apply with no profile")
S.Undo()
check(S.Assigned() == "Night", "and back")

-- ---- import -------------------------------------------------------------------------------------------------------
KaelUIDB.addons = {}
local fam = { profiles = { Tank = { states = { Solo = true, bad = 5 } }, Heal = { states = {} }, junk = 7 },
	assignment = { ["Kael Stone - "] = "Tank", ["Kael Other - Realm"] = "Heal", ["Kael X - "] = "Gone" } }
check(S.ImportFAM(fam) == 2 and KaelUIDB.addons.profiles.Tank.Solo == true and KaelUIDB.addons.profiles.Tank.bad == nil, "profiles come over")
check(S.Assigned() == "Tank", "this character gets its profile at once")
check(KaelUIDB.addons.pending["Kael Other"] == "Heal" and KaelUIDB.addons.pending["Kael X"] == nil, "others when they log in")
check(S.ImportFAM(fam) == 0 and S.ImportFAM(nil) == 0 and S.ImportFAM({ profiles = 3 }) == 0, "nothing twice, nothing from rubbish")
G.finish()
