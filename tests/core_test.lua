-- The core: modules, errors, combat, profiles, language and the slash command.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
local check, W = G.check, G.W
G.locale = "deDE"
local K = G.load()

-- ---- modules ------------------------------------------------------------------------------------------------
local log = {}
K:RegisterModule("Bad", { OnEnable = function() error("boom") end })
K:RegisterModule("Good", { defaults = { a = 1, bar = { height = 7 } },
	OnEnable = function(db) log[#log + 1] = "enable " .. db.a end,
	OnStyle = function(db) log[#log + 1] = "style " .. db.a end })
check(#log == 0, "nothing starts before the player is in")
G.start(nil)
check(log[1] == "enable 1" and #log == 1, "a module starts once, with its settings")
check(#G.errors == 1 and G.errors[1]:find("boom", 1, true), "another module's error reaches the error handler and stops nobody")
W.fireEvent("PLAYER_LOGIN")
check(#log == 1, "a second login event starts nothing twice")
K:RegisterModule("Late", { OnEnable = function() log[#log + 1] = "late" end })
check(log[2] == "late", "a module loaded later starts at once")
check(not pcall(K.RegisterModule, K, "Good", {}), "the same name twice is refused")

-- ---- combat ---------------------------------------------------------------------------------------------------
local ran = 0
K:AfterCombat(function() ran = ran + 1 end)
check(ran == 1, "out of combat: at once")
G.enterCombat()
K:AfterCombat(function() error("late boom") end)
K:AfterCombat(function() ran = ran + 1 end)
check(ran == 1, "in combat: waits")
G.leaveCombat()
check(ran == 2 and #G.errors == 2, "after combat it runs, whatever the one before it did")
do
	local times = 0
	local function once() times = times + 1 end
	G.enterCombat()
	K:AfterCombat(once)
	K:AfterCombat(once)
	G.leaveCombat()
	check(times == 1, "the same thing asked for twice runs once")
end
G.enterCombat(); G.leaveCombat()
check(ran == 2, "and only once")

-- ---- profiles ---------------------------------------------------------------------------------------------------
log = {}
K:RefreshStyle()
check(#log == 1 and log[1] == "style 1", "RefreshStyle redraws each module once")
K:GetDB("Good").a = 5
KaelUIDB.profiles.Raid = { Good = { a = 1 } }
K:SetProfile("Raid")
check(log[2] == "style 1" and #log == 2, "a new profile: defaults, each module redrawn once")
check(KaelUIDB.profileByChar["Player-1-A"] == "Raid" and K:GetProfile() == "Raid", "the character keeps it")
K:SetProfile("Standard")
check(log[3] == "style 5", "back: the old values")
local held = K:GetDB("Good")
G.enterCombat()
K:SetProfile("Raid")
check(held.a == 5 and held.bar and held.bar.height == 7, "in combat a module's old settings stay whole until it is redrawn")
K:SetProfile("Standard")
K:RefreshStyle(); K:RefreshStyle()
check(#log == 3, "in combat the redraw waits")
G.leaveCombat()
check(#log == 4, "and happens once afterwards")

W.fireEvent("PLAYER_LOGOUT")
check(next(KaelUIDB.profiles.Raid.Good) == nil, "profiles left during the session are cleaned at logout too")

-- ---- language -----------------------------------------------------------------------------------------------------
check(K.L["Commands:"] == "Befehle:", "German client: German")
check(K.L["No such text"] == "No such text", "a missing translation shows the English")
check(next(K.locales) == "deDE" and next(K.locales, "deDE") == nil, "only the words in use are kept")
G.language("enUS")
check(K.L["Commands:"] == "Commands:", "the language can be switched")
K.locales = G.languages
G.start({ language = "deDE" })
check(K.L["Commands:"] == "Befehle:", "and is remembered")
G.language(nil)
for _, own in ipairs(K.LANGUAGES) do
	G.language(own[2])
	check(own[2] == "enUS" or K.L["Settings"] ~= "Settings", "words for " .. own[2])
end
G.language("ruRU")
check(K:Languages()[9][1] == "Русский" and K:Languages()[9][2] == "ruRU" and #K:Languages() == 12, "the languages to choose from")
check(K.Style.File("body"):find("ARIALN"), "Russian: letters that know it")
G.language("koKR")
check(K.Style.File("title"):find("2002"), "Korean likewise")
G.language(nil)
G.locale = "zhCN"
G.language("enUS")
check(K.Style.File("body"):find("ARKai"), "a Chinese game with English words: names still come in Chinese")
G.locale = "deDE"
G.language(nil)
check(K.Lower("ÄÖÜ ÉÑ × ЁЖ МАГ Abc") == "äöü éñ × ёж маг abc", "small letters")

-- ---- /kui -----------------------------------------------------------------------------------------------------------
local got
K:RegisterCommand("test", "A test", function(rest) got = rest end)
check(SLASH_KAELUI1 == "/kui", "/kui")
SlashCmdList.KAELUI("  TEST Some Name ")
check(got == "Some Name", "a command gets the rest of the line as typed")
SlashCmdList.KAELUI("nonsense")
local all = table.concat(G.printed, "\n")
check(all:find("/kui test", 1, true) and all:find("A test", 1, true), "an unknown word lists the commands")
G.finish()
