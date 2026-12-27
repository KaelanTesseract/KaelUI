-- Takes quests and hands them in. Left to the player: anything with a choice, a price or a consequence, and what can be done
-- again and again (it would eat what one carries). Shift held down pauses it.
-- The game doesn't mark all of these: one that wants things handed over without ever having been in the log is one of them. It is
-- remembered, and so is who asks for it: what such a person offers is chosen by hand.
local _, Q = ...

local AGAIN = 10 -- (seconds before the same quest is chosen from a list once more: a full log would go round in circles)
local tried = {}

local function Try(quest)
	local now = GetTime()
	if tried[quest] and now - tried[quest] < AGAIN then return false end
	tried[quest] = now
	return true
end

local at, open, leave -- who is spoken to; a quest of theirs is open and not dealt with; then the choice is the player's
local function Them()
	local guid = UnitGUID("npc")
	if not guid or issecretvalue(guid) then return "?" end
	return guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)") or guid
end
local function Known() return KaelUI:GetShared("HandIns") end

-- Back at the list without having taken or handed in what was open: not the same again.
local function Hands()
	local them = Them()
	if them ~= at then at, open, leave = them, false, false end
	if open then open, leave = false, true end
	return leave or IsShiftKeyDown()
end
local function Again(id) return id and (Known()[id] or C_QuestLog.IsRepeatableQuest(id)) end

local function Gossip()
	if Hands() then return end
	for _, quest in ipairs(C_GossipInfo.GetActiveQuests()) do
		if quest.isComplete and not (quest.repeatable or Again(quest.questID)) and Try("done" .. quest.questID) then return C_GossipInfo.SelectActiveQuest(quest.questID) end
	end
	if Known()["by" .. at] then return end
	for _, quest in ipairs(C_GossipInfo.GetAvailableQuests()) do
		if not (quest.isTrivial or quest.isIgnored or quest.repeatable or Again(quest.questID)) and Try(quest.questID) then return C_GossipInfo.SelectAvailableQuest(quest.questID) end
	end
end

local function Greeting()
	if Hands() then return end
	for i = 1, GetNumActiveQuests() do
		local title, done = GetActiveTitle(i)
		if done and Try("done" .. title) then return SelectActiveQuest(i) end
	end
	if Known()["by" .. at] then return end
	for i = 1, GetNumAvailableQuests() do
		local trivial, _, again, _, id = GetAvailableQuestInfo(i)
		if not (trivial or again or Again(id)) and Try(GetAvailableTitle(i)) then return SelectAvailableQuest(i) end
	end
end

local function Detail()
	open = true
	if IsShiftKeyDown() or QuestFlagsPVP() then return end
	open = false
	if QuestGetAutoAccept() then AcknowledgeAutoAcceptQuest() else AcceptQuest() end
end

local function Paid() return (GetQuestMoneyToGet() or 0) > 0 or Again(GetQuestID()) end

local function Progress()
	open = true
	local id = GetQuestID()
	if id and id > 0 and not C_QuestLog.IsOnQuest(id) then
		Known()[id] = true
		local them = Them()
		if them ~= "?" then Known()["by" .. them] = true end
	end
	if not IsShiftKeyDown() and IsQuestCompletable() and not Paid() then CompleteQuest() end
end

local function Complete()
	open = true
	local choices = GetNumQuestChoices()
	if not IsShiftKeyDown() and choices <= 1 and not Paid() then
		open = false
		GetQuestReward(choices)
	end
end

Q.On("GOSSIP_SHOW", "quests", Gossip)
Q.On("QUEST_GREETING", "quests", Greeting)
Q.On("QUEST_DETAIL", "quests", Detail)
Q.On("QUEST_PROGRESS", "quests", Progress)
Q.On("QUEST_COMPLETE", "quests", Complete)
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do Q.On(event, "quests", function() open = false end) end
