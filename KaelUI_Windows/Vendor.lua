-- The vendor: goods in two columns (card), one column at the edge (side), or pictures with prices (haze). A left click picks
-- a thing and how many; a right click buys at once, unless it costs something else than a little money.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, HEAD = M.PAD, M.HEAD
local FOOT, BAR = 44, 40
local LOOKS = {
	card = { columns = 2, cell = 236, gap = 14, row = 42, icon = 32, lines = 8 },
	side = { columns = 1, cell = 298, gap = 0, row = 42, icon = 32 },
	haze = { columns = 8, cell = 66, gap = 0, row = 68, icon = 40, lines = 3, pictures = true },
}
local window
local page, offset, goods, picked, times = "buy", 0, {}, nil, 1

local function Name()
	local look = M.DB().vendor
	return LOOKS[look] and look or "card"
end

local function Pick(ware)
	picked, times = ware, 1
	M.DrawVendor()
end

-- ---- one thing ------------------------------------------------------------------------------------------------------
local function Click(row, button)
	local ware = row.ware
	if IsModifiedClick() and ware.link and HandleModifiedItemClick(ware.link) then return end
	if ware.left == 0 then return end
	if ware.back or button == "RightButton" and not ware.ask then return M.Buy(ware) end
	Pick(ware)
end

local function CreateRow()
	local row = CreateFrame("Button", nil, window)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.count = UI.Text(row, "bagCount")
	row.count:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", -2, 1)
	row.name = UI.Text(row, "note")
	row.name:SetWordWrap(false)
	row.more = UI.Text(row, "quest", "muted")
	row.price = UI.Text(row, "note")
	function row.Paint() UI.Paint(row.back, "ink", (row.hover or picked and picked.index == row.ware.index and not row.ware.back) and 0.1 or 0) end
	row:SetScript("OnEnter", function()
		row.hover = true
		row.Paint()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		if row.ware.back then
			GameTooltip:SetBuybackItem(row.ware.index)
		else
			GameTooltip:SetMerchantItem(row.ware.index)
			GameTooltip_ShowCompareItem(GameTooltip)
		end
	end)
	row:SetScript("OnLeave", function()
		row.hover = false
		row.Paint()
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function(_, button) Click(row, button) end)
	return row
end

local function Shape(row, look)
	for _, piece in ipairs({ row.icon, row.name, row.more, row.price }) do piece:ClearAllPoints() end
	row:SetSize(look.cell, look.row)
	row.icon:SetSize(look.icon, look.icon)
	row.name:SetShown(not look.pictures)
	row.more:SetShown(not look.pictures)
	Style.Font(row.price, look.pictures and "quest" or "note")
	if look.pictures then
		row.icon:SetPoint("TOP", row, "TOP", 0, -4)
		row.price:SetPoint("TOP", row.icon, "BOTTOM", 0, -3)
		return
	end
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.price:SetPoint("RIGHT", row, "RIGHT", -6, 0)
end

local function DrawRow(row, ware, look)
	Shape(row, look)
	row.ware = ware
	row.icon:SetTexture(ware.texture)
	row.icon:SetDesaturated(ware.left == 0)
	row.icon:SetAlpha(ware.left == 0 and 0.4 or 1)
	if ware.usable then row.icon:SetVertexColor(1, 1, 1) else row.icon:SetVertexColor(1, 0.35, 0.35) end
	local number = ware.count > 1 and ware.count or look.pictures and ware.left > 0 and ware.left or ""
	row.count:SetText(number)
	row.price:SetText(M.Cost(ware, 1, look.pictures))
	row.price:SetTextColor(Style.Color(ware.can and "ink" or "bad"))
	if not look.pictures then
		local more = ware.left == 0 and L["sold out"] or ware.left > 0 and L["%d left"]:format(ware.left) or not ware.usable and L["not for you"] or ""
		row.name:SetText(ware.name)
		if ware.usable then M.NameColor(row.name, ware.quality) else row.name:SetTextColor(Style.Color("bad")) end
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 9, more ~= "" and 7 or 0)
		row.name:SetPoint("RIGHT", row.price, "LEFT", -8, more ~= "" and 7 or 0)
		row.more:SetText(more)
		row.more:SetPoint("LEFT", row.icon, "RIGHT", 9, -9)
	end
	row.Paint()
	row:Show()
end

-- ---- how many -------------------------------------------------------------------------------------------------------
local function CreateBar()
	local bar = CreateFrame("Frame", nil, window)
	bar:SetHeight(BAR)
	bar:EnableMouseWheel(true)
	local function Step(n) return function()
		times = math.max(1, math.min(M.Most(picked), times + n))
		M.DrawVendor()
	end end
	bar.text = UI.Text(bar, "note")
	bar.text:SetWordWrap(false)
	bar.less, bar.much = UI.SmallButton(bar, "-", Step(-1)), UI.SmallButton(bar, "+", Step(1))
	bar.most = UI.SmallButton(bar, L["Most"], Step(1000))
	bar.no = UI.SmallButton(bar, L["Cancel"], function() Pick(nil) end)
	bar.yes = UI.SmallButton(bar, L["Buy"], function()
		local ware, n = picked, times
		Pick(nil)
		M.Buy(ware, n)
	end, true)
	bar:SetScript("OnMouseWheel", function(_, delta) Step(delta)() end)
	return bar
