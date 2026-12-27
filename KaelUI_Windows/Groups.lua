-- What the group finder knows, read into plain lists for GroupsWindow.lua: the kinds, the places of a kind, who is looking, and our own listing.
-- (Forever has the plain finder: everyone lists themselves or their group; one whispers or invites, nobody applies.)
local _, M = ...
local L = KaelUI.L

local function Name(info) return info.shortName ~= "" and info.shortName or info.fullName end

-- Our own listing, or nil. (In a boss fight the game keeps it secret.)
function M.OwnListing()
	if M.PeopleQuiet() or not C_LFGList.HasActiveEntryInfo() then return end
	return C_LFGList.GetActiveEntryInfo()
end

function M.MayList() return not IsInGroup(LE_PARTY_CATEGORY_HOME) or UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME) end
function M.AllLevels() return GetCVarBool("disableSuggestedLevelActivityFilter") end

-- The places of a kind that suit the level (and what our listing names, in any case).
local function Fitting(kind, group)
	local fit, own, level, all = {}, M.OwnListing(), UnitLevel("player"), M.AllLevels()
	for _, id in ipairs(C_LFGList.GetAvailableActivities(kind, group)) do
		local info = C_LFGList.GetActivityInfoTable(id)
		if info then
			local low, high = info.minLevelSuggestion, info.maxLevelSuggestion
			if all or not (low > 0 and low > level or high > 0 and high < level) or own and tContains(own.activityIDs, id) then
				fit[#fit + 1] = { id = id, name = Name(info), low = low, high = high, order = info.orderIndex }
			end
		end
	end
	table.sort(fit, function(a, b) -- (the game's order: the high ones first)
		if a.order ~= b.order then return a.order > b.order end
		if a.high ~= b.high then
			if a.high == 0 or b.high == 0 then return a.high == 0 end
			return a.high > b.high
		end
		if a.low ~= b.low then return a.low > b.low end
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
	return fit
end

-- { id, name, whole (always all of it, and a description is a must) }
function M.GroupKinds()
	local kinds = {}
	for _, id in ipairs(C_LFGList.GetAvailableCategories()) do
		if #Fitting(id) > 0 then
			local info = C_LFGList.GetLfgCategoryInfo(id)
			kinds[#kinds + 1] = { id = id, name = info.name, whole = info.autoChooseActivity }
		end
	end
	return kinds
end

-- { name (nil: without one), places = { { id, name, low, high } } }
function M.GroupPlaces(kind)
	local parts = {}
	local free = Fitting(kind, 0)
	if #free > 0 then parts[1] = { order = -math.huge, places = free } end
	for _, group in ipairs(C_LFGList.GetAvailableActivityGroups(kind)) do
		local name, order = C_LFGList.GetActivityGroupInfo(group)
		local places = group ~= 0 and Fitting(kind, group) or {}
		if #places > 0 then parts[#parts + 1] = { name = name, order = order or 0, places = places } end
	end
	table.sort(parts, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return (a.name or "") < (b.name or "")
	end)
	return parts
end

-- What a list of places is called, and how many may come along.
local function Words(ids, match)
	local names, most = {}, 0
	for _, id in ipairs(ids) do
		local info = C_LFGList.GetActivityInfoTable(id)
		if info then
			most = math.max(most, info.maxNumPlayers)
			if not match or match[id] then names[#names + 1] = Name(info) end
		end
	end
	return names, most
end

-- Who is looking: groups and single players, those who want what we want first, then the newest. picks: only those with one of these places.
function M.GroupsFound(picks)
	local groups, alone = {}, {}
	if M.PeopleQuiet() then return groups, alone end
	local own, mine = M.OwnListing(), {}
	for _, id in ipairs(own and own.activityIDs or {}) do mine[id] = true end
	local _, found = C_LFGList.GetFilteredSearchResults()
	for _, id in ipairs(found) do
		local info = C_LFGList.GetSearchResultInfo(id)
		local wanted, match = info and (not next(picks) or info.hasSelf), false
		for _, place in ipairs(info and info.activityIDs or {}) do
			wanted, match = wanted or picks[place], match or mine[place] or false
		end
		if wanted then
			local solo = info.numMembers <= 1
			local leader = solo and C_LFGList.GetSearchResultPlayerInfo(id, 1) or C_LFGList.GetSearchResultLeaderInfo(id)
			local names, most = Words(info.activityIDs, match and mine)
			local one = { id = id, name = info.leaderName, class = leader and leader.classFilename, level = solo and leader and leader.level, solo = solo, count = info.numMembers, most = most,
				places = names, comment = info.comment, welcome = info.newPlayerFriendly, gone = info.isDelisted, self = info.hasSelf, match = match, age = info.age or 0 }
			if solo then
				local roles = leader and leader.lfgRoles or {}
				one.roles = { TANK = roles.tank and 1 or nil, HEALER = roles.healer and 1 or nil, DAMAGER = roles.dps and 1 or nil }
			else
				local counts = C_LFGList.GetSearchResultMemberCounts(id) or {}
				one.roles = { TANK = counts.TANK or 0, HEALER = counts.HEALER or 0, DAMAGER = counts.DAMAGER or 0 }
			end
			table.insert(solo and alone or groups, one)
		end
	end
	for _, list in ipairs({ groups, alone }) do
		table.sort(list, function(a, b)
			if a.self ~= b.self then return a.self end
			if a.gone ~= b.gone then return b.gone end
			if a.match ~= b.match then return a.match end
			if a.age ~= b.age then return a.age < b.age end
			return a.id < b.id
		end)
	end
	return groups, alone
end

function M.GroupPeople(id, count)
	local people = {}
	for i = 1, count do people[#people + 1] = C_LFGList.GetSearchResultPlayerInfo(id, i) end
	return people
end

-- Only after a click: the game wants one for a search.
function M.FindGroups(kind, picks)
	local ids = {}
	for _, part in ipairs(M.GroupPlaces(kind)) do
		for _, place in ipairs(part.places) do if not next(picks) or picks[place.id] then ids[#ids + 1] = place.id end end
	end
	C_LFGList.Search(kind, 0, 0, nil, false, nil, ids)
end

-- Why we can't be listed like this, or nil. style: the play style; bare: nothing is written in the description
function M.ListingFault(kind, picks, style, bare)
	if M.PeopleQuiet() then return L["The game allows no messages right now."] end
	if not M.MayList() then return L["Only the leader can list your group."] end
	local n, least, most = 0, nil, Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY
	for id in pairs(picks) do
		n = n + 1
		local info = C_LFGList.GetActivityInfoTable(id)
		if info and info.maxNumPlayers > 0 then least = math.min(least or info.maxNumPlayers, info.maxNumPlayers) end
	end
	if n == 0 then return L["Choose on the left what you want to do."] end
	if n > most then return L["At most %d at once, you chose %d."]:format(most, n) end
	if IsInGroup(LE_PARTY_CATEGORY_HOME) and least and GetNumGroupMembers(LE_PARTY_CATEGORY_HOME) >= least then return L["Your group is full for this: %d is the most."]:format(least) end
	if not style and not C_LFGList.HasActiveEntryInfo() then return L["Choose how you like to play."] end
	if kind and kind.whole and bare then return L["Write what you are up to."] end
end

-- Only after a click. True if the game took it.
function M.ListUs(picks, style, welcome)
	local ids = {}
	for id in pairs(picks) do ids[#ids + 1] = id end
	table.sort(ids)
	local own = M.OwnListing()
	if own then return C_LFGList.UpdateListing({ activityIDs = ids, newPlayerFriendly = welcome, voiceMode = own.voiceMode }) end
	return C_LFGList.CreateListing({ activityIDs = ids, newPlayerFriendly = welcome, generalPlaystyle = style })
end
