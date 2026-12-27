-- What someone has to say: a conversation, their quests, one quest being offered, asked about or handed in. Each is read into
-- the same form: { title, from, text, goal, entries, header, things, more, yes, no }.
--   entries: { mark | icon, word, quiet, act }       yes: { word, act, usable, space = the space bar may do it }
local _, M = ...
local K = KaelUI
local L = K.L
local UI = K.UI

-- A name the game keeps secret (in some fights) is left out: it is compared and put into sentences.
local function Whose(unit)
	local name = UnitName(unit)
	return not issecretvalue(name) and name or nil
end

local chosen -- (the reward picked, while handing in)
local armed = false -- (something that costs or has consequences was asked about)

local function Word(text) return text and text ~= "" and text or nil end

-- ---- lists of quests and answers --------------------------------------------------------------------------------------------
local function Offer(title, quiet, act) return { mark = "!", word = title, quiet = quiet, act = act } end
local function Running(title, done, quiet, act) return { mark = "?", word = title, done = done, quiet = quiet or not done, act = act } end

-- The space bar takes what can be handed in, else what is offered; never an answer (it may cost or carry you away).
local function First(entries)
	local offered
	for _, entry in ipairs(entries) do
		if entry.done then return entry end
		if entry.mark == "!" and not entry.quiet and not offered then offered = entry end
	end
	return offered
end

