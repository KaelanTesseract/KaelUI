-- The window of Plan.lua: up to where, what becomes of the things made, the steps, and what to buy for them.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDE, HIGH, LEFT, GAP = M.PAD, 980, 690, 560, 24
local RIGHT = WIDE - 2 * PAD - LEFT - GAP
local TOP, FOOT, ROW, LINE = 226, 50, 46, 26
local WAIT = 0.4
local WAYS = { best = "Best way", dust = "Disenchant", vendor = "To the vendor", auction = "Auction house", keep = "Nothing back" }
local WAY_TIPS = {
	best = "For each thing whatever brings the most: the vendor, the auction house or disenchanting. Disenchanting only counts if this character is an enchanter.",
	dust = "Weapons and armor are disenchanted and the dust is sold at the auction house. The vendor takes the rest.",
	vendor = "Everything you make goes to the vendor.",
	auction = "Everything is sold at the auction house. Of the same piece of gear only the first 10 are counted at that price, the others at the vendor's.",
	keep = "Nothing is sold: what the way costs if you give everything away or use it yourself.",
}
local HOWS = { dust = "disenchanted", vendor = "to the vendor", auction = "to the auction house" }
local CITIES = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }

local window, line, target
local tiles, jobs, goals, steps, shop = {}, {}, {}, {}, {}
local plans, counted, atMarket = {}, 0, false -- [way] = its plan; counted: goes up with each reckoning

local function Money(copper) return (copper < 0 and "-" or "") .. UI.Coins(math.floor(math.abs(copper) + 0.5)) end
local function Round(copper) -- (nobody needs the copper of a sum in gold)
	local size = math.abs(copper)
	return Money(size >= 10000 and math.floor(copper / 100 + 0.5) * 100 or copper)
end

local function ItemName(item)
	local name = C_Item.GetItemNameByID(item)
	if not name then C_Item.RequestLoadItemDataByID(item) end
	return name or "…"
end
local function RecipeName(r) return C_Spell.GetSpellName(r.id) or "…" end

