-- The options window: loaded on demand, the addon list, characters and profiles, settings.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local installed = { { "KaelUI", true }, { "KaelUI_Options", false, deps = { "KaelUI" }, group = "KaelUI" },
	{ "Boss", true, title = "|cffff0000Boss|r Mods" }, { "Boss-Raid", false, deps = { "Boss" }, group = "Boss" },
	{ "Broken", false, deps = { "Gone" } }, { "Newcomer", true } }
for i = 1, 40 do installed[#installed + 1] = { ("Solo%02d"):format(i), i <= 20 } end
G.addons(installed)
G.ms = { Boss = 0.4, Solo05 = 0.9 }
local loads = 0
G.loadable.KaelUI_Options = function() loads = loads + 1; H.loadModule("KaelUI_Options", {}) end
K:RegisterModule("UnitFrames", { defaults = { scale = 0.72 } })
local redrawn = 0
K:RegisterModule("Meter", { defaults = { view = "side", show = "always", rows = 5 } })
function K:RedrawMeter() redrawn = redrawn + 1 end
K:RegisterModule("Bars", { defaults = { fade = { left = "ooc", right = "ooc", middle = "never", menu = "never" }, alpha = 0, delay = 4 } })
G.start({ version = 1, addons = { profiles = { Raid = { KaelUI = true, Boss = true, Solo30 = true }, Other = {} },
	assign = { ["Player-1-B"] = "Raid" }, chars = { ["Player-1-B"] = { name = "Bea", class = "DRUID" } } } })
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)

local function slash(text) SlashCmdList.KAELUI(text) end
G.combat = true
slash("addons")
check(loads == 0 and G.said("Not in combat"), "not in a fight")
G.combat = false
slash("addons")
local O = K.Options
check(loads == 1 and O.window.shown and G.enabled.KaelUI_Options, "/kui addons loads the folder, even switched off")
slash("addons")
check(not O.window.shown, "again closes it")
slash("addons")
check(loads == 1 and O.window.shown, "loaded once")

local page = O.tabs.addons.page
local list = page.list
local function row(name)
	for _, r in ipairs(list.rows) do if r.shown and r.item and not r.item.heading and r.name.text == name then return r end end
