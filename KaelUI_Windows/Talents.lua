-- The talents: the trees of the class. Points are only laid out until "Apply" is clicked; the game keeps and checks them.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local ICON, TITLE, LINE = 34, 34, 2
local MOST = 58 -- (from one talent to the next, at the most)
local nodes, lines, trees = {}, {}, {} -- (pools)
local group -- which of the two sets of talents is looked at; nil: the one in use
local alone = nil -- (the tree seen where there is room for one)

local function Active() return C_SpecializationInfo.GetActiveSpecGroup() end
local function Group() return group or Active() end
local function Config() return C_SpecializationInfo.GetCombatConfigIDForSpecGroup(Group()) end
local function Own() return Group() == Active() end

-- ---- what the game knows ------------------------------------------------------------------------------------------------------
-- A place in a row of them: the smallest step between two different ones counts as one.
local function Steps(all)
	table.sort(all)
	local near = ((all[#all] or 0) - (all[1] or 0)) / 40
	local step
	for i = 2, #all do
		local gap = all[i] - all[i - 1]
		if gap > near and (not step or gap < step) then step = gap end
	end
	return step or 1
end

function M.Trees()
	local config = Config()
	local info = config and C_Traits.GetConfigInfo(config)
	local tree = info and info.treeIDs[1]
	if not tree then return {} end
	local list, by, ids = {}, {}, {}
	for i, show in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(tree) or {}) do
		list[i] = { name = show.displayName, icon = show.icon, spent = 0 }
		by[show.groupID], ids[i] = list[i], show.groupID
	end
	if #list == 0 then list[1] = { name = UnitClass("player"), spent = 0 } end
	for _, own in ipairs(#ids > 0 and C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
		local first = own.currencyInfos[1]
		if by[own.traitNodeGroupID] and first then by[own.traitNodeGroupID].spent = first.spent end
	end
	for _, id in ipairs(C_Traits.GetTreeNodes(tree)) do
		local node = C_Traits.GetNodeInfo(config, id)
		if node and node.ID ~= 0 and node.isVisible then
			local home = list[1]
			for _, own in ipairs(node.groupIDs) do home = by[own] or home end
			home[#home + 1] = node
		end
	end
	local ys, top = {}, math.huge
	for _, own in ipairs(list) do
		for _, node in ipairs(own) do ys[#ys + 1], top = node.posY, math.min(top, node.posY) end
	end
	local down, across = Steps(ys), nil
	for _, own in ipairs(list) do
		local xs = {}
		for _, node in ipairs(own) do xs[#xs + 1] = node.posX end
		if #xs > 1 then
			local step = Steps(xs) -- (sorts them)
			own.left, own.right = xs[1], xs[#xs]
			if own.right > own.left then across = math.min(across or step, step) end
		else
			own.left, own.right = xs[1] or 0, xs[1] or 0
		end
	end
	across = across or 1
	list.wide, list.high = 0, 0
	for _, own in ipairs(list) do
		own.wide = (own.right - own.left) / across
		list.wide = math.max(list.wide, own.wide)
		for _, node in ipairs(own) do
			node.x, node.y = (node.posX - own.left) / across, (node.posY - top) / down
			list.high = math.max(list.high, node.y)
		end
	end
	local coins = C_Traits.GetTreeCurrencyInfo(config, tree, false)
	list.free = coins and coins[1] and coins[1].quantity or 0
	return list
end

local function Definition(node)
	local entry = node.activeEntry and node.activeEntry.entryID or node.entryIDs[1]
	local info = entry and C_Traits.GetEntryInfo(Config(), entry)
	return info and info.definitionID and C_Traits.GetDefinitionInfo(info.definitionID) or {}, entry
end

local function Look(definition)
	return definition.overrideIcon or definition.spellID and select(2, C_Spell.GetSpellTexture(definition.spellID)),
		definition.overrideName or definition.spellID and C_Spell.GetSpellName(definition.spellID) or ""
end

-- ---- a talent under the mouse --------------------------------------------------------------------------------------------------
local function Says(node, entry)
	local now, after = "", nil
	if entry then
		now = C_Traits.GetTraitDescription(entry, math.max(1, node.currentRank)) or ""
		if node.currentRank > 0 and node.currentRank < node.maxRanks then after = C_Traits.GetTraitDescription(entry, node.currentRank + 1) end
	end
	local missing = {}
	if node.currentRank == 0 then
		for _, id in ipairs(node.conditionIDs) do
			local condition = C_Traits.GetConditionInfo(Config(), id, true, trees[node.tree] and trees[node.tree].word)
			if condition and not condition.isMet and condition.tooltipText then missing[#missing + 1] = condition.tooltipText end
		end
		if not node.meetsEdgeRequirements then missing[#missing + 1] = L["Needs the talent before it."] end
	end
	return now, after, missing
end

local function Under(button)
	button.hover = true
	local node = button.node
	local definition, entry = Definition(node)
	local icon, name = Look(definition)
	local now, after, missing = Says(node, entry)
	local rank = L["%d of %d points"]:format(node.currentRank, node.maxRanks)
	if M.ShowDetails(button, function(details)
		if after then now = now .. "\n\n" .. L["Next point:"] .. "\n" .. after end
		details(icon, name, rank, now, table.concat(missing, "\n"))
	end) then return end
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip:AddLine(name, Style.Color("ink"))
	GameTooltip:AddLine(rank, Style.Color("muted"))
	local r, g, b = Style.Color("soft")
	if now ~= "" then GameTooltip:AddLine(now, r, g, b, true) end
	if after then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L["Next point:"], Style.Color("muted"))
		GameTooltip:AddLine(after, r, g, b, true)
	end
	r, g, b = Style.Color("bad")
	for _, text in ipairs(missing) do GameTooltip:AddLine(text, r, g, b, true) end
	GameTooltip:Show()
end

local function Click(button, mouse)
	local node, config = button.node, Config()
	if IsModifiedClick("CHATLINK") then
		local spell = Definition(node).spellID
		local link = spell and C_Spell.GetSpellLink(spell)
		if link then ChatFrameUtil.InsertLink(link) end
		return
	end
	if not Own() then return end
	if mouse == "RightButton" then
		if node.canRefundRank then C_Traits.RefundRank(config, node.ID) end
	elseif node.canPurchaseRank then
		C_Traits.PurchaseRank(config, node.ID)
	end
	M.DrawSpellWindow()
	if button:IsShown() and button.hover then Under(button) end
end

-- ---- drawing ------------------------------------------------------------------------------------------------------------------
local function Node(i, sheet)
	local button = nodes[i]
	if button then return button end
	button = CreateFrame("Button", nil, sheet)
	nodes[i] = button
	button:SetSize(ICON, ICON)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button.edge = UI.Shape(button, "BACKGROUND", "button")
	button.edge:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
	button.edge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints(button)
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.plate = button:CreateTexture(nil, "OVERLAY")
	button.plate:SetColorTexture(1, 1, 1, 1)
	button.count = UI.Text(button, "tipSmall")
	button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 4, -5)
	button.plate:SetPoint("TOPLEFT", button.count, "TOPLEFT", -2, 1)
	button.plate:SetPoint("BOTTOMRIGHT", button.count, "BOTTOMRIGHT", 2, -1)
	button:SetScript("OnEnter", function() Under(button) end)
	button:SetScript("OnLeave", function() button.hover = false; GameTooltip:Hide() end)
	button:SetScript("OnClick", Click)
	button:SetScript("OnDragStart", function()
		local spell = Definition(button.node).spellID
		if spell and button.node.currentRank > 0 and not InCombatLockdown() and not C_Spell.IsSpellPassive(spell) then C_Spell.PickupSpell(spell) end
	end)
	return button
end

local function Tree(i, sheet)
	local tree = trees[i]
	if tree then return tree end
	tree = CreateFrame("Frame", nil, sheet)
	trees[i] = tree
	tree.back = UI.Shape(tree, "BACKGROUND", "button")
	tree.back:SetAllPoints(tree)
	tree.name = UI.Text(tree, "body")
	tree.name:SetPoint("TOPLEFT", tree, "TOPLEFT", 12, -9)
	tree.spent = UI.Text(tree, "body", "muted")
	tree.spent:SetPoint("TOPRIGHT", tree, "TOPRIGHT", -12, -9)
	return tree
end

local function Line(i, sheet)
	lines[i] = lines[i] or sheet:CreateLine(nil, "BORDER")
	lines[i]:SetThickness(LINE)
	return lines[i]
end

-- Into a room of this size; one: only the chosen tree. Returns the trees and the one seen.
function M.DrawTalents(width, height, one)
	local sheet = M.spells.pane.sheet
	local list = M.Trees()
	local own, n, l = Own(), 0, 0
	if one and not list[alone or 0] then
		alone = 1
		for i, tree in ipairs(list) do if tree.spent > list[alone].spent then alone = i end end
	end
	local gap = 10
	local wide = one and width or (width - gap * (#list - 1)) / math.max(1, #list)
	local across = math.min(MOST, (wide - ICON - 24) / math.max(1, list.wide or 1))
	local down = math.min(MOST, (height - TITLE - ICON - 18) / math.max(1, list.high or 1))
	for i, tree in ipairs(list) do
		local frame = Tree(i, sheet)
		local seen = not one or i == alone
		frame.word = tree.name
		frame:SetShown(seen)
		if seen then
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", sheet, "TOPLEFT", one and 0 or (i - 1) * (wide + gap), 0)
			frame:SetSize(wide, height)
			UI.Paint(frame.back, "ink", 0.04)
			frame.name:SetText(tree.name)
			frame.spent:SetText(tree.spent)
			local left, at = (wide - tree.wide * across - ICON) / 2, {}
			for _, node in ipairs(tree) do
				n = n + 1
				local button = Node(n, sheet)
				at[node.ID], node.tree = button, i
				button.node = node
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", frame, "TOPLEFT", left + node.x * across, -TITLE - 4 - node.y * down)
				button:SetFrameLevel(frame:GetFrameLevel() + 2)
				button.icon:SetTexture((Look((Definition(node)))))
				local has, full, can = node.currentRank > 0, node.currentRank >= node.maxRanks, own and node.canPurchaseRank
				button.icon:SetDesaturated(not has)
				button.icon:SetAlpha((has or can) and 1 or 0.4)
				UI.Paint(button.edge, full and "xp" or "rep", (has or can) and (full and 0.55 or can and 0.9 or 0.35) or 0)
				UI.Paint(button.plate, "menu", 0.9)
				button.count:SetText(node.currentRank .. "/" .. node.maxRanks)
				button.count:SetTextColor(Style.Color(full and "ink" or (has or can) and "rep" or "muted"))
				button:Show()
			end
			for _, node in ipairs(tree) do
				for _, edge in ipairs(node.visibleEdges) do
					local target = at[edge.targetNode]
					if target then
						l = l + 1
						local line = Line(l, sheet)
						line:SetStartPoint("BOTTOM", at[node.ID], 0, 0)
						line:SetEndPoint("TOP", target, 0, 0)
						if math.abs(target.node.y - node.y) < 0.5 then -- (beside each other)
							local right = target.node.x > node.x
							line:SetStartPoint(right and "RIGHT" or "LEFT", at[node.ID], 0, 0)
							line:SetEndPoint(right and "LEFT" or "RIGHT", target, 0, 0)
						end
						line:SetColorTexture(Style.Color(edge.isActive and "rep" or "muted"))
						line:SetAlpha(edge.isActive and 0.7 or 0.35)
						line:Show()
					end
				end
			end
		end
	end
	for i = n + 1, #nodes do nodes[i]:Hide() end
	for i = l + 1, #lines do lines[i]:Hide() end
	for i = #list + 1, #trees do trees[i]:Hide() end
	return list, alone
end

function M.HideTalents()
	for _, pool in ipairs({ nodes, lines, trees }) do for _, piece in ipairs(pool) do piece:Hide() end end
end

function M.TalentTree(i)
	alone = i
	M.DrawSpellWindow()
end

function M.TalentGroup(i)
	group = i ~= Active() and i or nil
	M.DrawSpellWindow()
end

-- What can be done with the points now: changed, may be applied, why not, in use, there are two sets.
function M.TalentState()
	local config, own = Config(), Own()
	local changed = own and config ~= nil and C_Traits.ConfigHasStagedChanges(config)
	local can, add, why = C_ClassTalents.CanChangeTalents()
	return changed, changed and (can or add) and C_Traits.IsReadyForCommit() and not InCombatLockdown(), why, own, GetNumSpecGroups() > 1, Group()
end

function M.ApplyTalents()
	if Own() and not InCombatLockdown() then C_ClassTalents.CommitConfig() end
	M.DrawSpellWindow()
end

function M.UndoTalents()
	local config = Config()
	if Own() and config then C_Traits.RollbackConfig(config) end
	M.DrawSpellWindow()
end

function M.UseTalents()
	if not Own() and not InCombatLockdown() then C_SpecializationInfo.SetActiveSpecGroup(Group()) end
end

M.nodes, M.trees = nodes, trees
M.TraitLook, M.TraitSteps = Look, Steps -- (for LegacyTree.lua)
