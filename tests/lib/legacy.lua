-- The game's Legacy window. G.challenges[id] = { group, name, text, points, done, mine, criteria = { { text, kind, done, now, most, asset, words } } }; G.legacy[tree][node]. After character.lua.
return function(G)
	local W = G.W
	Constants = Constants or {}
	Constants.LegacyConsts = { LEGACY_REWARD_TRACK_FACTION_ID = 2802, LEGACY_POINTS_TRAIT_CURRENCY_ID = 4225 }
	Enum.ContentTrackingType = { Appearance = 0, Mount = 1, Achievement = 2 }
	Enum.ContentTrackingStopType = { Invalidated = 0, Collected = 1, Manual = 2 }
	Enum.TraitNodeType = { Single = 0, Tiered = 1, Selection = 2, SubTreeSelection = 3 }
	EVALUATION_TREE_FLAG_PROGRESS_BAR = 1
	LEGACY_BUTTON, LEGACY_POINTS_CURR_MAX, LEGACY_NO_CHALLENGES = "Legacy", "Legacy Points %d / %d", "There are no results with your current filters."
	function UnitClass() return "Shaman", "SHAMAN", 7 end
	function FormatShortDate(d, m, y) return ("%02d.%02d.%02d"):format(d, m, y) end
	function IsModifiedClick(what) return G.modified == what end
	bit = bit or require("bit")
	local groups = { { 10, "Classes", -1 }, { 11, "Shaman", 10 }, { 12, "Mage", 10 }, { 20, "Dungeons", -1 } }
	G.challenges = {
		[1] = { 11, "Totem master", "Place 100 totems.", 5, false, false, criteria = { { "Totems placed", 0, false, 40, 100, 0, "40/100" } } },
		[2] = { 11, "Healer", "Heal somebody.", 10, true, true, reward = "Title: Healer", date = { 3, 12, 26 }, criteria = {} },
		[3] = { 12, "Fire", "Burn.", 5, true, false, by = "Jaina", criteria = {} },
		[4] = { 20, "All of them", "Finish these dungeons.", 20, false, false, criteria = { { "", 8, true, 0, 1, 5 }, { "", 8, false, 0, 1, 6 }, { "Boss", 0, false, 0, 1, 0 } } },
		[5] = { 20, "Deadmines", "Defeat VanCleef.", 5, true, true, date = { 20, 11, 26 }, criteria = {} },
		[6] = { 20, "Shadowfang", "Defeat Arugal.", 5, false, false, criteria = {} },
		[7] = { 20, "Only for others", "Never seen.", 5, false, false, criteria = {} },
	}
	local function of(group)
		local list = {}
		for id, c in pairs(G.challenges) do if c[1] == group then list[#list + 1] = id end end
		table.sort(list, function(a, b) local x, y = G.challenges[a][5], G.challenges[b][5] if x ~= y then return x end return a < b end)
		return list
	end
	function GetCategoryList() local ids = {} for i, g in ipairs(groups) do ids[i] = g[1] end return ids end
	function GetCategoryInfo(id) for _, g in ipairs(groups) do if g[1] == id then return g[2], g[3], 0 end end end
	function GetCategoryNumAchievements(id) local n, done = 0, 0 for _, own in ipairs(of(id)) do n = n + 1 if G.challenges[own][5] then done = done + 1 end end return n, done, n - done end
	function GetAchievementInfo(id, i)
		if i then id = of(id)[i] end
		local c = G.challenges[id]
		if not c then return end
		local d = c.date or {}
		return id, c[2], 10, c[5], d[2], d[1], d[3], c[3], 0, 100 + id, c.reward or "", false, c[6], c.by or ""
	end
	function GetAchievementNumCriteria(id) return #G.challenges[id].criteria end
	function GetAchievementCriteriaInfo(id, i)
		local c = assert(G.challenges[id].criteria[i], "no such criterion")
		return c[1], c[2], c[3], c[4], c[5], "", c[7] and 1 or 0, c[6], c[7] or "", 1
	end
	function GetAchievementLink(id) return "[" .. G.challenges[id][2] .. "]" end
	local found = {}
	function SetAchievementSearchString(text)
		assert(text == "")
		found = {}
		C_Timer.After(0, function() for id = 1, 6 do found[id] = id end W.fireEvent("ACHIEVEMENT_SEARCH_UPDATED") end)
		return true
	end
	function GetNumFilteredAchievements() return #found end
	function GetFilteredAchievementID(i) return found[i] end
	G.watched = {}
	C_ContentTracking = {
		GetTrackedIDs = function() local list = {} for id in pairs(G.watched) do list[#list + 1] = id end return list end,
		IsTracking = function(_, id) return G.watched[id] or false end,
		StartTracking = function(_, id) G.watched[id] = true end,
		StopTracking = function(_, id) G.watched[id] = nil end,
	}
	ContentTrackingUtil = { DisplayTrackingError = function() end }
	LegacyChallengeDefaultCategories = { SHAMAN = 11 }
	G.level = 15
	C_MajorFactions = {
		GetCurrentRenownLevel = function() return G.level end,
		GetRenownLevels = function() return { { level = 10 }, { level = 25 }, { level = 50 } } end,
		GetRenownRewardsForLevel = function(_, level) return { { itemID = level, name = "Prize " .. level, icon = level, description = "Something nice." } } end,
	}
	RenownRewardUtil = { GetRenownRewardInfo = function(own) return own.icon, own.name, own.description end }

	LegacyTreeData = { { treeID = 1187, name = "Professions" }, { treeID = 1188, name = "Adventure" }, { treeID = 1189, name = "Resourcefulness" } }
	-- node: column, row, most, points, before; choice = its entries
	G.legacy = { [1187] = { [1] = { 0, 0, 1, 1 }, [2] = { 1, 0, 3, 0 }, [3] = { 0, 1, 2, 0, 1 }, [4] = { 1, 1, 1, 0, choice = { 41, 42 } } }, [1188] = { [5] = { 0, 0, 1, 0 } }, [1189] = {} }
	G.coins, G.did = 3, {}
	local kept = {}
	local function each(run) for _, tree in pairs(G.legacy) do for id, n in pairs(tree) do run(n, id) end end end
	each(function(n, id) kept[id] = n[4] end)
	local function node(id) for tree, list in pairs(G.legacy) do if list[id] then return list[id], tree, list end end end
	local function fire() W.fireEvent("TRAIT_NODE_CHANGED", 1) end
	local function ready(id) local n, _, list = node(id) return not n[5] or list[n[5]][4] == list[n[5]][3] end
	C_Spell = C_Spell or {}
	C_Spell.GetSpellTexture = function(id) return 1, id end
	C_Spell.GetSpellName = function(id) return "Talent " .. id end
	C_Spell.GetSpellLink = function(id) return "[talent " .. id .. "]" end
	C_Traits = {
		GetConfigIDByTreeID = function(tree) if not G.locked then return tree + 5000 end end,
		GetTraitCurrencyForAchievement = function(_, id) return G.challenges[id][4] end,
		GetMaxAvailableTraitCurrency = function() return 300 end,
		GetTreeNodes = function(tree) local ids = {} for id in pairs(G.legacy[tree]) do ids[#ids + 1] = id end table.sort(ids) return ids end,
		GetNodeInfo = function(config, id)
			local n, tree, list = node(id)
			assert(config == tree + 5000, "another tree's config")
			local edges, entries = {}, n.choice or { id * 10 + 1 }
			for other, o in pairs(list) do if o[5] == id then edges[#edges + 1] = { targetNode = other, isActive = ready(other) } end end
			return { ID = id, type = n.choice and 2 or 0, posX = n[1] * 600, posY = n[2] * 600, isVisible = true, currentRank = n[4], ranksPurchased = n[4], maxRanks = n[3], entryIDs = entries, activeEntry = n[4] > 0 and { entryID = n.entry or entries[1], rank = n[4] } or nil,
				visibleEdges = edges, conditionIDs = {}, meetsEdgeRequirements = ready(id), canPurchaseRank = G.coins > 0 and n[4] < n[3] and ready(id), canRefundRank = n[4] > 0 }
		end,
		GetEntryInfo = function(_, entry) return { definitionID = entry } end,
		GetDefinitionInfo = function(id) return { spellID = id } end,
		GetTraitDescription = function(entry, rank) return ("Does %d, %d times."):format(entry, rank) end,
		GetConditionInfo = function() end,
		GetNodeCost = function() return { { ID = 1, amount = 1 } } end,
		GetTreeInfo = function() return { cannotRefund = false } end,
		GetTreeCurrencyInfo = function() return { { quantity = G.coins } } end,
		ConfigHasStagedChanges = function() local yes = false each(function(n, id) if n[4] ~= kept[id] then yes = true end end) return yes end,
		IsReadyForCommit = function() return true end,
		PurchaseRank = function(_, id) node(id)[4], G.coins = node(id)[4] + 1, G.coins - 1 fire() return true end,
		RefundRank = function(_, id) node(id)[4], G.coins = node(id)[4] - 1, G.coins + 1 fire() return true end,
		SetSelection = function(_, id, entry)
			local n = node(id)
			local points = entry and 1 or 0
			G.coins = G.coins + n[4] - points
			n[4], n.entry = points, entry
			fire()
			return true
		end,
		RollbackConfig = function() each(function(n, id) G.coins = G.coins + n[4] - kept[id] n[4] = kept[id] end) fire() return true end,
		CommitConfig = function() assert(not G.combat) G.did[#G.did + 1] = "commit" each(function(n, id) kept[id] = n[4] end) W.fireEvent("TRAIT_CONFIG_UPDATED", 1) return true end,
		ResetTree = function(_, tree) for _, n in pairs(G.legacy[tree]) do G.coins = G.coins + n[4] n[4] = 0 end fire() return true end,
	}
	local create = CreateFrame
	function CreateFrame(...) -- (lines between the nodes)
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
	function G.openLegacy(number)
		if not LegacySystemFrame then
			LegacySystemFrame = CreateFrame("Frame", "LegacySystemFrame", UIParent)
			LegacySystemFrame:Hide()
			LegacySystemFrame.currentPage = 1
			function LegacySystemFrame:SelectPage(i) self.currentPage = i end
			function LegacySystemFrame:SelectChallenge() end
			W.fireEvent("ADDON_LOADED", "Blizzard_LegacySystem")
		end
		LegacySystemFrame:Show()
		if number then LegacySystemFrame:SelectPage(number) end
		G.tick()
		G.tick()
	end
end
