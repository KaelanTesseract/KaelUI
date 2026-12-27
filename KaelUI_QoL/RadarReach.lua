-- Whether one's totems still reach one where the game hides positions (dungeons, raids): by the buff a totem gives. In a fight
-- the game hides what a buff is, but not that one came or went: it is known by what was learnt in calm, by when it came and by
-- its kind. A totem without a buff: what one has walked since setting it down, one cannot be farther away than that.
local _, Q = ...
local K = KaelUI

local _, class = UnitClass("player")
if class ~= "SHAMAN" then return end

local RUN = 7 -- (yards a second while the game does not say)
local BEFORE, AFTER = 0.5, 2.5 -- (a totem's buff comes this near to its being set)
local KINDS = { "HELPFUL|PLAYER", "HELPFUL|CANCELABLE", "HELPFUL|RAID" }
local NOTES = 60 -- (what was found last, to look at when it does not work)
local reach = {}
Q.radarReach = reach
local speed = RUN
local list = "read" -- (or "refused", "hidden": then what is known of the buffs is old and says nothing)
local buffs = {} -- a buff's number -> { at = when it came, name, lasting = has no end }

local function Clear(value) return not issecretvalue(value) and value or nil end

-- What the game tells of a buff even in a fight.
local function Kind(id)
	local kind = ""
	for _, filter in ipairs(KINDS) do
		local told, out = pcall(C_UnitAuras.IsAuraFilteredOutByInstanceID, "player", id, filter)
		kind = kind .. ((not told or issecretvalue(out)) and "?" or out and "-" or "+")
	end
	return kind
end

-- old: those there now came at some time before.
function reach.Auras(old)
	local fine, ids = pcall(C_UnitAuras.GetUnitAuraInstanceIDs, "player", "HELPFUL")
	list = not fine and "refused" or not Clear(ids) and "hidden" or "read"
	if list ~= "read" then return end
	local now, there = GetTime(), {}
	for _, id in ipairs(ids) do
		if issecretvalue(id) then
			list = "hidden"
			return
		end
		local buff = buffs[id] or { at = old and -100 or now }
		there[id] = buff
		if not buff.name then
			local told, data = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id)
			if told and Clear(data) and Clear(data.name) then
				buff.name = data.name
				buff.lasting = Clear(data.expirationTime) == nil or data.expirationTime == 0
			end
		end
	end
	buffs = there
end

local function Near(at, set) return at >= set - BEFORE and at <= set + AFTER end

-- "Mana Spring Totem" gives "Mana Spring".
local function Fits(buff, totem)
	buff, totem = buff:lower(), totem:lower()
	return totem:find(buff, 1, true) ~= nil or buff:find(totem, 1, true) ~= nil
end

local function Learn(totem, known)
	local name = Clear(C_Spell.GetSpellName(totem.id))
	if not name then return end
	local found
	for id, buff in pairs(buffs) do
		if buff.name and buff.lasting and Near(buff.at, totem.set) and Fits(buff.name, name) then found = id end
	end
	if found then known[totem.id] = { name = buffs[found].name, kind = Kind(found) } end
end

local function Find(totem, own)
	local held = buffs[totem.buff]
	if held and (not held.name or held.name == own.name) then return totem.buff end
	local guess
	for id, buff in pairs(buffs) do
		if buff.name == own.name then return id end
		if not buff.name and (Near(buff.at, totem.set) or totem.lost and buff.at >= totem.lost) and Kind(id) == own.kind then guess = id end
	end
	return guess
end

local function Note(slot, totem, own)
	local many = 0
	for _ in pairs(buffs) do many = many + 1 end
	local line = ("%s list %s place %d spell %s known %s buffs %d walked %d buff %s near %s"):format(InCombatLockdown() and "fight" or "calm", list, slot, tostring(totem.id), own and "yes" or "no", many, totem.walked or -1, totem.buff and "yes" or "no", tostring(totem.near))
	local short = line:gsub("buffs %d+ walked %-?%d+ ", "") -- (these alone are nothing new)
	if totem.note == short then return end
	totem.note = short
	local notes = K:GetShared("RadarNotes")
	table.insert(notes, line)
	while #notes > NOTES do table.remove(notes, 1) end
end

-- Several times a second: sets near (true, false, or nil: it cannot be told).
function reach.Look(totems)
	reach.Auras() -- (the event may stay away in a fight)
	local known, now = K:GetShared("RadarBuffs"), GetTime()
	for slot, totem in pairs(totems) do
		if totem.id and not known[totem.id] then Learn(totem, known) end
		local place = "place" .. slot
		if totem.id and known[totem.id] then known[place] = totem.id end
		local own = known[totem.id or known[place]] -- (all four set at once in a fight: which is hidden, most likely the same as before)
		local id = own and list == "read" and Find(totem, own)
		if id then
			totem.buff, totem.lost, totem.near = id, nil, true
		elseif list == "read" and totem.buff and now > totem.set + AFTER then
			totem.lost = totem.lost or now
			totem.near = false
		else
			totem.near = totem.walked and totem.walked <= totem.reach or nil
		end
		Note(slot, totem, own)
	end
end

function reach.Walk(totems, elapsed)
	local now = Clear(GetUnitSpeed("player"))
	if now and now > 0 then speed = now end
	if not Clear(IsPlayerMoving()) then return end
	for _, totem in pairs(totems) do if totem.walked then totem.walked = totem.walked + speed * elapsed end end
end

-- For an evening the totems' nameplates were shown for this: the game's setting goes back to what it was.
function reach.Undo()
	local kept = K:GetShared("RadarPlates")
	if kept.before == nil then return end
	K:AfterCombat(function()
		if kept.before == nil then return end
		C_CVar.SetCVar("nameplateShowFriendlyPlayerMinions", kept.before)
		kept.before = nil
	end)
end
