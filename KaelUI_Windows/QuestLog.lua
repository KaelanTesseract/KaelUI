-- What is in the quest log: the list by zones, and one quest with its goals and rewards.
local _, M = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local COLORS = { [0] = "muted", "rep", "neutral", "warn", "bad" } -- (Enum.RelativeContentDifficulty)
local armed -- the quest whose "Abandon" was clicked once

local function Word(text) return text and text ~= "" and text or nil end

-- The first goal that is still open, in the game's words.
local function Progress(id)
	if C_QuestLog.ReadyForTurnIn(id) or C_QuestLog.IsComplete(id) then return L["Ready to hand in"], true end
	for _, goal in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
		if not goal.finished and Word(goal.text) then return goal.text, false end
	end
	return "", false
end

local function Fits(quest, words)
	if quest.title:lower():find(words, 1, true) or quest.line:lower():find(words, 1, true) then return true end
	for _, goal in ipairs(C_QuestLog.GetQuestObjectives(quest.id) or {}) do
		if goal.text and goal.text:lower():find(words, 1, true) then return true end
	end
	return false
end

-- Returns a list of { name, index, folded, quests = { { id, title, level, color, line, ready, watched } } } and how many there are.
function M.QuestList(words)
	words = Word(strtrim(words or ""):lower())
	local list, count, part = {}, 0, nil
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and info.isHeader then
			part = { name = info.title, index = i, folded = info.isCollapsed and not words, quests = {} }
			list[#list + 1] = part
		elseif info and part and not info.isTask and not info.isBounty and not info.isHidden then
			count = count + 1
			if not part.folded then
				local line, ready = Progress(info.questID)
				local quest = { id = info.questID, title = info.title, level = info.level, line = line, ready = ready, part = part.name,
					color = COLORS[C_PlayerInfo.GetContentDifficultyQuestForPlayer(info.questID)] or "ink",
					watched = C_QuestLog.GetQuestWatchType(info.questID) ~= nil }
				if not words or Fits(quest, words) then part.quests[#part.quests + 1] = quest end
			end
		end
	end
	for i = #list, 1, -1 do
		if #list[i].quests == 0 and not list[i].folded then table.remove(list, i) end
	end
	return list, math.max(count, (select(2, C_QuestLog.GetNumQuestLogEntries()))), C_QuestLog.GetMaxNumQuestsCanAccept()
end

function M.FoldQuests(part)
	if part.folded then ExpandQuestHeader(part.index) else CollapseQuestHeader(part.index) end
end

-- What is folded has to be open to be found.
function M.UnfoldQuests()
	for i = (C_QuestLog.GetNumQuestLogEntries()), 1, -1 do
		local info = C_QuestLog.GetInfo(i)
		if info and info.isHeader and info.isCollapsed then ExpandQuestHeader(i) end
	end
end

-- ---- one quest ------------------------------------------------------------------------------------------------------------------
local function Thing(kind, i, id)
	local read = kind == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
	local name, texture, count, quality, usable = read(i, id)
	return { name = name or "", texture = texture, count = count, quality = quality, usable = usable, link = function() return GetQuestLogItemLink(kind, i) end,
		tip = function() GameTooltip:SetQuestLogItem(kind, i, id) end }
end

local function Rewards(page, id)
	page.choices, page.gifts = {}, {}
	if not C_QuestLog.ShouldShowQuestRewards(id) then return end
	for i = 1, GetNumQuestLogChoices(id, false) do page.choices[i] = Thing("choice", i, id) end
	for i = 1, GetNumQuestLogRewards(id) do page.gifts[i] = Thing("reward", i, id) end
	for _, info in ipairs(C_QuestLog.GetQuestRewardCurrencies(id) or {}) do
		page.gifts[#page.gifts + 1] = { name = info.name, texture = info.texture, count = info.totalRewardAmount, quality = info.quality, usable = true,
			tip = function() GameTooltip:SetCurrencyByID(info.currencyID) end }
	end
	for _, spell in ipairs(C_QuestInfoSystem.GetQuestRewardSpells(id) or {}) do
		local info = C_QuestInfoSystem.GetQuestRewardSpellInfo(id, spell)
		if info then page.gifts[#page.gifts + 1] = { name = info.name, texture = info.texture, usable = true, tip = function() GameTooltip:SetSpellByID(spell) end } end
	end
	local parts, money, xp, honor = {}, GetQuestLogRewardMoney(id), GetQuestLogRewardXP(id), GetQuestLogRewardHonor(id)
	if money and money > 0 then parts[#parts + 1] = UI.Coins(money) end
	if xp and xp > 0 then parts[#parts + 1] = L["%s experience"]:format(BreakUpLargeNumbers(xp)) end
	if honor and honor > 0 then parts[#parts + 1] = L["%s honour"]:format(BreakUpLargeNumbers(honor)) end
	page.more = #parts > 0 and table.concat(parts, ", ") or nil
end

-- Everything about one quest, or nil when it is no longer in the log.
function M.QuestPage(id)
	local index = id and C_QuestLog.GetLogIndexForQuestID(id)
	local info = index and C_QuestLog.GetInfo(index)
	if not info then return end
	if C_QuestLog.GetSelectedQuest() ~= id then C_QuestLog.SetSelectedQuest(id) end -- (the game reads some rewards of the chosen one only)
	local page = { id = id, title = info.title, level = info.level, group = info.suggestedGroup, goals = {} }
	local story, goal = GetQuestLogQuestText(index)
	page.story, page.goal = Word(story), Word(goal)
	for _, own in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
		if Word(own.text) then page.goals[#page.goals + 1] = { text = own.text, done = own.finished } end
	end
	page.ready = select(2, Progress(id))
	for i = index - 1, 1, -1 do
		local above = C_QuestLog.GetInfo(i)
		if above and above.isHeader then page.part = above.title; break end
	end
	Rewards(page, id)
	page.watched = C_QuestLog.GetQuestWatchType(id) ~= nil
	page.share = C_QuestLog.IsPushableQuest(id) and IsInGroup()
	page.drop = C_QuestLog.CanAbandonQuest(id)
	page.armed = armed == id
	return page
end

-- ---- what can be done with it ---------------------------------------------------------------------------------------------------
function M.WatchQuest(id)
	if C_QuestLog.GetQuestWatchType(id) ~= nil then return C_QuestLog.RemoveQuestWatch(id) end
	if C_QuestLog.GetNumQuestWatches() >= Constants.QuestWatchConsts.MAX_QUEST_WATCHES then
		return UIErrorsFrame:AddMessage(OBJECTIVES_WATCH_TOO_MANY, 1, 0.1, 0.1, 1)
	end
	C_QuestLog.AddQuestWatch(id)
end

function M.ShareQuest(id)
	local index = C_QuestLog.GetLogIndexForQuestID(id)
	if index then QuestLogPushQuest(index) end
end

-- The first click asks (and tells what is lost with it), the second does it.
function M.AbandonQuest(id)
	if armed ~= id then
		armed = id
		return
	end
	armed = nil
	C_QuestLog.SetSelectedQuest(id)
	C_QuestLog.SetAbandonQuest()
	if C_QuestLog.GetAbandonQuest() == id then C_QuestLog.AbandonQuest() end
end

function M.LostWithQuest(id)
	C_QuestLog.SetSelectedQuest(id)
	C_QuestLog.SetAbandonQuest()
	local names = {}
	for _, item in ipairs(C_QuestLog.GetAbandonQuestItems() or {}) do names[#names + 1] = C_Item.GetItemInfo(item) end
	return #names > 0 and table.concat(names, ", ") or nil
end

function M.CalmQuest() armed = nil end