local function Own()
	local list = {}
	for _, own in ipairs(M.Professions()) do if M.PlanHas(own.line) then list[#list + 1] = own end end
	for _, own in ipairs(list) do if own.line == line then return own, list end end
	return list[1], list
end

-- ---- reckoning, one way each frame -------------------------------------------------------------------------------------------------------------------
local doing -- what is being reckoned just now
local function Reckon()
	counted, doing = counted + 1, nil
	local own, now = Own(), counted
	if not own or not target or own.rank >= target then return end
	local book, from, to = M.PlanBook(own.line), own.rank, target
	local fresh, i = { line = own.line, from = from, to = to, book = book.access }, 0
	doing = own.line .. ":" .. from .. ":" .. to
	local function One()
		if now ~= counted then return end -- (something has changed meanwhile)
		i = i + 1
		local way = M.PLAN_WAYS[i]
		if not way then
			plans, doing = fresh, nil
			return M.DrawPlan()
		end
		fresh[way] = M.PlanWay(book, math.max(1, from), to, way)
		C_Timer.After(0, function() K.Safe(One) end)
	end
	One()
end

local pending, again = false, false
local function Soon(reckon)
	again = again or reckon
	if pending or not window or not window:IsShown() then return end
	pending = true
	C_Timer.After(WAIT, function()
		pending = false
		if not window:IsShown() then return end
		if again then again = false K.Safe(Reckon) end
		K.Safe(M.DrawPlan)
	end)
end

-- ---- where to learn it --------------------------------------------------------------------------------------------------------------------------------
-- One on this map, or else in a capital, or else anywhere.
local function Teacher(access)
	local people, here = M.PlanData().people, C_Map.GetBestMapForUnit("player")
	local best, good
	for _, n in ipairs(access.who or {}) do
		local own = people[n]
		local worth = own[3] and (own[3] == here and 3 or CITIES[own[3]] and 2 or 1) or 0
		if not best or worth > good then best, good = own, worth end
	end
	return best
end

local function Lead(name, map, x, y)
	if map and x and K.LeadTo then K:LeadTo("plan" .. name, name, map, x, y) end
end

local function Where(r, access)
	local own = Teacher(access)
	if not own then return "" end
	local info = own[3] and C_Map.GetMapInfo(own[3])
	local text = access.kind == "trainer" and L["Taught by %s (%s)."] or L["Sold by %s (%s)."]
	return text:format(own[1], info and info.name or "?") .. " " .. Money(access.fee) .. (access.kind == "vendor" and r.few and " " .. L["Not always in stock."] or ""), own
end

-- ---- the steps ------------------------------------------------------------------------------------------------------------------------------------------
local function Then(step) return L["Then %s."]:format(L[HOWS[step.how]] .. (step.other and ", " .. L[HOWS[step.other]] or "")) end
local function StepTip(row)
	local step = row.step
	local r = step and step.recipe
	if not r then return end
	GameTooltip:SetText(RecipeName(r), Style.Color("ink"))
	for _, need in ipairs(r.needs) do GameTooltip:AddDoubleLine(ItemName(need[1]), need[2], 0.8, 0.8, 0.8, 1, 1, 1) end
	GameTooltip:AddLine(L["Yellow from %d, gray from %d. Counted are %d tries, for not every try brings a point."]:format(r.low, r.high, step.tries), Style.Color("soft"))
	if step.how and step.back > 0 then GameTooltip:AddLine(Then(step), Style.Color("soft")) end
	for _, one in ipairs(step.learn) do GameTooltip:AddLine(RecipeName(one) .. ": " .. Where(one, plans.book[one]), Style.Color("soft")) end
	if #step.learn > 0 then GameTooltip:AddLine(L["Click: show me the way"], Style.Color("accent")) end
end

local function Step(i)
	local row = steps[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.way.sheet)
	row:SetSize(LEFT, ROW)
	row.over = UI.Shape(row, "BACKGROUND", "button")
	row.over:SetAllPoints(row)
	UI.Paint(row.over, "ink", 0)
	row.range = UI.Text(row, "note", "muted")
	row.range:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -7)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(28, 28)
	row.icon:SetPoint("LEFT", row, "LEFT", 74, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.cost, row.back = UI.Text(row, "body"), UI.Text(row, "note", "rep")
	row.cost:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -6)
	row.back:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -8, 6)
	row.name, row.words = UI.Text(row, "body"), UI.Text(row, "note", "muted")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 112, -6)
	row.name:SetPoint("RIGHT", row.cost, "LEFT", -8, 0)
	row.words:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 112, 6)
	row.words:SetPoint("RIGHT", row.back, "LEFT", -8, 0)
	for _, text in ipairs({ row.name, row.words }) do
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
	end
	row:SetScript("OnEnter", function()
		UI.Paint(row.over, "ink", 0.06)
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		K.Safe(StepTip, row)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		UI.Paint(row.over, "ink", 0)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function()
		if row.rank then return Lead(row.rank.who or "", row.rank.map, row.rank.x, row.rank.y) end
		local first = row.step and row.step.learn[1]
		local own = first and Teacher(plans.book[first])
		if own then Lead(own[1], own[3], own[4], own[5]) end
	end)
	steps[i] = row
	return row
end

local function DrawRank(i, rank, cap)
	local row = Step(i)
	row.step, row.rank = nil, rank
	row.range:SetText(cap)
	row.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_11")
	row.name:SetText(L["%s from skill %d on"]:format(rank.name, rank.skill))
	row.name:SetTextColor(Style.Color("warn"))
	row.words:SetText(rank.from .. (rank.level and " " .. L["From level %d on."]:format(rank.level) or ""))
	row.cost:SetText("")
	row.back:SetText("")
end

