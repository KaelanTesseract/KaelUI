-- The Legacy window: what Forever has made of the achievements. Three pages: the challenges, what their points bring, and the trees
-- they are spent in (LegacyTree.lua).
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, TOP, ROOM, FOOT = M.PAD, 980, 82, 520, 48
local LEFT, LINE, ROW, CRITERION = 236, 27, 54, 20
local RIGHT = PAD + LEFT + 18
local WIDE = WIDTH - RIGHT - PAD - 6
local LATEST, TRACKED = "latest", "tracked" -- (two lists of ours above the game's)
local PAGES = { "rewards", "challenges", "tree" } -- (as the game numbers them)

local window
local flipped = false
local page = "challenges"
local book -- every challenge: [id], .groups (as the game sorts them), .all
local chosen, open -- the group and the challenge looked at
local unfolded = {}
local filter, search = "all", ""
local groups, rows, prizes = {}, {}, {}

local function Faction() return Constants.LegacyConsts.LEGACY_REWARD_TRACK_FACTION_ID end
local function Points() return C_MajorFactions.GetCurrentRenownLevel(Faction()) or 0 end

-- ---- what the game knows ------------------------------------------------------------------------------------------------------
local function Read()
	local found = {}
	for i = 1, GetNumFilteredAchievements() do
		local id = GetFilteredAchievementID(i)
		if id then found[id] = true end
	end
	local all = next(found) == nil -- (its list comes a moment later)
	book = { groups = {}, all = {}, by = {} }
	for _, id in ipairs(GetCategoryList()) do
		local name, parent = GetCategoryInfo(id)
		local group = { id = id, name = name, parent = parent, list = {}, below = {}, done = 0, total = 0 }
		book.by[id] = group
		for i = 1, (GetCategoryNumAchievements(id)) do
			local own, title, _, completed, month, day, year, text, _, icon, reward, _, mine, earnedBy = GetAchievementInfo(id, i)
			if own and (all or found[own]) then
				local one = {
					id = own, name = title, text = text or "", icon = icon, reward = reward, done = completed and mine, by = completed and not mine and earnedBy ~= "" and earnedBy or nil, group = group,
					points = C_Traits.GetTraitCurrencyForAchievement(Constants.LegacyConsts.LEGACY_POINTS_TRAIT_CURRENCY_ID, own) or 0,
				}
				if one.done and day then one.date, one.order = FormatShortDate(day, month, year), year * 10000 + month * 100 + day end
				group.list[#group.list + 1] = one
				book.all[#book.all + 1], book[own] = one, one
			end
		end
	end
	for _, id in ipairs(GetCategoryList()) do
		local group = book.by[id]
		local above = book.by[group.parent]
		local into = above and above.below or book.groups
		into[#into + 1] = group
		local done = 0
		for _, one in ipairs(group.list) do if one.done then done = done + 1 end end
		local own = group
		while own do
			own.done, own.total = own.done + done, own.total + #group.list
			own = book.by[own.parent]
		end
	end
end

local function Tracking(id) return C_ContentTracking.IsTracking(Enum.ContentTrackingType.Achievement, id) end

local function Track(id)
	local kind = Enum.ContentTrackingType.Achievement
	if Tracking(id) then
		C_ContentTracking.StopTracking(kind, id, Enum.ContentTrackingStopType.Manual)
	elseif not book[id].done then
		local why = C_ContentTracking.StartTracking(kind, id)
		if why then ContentTrackingUtil.DisplayTrackingError(why) end
	end
	M.DrawLegacy()
end

-- What has to be done for one: { text, done, now, most } each; and how far it is, as a word.
local function Criteria(id)
	local list, done = {}, 0
	for i = 1, GetAchievementNumCriteria(id) do
		local text, kind, completed, now, most, _, flags, asset, words = GetAchievementCriteriaInfo(id, i)
		local own = { text = text, done = completed }
		if kind == 8 and asset and asset ~= 0 then -- (another challenge)
			own.text = select(2, GetAchievementInfo(asset)) or text
			own.id = asset
		elseif bit.band(flags or 0, EVALUATION_TREE_FLAG_PROGRESS_BAR) ~= 0 then
			own.now, own.most, own.words = now, most, words
		end
		if completed then done = done + 1 end
		list[i] = own
	end
	if #list == 1 then return list, list[1].words end
	return list, #list > 1 and done .. "/" .. #list or nil
end

-- ---- which are seen -----------------------------------------------------------------------------------------------------------
local function Passes(one) return filter == "all" or (filter == "done") == (one.done or false) end

local function Seen()
	local list = {}
	if search ~= "" then
		for _, one in ipairs(book.all) do
			if Passes(one) and (one.name:lower():find(search, 1, true) or one.text:lower():find(search, 1, true)) then list[#list + 1] = one end
		end
	elseif chosen == LATEST then
		for _, one in ipairs(book.all) do if one.order then list[#list + 1] = one end end
		table.sort(list, function(a, b) if a.order ~= b.order then return a.order > b.order end return a.id > b.id end)
		for i = #list, 21, -1 do list[i] = nil end
	elseif chosen == TRACKED then
		for _, id in ipairs(C_ContentTracking.GetTrackedIDs(Enum.ContentTrackingType.Achievement)) do list[#list + 1] = book[id] end
	else
		for _, one in ipairs(book.by[chosen] and book.by[chosen].list or {}) do if Passes(one) then list[#list + 1] = one end end
	end
	return list
end

local function Unfold(group) -- so that it can be seen
	local above = book.by[group.parent]
	while above do
		unfolded[above.id] = true
		above = book.by[above.parent]
	end
end

local function First() -- one's own class, as in the game
	local group = book.by[LegacyChallengeDefaultCategories[select(2, UnitClass("player"))]] or book.groups[1]
	if not group then return end
	Unfold(group)
	unfolded[group.id] = true
	while #group.list == 0 and group.below[1] do group = group.below[1] end
	chosen = group.id
end

local function Find(id)
	local one = book and book[id]
	if not one then return end
	page, search, filter = "challenges", "", "all"
	window.search:SetText("")
	chosen, open = one.group.id, id
	Unfold(one.group)
	M.DrawLegacy()
	for _, row in ipairs(rows) do if row:IsShown() and row.one == one then window.pane.To(row.top) end end
end

-- ---- the groups ---------------------------------------------------------------------------------------------------------------
local function Group(i)
	local row = groups[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.list.sheet)
	groups[i] = row
	row:SetSize(LEFT, LINE - 2)
	row:SetPoint("TOPLEFT", window.list.sheet, "TOPLEFT", 0, -(i - 1) * LINE)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.count = UI.Text(row, "note", "muted")
	row.count:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name = UI.Text(row, "body")
	row.name:SetWordWrap(false)
	function row.Draw() UI.Paint(row.back, "ink", row.on and 0.12 or row.hover and 0.07 or 0) end
	row:SetScript("OnEnter", function() row.hover = true; row.Draw() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Draw() end)
	row:SetScript("OnClick", function()
		local group = book.by[row.key]
		if group and #group.below > 0 then
			unfolded[row.key] = (#group.list > 0 and chosen ~= row.key) or not unfolded[row.key]
		end
		if not group or #group.list > 0 then
			chosen, open = row.key, nil
			window.search:SetText("")
			window.pane.To(0)
		end
		M.DrawLegacy()
	end)
	return row
end

local function DrawGroups(room)
	local n = 0
	local function Put(key, name, count, depth, strong)
		n = n + 1
		local row = Group(n)
		row.key, row.on = key, search == "" and key == chosen
		row.name:SetText(name)
		row.name:ClearAllPoints()
		row.name:SetPoint("LEFT", row, "LEFT", 9 + depth * 14, 0)
		row.name:SetPoint("RIGHT", row.count, "LEFT", -6, 0)
		row.name:SetTextColor(Style.Color((row.on or strong) and "ink" or "soft"))
		row.count:SetText(count)
		row.Draw()
		row:Show()
	end
	Put(LATEST, L["Last earned"], "", 0, true)
	local tracked = #C_ContentTracking.GetTrackedIDs(Enum.ContentTrackingType.Achievement)
	if tracked > 0 or chosen == TRACKED then Put(TRACKED, L["Watched"], tracked, 0, true) end
	local function Level(list, depth)
		for _, group in ipairs(list) do
			if group.total > 0 then
				Put(group.id, group.name, group.done .. "/" .. group.total, depth, depth == 0)
				if unfolded[group.id] then Level(group.below, depth + 1) end
			end
		end
	end
	Level(book.groups, 0)
	for i = n + 1, #groups do groups[i]:Hide() end
	window.list.Place(PAD, TOP, LEFT, room, n * LINE)
end

-- ---- the challenges -----------------------------------------------------------------------------------------------------------
local function Challenge(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.pane.sheet)
	rows[i] = row
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(36, 36)
	row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -7)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.worth = UI.Text(row, "title")
	row.worth:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -6)
	row.state = UI.Text(row, "note", "muted")
	row.state:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -29)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 54, -7)
	row.name:SetPoint("RIGHT", row.worth, "LEFT", -10, 0)
	row.name:SetWordWrap(false)
	row.about = UI.Text(row, "note", "soft")
	row.about:SetPoint("TOPLEFT", row, "TOPLEFT", 54, -29)
	row.reward = UI.Text(row, "note", "xp")
	row.parts = {}
	row.track = UI.SmallButton(row, "", function() Track(row.one.id) end)
	function row.Draw() UI.Paint(row.back, "ink", row.one.id == open and 0.1 or row.hover and 0.08 or 0.04) end
	row:SetScript("OnEnter", function() row.hover = true; row.Draw() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Draw() end)
	row:SetScript("OnClick", function()
		local id = row.one.id
		if IsModifiedClick("CHATLINK") then
			local link = GetAchievementLink(id)
			if link then ChatFrameUtil.InsertLink(link) end
			return
		end
		if IsModifiedClick("QUESTWATCHTOGGLE") then return Track(id) end
		open = open ~= id and id or nil
		M.DrawLegacy()
	end)
	return row
end

local function Part(row, i) -- one thing that has to be done
	local part = row.parts[i]
	if part then return part end
	part = CreateFrame("Button", nil, row)
	row.parts[i] = part
	part:SetHeight(CRITERION - 2)
	part.mark = part:CreateTexture(nil, "ARTWORK")
	part.mark:SetColorTexture(1, 1, 1, 1)
	part.mark:SetSize(6, 6)
	part.mark:SetPoint("LEFT", part, "LEFT", 0, 0)
	part.words = UI.Text(part, "note", "muted")
	part.words:SetPoint("RIGHT", part, "RIGHT", 0, 0)
	part.name = UI.Text(part, "note")
	part.name:SetPoint("LEFT", part, "LEFT", 13, 0)
	part.name:SetPoint("RIGHT", part.words, "LEFT", -6, 0)
	part.name:SetWordWrap(false)
	part.track = part:CreateTexture(nil, "BACKGROUND")
	part.track:SetColorTexture(1, 1, 1, 1)
	part.track:SetHeight(2)
	part.track:SetPoint("BOTTOMLEFT", part, "BOTTOMLEFT", 13, 0)
	part.track:SetPoint("BOTTOMRIGHT", part, "BOTTOMRIGHT", 0, 0)
	part.bar = part:CreateTexture(nil, "ARTWORK")
	part.bar:SetColorTexture(1, 1, 1, 1)
	part.bar:SetHeight(2)
	part.bar:SetPoint("BOTTOMLEFT", part, "BOTTOMLEFT", 13, 0)
	part:SetScript("OnClick", function() if part.own.id then Find(part.own.id) end end)
	return part
end

-- What is under an opened one; returns the height.
local function Inside(row, one, list, down)
	local columns = #list > 1 and 2 or 1
	local wide = (WIDE - 54 - 14 - (columns - 1) * 24) / columns
	for i, own in ipairs(list) do
		local part = Part(row, i)
		part.own = own
		part:SetWidth(wide)
		part:ClearAllPoints()
		part:SetPoint("TOPLEFT", row, "TOPLEFT", 54 + (i - 1) % columns * (wide + 24), -(down + math.floor((i - 1) / columns) * CRITERION))
		part.name:SetText(own.text ~= "" and own.text or one.name)
		part.name:SetTextColor(Style.Color(own.done and "rep" or own.id and "ink" or "soft"))
		part.mark:SetVertexColor(Style.Color(own.done and "rep" or "muted"))
		part.words:SetText(own.words or "")
		local bar = own.most and own.most > 0
		part.track:SetShown(bar)
		part.bar:SetShown(bar and own.now > 0)
		if bar then
			UI.Paint(part.track, "ink", 0.12)
			UI.Paint(part.bar, own.done and "rep" or "mana", 0.9)
			part.bar:SetWidth(math.max(1, (wide - 13) * math.min(1, own.now / own.most)))
		end
		part:EnableMouse(own.id ~= nil)
		part:Show()
	end
	down = down + math.ceil(#list / columns) * CRITERION + (#list > 0 and 6 or 0)
	if not one.done then
		row.track.Word(Tracking(one.id) and L["Stop watching"] or L["Watch"])
		row.track:ClearAllPoints()
		row.track:SetPoint("TOPLEFT", row, "TOPLEFT", 54, -down)
		row.track:Show()
		down = down + 36
	end
	return down + 4
end

local function DrawChallenges(room)
	if not chosen or not (book.by[chosen] or chosen == LATEST or chosen == TRACKED) then First() end
	DrawGroups(room)
	local list, down = Seen(), 0
	for i, one in ipairs(list) do
		local row = Challenge(i)
		row.one, row.top = one, down
		local wide, height = open == one.id, ROW - 4
		local parts, state = {}, nil
		if not one.done or wide then parts, state = Criteria(one.id) end
		row.icon:SetTexture(one.icon)
		row.icon:SetDesaturated(not one.done)
		row.icon:SetAlpha(one.done and 1 or 0.6)
		row.name:SetText(one.name)
		row.name:SetTextColor(Style.Color(one.done and "ink" or "soft"))
		row.worth:SetText(one.points > 0 and one.points or "")
		row.worth:SetTextColor(Style.Color(one.done and "xp" or "muted"))
		row.state:SetText(one.done and (one.date or "") or one.by and L["Earned by %s"]:format(one.by) or state or "")
		row.state:SetTextColor(Style.Color(one.done and "rep" or "muted"))
		row.about:SetText(one.text)
		row.about:SetWordWrap(wide)
		row.about:SetWidth(WIDE - 54 - 14 - math.max(60, row.state:GetStringWidth() + 12))
		for _, part in ipairs(row.parts) do part:Hide() end
		row.track:Hide()
		local reward = wide and one.reward and one.reward ~= ""
		row.reward:SetShown(reward or false)
		if wide then
			height = 29 + math.ceil(row.about:GetStringHeight()) + 8
			if reward then
				row.reward:SetText(one.reward)
				row.reward:ClearAllPoints()
				row.reward:SetPoint("TOPLEFT", row, "TOPLEFT", 54, -height)
				row.reward:SetWidth(WIDE - 68)
				height = height + math.ceil(row.reward:GetStringHeight()) + 8
			end
			height = math.max(ROW - 4, Inside(row, one, parts, height))
		end
		row:SetSize(WIDE, height)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -down)
		row.Draw()
		row:Show()
		down = down + height + 4
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	window.pane.Place(RIGHT, TOP, WIDE, room, down)
	window.none:SetShown(#list == 0)
	window.none:SetText(LEGACY_NO_CHALLENGES)
	for key, chip in pairs(window.filters) do chip.Set(chip.word, key == filter) end
end

-- ---- what the points bring ----------------------------------------------------------------------------------------------------
local function Prize(i)
	local row = prizes[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.track.sheet)
	prizes[i] = row
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.level = UI.Text(row, "title")
	row.level:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -14)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(36, 36)
	row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 74, -8)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 122, -8)
	row.about = UI.Text(row, "note", "soft")
	row.about:SetPoint("TOPLEFT", row, "TOPLEFT", 122, -30)
	row.about:SetWidth(WIDTH - 2 * PAD - 122 - 170)
	row.state = UI.Text(row, "note")
	row.state:SetPoint("TOPRIGHT", row, "TOPRIGHT", -14, -18)
	row:SetScript("OnEnter", function()
		local own = row.own
		if not (own.itemID or own.spellID) then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		if own.itemID then GameTooltip:SetItemByID(own.itemID) else GameTooltip:SetSpellByID(own.spellID) end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

local function DrawRewards(room)
	local points, n, down = Points(), 0, 0
	local wide = WIDTH - 2 * PAD - 8
	local again = function() K.Safe(M.DrawLegacy) end -- (a thing's name has come)
	for _, step in ipairs(C_MajorFactions.GetRenownLevels(Faction()) or {}) do
		for i, own in ipairs(C_MajorFactions.GetRenownRewardsForLevel(Faction(), step.level)) do
			n = n + 1
			local row = Prize(n)
			local icon, name, text = RenownRewardUtil.GetRenownRewardInfo(own, again)
			local has = points >= step.level
			row.own = own
			row.level:SetText(i == 1 and step.level or "")
			row.level:SetTextColor(Style.Color(has and "xp" or "muted"))
			row.icon:SetTexture(icon or 134400)
			row.icon:SetDesaturated(not has)
			row.icon:SetAlpha(has and 1 or 0.6)
			row.name:SetText(name or L["Loading"])
			row.name:SetTextColor(Style.Color(has and "ink" or "soft"))
			row.about:SetText(text or "")
			row.state:SetText(has and L["Reached"] or L["%d more points"]:format(step.level - points))
			row.state:SetTextColor(Style.Color(has and "rep" or "muted"))
			local height = math.max(52, 30 + math.ceil(row.about:GetStringHeight()) + 8)
			row:SetSize(wide, height)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.track.sheet, "TOPLEFT", 0, -down)
			UI.Paint(row.back, "ink", has and 0.08 or 0.04)
			row:Show()
			down = down + height + 4
		end
	end
	for i = n + 1, #prizes do prizes[i]:Hide() end
	window.track.Place(PAD, TOP, wide, room, down)
	window.none:SetShown(n == 0)
	window.none:SetText(L["Loading"])
end

-- ---- the window ---------------------------------------------------------------------------------------------------------------
function M.DrawLegacy()
	if not window or not window:IsShown() then return end
	if not book then Read() end
	local whole = window.Lay(WIDTH, TOP + ROOM + FOOT)
	local room = whole - TOP - FOOT
	window.name:SetText(LEGACY_BUTTON)
	local points, most = Points(), C_Traits.GetMaxAvailableTraitCurrency(Constants.LegacyConsts.LEGACY_POINTS_TRAIT_CURRENCY_ID, false) or 0
	window.score:SetText(LEGACY_POINTS_CURR_MAX:format(points, most))
	window.bar:SetWidth(math.max(1, 180 * (most > 0 and math.min(1, points / most) or 0)))
	for key, chip in pairs(window.pages) do chip.Set(chip.word, key == page) end
	local list = page == "challenges"
	for _, part in ipairs({ window.list, window.pane, window.search, window.filters.all, window.filters.done, window.filters.open }) do part:SetShown(list) end
	window.track:SetShown(page == "rewards")
	window.none:Hide()
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", list and RIGHT + 4 or PAD + 4, -TOP - 8)
	M.DrawLegacyTree(page == "tree" and room or nil)
	if list then DrawChallenges(room) elseif page == "rewards" then DrawRewards(room) end
end

function M.FollowLegacy()
	local game = LegacySystemFrame
	if not game then return end
	local shown = game:IsShown()
	if not shown then flipped, window.closed = false, false end
	local ours = M.DB().legacy ~= "game" and not flipped
	UI.Unseen(game, ours)
	if not (ours and shown) or window.closed then return window:Hide() end
	if not window:IsShown() then
		page = PAGES[game.currentPage] or "challenges"
		book = nil
		window:Show()
		SetAchievementSearchString("") -- (the game makes its list only when it is asked; it comes with ACHIEVEMENT_SEARCH_UPDATED)
	end
	M.DrawLegacy()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(LegacySystemFrame)
end

local function Create()
	window = M.Window("legacy", function() return M.DB().legacy end, function() M.DrawLegacy() end, Close)
	M.legacy = window
	window.groups, window.rows, window.prizes, window.Find = groups, rows, prizes, Find
	window.pages = {}
	local before
	for _, own in ipairs({ { "challenges", "Challenges" }, { "rewards", "Rewards" }, { "tree", "Trees" } }) do
		local chip = UI.Chip(window, "", function()
			page = own[1]
			M.DrawLegacy()
		end)
		chip.word = L[own[2]]
		chip:SetPoint("LEFT", before or window, before and "RIGHT" or "TOPLEFT", before and 4 or PAD - 7, before and 0 or -54)
		window.pages[own[1]], before = chip, chip
	end
	window.score = UI.Text(window.head, "note", "soft")
	window.score:SetPoint("TOPRIGHT", window.head, "TOPRIGHT", -PAD - 30, -10)
	local track = window.head:CreateTexture(nil, "BACKGROUND")
	track:SetColorTexture(1, 1, 1, 1)
	track:SetSize(180, 3)
	track:SetPoint("TOPRIGHT", window.head, "TOPRIGHT", -PAD - 30, -29)
	window.bar = window.head:CreateTexture(nil, "ARTWORK")
	window.bar:SetColorTexture(1, 1, 1, 1)
	window.bar:SetHeight(3)
	window.bar:SetPoint("LEFT", track, "LEFT", 0, 0)
	UI.OnStyle(function()
		UI.Paint(track, "ink", 0.12)
		UI.Paint(window.bar, "xp", 1)
	end)

	window.search = UI.Field(window, L["Search"], function(text)
		text = strtrim(text):lower()
		if text == search then return end
		search, open = text, nil
		window.pane.To(0)
		M.DrawLegacy()
	end)
	window.search:SetHeight(28)
	window.search:SetWidth(200)
	window.search:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -42)
	window.filters, before = {}, nil
	for _, own in ipairs({ { "open", "Open" }, { "done", "Achieved" }, { "all", "All" } }) do -- (from the right)
		local chip = UI.Chip(window, "", function()
			filter = own[1]
			window.pane.To(0)
			M.DrawLegacy()
		end)
		chip.word = L[own[2]]
		chip:SetPoint("RIGHT", before or window.search, "LEFT", before and -4 or -10, 0)
		window.filters[own[1]], before = chip, chip
	end
	window.list = M.Pane(window, function() end)
	window.pane = M.Pane(window, function() end)
	window.track = M.Pane(window, function() end)
	window.none = UI.Text(window, "body", "muted")
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowLegacy()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	M.CreateLegacyTree(window)
	window:HookScript("OnHide", function()
		window.search:ClearFocus()
		GameTooltip:Hide()
	end)
end

local ANEW = { ACHIEVEMENT_EARNED = true, ACHIEVEMENT_SEARCH_UPDATED = true } -- (after these the book is read again)
function M.StartLegacy()
	Create()
	local known, soon = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not LegacySystemFrame then return end
		known = true
		LegacySystemFrame:HookScript("OnShow", function() K.Safe(M.FollowLegacy) end)
		LegacySystemFrame:HookScript("OnHide", function() K.Safe(M.FollowLegacy) end)
		hooksecurefunc(LegacySystemFrame, "SelectPage", function(_, number) -- (a key or a button of the game's leads to one page)
			page = PAGES[number] or page
			K.Safe(M.DrawLegacy)
		end)
		hooksecurefunc(LegacySystemFrame, "SelectChallenge", function(_, id) if window:IsShown() then K.Safe(Find, id) end end) -- (a link in the chat)
		if LegacySystemFrame:IsShown() then K.Safe(M.FollowLegacy) end
	end
	Know()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ACHIEVEMENT_EARNED", "ACHIEVEMENT_SEARCH_UPDATED", "CRITERIA_UPDATE", "CONTENT_TRACKING_UPDATE", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
		"TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED", "TRAIT_TREE_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "CONFIG_COMMIT_FAILED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" and window.closed then
			window.closed = false
			return K.Safe(Close)
		end
		if ANEW[event] then book = nil end
		if soon or not window:IsShown() then return end -- (they come in crowds: drawn once)
		soon = true
		C_Timer.After(event == "CRITERIA_UPDATE" and 0.5 or 0.05, function()
			soon = false
			K.Safe(M.DrawLegacy)
		end)
	end)
end
