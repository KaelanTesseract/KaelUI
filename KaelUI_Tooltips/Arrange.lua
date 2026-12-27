-- What the game wants to say in a tooltip, put in order: what it is, its worth as tiles, what it gives, everything else, and
-- the small print at the end. Nothing is left out: a line nobody here knows stays between the bonuses and the small print.
local _, M = ...
local K = KaelUI
local L = K.L

local TYPES = Enum.TooltipDataLineType
local LEAVE = {} -- (lines the game adds pictures or other tooltips to: such a tooltip stays as it is)
for _, name in ipairs({ "NestedBlock", "LearnableSpell", "AzeriteEssenceSlot", "AzeriteEssencePower", "AzeriteItemPowerDescription", "RuneforgeLegendaryPowerDescription",
	"ProfessionCraftingQuality", "Separator" }) do if TYPES[name] then LEAVE[TYPES[name]] = true end end
local WORTH = {} -- ("Stamina": a tile)
for _, name in ipairs({ ITEM_MOD_STRENGTH_SHORT, ITEM_MOD_AGILITY_SHORT, ITEM_MOD_STAMINA_SHORT, ITEM_MOD_INTELLECT_SHORT, ITEM_MOD_SPIRIT_SHORT }) do WORTH[name] = true end
local ACROSS = 3

