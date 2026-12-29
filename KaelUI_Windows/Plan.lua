-- The cheapest way to a higher skill, worked out anew from the prices seen last: which recipe from where to where, what to buy for it, and what
-- the things made bring back. Only recipes a trainer teaches or a vendor sells (PlanData.lua); no recipe, price or way is fixed in here.
local _, M = ...
local K = KaelUI

local TOP, ROUNDS, FAR = 300, 4, 1e9
local SHARE = 20 -- (a recipe only learned for a material has to pay off within so many)
local ALIKE = 10 -- (nobody buys more of the same piece of gear: the others go to the vendor or are disenchanted)
local BATCH = 90 -- (the auction house answers for a hundred at once)

-- ---- what disenchanting brings -----------------------------------------------------------------------------------------------------------------
-- Item level up to, the dust, how many, the essence, how many, the shard. Of ten pieces of armor 7.5 give dust, 2 an essence, half a one a shard;
-- weapons the other way round. Better ones always give the shard.
local DUST = {
	{ 15, 10940, 1.5, 10938, 1.5 }, { 20, 10940, 2.5, 10939, 1.5, 10978 }, { 25, 10940, 5, 10998, 1.5, 10978 }, { 30, 11083, 1.5, 11082, 1.5, 11084 },
	{ 35, 11083, 3.5, 11134, 1.5, 11138 }, { 40, 11137, 1.5, 11135, 1.5, 11139 }, { 45, 11137, 3.5, 11174, 1.5, 11177 }, { 50, 11176, 1.5, 11175, 1.5, 11178 },
	{ 55, 11176, 3.5, 16202, 1.5, 14343 }, { 60, 16204, 1.5, 16203, 1.5, 14344 }, { 65, 16204, 3.5, 16203, 2.5, 14344 },
}
local RODS = { [6218] = 1, [6339] = 2, [11130] = 3, [11145] = 4, [16207] = 5 } -- (a better one does the work of the lesser)

local data, lines, makers = nil, {}, {}
function M.PlanData()
	if data then return data end
	data = M.LoadPlanData()
	for line, list in pairs(data.recipes) do
		local own, by = {}, {}
		for i, r in ipairs(list) do
			local one = { id = r[1], rank = r[2], low = r[3], high = r[4], needs = {}, makes = r[6] > 0 and r[6] or nil, count = math.max(1, r[7]), t = r.t, v = r.v,
				paper = r.paper, few = r.few, rep = r.rep, at = r.at, tool = r.tool }
			for j = 1, #r[5], 2 do one.needs[#one.needs + 1] = { r[5][j], r[5][j + 1] } end
			own[i] = one
			if one.makes then
				by[one.makes] = by[one.makes] or {}
				table.insert(by[one.makes], one)
			end
		end
		lines[line], makers[line] = own, by
	end
	return data
end
function M.PlanHas(line) M.PlanData() return lines[line] ~= nil end

-- ---- where a recipe is to be had ------------------------------------------------------------------------------------------------------------------
local function Ours(who)
	local own = data.people[who]
	return own and (not own[2] or own[2] == (UnitFactionGroup("player") == "Alliance" and "A" or "H"))
end

