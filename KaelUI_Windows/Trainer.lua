-- The trainer in a window of ours: what can be learned now first, the rest by kind, and all of it at once if wanted.
-- The game's window opens as ever but unseen, and ours follows it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, BODY, FOOT, ROW, TITLE, TOP = M.PAD, 540, 540, 48, 46, 26, 74
local SHOW = { { "available", "To learn" }, { "unavailable", "Not yet" }, { "used", "Known" } } -- (the game's filters)

local window
local rows, items, room = {}, {}, 0
local list = {} -- what the trainer has: { index, name, rank, icon, kind, state, cost, needs, unmet, craft }
local chosen -- the name and rank of the chosen one (its number changes whenever something was learned)
local sure -- a new profession was asked for once
local run -- learning all: { tried = { [id] = true }, count }
local flipped = false

local function Tint(key, text)
	local r, g, b = Style.Color(key)
	return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, text)
end
local function IsPet() return C_Trainer.GetTrainerType() == Enum.TrainerType.Pet end

local function Budget()
	if not IsPet() then return GetMoney() end
	local all, used = C_PetInfo.GetPetTrainingPoints()
	return math.max(0, all - used)
end
local function Price(cost) return IsPet() and L["%d points"]:format(cost) or UI.Coins(cost) end

-- ---- reading -----------------------------------------------------------------------------------------------------------------------------
local function Needs(index)
	local words = {}
	local function Add(text, met)
		words[#words + 1] = met and text or Tint("bad", text)
	end
	local _, _, _, level = GetTrainerServiceInfo(index)
	if level and level > 1 then Add(L["Level %d"]:format(level), UnitLevel(IsPet() and "pet" or "player") >= level) end
	local skill, rank, has = GetTrainerServiceSkillReq(index)
	if skill then Add(skill .. " " .. rank, has) end
	for i = 1, GetTrainerServiceNumAbilityReq(index) do
		local ability, known = GetTrainerServiceAbilityReq(index, i)
		if ability then Add(ability, known) end
	end
	return table.concat(words, ", ")
end

local function Read()
	list = {}
	local step = GetTrainerServiceStepIndex()
	local full = select(2, GetProfessions()) ~= nil
	for index = 1, GetNumTrainerServices() do
		local name, state, icon, _, rank, kind = GetTrainerServiceInfo(index)
		if name then
			local cost, craft = GetTrainerServiceCost(index)
			local own = { index = index, name = name, state = state, icon = icon, rank = rank ~= "" and rank or nil, kind = index == step and L["Next rank of the profession"] or kind ~= "" and kind or L["More"],
				cost = cost or 0, craft = craft and state == "available", step = index == step }
			own.id = name .. "/" .. (rank or "")
			own.needs = Needs(index)
			own.full = own.craft and full
			if own.full then own.needs = Tint("bad", L["You already have two professions."]) end
			list[#list + 1] = own
		end
	end
end

local function Chosen()
	for _, own in ipairs(list) do if own.id == chosen then return own end end
end

-- All that can be learned now for the gold there is, the cheapest first; new professions are chosen by hand.
local function Affordable()
	local fit, sum, all = {}, 0, 0
	for _, own in ipairs(list) do
		if own.state == "available" and not own.craft then
			fit[#fit + 1] = own
			all = all + own.cost
		end
	end
	table.sort(fit, function(a, b)
		if a.cost == b.cost then return a.index < b.index end
		return a.cost < b.cost
	end)
	local budget, n = Budget(), 0
	for _, own in ipairs(fit) do
		if sum + own.cost > budget then break end
		sum, n = sum + own.cost, n + 1
	end
	return fit, n, sum, all
end

-- ---- learning -----------------------------------------------------------------------------------------------------------------------------
local function Learn(own)
	if not own or own.state ~= "available" or own.full or own.cost > Budget() then return end
	if own.craft and sure ~= own.id then
		sure = own.id
		return M.DrawTrainer()
	end
	sure = nil
	BuyTrainerService(own.index)
end

-- One after the other: the numbers change each time, so the next one waits for the trainer's new list.
local function Next()
	if not run then return end
	for _, own in ipairs((Affordable())) do
		if not run.tried[own.id] then
			if own.cost > Budget() then break end
			run.tried[own.id] = true
			return BuyTrainerService(own.index)
		end
	end
	run = nil
end

local function LearnAll()
	if IsPet() then return end
	run = { tried = {} }
	Next()
end

-- ---- the list -------------------------------------------------------------------------------------------------------------------------------
local function Hover(row, on) UI.Paint(row.back, "ink", row.own and row.own.id == chosen and 0.12 or on and row.own and 0.06 or 0) end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.pane.sheet)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(30, 30)
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "body")
	row.name:SetWordWrap(false)
	row.needs = UI.Text(row, "note", "muted")
	row.needs:SetWordWrap(false)
	row.needs:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 46, 4)
	row.needs:SetPoint("RIGHT", row, "RIGHT", -110, 0)
	row.price = UI.Text(row, "note", "ink")
	row.price:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row:SetScript("OnEnter", function()
		Hover(row, true)
		if not row.own then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetTrainerService(row.own.index)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		Hover(row, false)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function()
		if not row.own then return end
		if chosen ~= row.own.id then sure = nil end
		chosen = row.own.id
		M.DrawTrainer()
	end)
	row:SetScript("OnDoubleClick", function() if row.own then Learn(row.own) end end)
	rows[i] = row
	return row