end
local function find(name) page.search:SetText(name); return row(name) end
check(#list.rows == 24 and #list.items > 24, "only visible rows have frames")
list.scripts.OnMouseWheel(list, -1)
check(list.offset == 3 and #list.rows == 24, "scrolling reuses them")
list.scripts.OnMouseWheel(list, 5)
check(list.offset == 0, "stops at the top")
check(page.count.args[1] == 24 and page.count.args[2] == 46, "how many are on")
check(not page.apply.enabled and not page.undo.enabled, "nothing to apply yet")

-- Groups, search, the card
local card = page.card
check(list.items[1].heading == "Switched on", "the running ones first, under a heading")
local boss = find("Boss Mods")
check(boss and boss.switch.state == "mixed" and #list.items == 2 and not card.shown, "a group, partly on")
boss:Click()
check(card.shown and #card.parts.items == 2 and boss.selected and card.state.args[1] == 1, "a click opens its card with the parts")
card.parts.rows[2].switch:Click()
check(row("Boss Mods").switch.state == "on" and card.state.args[1] == 2, "a part is switched on the card")
card.none:Click()
check(row("Boss Mods").switch.state == "off", "all off")
card.all:Click()
card.parts.rows[2].switch:Click()
row("Boss Mods"):Click()
check(not card.shown, "again closes it")
page.search:SetText("boss-raid")
check(#list.items == 2 and row("Boss Mods").info.text == "Boss-Raid", "the search finds a part and names it")
local broken = find("Broken")
check(broken.info.text:find("Gone"), "a missing dependency is named")
find("KaelUI"):Click()
check(not card.parts.rows[1].switch.enabled and not card.parts.rows[2].switch.enabled, "KaelUI and its menu can't be switched off")
row("KaelUI"):Click()
page.search:SetText("")

-- Switching
find("Solo01").switch:Click()
check(row("Solo01").switch.state == "off" and G.enabled.Solo01 and page.apply.enabled, "collected, not written")
row("Solo01").switch:Click()
check(not page.apply.enabled, "and back: nothing to apply")
G.enabled.Boss = true
find("Boss Mods").switch:Click()
check(row("Boss Mods").switch.state == "on", "the whole group is on")
row("Boss Mods").switch:Click()
check(row("Boss Mods").switch.state == "off", "the group's switch takes all parts")
row("Boss Mods").switch:Click()

-- Costs
page.search:SetText("")
page.sort:Click()
check(list.rows[2].name.text == "Solo05" and list.rows[2].cost.args[1] == 0.9, "sorted by cost")
G.ms.Solo05 = 0.1
G.tick()
check(list.rows[2].cost.args[1] == 0.1, "costs follow once a second")
O.window:Hide()
G.ms.Solo05 = 0.7
G.tick()
check(list.rows[2].cost.args[1] == 0.1, "but not with the window closed")
O.Show("addons")
page.sort:Click()

-- A profile
page.drop:Click()
check(O.menu.catcher.shown and #O.menu.list.items == 3, "the menu: none and two profiles")
for _, r in ipairs(O.menu.list.rows) do if r.shown and r.item.value == "Raid" then r:Click() break end end
check(not O.menu.catcher.shown and page.drop.text.text == "Raid" and K.State.Assigned() == nil, "picked, not written yet")
check(page.note.text:find("Bea"), "says who else uses it")
check(find("Solo30").switch.state == "on" and find("Newcomer").info.text == "new", "shows what it changes and what is new to it")
row("Newcomer"):Click()
check(not card.parts.shown and card.free.state == "on", "the card of a single addon")
card.free:Click()
check(K.State.IsExempt("Newcomer") and row("Newcomer").info.text == "not by profiles", "profiles leave it alone")
G.combat = true
page.apply:Click()
check(not G.reloaded and page.note.text:find("combat"), "apply is refused in a fight")
G.combat = false
page.apply:Click()
check(G.enabled.Solo30 and K.State.Assigned() == "Raid" and G.reloaded == 1, "apply writes, assigns and reloads")

-- Characters and profiles
O.Show("characters")
local c = O.tabs.characters.page
check(not page.shown and c.shown and #c.chars.items == 2, "the second tab: two characters")
check(not c.import.shown, "no import without ForeverAddonManager")
c.field:SetText("Mine")
c.go:Click()
check(KaelUIDB.addons.profiles.Mine and c.field:GetText() == "", "saves the present state")
c.field:SetText("Mine")
c.go:Click()
check(c.say.text:find("already"), "a taken name is refused")
local function prof(name) for _, r in ipairs(c.profiles.rows) do if r.shown and r.item.name == name then return r end end end
local function pick(name) if not prof(name).selected then prof(name):Click() end end
pick("Mine"); c.rename:Click()
c.field:SetText("Yours")
c.go:Click()
check(KaelUIDB.addons.profiles.Yours and not KaelUIDB.addons.profiles.Mine, "rename")
pick("Yours"); c.copy:Click()
c.field:SetText("Third")
c.go:Click()
check(KaelUIDB.addons.profiles.Third and KaelUIDB.addons.profiles.Yours, "copy")
pick("Third"); c.delete:Click()
check(KaelUIDB.addons.profiles.Third and c.delete.label.text == "Really delete?", "delete asks")
pick("Third"); c.delete:Click()
check(not KaelUIDB.addons.profiles.Third, "then deletes")
ForeverAddonManagerDB = { profiles = { Tank = { states = { Boss = true } } }, assignment = {} }
c.Refresh()
c.import:Click()
check(c.import.shown and KaelUIDB.addons.profiles.Tank and prof("Tank"), "import")
for _, r in ipairs(c.chars.rows) do
	if r.item and r.item.name == "Bea" then r.drop:Click() end
end
for _, r in ipairs(O.menu.list.rows) do if r.shown and r.item.value == "Tank" then r:Click() break end end
check(KaelUIDB.addons.assign["Player-1-B"] == "Tank" and O.current == "characters", "another character's profile at once")
pick("Raid"); c.delete:Click()
pick("Raid"); c.delete:Click()
O.Show("addons")
check(page.drop.text.text == "No profile", "the list lets go of a deleted profile")

-- Settings
local cvars = {}
C_CVar = { SetCVar = function(name, value) cvars[name] = value end, GetCVarBool = function(name) return cvars[name] == "1" end }
O.Show("bars")
local bars = O.tabs.bars.page
check(bars.manager.state == "off", "the cooldown manager's switch shows the game's setting")
bars.manager:Click()
check(cvars.cooldownViewerEnabled == "1" and bars.manager.state == "on", "and changes it")
check(#bars.drops == 6 and bars.drops[1].text.text == "Out of combat" and bars.drops[6].text.text == "4 s", "the action bars' page shows when they fade")
O.Show("meter")
local meter = O.tabs.meter.page
check(#meter.drops == 4 and meter.drops[1].text.text == "Side by side" and meter.drops[4].text.text == "5", "damage and threat: look, when, rows")
O.Show("general")
local g = O.tabs.general.page
g.message:Click()
check(KaelUIDB.addons.quiet and g.message.state == "off", "the login message can be switched off")
g.language:Click()
O.menu.list.rows[3]:Click()
check(KaelUIDB.language == "deDE", "the language")
check(K.L["Small"] == "Small", "used only after the reload")
g.size:Click()
O.menu.list.rows[1]:Click()
check(K:GetDB("UnitFrames").scale == 0.6 and g.size.text.text == "Small", "the displays' size")
g.move:Click()
check(not O.window.shown and K:IsMoving(), "moving the parts")
K:SetMoving(false)
-- Groups, chips and the search.
do
	local function chips() local list = {} for _, chip in ipairs(O.chips) do if chip:IsShown() then list[#list + 1] = chip.key end end return table.concat(list, ",") end
	for key, tab in pairs(O.tabs) do check(tab.group and tab.own and tab.build, "every page has its group: " .. key) end
	O.Show("bars")
	check(O.title:GetText() == K.L["Combat"] and chips() == "bars,meter", "a chip for each page there is, none for a missing module: " .. chips())
	O.chips[2]:Click()
	check(O.current == "meter" and O.tabs.meter.page:IsVisible() and not O.tabs.bars.page:IsVisible(), "a chip changes the page")
	check(#O.strip == 3, "an icon for each group that has a page: " .. #O.strip)
	O.strip[1]:Click()
	check(O.current == "general" and chips() == "general,look", "an icon opens its group")
	O.strip[3]:Click()
	check(O.current == "meter", "at the page last looked at")
	-- a page longer than the window
	local tab = O.tabs.meter
	local scroll, page = tab.scroll, tab.page
	function scroll:GetHeight() return 300 end
	function page:GetTop() return 1000 end
	local last = page.drops[4]
	function last:GetBottom() return 500 end
	O.Show("meter")
	check(scroll.all == 1000 - 500 - 38 + 10 and scroll.sheet:GetHeight() == scroll.all and scroll.mark:IsShown(), "it is as long as what stands on it: " .. scroll.all)
	scroll.scripts.OnMouseWheel(scroll, -1)
	check(scroll:GetVerticalScroll() == 36, "and scrolls")
	-- searching
	O.search:SetText("rows MOST")
	if not O.found:IsShown() then O.search:GetScript("OnTextChanged")(O.search) end
	local list = O.found.list.items
	check(O.found:IsShown() and #list == 1 and list[1].key == "meter" and not page:IsVisible() and chips() == "", "every word counts, big or small: " .. #list)
	O.found.list.rows[1]:Click()
	check(O.current == "meter" and page:IsVisible() and not O.found:IsShown() and O.search:GetText() == "" and chips() == "bars,meter", "a click goes there")
	check(scroll:GetVerticalScroll() > 0 and page.flash, "down to the line, which lights up")
	check(#O.Find("fade after") == 1 and O.Find("fade after")[1].key == "bars" and O.Find("combat bars")[1] == nil, "a line of another page")
	check(O.Find("addons")[1].whole and #O.Find("xyzzy") == 0 and #O.Find("  ") == 0, "a page by its name; nothing for nonsense")
	O.search:SetText("xyzzy")
	if not O.found:IsShown() then O.search:GetScript("OnTextChanged")(O.search) end
	check(O.found.none:IsShown(), "and it says so")
	O.window:Hide()
	check(not O.window:IsShown() and O.search:GetText() == "", "closing empties the field and stays closed")
	O.Show("general")
	check(O.tabs.general.page:IsVisible() and not O.found:IsShown(), "and the next time a page is there")
end
O.Show("addons")
G.enterCombat()
check(not O.window.shown, "a fight closes the window")
G.leaveCombat()
G.profiler = false
O.Show("addons")
check(not list.rows[2].cost.shown, "no cost column without the profiler")
check((W.blockedMessages or 0) == 0 and #G.errors == 0, "nothing blocked, no errors (" .. table.concat(G.errors, "; ") .. ")")

-- Every text has its words in every language, with the same codes in them. (python tools/texts.py missing: which are to be written)
local used = {}
for _, file in ipairs(H.allFiles()) do
	local source = H.read(H.root .. "/" .. file):gsub("%-%-[^\n]*", ""):gsub('\\"', "\1")
	for text in source:gmatch('L%["(.-)"%]') do
		text = text:gsub("\1", '"')
		used[text] = true
	end
end
local function Codes(text)
	local list = {}
	for code in text:gsub("%%%%", ""):gmatch("%%[%d%.%+%-]*%a") do list[#list + 1] = code end
	if text:find("%%[HM]") then table.sort(list) end -- (a date: each its own order)
	for code in text:gmatch("|[cTArta]%x*") do list[#list + 1] = code end
	return table.concat(list, " ")
end
for _, own in ipairs(K.LANGUAGES) do
	if own[2] ~= "enUS" then
		local words, lacking, wrong = G.languages[own[2]] or {}, {}, {}
		for text in pairs(used) do
			if not words[text] then lacking[#lacking + 1] = text elseif Codes(text) ~= Codes(words[text]) then wrong[#wrong + 1] = text end
		end
		check(#lacking == 0, own[2] .. ": every text is translated (" .. #lacking .. ": " .. table.concat(lacking, " | "):sub(1, 400) .. ")")
		check(#wrong == 0, own[2] .. ": the same codes (" .. table.concat(wrong, " | "):sub(1, 400) .. ")")
	end
end
G.finish()
