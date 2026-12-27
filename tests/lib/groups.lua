-- The group finder for the tests. G.finder: kinds, places, results, own (our listing), roles; text: what stands in the game's description field.
return function(G)
	local W = G.W
	local f = { clicks = 0, text = "", roles = { tank = false, healer = true, dps = false }, cvar = false, results = {}, own = nil,
		kinds = { { 2, "Dungeons" }, { 114, "Raids" }, { 120, "Custom", true } },
		groups = { [2] = { { 10, "Classic", 1 } }, [114] = {}, [120] = {} },
		-- id = { kind, group, name, low, high, order, most }
		places = { [1] = { 2, 10, "Deadmines", 15, 21, 1, 5 }, [2] = { 2, 10, "Wailing Caverns", 17, 24, 2, 5 }, [3] = { 2, 10, "Stratholme", 58, 60, 9, 5 }, [4] = { 2, 0, "Any dungeon", 0, 0, 1, 5 }, [5] = { 114, 0, "Molten Core", 0, 0, 1, 40 }, [6] = { 120, 0, "Custom", 0, 0, 1, 0 } } }
	G.finder = f
	LE_PARTY_CATEGORY_HOME = 1
	function tContains(list, value) for _, own in ipairs(list) do if own == value then return true end end return false end
	Constants = Constants or {}
	Constants.LFGConstsExposed = { GROUP_FINDER_MAX_ACTIVITY_CAPACITY = 16 }
	for i, name in ipairs({ "Learning", "Relaxed", "Competitive", "Carry Offered" }) do _G["GROUP_FINDER_GENERAL_PLAYSTYLE" .. i] = name end
	local cvar, set = GetCVarBool, SetCVar
	function GetCVarBool(name) if name == "disableSuggestedLevelActivityFilter" then return f.cvar end return cvar and cvar(name) end
	function SetCVar(name, value) if name == "disableSuggestedLevelActivityFilter" then f.cvar = value == "1" else set(name, value) end end
	local function say(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function hidden() assert(not C_ChatInfo.InChatMessagingLockdown(), "secret now") end
	local function sorted(ids) local t = {} for i, id in ipairs(ids) do t[i] = id end table.sort(t) return table.concat(t, ",") end
	C_LFGList = {
		HasActiveEntryInfo = function() return f.own ~= nil end,
		GetActiveEntryInfo = function() hidden() return f.own end,
		GetAvailableCategories = function() local t = {} for i, own in ipairs(f.kinds) do t[i] = own[1] end return t end,
		GetLfgCategoryInfo = function(id) for _, own in ipairs(f.kinds) do if own[1] == id then return { name = own[2], autoChooseActivity = own[3] or false } end end end,
		GetAvailableActivities = function(kind, group)
			local t = {}
			for id, own in pairs(f.places) do if own[1] == kind and (not group or own[2] == group) then t[#t + 1] = id end end
			return t
		end,
		GetAvailableActivityGroups = function(kind) local t = {} for i, own in ipairs(f.groups[kind]) do t[i] = own[1] end return t end,
		GetActivityGroupInfo = function(id) for _, list in pairs(f.groups) do for _, own in ipairs(list) do if own[1] == id then return own[2], own[3] end end end end,
		GetActivityInfoTable = function(id)
			local own = f.places[id]
			return own and { shortName = "", fullName = own[3], categoryID = own[1], groupFinderActivityGroupID = own[2], minLevelSuggestion = own[4], maxLevelSuggestion = own[5], orderIndex = own[6], maxNumPlayers = own[7] }
		end,
		Search = function(kind, filter, preferred, _, cross, _, ids)
			assert(filter == 0 and preferred == 0 and cross == false)
			say("search", kind, sorted(ids))
		end,
		GetFilteredSearchResults = function() local t = {} for id in pairs(f.results) do t[#t + 1] = id end table.sort(t) return #t, t end,
		GetSearchResultInfo = function(id)
			hidden()
			local own = f.results[id]
			return own and { searchResultID = id, activityIDs = own.ids, leaderName = own.name, comment = own.comment or "", numMembers = own.people and #own.people or 1, isDelisted = own.gone or false, hasSelf = own.self or false, age = own.age or 60, newPlayerFriendly = own.welcome or false }
		end,
		GetSearchResultLeaderInfo = function(id) hidden() return C_LFGList.GetSearchResultPlayerInfo(id, 1) end,
		GetSearchResultPlayerInfo = function(id, i)
			hidden()
			local own = f.results[id]
			local one = own.people and own.people[i] or own
			return { name = one.name, level = one.level, className = one.class, classFilename = one.class, assignedRole = one.role, lfgRoles = one.roles or { tank = false, healer = false, dps = true }, isLeader = i == 1 }
		end,
		GetSearchResultMemberCounts = function(id)
			local t = { TANK = 0, HEALER = 0, DAMAGER = 0, NOROLE = 0 }
			for _, one in ipairs(f.results[id].people or {}) do t[one.role or "NOROLE"] = t[one.role or "NOROLE"] + 1 end
			return t
		end,
		GetSearchResultEncounterInfo = function(id) return f.results[id].beaten end,
		CreateListing = function(data)
			assert(not f.own and data.generalPlaystyle and type(data.newPlayerFriendly) == "boolean")
			say("list", sorted(data.activityIDs), data.generalPlaystyle)
			if f.refuse then return false end
			f.own = { activityIDs = data.activityIDs, newPlayerFriendly = data.newPlayerFriendly, voiceMode = 2 }
			W.fireEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE", true)
			return true
		end,
		UpdateListing = function(data)
			assert(f.own and data.voiceMode == f.own.voiceMode, "the voice chat got lost")
			say("update", sorted(data.activityIDs))
			f.own.activityIDs, f.own.newPlayerFriendly = data.activityIDs, data.newPlayerFriendly
			W.fireEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE", false)
			return true
		end,
		RemoveListing = function() f.own = nil say("unlist") W.fireEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE") end,
	}
	C_LFGListRoles = { GetRoles = function() return { tank = f.roles.tank, healer = f.roles.healer, dps = f.roles.dps } end,
		SetRoles = function(roles) f.roles = roles W.fireEvent("LFG_LIST_ROLE_UPDATE") return true end }
	function UnitSetRole(unit, role) assert(unit == "player") say("role", role) end
	UnitGroupRolesAssigned = UnitGroupRolesAssigned or function() return "NONE" end
	function InitiateRolePoll() say("poll") end
	function GameTooltip:AddDoubleLine(left, right) assert(left and right) end
	local close = HideUIPanel
	function HideUIPanel(frame) if frame == LFGParentFrame then assert(not G.combat, "closed in a fight") frame:Hide() else close(frame) end end
	function G.openFinder()
		if not LFGParentFrame then
			LFGParentFrame = W.CreateFrame("Frame", "LFGParentFrame", UIParent)
			LFGParentFrame:Hide()
			LFGListingFrame = W.CreateFrame("Frame", "LFGListingFrame", LFGParentFrame)
			LFGListingFrame.ActivityView = W.CreateFrame("Frame", nil, LFGListingFrame)
			LFGListingComment = W.CreateFrame("ScrollFrame", "LFGListingComment", LFGListingFrame.ActivityView)
			LFGListingComment:SetSize(394, 47)
			LFGListingComment:SetPoint("BOTTOM", LFGListingFrame.ActivityView, "BOTTOM", 0, 19)
			LFGListingComment.TopTex = LFGListingComment:CreateTexture()
			LFGListingComment.EditBox = W.CreateFrame("EditBox", nil, LFGListingComment)
			LFGListingComment.EditBox:SetWidth(376)
			local font = {}
			-- (its own font object: given back to it, the real game crashes)
			function LFGListingComment.EditBox:GetFontObject() return font end
			function LFGListingComment.EditBox:SetFontObject(own) assert(own ~= font, "STACK_OVERFLOW: the game is gone") end
			LFGListingComment.EditBox.font, LFGListingComment.EditBox.textColor = { "Fonts\\GAME.TTF", 12 }, { 1, 0.9, 0.8 }
			function LFGListingComment.EditBox:GetFont() return self.font[1], self.font[2], "" end
			function LFGListingComment.EditBox:GetTextColor() return unpack(self.textColor) end
			function LFGListingComment.EditBox:SetText() error("the game forbids that") end
			function LFGListingComment.EditBox:GetText() return f.text end
			W.fireEvent("ADDON_LOADED", "Blizzard_GroupFinder_VanillaStyle")
		end
		LFGParentFrame:Show()
		G.tick()
	end
end
