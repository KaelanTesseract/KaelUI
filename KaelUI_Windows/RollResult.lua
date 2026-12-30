-- Who got a thing the group rolled for, and with what number. At bosses the game keeps a list of it; for everything else it only says so
-- in the chat, in its own language.
local _, M = ...

-- What each of its sentences holds, in the order of the English one. (those about you first, or your own would be read as a name)
local NEED, GREED, TRANSMOG = "need", "greed", "transmog"
local SAYINGS = {
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED", { "", "number", "link" }, NEED, true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED_OFF_SPEC", { "", "number", "link" }, NEED, true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_GREED", { "", "number", "link" }, GREED, true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_TRANSMOG", { "", "number", "link" }, TRANSMOG, true },
	{ "LOOT_ROLL_WON_NO_SPAM_NEED", { "", "name", "number", "link" }, NEED, true },
	{ "LOOT_ROLL_WON_NO_SPAM_NEED_OFF_SPEC", { "", "name", "number", "link" }, NEED, true },
	{ "LOOT_ROLL_WON_NO_SPAM_GREED", { "", "name", "number", "link" }, GREED, true },
	{ "LOOT_ROLL_WON_NO_SPAM_TRANSMOGRIFICATION", { "", "name", "number", "link" }, TRANSMOG, true },
	{ "LOOT_ROLL_ROLLED_NEED_ROLE_BONUS", { "", "number", "link", "name" }, NEED },
	{ "LOOT_ROLL_ROLLED_NEED", { "", "number", "link", "name" }, NEED },
	{ "LOOT_ROLL_ROLLED_GREED", { "", "number", "link", "name" }, GREED },
	{ "LOOT_ROLL_ROLLED_TRANSMOG", { "", "number", "link", "name" }, TRANSMOG },
	{ "LOOT_ROLL_LOST_ROLL", { "", "", "number", "link" } }, -- (yours, when it wasn't enough)
	{ "LOOT_ROLL_ALL_PASSED", { "", "link" }, "passed", true },
	{ "LOOT_ROLL_YOU_WON", { "", "link" }, nil, true },
	{ "LOOT_ROLL_WON", { "", "name", "link" }, nil, true },
}

-- "%s won: %s" as a pattern; its places may be numbered ("%2$s"), as in Russian.
local function Reader(sentence, parts)
	local order = {}
	local pattern = sentence:gsub("[%^%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%(%d*)(%$?)([sd])", function(place, _, kind)
		order[#order + 1] = parts[tonumber(place) or #order + 1] or ""
		return kind == "d" and "(%d+)" or "(.+)"
	end)
	pattern = "^" .. pattern .. "$"
	return function(message)
		local found = { message:match(pattern) }
		if not found[1] then return end
		local told = {}
		for i, part in ipairs(order) do told[part] = found[i] end
		return told
	end
end

local readers
-- { link, name (nil: you), number, kind, over = it is decided }, or nil if the message is about something else.
function M.ReadRoll(message)
	if not readers then
		readers = {}
		for _, own in ipairs(SAYINGS) do
			local sentence = _G[own[1]]
			if type(sentence) == "string" then readers[#readers + 1] = { Reader(sentence, own[2]), own[3], own[4] } end
		end
	end
	for _, own in ipairs(readers) do
		local told = own[1](message)
		if told and told.link and told.link:find("|Hitem:", 1, true) then
			return { link = told.link, name = told.name, number = tonumber(told.number), kind = own[2], over = own[3] or false }
		end
	end
end

local KIND
function M.RollKind(state)
	if not KIND then
		local all = Enum.EncounterLootDropRollState
		KIND = { [all.NeedMainSpec] = NEED, [all.NeedOffSpec] = NEED, [all.Greed] = GREED, [all.Transmog] = TRANSMOG }
	end
	return KIND[state]
end

-- The thing itself: two links to it may differ in what doesn't matter here.
function M.SameThing(a, b)
	if a == b then return a ~= nil end
	local one, other = a and a:match("|Hitem:(%d+)"), b and b:match("|Hitem:(%d+)")
	return one ~= nil and one == other
end
