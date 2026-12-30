-- The help: first steps, where to find what, the commands, what is new, and where to report. With a search over all of it.
-- After an update it comes up by itself with what is new since then (News.lua).
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local WIDE, HIGH, PAD, TOP, FOOT, GAP = 820, 640, 22, 108, 54, 14
local INNER = WIDE - 2 * PAD
local ISSUES = "https://github.com/KaelanTesseract/KaelUI/issues"

-- { name, text, tab = a page of the settings, or run = a command, words = further ones it is found by }
local START = {
	{ "Move the displays", "Drag life, bars, buffs and the rest where you want them. The command again ends it. Windows are moved by their top edge.", run = "move" },
	{ "Choose a design", "Ten designs, from plain to comic, with colors, font and corners of your own.", tab = "look", words = "colour color font theme" },
	{ "Make it larger or smaller", "The size of the displays, and the language.", tab = "general", words = "scale size language" },
	{ "Switch parts off", "Every part of KaelUI is an addon of its own. Switch off what you don't want, for each character.", tab = "addons", words = "disable" },
	{ "Take your settings along", "A profile holds all settings. Other characters can use it, or get one of their own.", tab = "profiles", words = "copy character" },
	{ "Ask the first questions again", "Design, sizes, bars, chat and parts, as at the first start.", run = "welcome", words = "setup" },
}
local WHERE = {
	{ "Action bars", "Look, rows and fading of the bars. /kui bars arranges them.", tab = "bars" },
	{ "Nameplates", "Life and casts over the enemies, and your effects (dots).", tab = "plates", words = "dot debuff" },
	{ "Damage, healing and threat", "The small window with the figures of the group.", tab = "meter", words = "dps hps meter aggro" },
	{ "Experience bar", "Rested experience, and what your quests will bring.", tab = "general", words = "xp quest" },
	{ "Party and raid", "The frames of the group and what they show.", tab = "group" },
	{ "Healers and pets", "A small window with the mana of the healers, and the pets of hunters and warlocks in the group.", tab = "crew" },
	{ "Healing by click", "Put a spell on each mouse button. /kui clicks shows them on the screen, in a fight too.", tab = "clicks", words = "heal mouse macro dispel" },
	{ "Missing buffs", "Reminds you of buffs, weapon oils and the like.", tab = "remind", words = "reminder" },
	{ "Ankh", "A small picture shows how long until Reincarnation is ready again and how many ankhs you have left. For shamans.", tab = "radar", words = "shaman reincarnation cooldown" },
	{ "Totem radar", "How long your totems stand and whom they reach. For shamans.", tab = "radar", words = "shaman" },
	{ "Bags and bank", "Search and sort. /kui bank shows your bank from anywhere, /kui chars what your other characters have.", tab = "bags", words = "sort inventory" },
	{ "Mailbox", "Shift-click a letter to take what is in it.", tab = "mail" },
	{ "Professions", "Recipes with their costs and profit. \"To the highest skill\" at the top right shows what you are missing.", tab = "windows", words = "craft recipe skill trainer" },
	{ "Cheapest way to level", "In the professions at the top right, or /kui plan. It reckons with the prices you saw last; at the auction house it asks for fresh ones.", tab = "windows", words = "plan skill gold recipe disenchant" },
	{ "Auction prices", "Every visit to the auction house starts a full scan. Professions and the fishing guide use its prices.", tab = "windows", words = "market gold" },
	{ "Fishing", "The button at the minimap opens the guide, a right click on it starts fishing.", tab = "fishing", words = "lure pole" },
	{ "Quest arrow", "Click the sign of a quest in the list or on the map, and the arrow leads you there. It also leads to your corpse.", tab = "way", words = "navigation way dungeon corpse" },
	{ "Rares", "Tells you of a rare nearby, shows it in 3D and leads you there. The page lists where each one can stand.", tab = "rares" },
	{ "Library books", "Shows the books you still need and leads you to them.", tab = "books" },
	{ "Chat", "Tabs, colors and the look of the chat. /kui chat puts the windows into tabs.", tab = "chat" },
	{ "Tooltips", "Where they stand and what they tell.", tab = "tips" },
	{ "Small helpers", "Selling junk, repairing and more. Each can be switched by itself.", tab = "qol", words = "sell repair vendor" },
	{ "Something of the game is missing", "Choose which windows KaelUI replaces. A window switched off there is the game's again.", tab = "windows", words = "original blizzard" },
}
local REPORT = {
	{ "Report a problem or a wish", "Copy the address with Ctrl+C and open it in your browser. Say what you did, what happened and which class you play.", link = true, words = "bug error github" },
}
local PAGES = { { "start", "First steps" }, { "where", "Where do I find it?" }, { "commands", "Commands" }, { "news", "What's new" }, { "report", "Report" } }