local function Bare(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Before(format) return (format:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("%%.*", "")) end -- ("Durability ")
local WEAR, NEEDS, SETS, ENCHANTED = Before(DURABILITY_TEMPLATE), Before(ITEM_MIN_LEVEL), Before(EQUIPMENT_SETS), Before(ENCHANTED_TOOLTIP_LINE)

local function Starts(text, start) return start ~= "" and text:sub(1, #start) == start end
local function Red(color) return color and color.r > 0.9 and color.g < 0.3 and color.b < 0.3 end

-- Can it be read, and is it a tooltip we may put in order?
local function Open(data)
	if #data.lines == 0 then return false end
	for _, line in ipairs(data.lines) do
		if issecretvalue(line.type) or issecretvalue(line.leftText) or issecretvalue(line.rightText) or LEAVE[line.type] then return false end
	end
	return true
end

local function List() -- (what is to be written; a gap only between two things)
	local list = {}
	function list.Add(own) list[#list + 1] = own end
	function list.Part(part)
		if #part == 0 then return end
		if #list > 0 and list[#list].kind ~= "tiles" then list.Add({ kind = "gap" }) end
		for _, own in ipairs(part) do list.Add(own) end
	end
	function list.Tiles(tiles)
		for i = 1, #tiles, ACROSS do
			local row = { kind = "tiles" }
			for n = i, math.min(#tiles, i + ACROSS - 1) do row[#row + 1] = tiles[n] end
			list.Add(row)
		end
	end
	return list
end

local function Same(line, color) -- (as the game says it)
	return { kind = "line", text = line.leftText, right = line.rightText, color = color or line.leftColor, rightColor = color or line.rightColor, wrap = line.wrapText }
end
local function Small(text, right, line) return { kind = "line", small = true, text = text, right = right, color = line and Red(line.leftColor) and "bad" or "muted", rightColor = line and Red(line.rightColor) and "bad" or "muted" } end

-- "Healing +135, Spell damage +45": the word on the left, the number on the right.
local function Bonus(into, text, line)
	local short = K:GetDB("Tooltips").short and K.ShortLine(text)
	if not short then return into(Same(line)) end
	local parts = {}
	for part in (Bare(short) .. ", "):gmatch("(.-), ") do
		local word, number = part:match("^(.-) ([%+%-][%d%.]+%%?)$")
		if not word or word:find(":") then return into({ kind = "line", text = short, color = "ink", wrap = true }) end
		parts[#parts + 1] = { kind = "line", text = word, right = number, color = "soft", rightColor = "ink" }
	end
	for _, part in ipairs(parts) do into(part) end
end

local function Into(list) return function(own) list[#list + 1] = own end end

-- Which characters have it, and where; not worth a line while it is only in the bags at hand.
local HEARTHSTONE, MOST = 6948, 8
function M.Owners(tooltip, data)
	local lines = {}
	if not K.WhoHas or not K:GetDB("Tooltips").owners or tooltip.isShopping or issecretvalue(data.id) or not data.id or data.id == HEARTHSTONE then return lines end
	local list, total = K:WhoHas(data.id)
	if #list == 0 or #list == 1 and list[1].mine and list[1].bank == 0 and list[1].worn == 0 then return lines end
	for i, own in ipairs(list) do
		if i > MOST then
			lines[#lines + 1] = { kind = "line", small = true, text = L["and %d more"]:format(#list - MOST), right = " ", color = "muted", rightColor = "muted" }
			break
		end
		local where = {}
		for _, place in ipairs({ { "bags", "Bags" }, { "bank", "Bank" }, { "worn", "Worn" } }) do
			if own[place[1]] > 0 then where[#where + 1] = L[place[2]] .. " " .. own[place[1]] end
		end
		lines[#lines + 1] = { kind = "line", small = true, text = own.name, right = table.concat(where, ", "), color = own.class and RAID_CLASS_COLORS[own.class] or "soft", rightColor = "soft" }
	end
	if #list > 1 then lines[#lines + 1] = { kind = "line", small = true, text = L["Altogether"], right = tostring(total), color = "muted", rightColor = "ink" } end
	return lines
end

function M.ArrangeItem(tooltip, data)
	if not Open(data) then return end
	local name, kind, price
	local tiles, gives, charm, rest, body, small = {}, {}, {}, {}, {}, {}
	local list = List()
	local asIs = false -- (from here on the game compares or lists: the order says something)
	for i, line in ipairs(data.lines) do
		local text, right, what = line.leftText or "", line.rightText, line.type
		local bare = Bare(text)
		local amount, word = bare:match("^%+([%d,]+) (.+)$")
		if not name then
			name = line
		elseif what == TYPES.SellPrice then -- (its text is empty)
			if line.price and not tooltip.isShopping then price = line.price end
		elseif strtrim(bare) == "" and not right then -- (a gap of the game's; ours are elsewhere)
		elseif asIs or ITEM_DELTA_DESCRIPTION and Starts(bare, ITEM_DELTA_DESCRIPTION) then
			asIs = true
			rest[#rest + 1] = Same(line)
		elseif what == TYPES.EquipSlot or not kind and right and i <= 5 and not bare:find("%d") then
			kind = line
		elseif what == TYPES.ItemLevel or what == TYPES.ItemBinding or Starts(bare, WEAR) or Starts(bare, NEEDS) or what == TYPES.UsageRequirement or Starts(bare, SETS) then
			small[#small + 1] = Small(bare, right, line)
		elseif bare:find("^[%d,%.]+ %- [%d,%.]+ ") or bare:find("^%([%d,%.]+ ") or bare:find("^[%d,]+ " .. ARMOR .. "$") then
			body[#body + 1] = { kind = "line", small = true, text = bare, right = right, color = "soft", rightColor = "soft" }
		elseif amount and WORTH[word] then
			tiles[#tiles + 1] = { amount, word }
		elseif what == TYPES.ItemEnchantmentPermanent or Starts(bare, ENCHANTED) then
			charm[#charm + 1] = { kind = "line", text = K.ShortEnchantment(Starts(bare, ENCHANTED) and bare:sub(#ENCHANTED + 1) or bare), color = "rep", wrap = true }
		elseif what == TYPES.GemSocket and (line.gemIcon or line.socketType) then
			local own = Same(line)
			own.text = ("|T%s:14|t %s"):format(line.gemIcon or "Interface\\ItemSocketingFrame\\UI-EmptySocket-" .. line.socketType, text)
			gives[#gives + 1] = own
		elseif Starts(bare, (ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:")) then
			Bonus(Into(gives), text, line)
		else
			local own = Same(line)
			own.text = K:GetDB("Tooltips").short and K.ShortLine(text) or text
			rest[#rest + 1] = own
		end
	end
	local item = not issecretvalue(data.hyperlink) and data.hyperlink or not issecretvalue(data.id) and data.id
	list.icon = item and C_Item.GetItemIconByID(item)
	if name.rightText then table.insert(small, 1, Small(Bare(name.rightText))) end
	list.Add({ kind = "name", text = name.leftText, color = name.leftColor })
	list.Add({ kind = "under", text = kind and strtrim((kind.leftText or "") .. (kind.rightText and " " .. Bare(kind.rightText) or "")) or " ", color = kind and (Red(kind.leftColor) or Red(kind.rightColor)) and "bad" or "muted" })
	list.Tiles(tiles)
	for _, own in ipairs(charm) do gives[#gives + 1] = own end
	list.Part(gives)
	list.Part(rest)
	for i = #body, 1, -1 do table.insert(small, 1, body[i]) end
	if price and price > 0 then
		local each, count = K.VendorPrice(data)
		small[#small + 1] = Small(each and L["Vendor, for 1"] or L["Sells for"], K.UI.Coins(each and count > 1 and each or price))
		if each and count > 1 then small[#small + 1] = Small(L["Vendor, for all %d"]:format(count), K.UI.Coins(price)) end
	end
	list.Part(small)
	list.Part(M.Owners(tooltip, data))
	return list
end

-- A spell: what it costs, how long it takes and how far it reaches as tiles.
function M.ArrangeSpell(_, data)
	if not Open(data) then return end
	local list, tiles, rest = List(), {}, {}
	local function Tile(text)
		local bare = Bare(text or "")
		local n = bare:match("^([%d%.,]+) sec cast$")
		if n then tiles[#tiles + 1] = { n .. " s", L["Cast"] } return true end
		n = bare:match("^([%d%-]+) yd range$")
		if n then tiles[#tiles + 1] = { n .. " yd", L["Range"] } return true end
		n = bare:match("^([%d%.,]+ %a+) cooldown$")
		if n then tiles[#tiles + 1] = { n, L["Cooldown"] } return true end
		local amount, what = bare:match("^([%d,]+) (%a+)$")
		if amount and (what == MANA or what == RAGE or what == ENERGY) then tiles[#tiles + 1] = { amount, what } return true end
	end
	local name = data.lines[1]
	for i = 2, #data.lines do
		local line = data.lines[i]
		local left, right = Tile(line.leftText), Tile(line.rightText)
		if strtrim(line.leftText or "") ~= "" or line.rightText then
			local own = Same(line)
			if left then own.text, own.color, own.right = line.rightText, line.rightColor, nil end
			if right then own.right = nil end
			if not (left and (right or not line.rightText)) then rest[#rest + 1] = own end
		end
	end
	list.Add({ kind = "name", text = name.leftText, color = "ink" })
	if name.rightText then list.Add({ kind = "under", text = Bare(name.rightText), color = "muted" }) end
	if #tiles > 0 then list.Tiles(tiles) end
	list.Part(rest)
	return list
end

-- A creature: its level and how far one is with the quests it belongs to. (Players stay as the game shows them.)
function M.ArrangeUnit(_, data)
	if issecretvalue(data.guid) or not data.guid or not data.guid:find("^Creature") or not Open(data) then return end
	local list, tiles, rest = List(), {}, {}
	local level
	for i = 2, #data.lines do
		local line = data.lines[i]
		local bare = Bare(line.leftText or "")
		local found, kind = bare:match("^" .. LEVEL .. " ([%d%?]+)%s*(.*)$")
		local now, all = bare:match("(%d+)/(%d+)")
		if found and not level then
			level = { found, LEVEL, kind = strtrim(kind) }
		else
			if now and #tiles < 2 then tiles[#tiles + 1] = { now .. " / " .. all, L["Quest"] } end
			if bare ~= "" then rest[#rest + 1] = Same(line) end
		end
	end
	if not level or #tiles == 0 then return end
	list.Add({ kind = "name", text = data.lines[1].leftText, from = data.lines[1] })
	if level.kind ~= "" then list.Add({ kind = "under", text = level.kind, color = "muted" }) end
	table.insert(tiles, 1, level)
	list.Tiles(tiles)
	list.Part(rest)
	return list
end