end

local function DrawBar(width, y)
	local bar = window.bar
	bar:SetShown(picked ~= nil)
	if not picked then return end
	local most = M.Most(picked)
	times = math.min(times, most)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -y)
	bar:SetWidth(width)
	local narrow = width < 400
	local number = times * math.max(1, picked.count)
	bar.text:SetText((number > 1 and number .. "x " or "") .. picked.name)
	bar.yes.Word(L["Buy for %s"]:format(M.Cost(picked, times)))
	bar.yes.SetUsable(picked.can)
	bar.no:SetShown(not narrow)
	bar.most:SetShown(most > 1 and not narrow)
	bar.less:SetShown(most > 1)
	bar.much:SetShown(most > 1)
	local x = 0
	for _, button in ipairs({ bar.no, bar.yes, bar.most, bar.much, bar.less }) do
		button:ClearAllPoints()
		if button:IsShown() then
			button:SetPoint("RIGHT", bar, "RIGHT", -x, 0)
			x = x + button:GetWidth() + 4
		end
	end
	bar.text:ClearAllPoints()
	bar.text:SetPoint("LEFT", bar, "LEFT", 4, 0)
	bar.text:SetPoint("RIGHT", bar, "RIGHT", -x - 4, 0)
end

-- ---- repairing, junk, money -------------------------------------------------------------------------------------------
local function Repair(_, button)
	if button == "RightButton" and CanGuildBankRepair() then return RepairAllItems(true) end
	RepairAllItems()
end

local function RepairOne()
	if InRepairMode() then HideRepairCursor() else ShowRepairCursor() end
	M.DrawVendor()
end

local function Purse()
	local parts = { UI.Coins(GetMoney()) }
	for _, id in ipairs(C_MerchantFrame.GetMerchantCurrencies()) do
		local info = C_CurrencyInfo.GetCurrencyInfo(id)
		if info then table.insert(parts, 1, M.Picture(info.iconFileID, info.quantity)) end
	end
	return table.concat(parts, "   ")
end

local function DrawFoot(name, width, height)
	local cost, needed = GetRepairAllCost()
	local can = CanMerchantRepair()
	needed = needed and cost > 0
	window.repair:SetShown(can)
	window.single:SetShown(can)
	window.repair.Word(needed and L["Repair %s"]:format(UI.Coins(cost)) or L["Repair"])
	window.repair.SetUsable(needed and (cost <= GetMoney() or CanGuildBankRepair()))
	window.single.Set(L["One by one"], InRepairMode())
	local junk = C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() > 0
	window.junk:SetShown(junk)
	if junk then window.junk.Word(L["Sell junk %s"]:format(UI.Coins(K:JunkWorth()))) end
	window.purse:SetText(Purse())
	window.purse:ClearAllPoints()
	local x, y = 0, 12
	if name == "side" then
		window.purse:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD + 4, 18)
		y = 46
	else
		window.purse:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD - 4, 18)
	end
	for _, button in ipairs({ window.repair, window.single, window.junk }) do
		if button:IsShown() then
			if x > 0 and x + button:GetWidth() > width then x, y = 0, y + 32 end
			button:ClearAllPoints()
			button:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD + x, y)
			x = x + button:GetWidth() + 6
		end
	end
end

