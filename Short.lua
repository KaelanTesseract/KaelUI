-- The bonuses of things in few words: "Increases healing done by up to 135 ..." becomes "Healing +135". Only whole sentences
-- that are understood are changed; what a thing does by chance or for a while stays as the game says it. (English client only:
-- in other languages no sentence fits, and all stays as it is.)
local K = KaelUI

-- {n}: a number, {x}: anything. In the short form %1, %2: what stood there. The first that fits counts.
local RULES = {
	{ "increases healing done by up to {n} and damage done by up to {n} for all magical spells and effects", "Healing +%1, Spell damage +%2" },
	{ "increases healing done by spells and effects by up to {n} and damage done by spells and effects by up to {n}", "Healing +%1, Spell damage +%2" },
	{ "increases damage and healing done by magical spells and effects by up to {n}", "Damage and healing +%1" },
	{ "increases healing done by magical spells and effects by up to {n}", "Healing +%1" },
	{ "increases healing done by spells and effects by up to {n}", "Healing +%1" },
	{ "increases damage done by magical spells and effects by up to {n}", "Spell damage +%1" },
	{ "increases damage done by your spells and effects by up to {n} when fighting {x}", "Spell damage against %2 +%1" },
	{ "increases damage done to {x} by magical spells and effects by up to {n}", "Spell damage against %1 +%2" },
	{ "increases damage done by {x} spells and effects by up to {n}", "%1 damage +%2" },
	{ "increases your damage against {x} by {n}%", "Damage against %1 +%2%" },
	{ "increases your chance to hit by {n}%", "Hit chance +%1%" },
	{ "increases your chance to hit with spells by {n}%", "Spell hit chance +%1%" },
	{ "increases your chance to hit with {x} by {n}%", "Hit chance with %1 +%2%" },
	{ "increases your chance to get a critical strike by {n}%", "Critical strike +%1%" },
	{ "increases your chance to get a critical strike with spells by {n}%", "Spell critical strike +%1%" },
	{ "increases your chance to get a critical strike with melee attacks by {n}%", "Melee critical strike +%1%" },
	{ "increases your chance to get a critical strike with {x} by {n}%", "Critical strike with %1 +%2%" },
	{ "increases your critical strike chance by {n}%", "Critical strike +%1%" },
	{ "increases your critical strike chance with spells and attacks by {n}%", "Critical strike +%1%" },
	{ "increases your critical strike chance with {x} by {n}%", "Critical strike with %1 +%2%" },
	{ "increases your chance to {x} an attack by {n}%", "%1 +%2%" },
	{ "increases your chance to block attacks with a shield by {n}%", "Block +%1%" },
	{ "increases the block value of your shield by {n}", "Block value +%1" },
	{ "reduces chance to be dodged or parried by {n}%", "Enemy dodge and parry -%1%" },
	{ "reduces the chance for your melee attacks to be dodged or parried by {n}%", "Enemy dodge and parry -%1%" },
	{ "restores {n} {x} per 5 sec", "%2 +%1 per 5 sec" },
	{ "restores {n} {x} every 5 sec", "%2 +%1 per 5 sec" },
	{ "allows {n}% of your mana regeneration to continue while casting", "Mana regeneration while casting +%1%" },
	{ "your spells pierce {n} magical resistance", "Spell penetration +%1" },
	{ "decreases the magical resistances of your spell targets by {n}", "Spell penetration +%1" },
	{ "increases your movement speed by {n}% while in {x}. only active outdoors", "Movement speed outdoors in %2 +%1%" },
	{ "increases attack power by {n} in {x} only", "Attack power in %2 +%1" },
	{ "increases attack power by {n} for both you and your pet", "Attack power for you and your pet +%1" },
	{ "increases {x} speed by {n}% in {x}", "%1 speed in %3 +%2%" },
	{ "increased {x} +{n}%", "%1 +%2%" },
	{ "increased {x} +{n}", "%1 +%2" },
	{ "increases {x} +{n}", "%1 +%2" },
	{ "+{n} {x}", "%2 +%1" },
	{ "+{n}% {x}", "%2 +%1%" },
}
for _, way in ipairs({ { "increases", "+" }, { "reduces", "-" }, { "decreases", "-" } }) do
	for _, of in ipairs({ "duration", "cooldown", "casting time", "cast time", "mana cost", "rage cost", "energy cost" }) do
		for unit, sign in pairs({ [" sec"] = " sec", ["%"] = "%", [" min"] = " min", [""] = "" }) do
			RULES[#RULES + 1] = { way[1] .. " the " .. of .. " of {x} by {n}" .. unit, "%1: " .. of .. " " .. way[2] .. "%2" .. sign, true }
		end
	end
	for _, up in ipairs({ "by {n}", "by up to {n}" }) do
		for unit in pairs({ [" sec"] = 1, ["%"] = 1, [""] = 1 }) do RULES[#RULES + 1] = { way[1] .. " {x} " .. up .. unit, "%1 " .. way[2] .. "%2" .. unit } end
	end
end

local PIECES = { ["{n}"] = "([%d%.,]*%d)", ["{x}"] = "(.-)" }
for _, rule in ipairs(RULES) do -- (big or small letters: both fit)
	rule[1] = "^" .. rule[1]:gsub("{?.}?}?", function(piece)
		if PIECES[piece] then return PIECES[piece] end
		return (piece:gsub(".", function(c)
			if c:match("%a") then return "[" .. c:upper() .. c .. "]" end
			return c:match("%p") and "%" .. c or c
		end))
	end) .. "%.?$"
end

local function Number(text)
	local n = tonumber((text:gsub(",", "")))
	return n and ("%g"):format(n) or text
end

local function Upper(text) return text:sub(1, 1):upper() .. text:sub(2) end

local function Words(text, spell)
	text = text:gsub("^[Tt]he ", ""):gsub("^[Yy]our ", "")
	if spell then text = text:gsub(" spells?$", ""):gsub(" abilit%a+$", "") end
	return text
end

local function Put(rule, ...)
	local found = { ... }
	for i, piece in ipairs(found) do
		if piece:match("^[%d%.,]+$") then
			found[i] = Number(piece)
		else
			if piece == "" or piece:find("[%d%.;]") then return end -- (more is said than one thing)
			found[i] = Words(piece, rule[3])
		end
	end
	return Upper((rule[2]:gsub("%%(%d)", function(i) return found[tonumber(i)] end)))
end

local function Sentence(text)
	text = text:gsub("%s+", " "):gsub(" $", ""):gsub("^[Ii]mproves ", "Increases ")
	for _, rule in ipairs(RULES) do
		if text:find(rule[1]) then
			local short = Put(rule, text:match(rule[1]))
			if short then return short end
		end
	end
end

-- What an enchantment says is short already, but for two words.
function K.ShortEnchantment(text) return (text:gsub("Healing Spells", "Healing"):gsub("Damage Spells", "Spell damage")) end

local done = {} -- (line -> short line, or false)
local equip = (ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:") .. " "
local enchanted = ENCHANTED_TOOLTIP_LINE and ENCHANTED_TOOLTIP_LINE:gsub("%%s.*", "") or "Enchanted: "

-- A line of a thing's tooltip in few words, or nil if there is nothing to shorten.
function K.ShortLine(line)
	if done[line] == nil then
		local color, text, rest = line:match("^(|c%x%x%x%x%x%x%x%x)(.-)(|r)$")
		text = text or line
		local short
		if text:sub(1, #enchanted) == enchanted then
			short = K.ShortEnchantment(text)
		elseif text:sub(1, #equip) == equip then
			short = Sentence(text:sub(#equip + 1))
		else
			local set, bonus = text:match("^(%(%d+%) %a+: )(.+)$")
			if not set then set, bonus = text:match("^(Set: )(.+)$") end
			local said = bonus and Sentence(bonus)
			short = said and set .. said
		end
		done[line] = short and short ~= text and (color or "") .. short .. (rest or "") or false
	end
	return done[line] or nil
end
