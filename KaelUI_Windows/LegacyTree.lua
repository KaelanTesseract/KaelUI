-- The Legacy trees: the third page of Legacy.lua. As with the talents, points are only laid out until "Apply" is clicked.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, TOP, ICON, MOST = M.PAD, 980, 82, 40, 76
local window, frame, menu
local at = 1 -- the tree looked at
local sure = false
local nodes, lines = {}, {}

local function Tree() return LegacyTreeData[at].treeID end
local function Config() return C_Traits.GetConfigIDByTreeID(Tree()) end

local function Definition(config, entry)
	local info = entry and C_Traits.GetEntryInfo(config, entry)
	return info and info.definitionID and C_Traits.GetDefinitionInfo(info.definitionID) or {}
end

local function Entry(node) return node.activeEntry and node.activeEntry.entryID or node.entryIDs[1] end
local function Choice(node) return node.type == Enum.TraitNodeType.Selection end

-- ---- one of them under the mouse ----------------------------------------------------------------------------------------------
local function Under(button)
	local node, config = button.node, Config()
	local r, g, b = Style.Color("soft")
	button.hover = true
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	local function Tell(entry, rank)
		local text = C_Traits.GetTraitDescription(entry, rank)
		if text and text ~= "" then GameTooltip:AddLine(text, r, g, b, true) end
	end
	if Choice(node) and not node.activeEntry then
		GameTooltip:AddLine(L["One of these:"], Style.Color("muted"))
		for _, entry in ipairs(node.entryIDs) do
			GameTooltip:AddLine(select(2, M.TraitLook(Definition(config, entry))), Style.Color("ink"))
			Tell(entry, 1)
		end
	else
		local entry = Entry(node)
		GameTooltip:AddLine(select(2, M.TraitLook(Definition(config, entry))), Style.Color("ink"))
		GameTooltip:AddLine(L["%d of %d points"]:format(node.currentRank, node.maxRanks), Style.Color("muted"))
		if entry then
			Tell(entry, math.max(1, node.currentRank))
			if node.currentRank > 0 and node.currentRank < node.maxRanks then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L["Next point:"], Style.Color("muted"))
				Tell(entry, node.currentRank + 1)
			end
		end
	end
	if node.currentRank < node.maxRanks then
		local cost = C_Traits.GetNodeCost(config, node.ID)[1]
		if cost and cost.amount > 0 then GameTooltip:AddLine(L["Costs %d Legacy points"]:format(cost.amount), Style.Color("xp")) end
	end
	if node.currentRank == 0 then
		r, g, b = Style.Color("bad")
		for _, id in ipairs(node.conditionIDs) do
			local condition = C_Traits.GetConditionInfo(config, id, true, LegacyTreeData[at].name)
			if condition and not condition.isMet and condition.tooltipText then GameTooltip:AddLine(condition.tooltipText, r, g, b, true) end
		end
		if not node.meetsEdgeRequirements then GameTooltip:AddLine(L["Needs the talent before it."], r, g, b, true) end
	end
	GameTooltip:Show()
end

local function Again(button)
	sure = false
	M.DrawLegacy()
	if button:IsShown() and button.hover then Under(button) end
end

local function Click(button, mouse)
	local node, config = button.node, Config()
	if IsModifiedClick("CHATLINK") then
		local spell = Definition(config, Entry(node)).spellID
		local link = spell and C_Spell.GetSpellLink(spell)
		if link then ChatFrameUtil.InsertLink(link) end
		return
	end
	if mouse == "RightButton" then
		if not node.canRefundRank then return end
		if Choice(node) then C_Traits.SetSelection(config, node.ID, nil) else C_Traits.RefundRank(config, node.ID) end
	elseif Choice(node) then
		if not (node.canPurchaseRank or node.currentRank > 0) then return end
		local list = {}
		for i, entry in ipairs(node.entryIDs) do list[i] = { text = select(2, M.TraitLook(Definition(config, entry))), value = entry, on = node.activeEntry ~= nil and node.activeEntry.entryID == entry } end
		return menu.Choose(button, list, function(entry)
			C_Traits.SetSelection(config, node.ID, entry)
			Again(button)
		end)
	elseif node.canPurchaseRank then
		C_Traits.PurchaseRank(config, node.ID)
	end
	Again(button)
end

-- ---- drawing ------------------------------------------------------------------------------------------------------------------
local function Node(i)
	local button = nodes[i]
	if button then return button end
	button = CreateFrame("Button", nil, frame)
	nodes[i] = button
	button:SetSize(ICON, ICON)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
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
	return button
end

local function Line(i)
	lines[i] = lines[i] or frame:CreateLine(nil, "BORDER")
	lines[i]:SetThickness(2)
	return lines[i]
end