local window
local rows, current, fresh = {}, "start", nil -- fresh: the versions the update brought, while it tells only of those

local function Do(entry)
	if InCombatLockdown() then return K:Print(L["Not in combat."]) end
	if entry.tab then return O.Show(entry.tab) end
	if entry.run == "help" then return O.ShowHelp("start") end
	if entry.run == "move" or entry.run == "welcome" then window:Hide() end
	K.RunCommand(entry.run)
end

local function Commands()
	local list = {}
	for _, own in ipairs(K.Commands()) do
		if own.word ~= "help" then list[#list + 1] = { "/kui " .. own.word, own.help, run = own.word, plain = true } end
	end
	return list
end

local function News(versions)
	local list = {}
	for _, version in ipairs(versions) do
		list[#list + 1] = { head = L["Version %s"]:format(version.version) }
		for _, own in ipairs(version) do list[#list + 1] = own end
	end
	return list
end

local function Page(key)
	if key == "start" then return START elseif key == "where" then return WHERE elseif key == "commands" then return Commands() end
	if key == "report" then return REPORT end
	return News(fresh or K.NEWS)
end

-- In the player's language and in English, so that both find it.
local function Find(text)
	local list = {}
	for _, page in ipairs(PAGES) do
		local first = true
		for _, own in ipairs(page[1] == "news" and News(K.NEWS) or Page(page[1])) do
			local fits = own[1] ~= nil
			local where = own[1] and K.Lower(table.concat({ own[1], own[2], L[own[1]], L[own[2]], own.words or "" }, " "))
			for word in K.Lower(text):gmatch("%S+") do fits = fits and where:find(word, 1, true) ~= nil end
			if fits then
				if first then list[#list + 1] = { head = L[page[2]] } end
				first = false
				list[#list + 1] = own
			end
		end
	end
	return list
end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Frame", nil, window.sheet)
	row:SetWidth(INNER)
	row.name, row.text = UI.Text(row, "body"), UI.Text(row, "note", "muted")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
	row.text:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
	for _, text in ipairs({ row.name, row.text }) do
		text:SetWidth(INNER - 130)
		text:SetJustifyH("LEFT")
	end
	row.open = UI.SmallButton(row, L["Go there"], function() K.Safe(Do, row.entry) end)
	row.open:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -2)
	rows[i] = row
	return row
end

local function Link(row)
	if not window.link then
		window.link = UI.Field(window.sheet, "", function(text) if text ~= ISSUES then window.link:SetText(ISSUES) end end)
		window.link:SetMaxLetters(200)
		window.link:SetWidth(INNER - 130)
		window.link:SetText(ISSUES)
		window.link:SetScript("OnEditFocusGained", function() window.link:HighlightText() end)
	end
	window.link:ClearAllPoints()
	window.link:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -8)
	window.link:Show()
	return 40
end

-- The line at the right edge: how much there is and where one stands.
local function Mark()
	local scroll = window.scroll
	window.mark:SetShown(scroll.all > scroll.seen + 1)
	window.mark:SetHeight(scroll.seen * scroll.seen / scroll.all)
	window.mark:ClearAllPoints()
	window.mark:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -scroll.seen * scroll:GetVerticalScroll() / scroll.all)
end

local function Draw()
	local text = strtrim(window.search:GetText() or "")
	local list = text ~= "" and Find(text) or Page(current)
	window.title:SetText(fresh and L["New in KaelUI %s"]:format(K.NEWS[1].version) or L["Help"])
	for i, page in ipairs(PAGES) do
		window.chips[i].Set(L[page[2]], text == "" and page[1] == current)
		window.chips[i]:SetShown(not fresh)
	end
	window.search:SetShown(not fresh)
	window.about:SetShown(fresh ~= nil)
	window.none:SetShown(#list == 0)
	window.auto:SetShown(current == "news" and text == "")
	window.auto.Set(L["Show after every update"], not K:GetShared("news").off)
	if window.link then window.link:Hide() end
	local y = 0
	for i, entry in ipairs(list) do
		local row = Row(i)
		row.entry = entry
		row:ClearAllPoints()
		row.name:SetText(entry.head or entry.plain and entry[1] or L[entry[1]])
		row.name:SetTextColor(K.Style.Color(entry.head and "highlight" or "ink"))
		row.text:SetText(entry.head and "" or L[entry[2]])
		if entry.head and i > 1 then y = y - 8 end
		row:SetPoint("TOPLEFT", window.sheet, "TOPLEFT", 0, y)
		row.open:SetShown(entry.run ~= nil or entry.tab ~= nil and O.tabs[entry.tab] ~= nil) -- (a part switched off has no page)
		local high = entry.head and row.name:GetStringHeight() or math.max(30, row.name:GetStringHeight() + 4 + row.text:GetStringHeight())
		if entry.link then high = high + Link(row) end
		row:SetHeight(high)
		row:Show()
		y = y - high - GAP
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	window.scroll.all, window.scroll.seen = math.max(1, -y), HIGH - TOP - FOOT
	window.sheet:SetHeight(math.max(1, -y))
	window.scroll.To(window.scroll:GetVerticalScroll())
	Mark()
end

local function Create()
	window = UI.Panel(UIParent, WIDE, HIGH, "HIGH", "menu")
	O.help, window.rows, window.chips = window, rows, {}
	window:SetPoint("CENTER", UIParent, "CENTER", -120, 20)
	window:SetClampedToScreen(true)
	window:SetMovable(true)
	local grip = CreateFrame("Frame", nil, window)
	grip:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
	grip:SetPoint("TOPRIGHT", window, "TOPRIGHT", -250, 0)
	grip:SetHeight(52)
	grip:EnableMouse(true)
	grip:RegisterForDrag("LeftButton")
	grip:SetScript("OnDragStart", function() window:StartMoving() end)
	grip:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
	window.title = UI.Text(window, "title")
	window.title:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -18)
	window.about = UI.Text(window, "note", "muted")
	window.about:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -66)
	window.about:SetText(L["KaelUI was updated. This is what is new:"])

	window.close = CreateFrame("Button", nil, window)
	window.close:SetSize(22, 22)
	window.close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -14, -16)
	local cross = UI.Shape(window.close, "ARTWORK", "close")
	cross:SetSize(14, 14)
	cross:SetPoint("CENTER", window.close, "CENTER", 0, 0)
	UI.OnStyle(function() UI.Paint(cross, "muted") end)
	window.close:SetScript("OnEnter", function() UI.Paint(cross, "ink") end)
	window.close:SetScript("OnLeave", function() UI.Paint(cross, "muted") end)
	window.close:SetScript("OnClick", function() window:Hide() end)

	window.scroll = UI.Scroller(window)
	window.scroll:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -TOP)
	window.scroll:SetSize(INNER, HIGH - TOP - FOOT)
	window.sheet = CreateFrame("Frame", nil, window.scroll)
	window.sheet:SetSize(INNER, 1)
	window.scroll:SetScrollChild(window.sheet)
	window.scroll.all, window.scroll.seen = 1, HIGH - TOP - FOOT
	window.scroll:HookScript("OnMouseWheel", Mark)
	window.mark = window:CreateTexture(nil, "ARTWORK")
	window.mark:SetColorTexture(1, 1, 1, 1)
	window.mark:SetWidth(3)
	UI.OnStyle(function() UI.Paint(window.mark, "ink", 0.25) end)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window.scroll, "TOPLEFT", 0, 0)
	window.none:SetText(L["Nothing found. Try another word."])

	local last
	for i, page in ipairs(PAGES) do
		local chip = UI.Chip(window, L[page[2]], function() O.ShowHelp(page[1]) end)
		if last then chip:SetPoint("LEFT", last, "RIGHT", 6, 0) else chip:SetPoint("TOPLEFT", window, "TOPLEFT", PAD - 7, -60) end
		window.chips[i], last = chip, chip
	end
	window.search = UI.Field(window, L["Search"], function()
		window.scroll.To(0)
		Draw()
	end)
	window.search:SetSize(180, 28)
	window.search:SetPoint("TOPRIGHT", window, "TOPRIGHT", -50, -13)
	window.search:HookScript("OnEscapePressed", function() window.search:SetText("") end)

	window.auto = UI.Chip(window, L["Show after every update"], function()
		local news = K:GetShared("news")
		news.off = not news.off or nil
		Draw()
	end)
	window.auto:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD - 7, 14)
	window.done = UI.SmallButton(window, L["Got it"], function() window:Hide() end, true)
	window.done:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 14)
	UI.OnStyle(function() if window:IsShown() then Draw() end end)
end

-- page: one of PAGES. update: only what the player hasn't seen yet, by itself after an update.
function O.ShowHelp(page, update)
	if not window then Create() end
	fresh = nil
	if update then
		local unseen = K.UnseenNews()
		if #unseen > 0 then fresh = unseen end
	end
	K.SeeNews()
	current = page or "start"
	window:Show()
	window.scroll.To(0)
	if window.search:GetText() ~= "" then window.search:SetText("") else Draw() end
end