end

local function Paint()
	local at, n, width = window.pane:GetVerticalScroll(), 0, window.pane:GetWidth()
	local budget = Budget()
	for _, item in ipairs(items) do
		if item.y + item.height > at and item.y < at + room then
			n = n + 1
			local row, own = Row(n), item.own
			row.own = own
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, item.height - 2)
			row.icon:SetShown(own ~= nil)
			row.name:ClearAllPoints()
			if own then
				local two = own.needs ~= "" and own.state ~= "used"
				Style.Font(row.name, "body")
				row.name:SetPoint(two and "TOPLEFT" or "LEFT", row, two and "TOPLEFT" or "LEFT", 46, two and -3 or 0)
				row.name:SetWidth(width - 160)
				row.name:SetText(own.name .. (own.rank and " " .. Tint("muted", own.rank) or ""))
				row.name:SetTextColor(Style.Color(own.state == "available" and "ink" or "muted"))
				row.needs:SetText(two and own.needs or "")
				row.icon:SetTexture(own.icon)
				row.icon:SetDesaturated(own.state == "unavailable")
				row.price:SetText(own.state == "used" and L["known"] or own.cost > 0 and Price(own.cost) or L["free"])
				row.price:SetTextColor(Style.Color(own.state == "used" and "muted" or own.cost > budget and "bad" or "ink"))
			else
				Style.Font(row.name, "note")
				row.name:SetPoint("LEFT", row, "LEFT", 6, 0)
				row.name:SetWidth(width - 80)
				row.name:SetText(item.title)
				row.name:SetTextColor(Style.Color("muted"))
				row.needs:SetText("")
				row.price:SetText(item.count)
				row.price:SetTextColor(Style.Color("muted"))
			end
			row:Show()
			Hover(row, row:IsMouseOver() and true or false)
		end
	end
	for i = n + 1, #rows do
		rows[i].own = nil
		rows[i]:Hide()
	end
end