-- ---- all of it --------------------------------------------------------------------------------------------------------
function M.DrawVendor()
	if not window or not window:IsShown() then return end
	local name = Name()
	local look = LOOKS[name]
	goods = M.Goods(page)
	if picked then -- (the vendor may have changed what is on sale)
		local still
		for _, ware in ipairs(goods) do if ware.index == picked.index and ware.link == picked.link and page == "buy" then still = ware end end
		picked = still
	end
	local inner = look.columns * look.cell + (look.columns - 1) * look.gap
	local width = inner + 2 * PAD
	local foot = name == "side" and FOOT + 66 or FOOT
	local lines = math.ceil(#goods / look.columns)
	local shown = look.lines and math.max(1, math.min(lines, look.lines)) or math.floor((1080 / M.DB().scale - HEAD - foot - BAR) / look.row)
	local height = window.Lay(width, HEAD + shown * look.row + (picked and BAR or 0) + foot + 8)
	offset = math.max(0, math.min(offset, lines - shown))

	window.name:SetText(UnitName("npc") or L["Vendor"])
	window.tabs.buy.Set(L["Buy"], page == "buy")
	window.tabs.back.Set(L["Buy back"], page == "back")
	window.mine:SetShown(page == "buy")
	window.mine.Set(L["For my class"], GetMerchantFilter() ~= LE_LOOT_FILTER_ALL)
	window.empty:SetShown(#goods == 0)
	window.empty:SetText(page == "buy" and L["Nothing for sale."] or L["You have sold nothing here yet."])

	local n = 0
	for i = 1, shown * look.columns do
		local ware = goods[offset * look.columns + i]
		if ware then
			n = i
			local row = window.rows[i] or CreateRow()
			window.rows[i] = row
			DrawRow(row, ware, look)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + ((i - 1) % look.columns) * (look.cell + look.gap), -HEAD - math.floor((i - 1) / look.columns) * look.row)
		end
	end
	for i = n + 1, #window.rows do window.rows[i]:Hide() end

	window.line:SetShown(lines > shown)
	if lines > shown then
		local track = shown * look.row
		window.line:SetSize(3, track * shown / lines)
		window.line:ClearAllPoints()
		window.line:SetPoint("TOPRIGHT", window, "TOPRIGHT", -5, -HEAD - track * offset / lines)
	end
	DrawBar(inner, name == "side" and height - foot - BAR or HEAD + shown * look.row + 2)
	DrawFoot(name, inner, height)
end

local function Turn(to) return function()
	page, offset, picked = to, 0, nil
	M.DrawVendor()
end end

local function Close() C_PlayerInteractionManager.ClearInteraction(Enum.PlayerInteractionType.Merchant) end

local function Create()
	window = M.Window("vendor", Name, M.DrawVendor, Close)
	M.vendor = window
	window.rows, window.tabs = {}, {}
	window.tabs.buy = UI.Chip(window, L["Buy"], Turn("buy"))
	window.tabs.buy:SetPoint("TOPLEFT", window, "TOPLEFT", PAD - 3, -40)
	window.tabs.back = UI.Chip(window, L["Buy back"], Turn("back"))
	window.tabs.back:SetPoint("LEFT", window.tabs.buy, "RIGHT", 4, 0)
	window.mine = UI.Chip(window, L["For my class"], function()
		SetMerchantFilter(GetMerchantFilter() == LE_LOOT_FILTER_ALL and LE_LOOT_FILTER_CLASS or LE_LOOT_FILTER_ALL)
		offset, picked = 0, nil
		M.DrawVendor()
	end)
	window.mine:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -40)
	window.empty = UI.Text(window, "note", "muted")
	window.empty:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 4, -HEAD - 12)
	window.line = window:CreateTexture(nil, "ARTWORK")
	window.line:SetColorTexture(1, 1, 1, 1)
	UI.OnStyle(function() UI.Paint(window.line, "ink", 0.25) end)
	window.bar = CreateBar()
	window.repair = UI.SmallButton(window, L["Repair"], Repair)
	window.repair:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	window.repair:HookScript("OnEnter", function()
		if not CanGuildBankRepair() then return end
		GameTooltip:SetOwner(window.repair, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Right-click: the guild pays"])
		GameTooltip:Show()
	end)
	window.repair:HookScript("OnLeave", function() GameTooltip:Hide() end)
	window.single = UI.Chip(window, L["One by one"], RepairOne)
	window.junk = UI.SmallButton(window, L["Sell junk"], function() C_MerchantFrame.SellAllJunkItems() end)
	window.purse = UI.Text(window, "note")
	window:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta
		M.DrawVendor()
	end)
	window:SetScript("OnMouseUp", function() K.Safe(M.SellHeld) end)
	window:SetScript("OnReceiveDrag", function() K.Safe(M.SellHeld) end)
end

-- The game still runs the visit: its own window stays open, unseen. So a right click in the bags sells, and Escape ends it.
function M.FollowVendor()
	local at, ours = MerchantFrame:IsShown(), M.DB().vendor ~= "game"
	UI.Unseen(MerchantFrame, ours)
	if at and ours then
		if not window:IsShown() then
			page, offset, picked = "buy", 0, nil
			window:Show()
		end
		M.DrawVendor()
	elseif window:IsShown() then
		if InRepairMode() then HideRepairCursor() end
		window:Hide()
	end
end

function M.StartVendor()
	Create()
	MerchantFrame:HookScript("OnShow", function() K.Safe(M.FollowVendor) end)
	MerchantFrame:HookScript("OnHide", function() K.Safe(M.FollowVendor) end)
	local waiting = false
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "MERCHANT_UPDATE", "MERCHANT_FILTER_ITEM_UPDATE", "PLAYER_MONEY", "BAG_UPDATE_DELAYED", "CURRENCY_DISPLAY_UPDATE", "GET_ITEM_INFO_RECEIVED", "UPDATE_INVENTORY_DURABILITY" }) do
		watch:RegisterEvent(event)
	end
	watch:SetScript("OnEvent", function() -- (many at once when something is sold: drawn once)
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0, function()
			waiting = false
			K.Safe(M.DrawVendor)
		end)
	end)
end