local function DrawStep(i, step)
	local row, r = Step(i), step.recipe
	row.step, row.rank = step, nil
	row.range:SetText(step.from .. " – " .. step.to)
	row.cost:SetText(r and Round(step.cost) or "")
	row.back:SetText(r and step.back > 0 and "+ " .. Round(step.back) or "")
	row.name:SetTextColor(Style.Color(r and "ink" or "warn"))
	if not r then
		row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		row.name:SetText(L["No recipe with a known price"])
		row.words:SetText(L["Look at the auction house, or level by other recipes here."])
		return
	end
	row.icon:SetTexture(r.makes and C_Item.GetItemIconByID(r.makes) or C_Spell.GetSpellTexture(r.id))
	row.name:SetText(L["%d times %s"]:format(step.tries, RecipeName(r)))
	local words = {}
	for by, times in pairs(step.first) do words[#words + 1] = L["%d times %s"]:format(times, RecipeName(by)) end
	table.sort(words)
	if #words > 0 then words = { L["First: %s."]:format(table.concat(words, ", ")) } end
	if #step.learn > 0 then table.insert(words, 1, (Where(step.learn[1], plans.book[step.learn[1]]))) end
	if step.how and step.back > 0 then words[#words + 1] = Then(step) end
	row.words:SetText(table.concat(words, " "))
end

-- ---- the shopping list ------------------------------------------------------------------------------------------------------------------------------------
local function Thing(i)
	local row = shop[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.list.sheet)
	row:SetSize(RIGHT, LINE)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(20, 20)
	row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.price = UI.Text(row, "note")
	row.price:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.count = UI.Text(row, "note")
	row.count:SetPoint("RIGHT", row, "RIGHT", -96, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 28, 0)
	row.name:SetPoint("RIGHT", row.count, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:SetScript("OnEnter", function()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(row.own.item)
		local _, when = M.SeenPrice(row.own.item)
		GameTooltip:AddLine(L["%s each"]:format(Money(row.own.price)) .. ", " .. (row.own.vendor and L["Vendor"] or L["Auction house"]), Style.Color("soft"))
		if not row.own.vendor and when then GameTooltip:AddLine(L["Seen %s ago"]:format(M.Span(math.max(1, time() - when))), Style.Color("soft")) end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row:SetScript("OnClick", function()
		local _, link = C_Item.GetItemInfo(row.own.item)
		if link and IsModifiedClick() then HandleModifiedItemClick(link) end
	end)
	shop[i] = row
	return row
end

local function Missing(own) return math.max(0, own.count - C_Item.GetItemCount(own.item, true)) end

local function DrawShop(plan)
	local open = 0
	for i, own in ipairs(plan.shop) do
		local row, lacks = Thing(i), Missing(own)
		row.own = own
		row.icon:SetTexture(C_Item.GetItemIconByID(own.item))
		row.name:SetText(ItemName(own.item))
		row.name:SetTextColor(Style.Color(lacks == 0 and "muted" or "ink"))
		row.count:SetText(lacks == 0 and own.count or lacks < own.count and (own.count - lacks) .. " / " .. own.count or own.count)
		row.count:SetTextColor(Style.Color(lacks == 0 and "rep" or "ink"))
		row.price:SetText(lacks == 0 and L["there"] or Round(lacks * own.price))
		row.price:SetTextColor(Style.Color(own.vendor and "soft" or "ink"))
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", window.list.sheet, "TOPLEFT", 0, -(i - 1) * LINE)
		row:Show()
		open = open + lacks * own.price
	end
	for i = #plan.shop + 1, #shop do shop[i]:Hide() end
	window.list.Place(PAD + LEFT + GAP, TOP, RIGHT, HIGH - TOP - FOOT, #plan.shop * LINE)
	window.open:SetText(L["Still to pay: %s"]:format(Round(open)))
end

-- What is missing onto the favourites at the auction house, with how many of it.
local function Remember()
	local plan, n = plans[M.DB().planWay], 0
	for _, own in ipairs(plan and plan.shop or {}) do
		local lacks = Missing(own)
		if lacks > 0 and not own.vendor then
			local key = C_AuctionHouse.MakeItemKey(own.item)
			if not M.IsFavorite(key) then M.SetFavorite(key, true) end
			if M.WantOf(M.KeyName(key)) ~= lacks then M.Want(M.KeyName(key), lacks) end
			n = n + 1
		end
	end
	M.SayMarket(L["%d things are on your favorites, with how many you need."]:format(n))
	M.AskFavorites()
	M.DrawMarket()
end

-- ---- the head ---------------------------------------------------------------------------------------------------------------------------------------------
local function Chips(list, entries, x, y, click)
	for i, own in ipairs(entries) do
		local chip = list[i]
		if not chip then
			chip = UI.Chip(window, "", function(self) click(self.value) end)
			list[i] = chip
		end
		chip.value = own.value
		chip.Set(own.text, own.on)
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
		chip:Show()
		x = x + chip:GetWidth() + 4
	end
	for i = #entries + 1, #list do list[i]:Hide() end
	return x
end

local function WayTile(i, way)
	local wide = (WIDE - 2 * PAD - 4 * 8) / 5
	local tile = CreateFrame("Button", nil, window)
	tile:SetSize(wide, 62)
	tile:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + (i - 1) * (wide + 8), -86)
	tile.back = UI.Shape(tile, "BACKGROUND", "button")
	tile.back:SetAllPoints(tile)
	tile.word, tile.sum, tile.mark = UI.Text(tile, "note", "muted"), UI.Text(tile, "name"), UI.Text(tile, "note", "rep")
	tile.word:SetPoint("TOPLEFT", tile, "TOPLEFT", 12, -10)
	tile.sum:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 12, 10)
	tile.mark:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -10, -10)
	tile.word:SetText(L[WAYS[way]])
	tile.mark:SetText(L["cheapest"])
	function tile.Draw()
		local on = M.DB().planWay == way
		UI.Paint(tile.back, "ink", on and 0.14 or tile.hover and 0.08 or 0.04)
		tile.word:SetTextColor(Style.Color(on and "ink" or "muted"))
	end
	tile:SetScript("OnEnter", function()
		tile.hover = true
		tile.Draw()
		GameTooltip:SetOwner(tile, "ANCHOR_BOTTOM")
		GameTooltip:SetText(L[WAYS[way]], Style.Color("ink"))
		local r, g, b = Style.Color("soft")
		GameTooltip:AddLine(L[WAY_TIPS[way]], r, g, b, true)
		GameTooltip:Show()
	end)
	tile:SetScript("OnLeave", function()
		tile.hover = false
		tile.Draw()
		GameTooltip:Hide()
	end)
	tile:SetScript("OnClick", function()
		M.DB().planWay = way
		window.way.To(0)
		window.list.To(0)
		M.DrawPlan()
	end)
	UI.OnStyle(tile.Draw)
	tiles[way] = tile
end

local function DrawTiles()
	local least
	for _, way in ipairs(M.PLAN_WAYS) do
		local plan = plans[way]
		if plan and (not least or plan.score < least) then least = plan.score end
	end
	local marked = false
	for _, way in ipairs(M.PLAN_WAYS) do
		local tile, plan = tiles[way], plans[way]
		tile.sum:SetText(plan and (plan.total < 0 and L["%s profit"]:format(Round(-plan.total)) or Round(plan.total)) or "…")
		local first = plan ~= nil and plan.score <= least + 0.5 and not marked
		tile.mark:SetShown(first)
		marked = marked or first
		tile.Draw()
	end
end

-- What the prices are worth: how old, and what has none.
local function Notes(plan)
	local oldest
	for _, own in ipairs(plan.shop) do
		local _, when = M.SeenPrice(own.item)
		if when and not own.vendor and (not oldest or when < oldest) then oldest = when end
	end
	local words = {}
	local done, all = M.PlanAsking()
	if done then return L["Asking for prices: %d of %d"]:format(done, all) end
	if oldest then words[1] = L["Oldest price: %s ago."]:format(M.Span(math.max(1, time() - oldest))) end
	if plan.left > 0 then words[#words + 1] = L["%d recipes are left out, for nobody has seen a price of their materials yet."]:format(plan.left) end
	if not atMarket then words[#words + 1] = L["Fresh prices: open this at the auction house."] end
	return table.concat(words, " ")
end

-- ---- all of it ----------------------------------------------------------------------------------------------------------------------------------------------
function M.DrawPlan()
	if not window or not window:IsShown() then return end
	window.Lay(WIDE, HIGH)
	window.name:SetText(L["Cheapest way to level"])
	local own, list = Own()
	window.none:SetShown(own == nil)
	local entries = {}
	for i, one in ipairs(list) do entries[i] = { text = one.name .. " " .. one.rank, value = one.line, on = one == own } end
	Chips(jobs, entries, PAD - 6, -48, function(value)
		line, target, plans = value, nil, {}
		Soon(true)
		M.DrawPlan()
	end)
	entries = {}
	if own then
		line = own.line
		if target and target <= own.rank then target = nil end
		target = target or own.rank < own.most and own.most or math.min(300, own.most + 75)
		if own.rank >= 300 then target = nil end
		for goal = 75, 300, 75 do if goal > own.rank then entries[#entries + 1] = { text = goal, value = goal, on = goal == target } end end
	end
	local wide = 0
	for _, goal in ipairs(entries) do wide = wide + 40 end
	window.upto:SetShown(#entries > 0)
	window.upto:ClearAllPoints()
	window.upto:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD - wide - 8, -54)
	Chips(goals, entries, WIDE - PAD - wide, -48, function(value)
		target, plans = value, {}
		Soon(true)
		M.DrawPlan()
	end)
	local fits = own and target and plans.line == own.line and plans.to == target
	if own and target and (not fits or plans.from ~= own.rank) and not pending and doing ~= own.line .. ":" .. own.rank .. ":" .. target then Soon(true) end
	local plan = fits and plans[M.DB().planWay]
	for _, tile in pairs(tiles) do tile:SetShown(target ~= nil) end
	DrawTiles()
	for _, part in ipairs({ window.way, window.list, window.steps, window.shop, window.open, window.sum }) do part:SetShown(plan ~= nil and plan ~= false) end
	window.busy:SetShown(target ~= nil and not plan)
	window.done:SetShown(own ~= nil and target == nil)
	window.ask:SetShown(atMarket and target ~= nil)
	window.keep:SetShown(atMarket and plan and #plan.shop > 0 or false)
	window.note:ClearAllPoints()
	window.note:SetPoint("LEFT", atMarket and window.keep or window, atMarket and "RIGHT" or "BOTTOMLEFT", atMarket and 12 or PAD, atMarket and 0 or 24)
	window.note:SetPoint("RIGHT", window, "BOTTOMRIGHT", -PAD, atMarket and 25 or 24)
	window.note:SetText(plan and Notes(plan) or "")
	if not plan then return end
	window.sum:SetText(L["Materials %s, learning %s, comes back %s"]:format(Round(plan.spent), Round(plan.learned), Round(plan.back)))
	local n, cap = 0, own.most
	local function Ranks(upto) -- (without it the skill stops at cap)
		while cap < 300 and cap < upto do
			local rank = M.NextRank({ line = own.line, rank = own.rank, most = cap })
			if not rank then break end
			n = n + 1
			DrawRank(n, rank, cap)
			cap = cap + 75
		end
	end
	for _, step in ipairs(plan.steps) do
		Ranks(step.to)
		n = n + 1
		DrawStep(n, step)
	end
	for i = 1, #steps do
		steps[i]:SetShown(i <= n)
		steps[i]:ClearAllPoints()
		steps[i]:SetPoint("TOPLEFT", window.way.sheet, "TOPLEFT", 0, -(i - 1) * ROW)
	end
	window.way.Place(PAD, TOP, LEFT, HIGH - TOP - FOOT, n * ROW)
	DrawShop(plan)
end

function M.TogglePlan(own)
	if own then line, target = own, nil end
	window:SetShown(not window:IsShown())
	if not window:IsShown() then return end
	again = true
	M.DrawPlan()
	Soon(true)
end
function K:TogglePlan() M.TogglePlan() end
K:RegisterCommand("plan", "The cheapest way to level a profession", function() K:TogglePlan() end)

function M.StartPlan()
	window = M.Window("plan", function() return "card" end, function() M.DrawPlan() end, function() window:Hide() end)
	M.plan = window
	window.tiles, window.jobs, window.goals, window.stepRows, window.shopRows = tiles, jobs, goals, steps, shop
	for i, way in ipairs(M.PLAN_WAYS) do WayTile(i, way) end
	window.way, window.list = M.Pane(window, function() end), M.Pane(window, function() end)
	window.upto = UI.Text(window, "note", "muted")
	window.upto:SetText(L["Up to"])
	window.sum = UI.Text(window, "body", "soft")
	window.sum:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -162)
	window.steps, window.shop, window.open = UI.Text(window, "name"), UI.Text(window, "name"), UI.Text(window, "note", "muted")
	window.steps:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -194)
	window.steps:SetText(L["The way"])
	window.shop:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + LEFT + GAP, -194)
	window.shop:SetText(L["Shopping list"])
	window.open:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD - 8, -197)
	for key, words in pairs({ none = "You have no profession this works for.", busy = "Working out the cheapest way …", done = "You are at the highest skill." }) do
		window[key] = UI.Text(window, "body", "muted")
		window[key]:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, key == "busy" and -166 or -100)
		window[key]:SetText(L[words])
	end
	window.ask = UI.SmallButton(window, L["Ask for fresh prices"], function()
		M.AskPlanPrices(line)
		M.DrawPlan()
	end, true)
	window.ask:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.keep = UI.SmallButton(window, L["Put it on the favorites"], function() K.Safe(Remember) end)
	window.keep:SetPoint("LEFT", window.ask, "RIGHT", 6, 0)
	window.note = UI.Text(window, "note", "muted")
	window.note:SetJustifyH("LEFT")
	window:HookScript("OnHide", function() GameTooltip:Hide() end)
	-- Escape closes it, every other key goes on to the game. (What to pass on can't be said in a fight: then it hears no keys at all.)
	window:EnableKeyboard(false)
	window:HookScript("OnShow", function()
		if InCombatLockdown() then return end
		window:SetPropagateKeyboardInput(true)
		window:EnableKeyboard(true)
	end)
	window:SetScript("OnKeyDown", function(_, key)
		if InCombatLockdown() then return end
		window:SetPropagateKeyboardInput(key ~= "ESCAPE")
		if key == "ESCAPE" then window:Hide() end
	end)

	local PRICES = { AUCTION_HOUSE_BROWSE_RESULTS_UPDATED = true, AUCTION_HOUSE_BROWSE_RESULTS_ADDED = true, COMMODITY_SEARCH_RESULTS_UPDATED = true, MERCHANT_SHOW = true,
		SKILL_LINES_CHANGED = true, NEW_RECIPE_LEARNED = true, AUCTION_HOUSE_SHOW = false, AUCTION_HOUSE_CLOSED = false, BAG_UPDATE_DELAYED = false, GET_ITEM_INFO_RECEIVED = false }
	local watch = CreateFrame("Frame")
	for event in pairs(PRICES) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "AUCTION_HOUSE_SHOW" then atMarket = true elseif event == "AUCTION_HOUSE_CLOSED" then atMarket = false end
		Soon(PRICES[event])
	end)
end
