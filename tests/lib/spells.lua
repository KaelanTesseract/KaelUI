-- The spellbook and the talents. (After bags.lua, loot.lua, talk.lua, character.lua.)
return function(G)
	local W = G.W
	local note = function(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	PlayerSpellsFrame = W.CreateFrame("Frame", "PlayerSpellsFrame", UIParent)
	PlayerSpellsFrame:Hide()
	for _, key in ipairs({ "SpellBookFrame", "TalentsFrame" }) do
		PlayerSpellsFrame[key] = W.CreateFrame("Frame", nil, PlayerSpellsFrame)
		PlayerSpellsFrame[key]:Hide()
	end
	function PlayerSpellsFrame:IsInspecting() return G.inspecting == true end
	function G.open(page) -- (the game: first the page, then the window)
		for _, key in ipairs({ "SpellBookFrame", "TalentsFrame" }) do PlayerSpellsFrame[key]:SetShown(key == page) end
		PlayerSpellsFrame:Show()
		G.tick()
	end
	local hide = HideUIPanel
	function HideUIPanel(frame)
		if frame ~= PlayerSpellsFrame then return hide(frame) end
		assert(not InCombatLockdown(), "blocked")
		frame:Hide()
	end

	Enum.SpellBookSpellBank, Enum.SpellBookItemType = { Player = 0, Pet = 1 }, { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
	-- { name, id, rank, low, future level, passive }
	G.book = {
		{ "Allgemein", { { "Angriff", 6603 }, { "Zähigkeit", 20550, passive = true } } },
		{ "Elementar", { { "Blitzschlag", 403, "Rang 1", low = true }, { "Blitzschlag", 529, "Rang 2" }, { "Kettenblitz", 421, "Rang 1", future = 32 } } },
		{ "Wiederherstellung", { { "Welle der Heilung", 331, "Rang 1" } } },
	}
	G.pet = { { "Knurren", 2649, "Rang 1" } }
	local function at(slot, bank)
		if bank == 1 then return G.pet[slot] end
		for _, line in ipairs(G.book) do if slot <= #line[2] then return line[2][slot] end slot = slot - #line[2] end
	end
	C_SpellBook = {
		GetNumSpellBookSkillLines = function() return #G.book end,
		GetSpellBookSkillLineInfo = function(i)
			local offset = 0
			for k = 1, i - 1 do offset = offset + #G.book[k][2] end
			return { name = G.book[i][1], itemIndexOffset = offset, numSpellBookItems = #G.book[i][2], shouldHide = false }
		end,
		GetSpellBookItemInfo = function(slot, bank)
			local s = at(slot, bank)
			return { name = s[1], spellID = s[2], subName = s[3] or "", iconID = s.icon or s[2], isPassive = s.passive == true, isOffSpec = false, itemType = s.future and 2 or bank == 1 and 3 or 1 }
		end,
		IsSpellBookItemLowRank = function(slot, bank) return at(slot, bank).low == true end,
		HasPetSpells = function() return G.pet and #G.pet or nil end,
		GetSpellBookItemLevelLearned = function(slot, bank) return at(slot, bank).future or 1 end,
		GetSpellBookItemPowerCost = function() return { { cost = 105, name = "MANA" } } end,
		GetSpellBookItemDescription = function(slot, bank) return "Says " .. at(slot, bank)[1] end,
		GetSpellBookItemLink = function(slot, bank) return "[" .. at(slot, bank)[1] .. "]" end,
		PickupSpellBookItem = function(slot, bank) note("pick", at(slot, bank)[1]) end,
	}
	MANA = "Mana"
	ChatFrameUtil = ChatFrameUtil or {}
	ChatFrameUtil.InsertLink = function(link) note("link", link) end
	function GameTooltip:SetSpellBookItem(slot, bank) self.book = at(slot, bank)[1] end
	C_Spell = C_Spell or {}
	C_Spell.GetSpellTexture = function(id) return 1, id end
	C_Spell.GetSpellName = function(id) return "Talent " .. id end
	C_Spell.IsSpellPassive = function(id) return id ~= 902 end
	C_Spell.PickupSpell = function(id) note("pick talent", id) end
	C_Spell.GetSpellLink = function(id) return "[talent " .. id .. "]" end

	-- Talents: id -> { group, column, row, most, points, before }
	G.talents = { [1] = { 11, 0, 0, 5, 5 }, [2] = { 11, 2, 0, 1, 0 }, [3] = { 11, 0, 1, 3, 1, 1 }, [4] = { 12, 1, 0, 2, 0 }, [5] = { 12, 2, 1, 5, 0, 4 }, [6] = { 13, 0, 0, 5, 0 } }
	G.free, G.groups, G.active, G.kept = 2, 2, 1, {}
	for id, t in pairs(G.talents) do G.kept[id] = t[5] end
	local function changed() for id, t in pairs(G.talents) do if t[5] ~= G.kept[id] then return true end end return false end
	local function fire() W.fireEvent("TRAIT_NODE_CHANGED", 1) end
	C_SpecializationInfo = {
		GetActiveSpecGroup = function() return G.active end,
		GetCombatConfigIDForSpecGroup = function(i) if i <= G.groups then return 100 + i end end,
		SetActiveSpecGroup = function(i) note("use", i) end,
	}
	function GetNumSpecGroups() return G.groups end
	C_ClassTalents = {
		CanChangeTalents = function() if InCombatLockdown() then return false, false, "Not in a fight" end return true, true end,
		CommitConfig = function() note("apply") for id, t in pairs(G.talents) do G.kept[id] = t[5] end return true end,
	}
	local function before(t) return not t[6] or G.talents[t[6]][5] == G.talents[t[6]][4] end
	C_Traits = {
		GetConfigInfo = function(config) return { ID = config, treeIDs = { 7 } } end,
		GetGroupDisplayInfoByTreeID = function() return { { groupID = 11, displayName = "Elementar", icon = 1 }, { groupID = 12, displayName = "Verstärkung", icon = 2 }, { groupID = 13, displayName = "Wiederherstellung", icon = 3 } } end,
		GetGroupCurrencyInfo = function(_, ids)
			local list = {}
			for i, id in ipairs(ids) do
				local spent = 0
				for _, t in pairs(G.talents) do if t[1] == id then spent = spent + t[5] end end
				list[i] = { traitNodeGroupID = id, currencyInfos = { { spent = spent } } }
			end
			return list
		end,
		GetTreeNodes = function() local ids = {} for id in pairs(G.talents) do ids[#ids + 1] = id end table.sort(ids) return ids end,
		GetNodeInfo = function(config, id)
			local t = G.talents[id]
			local points = config == 100 + G.active and t[5] or 0
			local edges = {}
			for other, o in pairs(G.talents) do if o[6] == id then edges[1] = { targetNode = other, isActive = before(o) } end end
			return { ID = id, posX = (t[1] - 11) * 4000 + t[2] * 600, posY = 1500 + t[3] * 600, groupIDs = { 99, t[1] }, isVisible = true, currentRank = points, ranksPurchased = points, maxRanks = t[4],
				entryIDs = { 1000 + id }, visibleEdges = edges, conditionIDs = t[3] > 0 and { id } or {}, meetsEdgeRequirements = before(t), canPurchaseRank = G.free > 0 and points < t[4] and before(t), canRefundRank = points > G.kept[id] }
		end,
		GetEntryInfo = function(_, entry) return { definitionID = entry + 1000 } end,
		GetDefinitionInfo = function(id) return { spellID = id - 2000 + 900 } end,
		GetTraitDescription = function(entry, rank) return ("Does %d, %d times."):format(entry, rank) end,
		GetConditionInfo = function(_, id) return { isMet = G.talents[id][5] > 0, tooltipText = "5 more points" } end,
		GetTreeCurrencyInfo = function() return { { quantity = G.free } } end,
		ConfigHasStagedChanges = changed,
		IsReadyForCommit = function() return true end,
		PurchaseRank = function(_, id) G.talents[id][5], G.free = G.talents[id][5] + 1, G.free - 1 fire() return true end,
		RefundRank = function(_, id) G.talents[id][5], G.free = G.talents[id][5] - 1, G.free + 1 fire() return true end,
		RollbackConfig = function() for id, t in pairs(G.talents) do G.free = G.free + t[5] - G.kept[id] t[5] = G.kept[id] end fire() return true end,
	}
	local create = CreateFrame
	function CreateFrame(...) -- (lines between the talents)
		local frame = create(...)
		function frame:CreateLine(_, layer)
			local line = self:CreateTexture(nil, layer)
			function line:SetThickness(v) self.thick = v end
			function line:SetStartPoint(point, to) self.from = { point, to } end
			function line:SetEndPoint(point, to) self.to = { point, to } end
			return line
		end
		return frame
	end
end