local function Edges(list) -- the least and the most, and the step between two that differ
	local all = {}
	for i, value in ipairs(list) do all[i] = value end
	local step = M.TraitSteps(all) -- (sorts them)
	return all[1] or 0, all[#all] or 0, step
end

-- Into this height; nil: the page isn't looked at.
function M.DrawLegacyTree(room)
	frame:SetShown(room ~= nil)
	for _, part in ipairs({ window.apply, window.undo, window.reset, window.free }) do part:SetShown(room ~= nil) end
	for i, chip in ipairs(window.trees) do chip:SetShown(room ~= nil and LegacyTreeData ~= nil and LegacyTreeData[i] ~= nil) end
	if not room then return end
	local before
	for i, own in ipairs(LegacyTreeData) do
		local chip = window.trees[i]
		chip.Set(own.name, i == at)
		chip:ClearAllPoints()
		if before then chip:SetPoint("LEFT", before, "RIGHT", 4, 0) else chip:SetPoint("LEFT", window.pages.tree, "RIGHT", 40, 0) end
		before = chip
	end
	local config, tree = Config(), Tree()
	local width = WIDTH - 2 * PAD
	frame:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -TOP)
	frame:SetSize(width, room)
	local list, xs, ys, spent = {}, {}, {}, false
	for _, id in ipairs(config and C_Traits.GetTreeNodes(tree) or {}) do
		local node = C_Traits.GetNodeInfo(config, id)
		if node and node.ID ~= 0 and node.isVisible then
			list[#list + 1], xs[#xs + 1], ys[#ys + 1] = node, node.posX, node.posY
			if node.ranksPurchased > 0 then spent = true end
		end
	end
	local left, right, across = Edges(xs)
	local top, bottom, down = Edges(ys)
	local wide, high = (right - left) / across, (bottom - top) / down
	local stepX, stepY = math.min(MOST, (width - ICON - 40) / math.max(1, wide)), math.min(MOST, (room - ICON - 40) / math.max(1, high))
	local offX, offY = (width - ICON - wide * stepX) / 2, (room - ICON - high * stepY) / 2
	local by, l = {}, 0
	for i, node in ipairs(list) do
		local button = Node(i)
		by[node.ID], button.node = button, node
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", frame, "TOPLEFT", offX + (node.posX - left) / across * stepX, -offY - (node.posY - top) / down * stepY)
		button:SetFrameLevel(frame:GetFrameLevel() + 2)
		button.icon:SetTexture((M.TraitLook(Definition(config, Entry(node)))))
		local has, full, can = node.currentRank > 0, node.currentRank >= node.maxRanks, node.canPurchaseRank
		button.icon:SetDesaturated(not has)
		button.icon:SetAlpha((has or can) and 1 or 0.4)
		UI.Paint(button.edge, full and "xp" or "rep", (has or can) and (full and 0.55 or can and 0.9 or 0.35) or 0)
		UI.Paint(button.plate, "menu", 0.9)
		button.count:SetText(node.currentRank .. "/" .. node.maxRanks)
		button.count:SetTextColor(Style.Color(full and "ink" or (has or can) and "rep" or "muted"))
		button:Show()
	end
	for _, node in ipairs(list) do
		for _, edge in ipairs(node.visibleEdges) do
			local target = by[edge.targetNode]
			if target then
				l = l + 1
				local line = Line(l)
				line:SetStartPoint("CENTER", by[node.ID], 0, 0)
				line:SetEndPoint("CENTER", target, 0, 0)
				line:SetColorTexture(Style.Color(edge.isActive and "xp" or "muted"))
				line:SetAlpha(edge.isActive and 0.7 or 0.35)
				line:Show()
			end
		end
	end
	for i = #list + 1, #nodes do nodes[i]:Hide() end
	for i = l + 1, #lines do lines[i]:Hide() end

	local coins = config and C_Traits.GetTreeCurrencyInfo(config, tree, false)
	coins = coins and coins[1]
	window.free:SetText(coins and L["%d points free"]:format(coins.quantity) or "")
	local changed = config ~= nil and C_Traits.ConfigHasStagedChanges(config)
	local info = config and C_Traits.GetTreeInfo(config, tree)
	window.apply.SetUsable(changed and C_Traits.IsReadyForCommit() and not InCombatLockdown())
	window.undo:SetShown(changed)
	window.reset:SetShown(not changed and not (info and info.cannotRefund))
	window.reset.Word(sure and L["Take all points back?"] or L["Reset"])
	window.reset.SetUsable(spent)
end

function M.CreateLegacyTree(own)
	window = own
	menu = M.Picker(window)
	window.menu, window.nodes, window.lines = menu, nodes, lines
	frame = CreateFrame("Frame", nil, window)
	frame:Hide()
	local back = UI.Shape(frame, "BACKGROUND", "button")
	back:SetAllPoints(frame)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.04) end)
	window.trees = {}
	for i = 1, 3 do
		window.trees[i] = UI.Chip(window, "", function()
			at, sure = i, false
			menu:Hide()
			M.DrawLegacy()
		end)
	end
	window.apply = UI.SmallButton(window, L["Apply"], function()
		local config = Config()
		if config and not InCombatLockdown() then C_Traits.CommitConfig(config) end
		M.DrawLegacy()
	end, true)
	window.apply:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.undo = UI.SmallButton(window, L["Undo"], function()
		local config = Config()
		if config then C_Traits.RollbackConfig(config) end
		M.DrawLegacy()
	end)
	window.undo:SetPoint("RIGHT", window.apply, "LEFT", -6, 0)
	window.reset = UI.SmallButton(window, L["Reset"], function()
		local config = Config()
		if sure and config then
			sure = false
			C_Traits.ResetTree(config, Tree())
		else
			sure = true
		end
		M.DrawLegacy()
	end)
	window.reset:SetPoint("RIGHT", window.apply, "LEFT", -6, 0)
	window.free = UI.Text(window, "body", "xp")
	window.free:SetPoint("BOTTOM", window, "BOTTOM", 0, 17)
	window:HookScript("OnHide", function() sure = false; menu:Hide() end)
end