function M.PlanMakers(item) -- (every recipe for it, whatever the profession)
	M.PlanData()
	local list = {}
	for _, by in pairs(makers) do
		for _, r in ipairs(by[item] or {}) do list[#list + 1] = r end
	end
	return list
end

local function Known(id)
	if IsPlayerSpell(id) then return true end
	local info = C_TradeSkillUI.GetRecipeInfo(id)
	return info and info.learned or false
end

M.KnowsRecipe = Known

-- { fee, skill, kind = "known", "trainer" or "vendor", who = { numbers } }, or nil: not for this character.
local function Access(r)
	if Known(r.id) or not r.t and not r.v then return { fee = 0, skill = r.rank, kind = "known" } end
	local best
	local function Try(list, kind, skill)
		if not list then return end
		local who = {}
		for i = 2, #list do if Ours(list[i]) then who[#who + 1] = list[i] end end
		if #who > 0 and (not best or list[1] < best.fee and skill <= best.skill) then best = { fee = list[1], skill = skill, kind = kind, who = who } end
	end
	Try(r.t, "trainer", r.rank)
	local own = r.rep and C_Reputation.GetFactionDataByID(r.rep[1])
	if not r.rep or own and own.reaction >= r.rep[2] then Try(r.v, "vendor", r.at or r.rank) end
	return best
end

-- ---- what things cost and bring --------------------------------------------------------------------------------------------------------------------
-- What one costs to buy; vendor: true where one always has it.
local function Buy(item)
	local price, when = M.PriceOf(item)
	local seen, sold = M.SeenPrice(item), data.sold[item]
	if sold and (not price or when or price > sold) then price, when = sold, nil end
	if not price then return end
	if seen and seen < price then return seen, false end
	return price, not when
end
M.PlanPrice = function(item) M.PlanData() return Buy(item) end

-- What one brings at the auction house: not more than usual, for a single dear one says little.
local function Auctioned(item)
	local one = M.SaleOf(item, 1)
	if not one then return end
	local usual = M.UsualOf(item)
	return usual and math.min(one, usual * 0.95) or one
end

function M.PlanDust(item)
	local own = data.goods[item]
	if not own or own[4] == 0 then return end
	for _, d in ipairs(DUST) do
		if own[3] <= d[1] then
			local shard = d[6] and Auctioned(d[6])
			if own[2] > 2 then return shard or d[6] == nil and Auctioned(10978) or nil end
			local dust, essence = Auctioned(d[2]), Auctioned(d[4])
			if not dust or not essence then return end
			dust, essence = dust * d[3], essence * d[5]
			local often, seldom = own[4] == 4 and dust or essence, own[4] == 4 and essence or dust
			return (d[6] and 0.75 or 0.8) * often + 0.2 * seldom + 0.05 * (shard or 0)
		end
	end
end

local function Enchanter()
	for _, own in ipairs(M.Professions()) do if own.line == 333 then return true end end
	return false
end
M.Enchanter = Enchanter

-- What one of these brings back, and how: "dust", "vendor" or "auction". Where the way chosen doesn't work, the vendor takes it.
M.PLAN_WAYS = { "best", "dust", "vendor", "auction", "keep" }
function M.PlanWorth(item, way, enchanter)
	local own = item and data.goods[item]
	if not own or way == "keep" then return 0 end
	local worth, how = own[1], own[1] > 0 and "vendor" or nil
	if way == "dust" then
		local dust = M.PlanDust(item)
		if dust then return dust, "dust" end
	elseif way == "auction" or way == "best" then
		local sale = own[5] == 0 and Auctioned(item)
		if sale and (sale > worth or way == "auction") then worth, how = sale, "auction" end
		local dust = way == "best" and enchanter and M.PlanDust(item)
		if dust and dust > worth then worth, how = dust, "dust" end
	end
	return worth, how
end

-- ---- the way ---------------------------------------------------------------------------------------------------------------------------------------
-- All that stays the same for one profession and the prices of now.
function M.PlanBook(line)
	M.PlanData()
	local book = { line = line, list = {}, access = {}, costs = {}, worth = {}, unpriced = {}, left = 0, enchanter = Enchanter() }
	for _, r in ipairs(lines[line] or {}) do
		local own = Access(r)
		book.access[r] = own
		if own then book.list[#book.list + 1] = r end
	end
	return book
end

-- What one costs at this skill, bought or made: price, the recipe it is made with (nil: bought).
local function Cost(book, item, skill)
	local step = math.max(1, skill - skill % 5)
	local own = book.costs[item]
	if not own then own = {} book.costs[item] = own end
	local known = own[step]
	if known then return known[1], known[2] end
	if known == false then return Buy(item) end -- (made of itself, in the end)
	own[step] = false
	local price, by = Buy(item), nil
	local fair = price
	for _, r in ipairs(makers[book.line][item] or {}) do
		local access = book.access[r]
		if access and access.skill <= step then
			local sum = 0
			for _, need in ipairs(r.needs) do
				local one = Cost(book, need[1], step)
				sum = sum and one and sum + one * need[2]
			end
			local each = sum and sum / r.count
			if each and (not fair or each + access.fee / SHARE < fair) then price, by, fair = each, r, each + access.fee / SHARE end
		end
	end
	own[step] = { price, by }
	return price, by
end

local function Rod(book, item, skill) -- what the tool still costs; nil: nobody knows
	if C_Item.GetItemCount(item, true) > 0 then return 0 end
	if RODS[item] then
		for rod, n in pairs(RODS) do if n > RODS[item] and C_Item.GetItemCount(rod, true) > 0 then return 0 end end
	end
	return Cost(book, item, skill)
end

local function Chance(r, skill)
	if skill < r.low then return 1 end
	return math.max(0, (r.high - skill) / (r.high - r.low))
end
M.PlanChance = Chance

-- What one try costs, before anything comes back; and what has to be learned or bought once.
local function Once(book, r, skill, paid)
	local sum, first = 0, paid[r] and 0 or book.access[r].fee
	for _, need in ipairs(r.needs) do
		local one, by = Cost(book, need[1], skill)
		if not one then
			book.unpriced[r] = need[1]
			return
		end
		sum = sum + one * need[2]
		if by and not paid[by] then first = first + book.access[by].fee end
	end
	if r.tool and not paid[r.tool] then
		local tool = Rod(book, r.tool, skill)
		if not tool then
			book.unpriced[r] = r.tool
			return
		end
		first = first + tool
	end
	return sum, first
end

-- What so many of it bring, and how most of it comes in.
local function Leave(book, item, count, way)
	local worth, how = M.PlanWorth(item, way, book.enchanter)
	if how ~= "auction" or data.goods[item][4] == 0 or count <= ALIKE then return worth * count, how end
	local rest, other = data.goods[item][1], "vendor"
	local dust = book.enchanter and M.PlanDust(item)
	if dust and dust > rest then rest, other = dust, "dust" end
	rest = math.min(rest, worth)
	return worth * ALIKE + rest * (count - ALIKE), how, other
end

local function Back(book, r, way)
	if not r.makes then return 0 end
	local ways = book.worth[way]
	if not ways then ways = {} book.worth[way] = ways end
	if not ways[r.makes] then ways[r.makes] = Leave(book, r.makes, 2 * ALIKE, way) / (2 * ALIKE) end
	return ways[r.makes] * r.count
end

-- [skill] = the recipe for that point, over the whole way the cheapest.
local function Walk(book, from, to, way, paid, use)
	local run, trace = {}, {} -- (run[r]: the cheapest up to here with r in hand)
	local best, last = 0, nil
	for skill = from, to - 1 do
		local now, by, link = nil, nil, {}
		trace[skill] = link
		for _, r in ipairs(book.list) do
			local chance = skill >= book.access[r].skill and skill < r.high and Chance(r, skill) or 0
			local cost, first
			if chance > 0 then cost, first = Once(book, r, skill, paid) end
			if cost then
				local net = cost - math.max(Back(book, r, way), use[r.makes] and Cost(book, r.makes, skill) * r.count or 0)
				net = net > 0 and net / chance or net -- (what brings a profit is not made worse on purpose)
				local stay, change = run[r], best + first
				local all = (stay and stay <= change and stay or change) + net + 1
				link[r] = stay and stay <= change and r or last or false
				run[r] = all
				if not now or all < now then now, by = all, r end
			else run[r] = nil end
		end
		if not by then -- (nothing for this point)
			now, by, link.gap = best + FAR, "gap", last or false
			run = {}
		end
		best, last = now, by
	end
	local path, r = {}, last
	for skill = to - 1, from, -1 do
		path[skill] = r
		r = trace[skill][r]
	end
	return path
end

-- What the way really takes: the steps, the shopping, what is learned, what is left over and brings something back.
local function Settle(book, path, from, to, way)
	local plan = { way = way, from = from, to = to, steps = {}, shop = {}, spent = 0, learned = 0, back = 0, gap = 0 }
	local stock, bought, paid, want, whose = {}, {}, {}, {}, {}
	local function Learn(r, step)
		if paid[r] then return end
		paid[r] = true
		local access = book.access[r]
		plan.learned = plan.learned + access.fee
		if access.kind ~= "known" then step.learn[#step.learn + 1] = r end
	end
	local function Get(item, count, skill, step, deep)
		want[item] = (want[item] or 0) + count
		local have = math.min(stock[item] or 0, count)
		if have > 0 then
			stock[item], count = stock[item] - have, count - have
		end
		if count == 0 then return end
		local price, by = Cost(book, item, skill)
		if by and deep < 5 then
			Learn(by, step)
			local times = math.ceil(count / by.count)
			for _, need in ipairs(by.needs) do Get(need[1], need[2] * times, skill, step, deep + 1) end
			stock[item] = (stock[item] or 0) + times * by.count - count
			step.first[by] = (step.first[by] or 0) + times
			whose[item] = step
			return
		end
		if not bought[item] then
			local _, vendor = Buy(item)
			bought[item] = { item = item, count = 0, price = Buy(item) or 0, vendor = vendor }
			plan.shop[#plan.shop + 1] = bought[item]
		end
		bought[item].count = bought[item].count + count
		plan.spent = plan.spent + count * bought[item].price
	end
	local skill = from
	while skill < to do
		local r, start, tries = path[skill], skill, 0
		while skill < to and path[skill] == r do
			tries = tries + (r == "gap" and 0 or 1 / Chance(r, skill))
			skill = skill + 1
		end
		local step = { from = start, to = skill, recipe = r ~= "gap" and r or nil, learn = {}, first = {} }
		plan.steps[#plan.steps + 1] = step
		if r == "gap" then plan.gap = plan.gap + skill - start
		else
			step.tries = math.ceil(tries - 0.001)
			local before = plan.spent + plan.learned
			Learn(r, step)
			if r.tool and not paid[r.tool] then
				paid[r.tool] = true
				if Rod(book, r.tool, start) ~= 0 then
					Get(r.tool, 1, start, step, 0)
					step.tool = r.tool
				end
			end
			for _, need in ipairs(r.needs) do Get(need[1], need[2] * step.tries, start, step, 0) end
			if r.makes then stock[r.makes], whose[r.makes] = (stock[r.makes] or 0) + step.tries * r.count, step end
			step.cost, step.back = plan.spent + plan.learned - before, 0
		end
	end
	for item, count in pairs(stock) do
		if count > 0 then
			local worth, how, other = Leave(book, item, count, way)
			local step = whose[item]
			plan.back, step.back = plan.back + worth, step.back + worth
			if step.recipe.makes == item then step.how, step.other = how, other end
		end
	end
	plan.total = plan.spent + plan.learned - plan.back
	plan.score = plan.total + plan.gap * FAR
	return plan, paid, want
end

-- (What gear brings at the auction house depends on how much of it there will be, which only shows in the end: so the search also goes by lower
-- values, and what is really the cheapest counts.)
local BY = { best = { "best", "dust", "vendor", "keep" }, auction = { "auction", "vendor", "keep" }, dust = { "dust", "vendor" }, vendor = { "vendor" }, keep = { "keep" } }
function M.PlanWay(book, from, to, way)
	local best
	for _, by in ipairs(BY[way]) do
		local paid, use, last = {}, {}, nil
		for _ = 1, ROUNDS do
			local plan, had, want = Settle(book, Walk(book, from, to, by, paid, use), from, to, way)
			if last and plan.score >= last then break end
			last, paid, use = plan.score, had, {}
			if not best or plan.score < best.score then best = plan end
			for item in pairs(want) do if makers[book.line][item] then use[item] = true end end -- (what is needed anyway is worth what it saves)
		end
	end
	best.left, best.lacking = 0, {}
	local had = {}
	for _, item in pairs(book.unpriced) do
		best.left = best.left + 1
		if not had[item] then had[item] = true best.lacking[#best.lacking + 1] = item end
	end
	table.sort(best.shop, function(a, b)
		local x, y = a.count * a.price, b.count * b.price
		if x ~= y then return x > y end
		return a.item < b.item
	end)
	return best
end

-- ---- asking the auction house for all of it ----------------------------------------------------------------------------------------------------------
local waiting -- { { keys }, ... }

-- Everything the profession's plan could need a price for.
function M.PlanItems(line)
	M.PlanData()
	local list, had = {}, {}
	local function Add(item, level)
		if had[item] or data.sold[item] then return end
		had[item] = true
		list[#list + 1] = C_AuctionHouse.MakeItemKey(item, level or 0, 0)
	end
	for _, r in ipairs(lines[line] or {}) do
		if Access(r) then
			for _, need in ipairs(r.needs) do Add(need[1]) end
			if r.tool then Add(r.tool) end
			local own = r.makes and data.goods[r.makes]
			if own and own[5] == 0 then Add(r.makes, own[4] > 0 and own[3] or 0) end
		end
	end
	for _, d in ipairs(DUST) do
		Add(d[2]) Add(d[4])
		if d[6] then Add(d[6]) end
	end
	return list
end

local function Next()
	local keys = table.remove(waiting, 1)
	if not keys then
		waiting, M.browsing = nil, nil
		return false
	end
	M.Queue(function()
		M.browsing = "plan"
		C_AuctionHouse.SearchForItemKeys(keys, M.NAME_FIRST)
	end)
	return true
end

function M.AskPlanPrices(line)
	if waiting or M.Scanned() then return end
	waiting = {}
	for i, key in ipairs(M.PlanItems(line)) do
		local n = math.ceil(i / BATCH)
		waiting[n] = waiting[n] or {}
		table.insert(waiting[n], key)
	end
	waiting.all = #waiting
	Next()
end
function M.PlanAsking() return waiting and waiting.all - #waiting, waiting and waiting.all end
function M.ForgetPlanPrices() waiting = nil end

-- An answer of the search; false: it was not for the plan. (The prices themselves are kept by Prices.lua.)
function M.PlanPricesFound()
	if not waiting or M.browsing ~= "plan" then return false end
	if not C_AuctionHouse.HasFullBrowseResults() then M.Queue(function() C_AuctionHouse.RequestMoreBrowseResults() end) else Next() end
	return true
end
