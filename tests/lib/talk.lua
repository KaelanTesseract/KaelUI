-- Someone to talk to, and quests like the game's. Load bags.lua and loot.lua first. G.gossip(), G.quest(page) open the game's windows.
return function(G)
	local W = G.W
	local function note(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function call(name) return function(...) note(name, ...) end end
	for _, name in ipairs({ "SetQuestItem", "SetQuestCurrency", "SetSpellByID" }) do GameTooltip[name] = function(_, a, b) G.tip[#G.tip + 1] = name .. " " .. tostring(a) .. " " .. tostring(b) end end
	local gossip = W.CreateFrame("Frame", "GossipFrame", UIParent)
	gossip:Hide()
	local quest = W.CreateFrame("Frame", "QuestFrame", UIParent)
	quest:Hide()
	local panels = {}
	for _, name in ipairs({ "Greeting", "Detail", "Progress", "Reward" }) do
		panels[name] = W.CreateFrame("Frame", "QuestFrame" .. name .. "Panel", quest)
		_G["QuestFrame" .. name .. "Panel"] = panels[name]
		panels[name]:Hide()
	end
	GossipFrame, QuestFrame = gossip, quest
	G.says = { text = "Hallo.", active = {}, available = {}, options = {} }
	C_GossipInfo = { GetText = function() return G.says.text end, GetActiveQuests = function() return G.says.active end, GetAvailableQuests = function() return G.says.available end,
		GetOptions = function() return G.says.options end, SelectActiveQuest = call("active"), SelectAvailableQuest = call("available"), SelectOptionByIndex = call("option"),
		CloseGossip = function() note("bye") gossip:Hide() end }
	function G.gossip() quest:Hide() gossip:Show() W.fireEvent("GOSSIP_SHOW") G.tick() end
	function G.quest(page)
		gossip:Hide()
		for _, panel in pairs(panels) do panel:Hide() end
		quest:Show()
		panels[page]:Show()
	end
	-- the quest: G.q = { title, text, goal, choices = { ids }, gifts = { ids }, needs = { ids }, money, xp, cost, ready, pvp, auto }
	G.q = {}
	local function things(kind) return G.q[({ choice = "choices", reward = "gifts", required = "needs" })[kind]] or {} end
	function GetTitleText() return G.q.title end
	function GetQuestText() return G.q.text end
	GetProgressText, GetRewardText, GetGreetingText = GetQuestText, GetQuestText, GetQuestText
	function GetObjectiveText() return G.q.goal or "" end
	function GetQuestID() return 77 end
	function GetSuggestedGroupSize() return G.q.group or 0 end
	function GetNumQuestChoices() return #things("choice") end
	function GetNumQuestRewards() return #things("reward") end
	function GetNumQuestItems() return #things("required") end
	function GetNumQuestCurrencies() return 0 end
	function IsQuestItemHidden() return 0 end
	function GetQuestItemInfo(kind, i)
		local id = assert(things(kind)[i])
		return G.things[id][1], 1000 + id, 1, G.things[id][2], G.q.bad ~= id, id
	end
	function GetQuestItemInfoLootType() return 0 end
	function GetQuestItemLink(kind, i) return G.things[things(kind)[i]][1] end
	function GetRewardMoney() return G.q.money or 0 end
	function GetRewardXP() return G.q.xp or 0 end
	function GetRewardHonor() return 0 end
	function GetRewardTitle() return nil end
	function GetRewardSkillPoints() return nil end
	function GetQuestMoneyToGet() return G.q.cost or 0 end
	function IsQuestCompletable() return G.q.ready == true end
	function QuestGetAutoAccept() return G.q.auto == true end
	function QuestFlagsPVP() return G.q.pvp == true end
	function BreakUpLargeNumbers(n) return tostring(n) end
	AcceptQuest, AcknowledgeAutoAcceptQuest, CompleteQuest, GetQuestReward = call("accept"), call("acknowledge"), call("complete"), call("reward")
	function CloseQuest() note("close") quest:Hide() end
	function GetNumActiveQuests() return #G.says.active end
	function GetNumAvailableQuests() return #G.says.available end
	function GetActiveTitle(i) return G.says.active[i].title, G.says.active[i].isComplete end
	function GetAvailableTitle(i) return G.says.available[i].title end
	function IsActiveQuestTrivial() return false end
	function GetAvailableQuestInfo() return false end
	SelectActiveQuest, SelectAvailableQuest = call("greet active"), call("greet available")
	C_QuestOffer = { GetHideRequiredItems = function() return false end, GetQuestRequiredCurrencyInfo = function() end, GetQuestRewardCurrencyInfo = function() end }
	C_QuestInfoSystem = { GetQuestRewardCurrencies = function() return {} end, GetQuestRewardSpells = function() return G.q.spells or {} end,
		GetQuestRewardSpellInfo = function(_, id) return { name = "Zauber " .. id, texture = 500 + id } end }
	C_QuestLog = { ShouldShowQuestRewards = function() return true end }
	C_SpellBook = C_SpellBook or {}
	C_SpellBook.IsSpellInSpellBook = function(id) return id == 9 end
	Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
	G.keys = {}
	function SetOverrideBindingClick(owner, _, key, button)
		assert(not InCombatLockdown() and owner.kind, "a key taken in combat")
		G.keys[key] = button
	end
	function ClearOverrideBindings(owner) assert(not InCombatLockdown() and owner.kind, "a key freed in combat") G.keys = {} end
end