function M.ReadGossip()
	local entries = {}
	for _, quest in ipairs(C_GossipInfo.GetActiveQuests()) do
		entries[#entries + 1] = Running(quest.title, quest.isComplete, quest.isTrivial, function() C_GossipInfo.SelectActiveQuest(quest.questID) end)
	end
	for _, quest in ipairs(C_GossipInfo.GetAvailableQuests()) do
		entries[#entries + 1] = Offer(quest.title, quest.isTrivial or quest.isIgnored, function() C_GossipInfo.SelectAvailableQuest(quest.questID) end)
	end
	local options = C_GossipInfo.GetOptions()
	table.sort(options, function(a, b) return a.orderIndex < b.orderIndex end)
	for _, option in ipairs(options) do
		entries[#entries + 1] = { icon = option.overrideIconID or option.icon, word = option.name, spell = option.spellID,
			act = function() C_GossipInfo.SelectOptionByIndex(option.orderIndex) end }
	end
	return { title = Whose("npc"), text = Word(C_GossipInfo.GetText()), entries = entries, first = First(entries), no = { word = L["Goodbye"], act = C_GossipInfo.CloseGossip } }
end

local function ReadGreeting()
	local entries = {}
	for i = 1, GetNumActiveQuests() do
		local title, done = GetActiveTitle(i)
		entries[#entries + 1] = Running(title, done, IsActiveQuestTrivial(i), function() SelectActiveQuest(i) end)
	end
	for i = 1, GetNumAvailableQuests() do
		entries[#entries + 1] = Offer(GetAvailableTitle(i), (GetAvailableQuestInfo(i)), function() SelectAvailableQuest(i) end)
	end
	return { title = Whose("questnpc") or Whose("npc"), text = Word(GetGreetingText()), entries = entries, first = First(entries), no = { word = L["Goodbye"], act = CloseQuest } }
end

-- ---- things -------------------------------------------------------------------------------------------------------------------
-- kind: "choice", "reward" or "required"
local function Thing(kind, i)
	local name, texture, count, quality, usable, id = GetQuestItemInfo(kind, i)
	return { name = Word(name) or "...", texture = texture, count = count, quality = quality, usable = kind == "required" or usable, link = GetQuestItemLink(kind, i), choice = kind == "choice" and i or nil,
		worth = kind ~= "required" and id and select(11, C_Item.GetItemInfo(id)) or nil, tip = function() GameTooltip:SetQuestItem(kind, i, false) GameTooltip_ShowCompareItem(GameTooltip) end }
end

local function Currency(info, kind, i, count)
	local name, texture, amount, quality = CurrencyContainerUtil.GetCurrencyContainerInfo(info.currencyID, count, info.name, info.texture, info.quality)
	return { name = name, texture = texture, count = amount, quality = quality, usable = true, choice = kind == "choice" and i or nil, tip = function() GameTooltip:SetQuestCurrency(kind, i) end }
end

local function Choices()
	local list = {}
	for i = 1, GetNumQuestChoices() do
		local info = GetQuestItemInfoLootType("choice", i) == 1 and C_QuestOffer.GetQuestRewardCurrencyInfo("choice", i)
		list[i] = info and Currency(info, "choice", i, info.totalRewardAmount) or Thing("choice", i)
	end
	return list
end

local function Gifts(quest)
	local list = {}
	for i = 1, GetNumQuestRewards() do list[#list + 1] = Thing("reward", i) end
	for i, info in ipairs(C_QuestInfoSystem.GetQuestRewardCurrencies(quest) or {}) do list[#list + 1] = Currency(info, "reward", i, info.totalRewardAmount) end
	for _, spell in ipairs(C_QuestInfoSystem.GetQuestRewardSpells(quest) or {}) do
		local info = spell > 0 and C_QuestInfoSystem.GetQuestRewardSpellInfo(quest, spell)
		if info and info.texture and not C_SpellBook.IsSpellInSpellBook(spell, Enum.SpellBookSpellBank.Player, true) then
			list[#list + 1] = { name = info.name, texture = info.texture, count = 1, quality = 1, usable = true, tip = function() GameTooltip:SetSpellByID(spell) end }
		end
	end
	return list
end

-- Money, experience and the like, in one line.
local function Besides()
	local parts = {}
	local money, xp, honor, title = GetRewardMoney(), GetRewardXP(), GetRewardHonor(), GetRewardTitle()
	local skill, _, points = GetRewardSkillPoints()
	if money > 0 then parts[#parts + 1] = UI.Coins(money) end
	if xp > 0 then parts[#parts + 1] = L["%s experience"]:format(BreakUpLargeNumbers(xp)) end
	if honor and honor > 0 then parts[#parts + 1] = L["%s honour"]:format(BreakUpLargeNumbers(honor)) end
	if skill and points and points > 0 then parts[#parts + 1] = ("%s +%d"):format(skill, points) end
	if Word(title) then parts[#parts + 1] = L["the title %s"]:format(title) end
	return #parts > 0 and L["Besides: %s"]:format(table.concat(parts, ", ")) or nil
end

local function Rewards(page, quest, handing)
	local choices, gifts = Choices(), Gifts(quest)
	if #choices > 1 then page.header = handing and L["Choose a reward"] or L["One of these as a reward"] elseif #choices + #gifts > 0 then page.header = L["Reward"] end
	page.things = choices
	if #choices > 1 and #gifts > 0 then
		page.header2, page.things2 = L["And always"], gifts
	else
		for _, gift in ipairs(gifts) do choices[#choices + 1] = gift end
	end
	page.more = Besides()
	page.choices = GetNumQuestChoices()
end

-- ---- one quest ----------------------------------------------------------------------------------------------------------------
local function Quest() return { title = GetTitleText(), from = Whose("questnpc") } end

local function ReadDetail()
	local page, quest = Quest(), GetQuestID()
	page.text, page.goal = Word(GetQuestText()), Word(GetObjectiveText())
	local size = GetSuggestedGroupSize()
	if size > 0 then page.note = L["For a group of %d"]:format(size) end
	if C_QuestLog.ShouldShowQuestRewards(quest) then Rewards(page, quest) end
	local auto, pvp = QuestGetAutoAccept(), QuestFlagsPVP()
	page.yes = { word = armed and L["Accept, with PvP on"] or L["Accept"], usable = true, space = not pvp, act = function()
		if pvp and not armed then -- (the game asks here too)
			armed = true
			return M.DrawTalk()
		end
		if auto then AcknowledgeAutoAcceptQuest() else AcceptQuest() end
	end }
	page.warning = armed and L["This quest makes you attackable by other players."] or nil
	if not auto then page.no = { word = L["Decline"], act = CloseQuest } end
	return page
end

local function ReadProgress()
	local page = Quest()
	page.text, page.things = Word(GetProgressText()), {}
	if not C_QuestOffer.GetHideRequiredItems() then
		for i = 1, GetNumQuestItems() do
			if IsQuestItemHidden(i) == 0 then page.things[#page.things + 1] = Thing("required", i) end
		end
	end
	for i = 1, GetNumQuestCurrencies() do
		local info = C_QuestOffer.GetQuestRequiredCurrencyInfo(i)
		if info then page.things[#page.things + 1] = Currency(info, "required", i, info.requiredAmount) end
	end
	if #page.things > 0 then page.header = L["Needed for it"] end
	local money = GetQuestMoneyToGet()
	if money > 0 then page.more = L["And it costs %s"]:format(UI.Coins(money)) end
	local ready = IsQuestCompletable()
	if not ready then page.warning = L["Not finished yet."] end
	page.yes = { word = L["Go on"], usable = ready, space = true, act = CompleteQuest }
	page.no = { word = L["Goodbye"], act = CloseQuest }
	return page
end

local function ReadReward()
	local page = Quest()
	page.text = Word(GetRewardText())
	Rewards(page, GetQuestID(), true)
	local n, cost = page.choices, GetQuestMoneyToGet() or 0
	local pick = n == 1 and 1 or n > 1 and chosen or 0
	page.chosen = n > 1 and chosen or nil
	page.yes = { word = cost > 0 and L["Hand in for %s"]:format(UI.Coins(cost)) or L["Hand in"], usable = (n <= 1 or chosen ~= nil) and cost <= GetMoney(), space = cost == 0,
		act = function() GetQuestReward(pick) end }
	page.no = { word = L["Cancel"], act = CloseQuest }
	return page
end

function M.Choose(i)
	chosen = i
	M.DrawTalk()
end

function M.ForgetChoice() chosen, armed = nil, false end

-- Which of the game's pages is open tells which one to read.
function M.ReadQuest()
	if QuestFrameRewardPanel:IsShown() then return ReadReward() end
	if QuestFrameProgressPanel:IsShown() then return ReadProgress() end
	if QuestFrameDetailPanel:IsShown() then return ReadDetail() end
	if QuestFrameGreetingPanel:IsShown() then return ReadGreeting() end
end
