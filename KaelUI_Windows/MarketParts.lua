-- What a favorite is made of: what its materials cost beside the finished thing, and a click on one to buy it instead. (Recipes from PlanData.lua.)
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local LINE, MOST, UNDER = 23, 8, 338 -- (materials below the offers: as many as fit without taking room from them is 6)
local FIT = 6
local rows, title, sum, who, back = {}, nil, nil, nil, nil
local showing = 0

-- The cheapest recipe for it: { id, count, needs = { { item, how many }, ... }, cost = for one (nil: a price is missing) }.
function M.PartsOf(item)
	local best
	local function Try(id, count, needs)
		local cost = 0
		for _, need in ipairs(needs) do
			local one = M.PlanPrice(need[1])
			cost = cost and one and cost + one * need[2]
		end
		cost = cost and cost / count
		if not best or cost and (not best.cost or cost < best.cost) then best = { id = id, count = count, needs = needs, cost = cost } end
	end
	for _, r in ipairs(M.PlanMakers(item)) do Try(r.id, r.count, r.needs) end
	local own = M.PlanData().made[item]
	if own then
		local needs = {}
		for i = 3, #own, 2 do needs[#needs + 1] = { own[i], own[i + 1] } end
		Try(own[1], own[2], needs)
	end
	return best
end

-- So much is saved on each one by making it; false: nothing.
function M.PartsCheaper(entry)
	local parts = entry.price and entry.price > 0 and M.PartsOf(entry.item)
	local saved = parts and parts.cost and entry.price - math.floor(parts.cost + 0.5) or 0
	return saved > 0 and saved
end

-- Their prices are asked for along with those of the favorites: the items, no vendor's goods, at most so many.
function M.PartsToAsk(favorites, most)
	local list, had = {}, {}
	for _, own in ipairs(favorites) do had[own.item] = true end
	for _, own in ipairs(favorites) do
		local parts = M.PartsOf(own.item)
		for _, need in ipairs(parts and parts.needs or {}) do
			local _, vendor = M.PlanPrice(need[1])
			if not had[need[1]] and not vendor and #list < most then
				had[need[1]] = true
				list[#list + 1] = need[1]
			end
		end
	end
	return list
end

function M.PartsRoom() return math.max(0, showing - FIT) end -- (so many offers fewer)

local function Row(about, i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, about)
	row:SetHeight(LINE - 1)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	UI.Paint(row.back, "ink", 0)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(18, 18)
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.price = UI.Text(row, "note")
	row.price:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name = UI.Text(row, "note", "ink")
	row.name:SetPoint("LEFT", row, "LEFT", 28, 0)
	row.name:SetPoint("RIGHT", row.price, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:SetScript("OnEnter", function()
		UI.Paint(row.back, "ink", row.vendor and 0 or 0.08)
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(row.item)
		GameTooltip:AddLine(row.vendor and L["A vendor sells it."] or L["Click: look at its offers"], Style.Color("soft"))
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		UI.Paint(row.back, "ink", 0)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function() if not row.vendor then row.Look(row.item, row.of, row.need) end end)
	rows[i] = row
	return row
end

local function Create(about)
	title, sum, who = UI.Text(about, "note", "muted"), UI.Text(about, "note"), UI.Text(about, "note", "muted")
	title:SetText(L["Or make it from"])
	sum:SetJustifyH("RIGHT")
	back = UI.SmallButton(about, "", function() back.Look(back.of) end)
	M.parts = { rows = rows, title = title, sum = sum, who = who, back = back }
end

-- Below the offers of entry, for so many of it; nil: nothing. Look(item, entry, count) shows the offers of a material, Look(entry) goes back.
function M.DrawParts(about, entry, wanted, Look)
	if not title then Create(about) end
	showing = 0
	for _, part in ipairs({ title, sum, who, back }) do part:Hide() end
	for _, row in ipairs(rows) do row:Hide() end
	if not entry then return end
	if entry.of then -- (a material is looked at)
		back.of, back.Look = entry.of, Look
		back.Word(L["Back to %s"]:format(entry.of.name))
		back:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -UNDER)
		back:Show()
		return
	end
	local parts = M.PartsOf(entry.item)
	if not parts then return end
	showing = math.min(MOST, #parts.needs)
	local times = math.ceil(wanted / parts.count)
	local top = -UNDER + M.PartsRoom() * LINE - (showing < FIT and 10 or 0) -- (some air below the offers, where there is room)
	title:SetPoint("TOPLEFT", about, "TOPLEFT", 14, top)
	sum:SetPoint("TOPRIGHT", about, "TOPRIGHT", -18, top)
	title:Show()
	sum:Show()
	local saved = M.PartsCheaper(entry)
	sum:SetText(parts.cost and L["%s each"]:format(UI.Coins(math.floor(parts.cost + 0.5))) .. (saved and " (-" .. UI.Coins(saved) .. ")" or "") or L["a price is missing"])
	sum:SetTextColor(Style.Color(saved and "rep" or "muted"))
	for i = 1, showing do
		local item, count = parts.needs[i][1], parts.needs[i][2] * times
		local row, price, vendor = Row(about, i), M.PlanPrice(item)
		local name = C_Item.GetItemNameByID(item)
		if not name then C_Item.RequestLoadItemDataByID(item) end
		row.item, row.of, row.need, row.vendor, row.Look = item, entry, math.max(1, count - C_Item.GetItemCount(item)), vendor, Look
		row.icon:SetTexture(C_Item.GetItemIconByID(item))
		row.name:SetText(("%d x %s"):format(count, name or "…"))
		row.price:SetText((vendor and L["Vendor"] .. "  " or "") .. (price and UI.Coins(math.floor(price * count + 0.5)) or "?"))
		row.price:SetTextColor(Style.Color(vendor and "muted" or "ink"))
		row:SetPoint("TOPLEFT", about, "TOPLEFT", 10, top - 18 - (i - 1) * LINE)
		row:SetPoint("RIGHT", about, "RIGHT", -10, 0)
		row:Show()
	end
	who:SetPoint("TOPLEFT", about, "TOPLEFT", 14, top - 22 - showing * LINE)
	who:SetText(M.KnowsRecipe(parts.id) and L["You can make it."] or L["You don't know the recipe."])
	who:Show()
end
