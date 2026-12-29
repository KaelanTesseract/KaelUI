-- The help window, and what is new: once after an update.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
G.addons({ { "KaelUI", true }, { "KaelUI_Options", false, deps = { "KaelUI" }, group = "KaelUI" } })
G.loadable.KaelUI_Options = function() H.loadModule("KaelUI_Options", {}) end
UnitName = UnitName or function() return "Kael" end
K:RegisterModule("UnitFrames", { defaults = { scale = 0.72 } })
G.start({ version = 1, addons = { chars = { [UnitGUID("player")] = { name = "Kael" } } } })
local L = K.L

-- Every release tells its news.
local log = H.read(H.root .. "/CHANGELOG.md")
check(log:match("\n## (%d[%d%.]*)") == K.NEWS[1].version, "News.lua has the changelog's newest version: " .. tostring(log:match("\n## (%d[%d%.]*)")))
for _, own in ipairs(K.NEWS) do check(#own > 0 and log:find("\n## " .. own.version, 1, true), "news of " .. own.version) end

-- After an update: only what is new since then, once.
K:GetShared("news").seen = K.NEWS[2].version
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
local window = K.Options and K.Options.help
check(window and window:IsShown(), "comes up by itself " .. tostring(G.errors[1]))
check(window.title.text == L["New in KaelUI %s"]:format(K.NEWS[1].version) and window.rows[1].name.text == L["Version %s"]:format(K.NEWS[1].version), "with what is new")
local shown = 0
for _, row in ipairs(window.rows) do if row:IsShown() then shown = shown + 1 end end
check(shown == #K.NEWS[1] + 1 and not window.search:IsShown(), "and nothing older")
check(K:GetShared("news").seen == K.NEWS[1].version and #K.UnseenNews() == 0, "once")
window.done:Click()
check(not window:IsShown(), "got it")
K.TellNews()
check(not window:IsShown(), "not again")
local news = K:GetShared("news")
news.seen, news.off = nil, true
K.TellNews()
check(not window:IsShown() and #K.UnseenNews() == 0, "switched off: never")
news.off, news.seen = nil, nil
check(#K.UnseenNews() == #K.NEWS, "from the first version on: all of it")
news.seen = "0.10.0"
check(#K.UnseenNews() == 0, "0.10 is newer than 0.9")
G.enterCombat()
news.seen = nil
K.TellNews()
check(not window:IsShown(), "not in a fight")
G.leaveCombat()
check(window:IsShown(), "after it")
news.hint = nil
K.TellNews()
check(G.said("/kui help") and news.hint, "says once where the help is")
window:Hide()

-- The help itself.
SlashCmdList.KAELUI("help")
check(window:IsShown() and window.title.text == L["Help"] and window.rows[1].name.text == L["Move the displays"], "/kui help")
for i, chip in ipairs(window.chips) do
	chip:Click()
	check(window.rows[1]:IsShown() and #G.errors == 0, "page " .. i .. " " .. tostring(G.errors[1]))
end
check(window.link and window.link:IsShown() and window.link:GetText():find("github"), "the address to copy")
window.link:SetText("x")
check(window.link:GetText():find("github"), "stays as it is")
window.chips[3]:Click()
local all = {}
for _, row in ipairs(window.rows) do if row:IsShown() then all[row.name.text] = row end end
check(all["/kui move"] and all["/kui options"] and all["/kui welcome"] and not all["/kui help"], "the commands")
all["/kui options"].open:Click()
check(K.Options.window:IsShown(), "one click runs it")
window.search:SetText("dots")
local found
for _, row in ipairs(window.rows) do if row:IsShown() and row.name.text == L["Nameplates"] then found = row end end
check(found ~= nil, "the search finds dots")
window.search:SetText("xyzzy")
check(window.none:IsShown() and not window.rows[1]:IsShown(), "or says that there is nothing")
window.search:SetText("")
check(window.rows[1]:IsShown(), "and back")
window.chips[4]:Click()
window.auto:Click()
check(news.off, "never by itself again")
window.auto:Click()
check(not news.off, "or yes")
window.chips[1]:Click()
window.rows[2].open:Click()
check(K.Options.current == "look" and K.Options.window:IsShown(), "to the page")
window.rows[1].open:Click()
check(not window:IsShown() and #G.errors == 0, "moving: out of the way " .. tostring(G.errors[1]))
G.finish()
