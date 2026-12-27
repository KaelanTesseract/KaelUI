-- Which procs are ready. In a fight the game keeps the player's effects secret, but not what they do: a spell costs nothing
-- (or much less) for once, is instant or faster than the others are, or can be used at all. That is watched here for every
-- spell of the book, so no list of talents is needed. The game's own alerts count as well.
local _, P = ...
local K = KaelUI

local REACTIONS = { 7384, 6572, 5308, 14251, 1495, 19306, 24275, 34428 } -- (Overpower, Revenge, Execute, Riposte, Mongoose Bite, Counterattack, Hammer of Wrath, Victory Rush)
local PRESSED = { 16188, 17116, 14751, 12043, 16166, 20216 } -- (Nature's Swiftness twice, Inner Focus, Presence of Mind, Elemental Mastery, Divine Favor: no luck in these)
local STACKED = { 403 } -- (Lightning Bolt: Maelstrom Weapon makes it faster stack by stack; only the full five, when it is instant, are a proc)
local CHEAP, FAST = 0.65, 0.85 -- (how much of the usual is left, at most)
P.KINDS = { "usable", "instant", "free", "faster", "alert" } -- (the first one there gives the colour)

local book, reactions, pressed = {}, {}, {} -- { id, name, icon }; the same for the reactions; names
local usual = {} -- id -> { cost, cast }: the most seen of each
local ready, was = {}, {} -- kind -> spells; reaction -> it was ready at the last look
local alerts, last = {}, {} -- id -> true: the game's own; id -> when it was cast
local quiet -- (since when: one's own cooldown makes spells free or instant)
P.ready, P.alerts, P.usual = ready, alerts, usual

local function Known(value) return value ~= nil and not issecretvalue(value) end
local function DB() return K:GetDB("Procs") end

function P.Read()
	book, reactions, pressed = {}, {}, {}
	local reacts, stacked, bank = {}, {}, Enum.SpellBookSpellBank.Player
	for _, id in ipairs(REACTIONS) do reacts[C_Spell.GetSpellName(id) or id] = true end
	for _, id in ipairs(STACKED) do stacked[C_Spell.GetSpellName(id) or id] = true end
	for _, id in ipairs(PRESSED) do pressed[C_Spell.GetSpellName(id) or id] = true end
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if info and not info.shouldHide then
			for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
				if item and item.itemType == Enum.SpellBookItemType.Spell and item.spellID and not item.isPassive and not C_SpellBook.IsSpellBookItemLowRank(slot, bank) then
					local spell = { id = item.spellID, name = item.name, icon = item.iconID, stacked = stacked[item.name] }
					book[#book + 1] = spell
					if reacts[item.name] then reactions[#reactions + 1] = spell end
				end
			end
		end
	end
end

-- What was usual is learned anew: another level, other talents.
function P.Forget()
	for id in pairs(usual) do usual[id] = nil end
end

-- What a spell costs now, or nil if that can't be said (a cost may be tied to a form one isn't in).
local function Cost(id)
	local costs = C_Spell.GetSpellPowerCost(id)
	if issecretvalue(costs) then return end
	if not costs or #costs == 0 then return 0 end
	for _, one in ipairs(costs) do
		if not Known(one.cost) or not Known(one.hasRequiredAura) then return end
		if one.requiredAuraID == 0 or one.hasRequiredAura then return one.cost end
	end
end

local function Cast(id)
	local info = C_Spell.GetSpellInfo(id)
	return info and Known(info.castTime) and info.castTime or nil
end

local function Add(kind, spell)
	ready[kind] = ready[kind] or {}
	table.insert(ready[kind], spell)
end

-- It stays ready while only the rage for it is missing, so the light doesn't flicker.
local function React(spell)
	local usable, poor = C_Spell.IsSpellUsable(spell.id)
	if not Known(usable) or not Known(poor) then return was[spell.id] end
	local cooldown = C_Spell.GetSpellCooldown(spell.id)
	if cooldown and cooldown.isActive and not cooldown.isOnGCD then return false end
	return usable or poor and was[spell.id] or false
end

local function Look()
	local db = DB()
	for kind in pairs(ready) do ready[kind] = nil end
	local fastest, casts = 0, {}
	for _, spell in ipairs(book) do
		local own = usual[spell.id]
		if not own then
			own = { cost = 0, cast = 0 }
			usual[spell.id] = own
		end
		local cost = Cost(spell.id)
		if cost then
			own.cost = math.max(own.cost, cost)
			if own.cost > 0 and cost <= (spell.stacked and 0 or own.cost * CHEAP) then Add("free", spell) end
		end
		local cast = (own.cast > 0 or not InCombatLockdown()) and Cast(spell.id) -- (one always instant isn't asked about in a fight)
		if cast then
			own.cast = math.max(own.cast, cast)
			if own.cast > 0 and cast == 0 then Add("instant", spell)
			elseif own.cast > 0 then
				casts[#casts + 1] = { spell, cast / own.cast }
				fastest = math.max(fastest, cast / own.cast) -- (the one least helped: haste helps them all alike)
			end
		end
	end
	for _, one in ipairs(casts) do if one[2] < fastest * FAST and not one[1].stacked then Add("faster", one[1]) end end
	for _, spell in ipairs(reactions) do
		local now = React(spell)
		was[spell.id] = now
		if now then Add("usable", spell) end
	end
	for id in pairs(alerts) do Add("alert", { id = id, name = C_Spell.GetSpellName(id), icon = C_Spell.GetSpellTexture(id) }) end
	if quiet then -- (until what was pressed is used up)
		if not ready.free and not ready.instant and GetTime() - quiet > 0.5 then quiet = nil end
		ready.free, ready.instant = nil, nil
	end
	for _, kind in ipairs(P.KINDS) do if not db[kind] then ready[kind] = nil end end
end

-- The spells to show, those cast last first; and the kind that gives the colour.
function P.Spells(most)
	local list, seen, first = {}, {}, nil
	for _, kind in ipairs(P.KINDS) do
		if ready[kind] then
			first = first or kind
			local part = {}
			for i, spell in ipairs(ready[kind]) do part[i] = { spell = spell, at = last[spell.id] or 0, i = i } end
			table.sort(part, function(a, b)
				if a.at ~= b.at then return a.at > b.at end
				return a.i < b.i
			end)
			for _, one in ipairs(part) do
				if #list < most and one.spell.icon and not seen[one.spell.icon] then
					seen[one.spell.icon], list[#list + 1] = true, one.spell
				end
			end
		end
	end
	return list, first
end

function P.Casted(id)
	if not Known(id) then return end
	last[id] = GetTime()
	local name = C_Spell.GetSpellName(id)
	if name and pressed[name] then quiet = GetTime() end
end

P.Look = Look