local function Fill()
	items = {}
	local y, order, parts = 0, {}, {}
	local function Put(title, own)
		if not parts[title] then parts[title], order[#order + 1] = {}, title end
		table.insert(parts[title], own)
	end
	for _, own in ipairs(list) do if own.state == "available" then Put(L["You can learn this now"], own) end end
	for _, own in ipairs(list) do if own.state == "unavailable" then Put(own.kind, own) end end
	for _, own in ipairs(list) do if own.state == "used" then Put(L["Known already"], own) end end
	for _, title in ipairs(order) do
		items[#items + 1] = { title = title, count = #parts[title], y = y, height = TITLE }
		y = y + TITLE
		for _, own in ipairs(parts[title]) do
			items[#items + 1] = { own = own, y = y, height = ROW }
			y = y + ROW
		end
	end
	return y
end

function M.DrawTrainer()
	if not window or not window:IsShown() then return end
	local whole = window.Lay(WIDTH, TOP + BODY + FOOT)
	room = whole - TOP - FOOT
	window.name:SetText(UnitName(IsPet() and "pet" or "npc") or L["Trainer"])
	local x = PAD - 7
	for i, own in ipairs(SHOW) do
		local chip = window.chips[i]
		chip.Set(L[own[2]], GetTrainerServiceTypeFilter(own[1]) and true or false)
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -40)
		x = x + chip:GetWidth() + 4
	end
	local rank, most, more = GetTrainerTradeskillRankValues()
	local budget = IsPet() and L["%d training points"]:format(Budget()) or UI.Coins(GetMoney())
	window.gold:SetText(rank and rank > 0 and Tint("muted", L["Skill %d of %d"]:format(rank + (more or 0), most)) .. "   " .. budget or budget)
	window.pane.Place(PAD, TOP, WIDTH - 2 * PAD, room, Fill())
	Paint()
	window.none:SetShown(#items == 0)
	local own = Chosen()
	local ready = own and own.state == "available" and not own.full and own.cost <= Budget()
	window.learn.Word(own and sure == own.id and L["Really? You can only have two"] or L["Learn"])
	window.learn.SetUsable(ready or false)
	local fit, n, sum = Affordable()
	window.all:SetShown(not IsPet() and #fit > 1)
	window.all.Word(n < #fit and n > 0 and L["Learn %d of %d for %s"]:format(n, #fit, UI.Coins(sum)) or L["Learn all %d for %s"]:format(#fit, UI.Coins(n > 0 and sum or select(4, Affordable()))))
	window.all.SetUsable(n > 0 and not run)
end

local function Fresh()
	Read()
	Next()
	if not Chosen() then
		chosen = nil
		for _, own in ipairs(list) do if own.state == "available" then chosen = own.id break end end
	end
	M.DrawTrainer()
end

-- ---- following the game's window -------------------------------------------------------------------------------------------------------------
function M.FollowTrainer()
	local game = ClassTrainerFrame
	if not game then return end
	if not game:IsShown() then
		flipped, window.closed = false, false
		run, sure, chosen = nil, nil, nil
	end
	local ours = M.DB().trainer ~= "game" and not flipped
	UI.Unseen(game, ours)
	window:SetShown(ours and game:IsShown() and not window.closed or false)
	if window:IsShown() then Fresh() end
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(ClassTrainerFrame)
end

local function CreateTrainer()
	window = M.Window("trainer", function() return "card" end, function() M.DrawTrainer() end, Close)
	M.trainer = window
	window.rows, window.chips = rows, {}
	for i, own in ipairs(SHOW) do
		window.chips[i] = UI.Chip(window, "", function()
			SetTrainerServiceTypeFilter(own[1], not GetTrainerServiceTypeFilter(own[1]))
			window.pane.To(0)
			Fresh()
		end)
	end
	window.gold = UI.Text(window, "note", "ink")
	window.gold:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -44)
	window.pane = M.Pane(window, function() Paint() end)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 6, -TOP - 8)
	window.none:SetText(L["Nothing to learn here."])
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowTrainer()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.learn = UI.SmallButton(window, L["Learn"], function() Learn(Chosen()) end, true)
	window.learn:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.all = UI.SmallButton(window, "", LearnAll)
	window.all:SetPoint("RIGHT", window.learn, "LEFT", -6, 0)
	window:HookScript("OnHide", function() GameTooltip:Hide() end)
end

function M.StartTrainer()
	CreateTrainer()
	local known, waiting = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not ClassTrainerFrame then return end
		known = true
		ClassTrainerFrame:HookScript("OnShow", function() K.Safe(M.FollowTrainer) end)
		ClassTrainerFrame:HookScript("OnHide", function() K.Safe(M.FollowTrainer) end)
		if ClassTrainerFrame:IsShown() then K.Safe(M.FollowTrainer) end
	end
	Know()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "TRAINER_UPDATE", "TRAINER_SERVICE_INFO_NAME_UPDATE", "UNIT_PET_TRAINING_POINTS", "PLAYER_MONEY", "PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" then
			if not window.closed then return end
			window.closed = false
			return K.Safe(Close)
		end
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0.1, function() -- (several come at once)
			waiting = false
			if window:IsShown() then K.Safe(Fresh) end
		end)
	end)
end
