-- Who else in the group lacks something one can give. The reminder shows a button for each kind: it names the next person in
-- range, a click gives it to them, then the next one follows. (One click, one cast: the game allows no more.)
local _, B = ...
local K = KaelUI

local AGAIN = 6 -- (seconds: whom a click did not reach comes last until then, so nobody blocks the rest)
-- { key, every spell that gives it, how many of them are for one person }; mana, role: only for those; single: one person at a
-- time; own: everybody of this class gives their own; off: not by itself
local CLASS = {
	PRIEST = { { "fortitude", { 1243, 21562 }, 1 }, { "spirit", { 14752, 27681 }, 1, mana = true }, { "shadow", { 976, 27683 }, 1, off = true } },
	MAGE = { { "intellect", { 1459, 23028 }, 1, mana = true } },
	DRUID = { { "mark", { 1126, 21849 }, 1 }, { "thorns", { 467 }, 1, role = "TANK", off = true } },
	PALADIN = { { "blessing", { 19740, 19742, 20217, 1038, 19977, 20911, 25782, 25894, 25898, 25895, 25890, 25899 }, 6, own = true } },
	SHAMAN = { { "earthshield", { 974 }, 1, role = "TANK", single = true } },
}
local WITHOUT = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true }
local tried = {} -- unit -> when a click was last meant for them

local function DB() return K:GetDB("Remind") end
local function Kinds() return CLASS[(select(2, UnitClass("player")))] or {} end
local function Is(value, wanted) return not issecretvalue(value) and value == wanted end

function B.WantsOthers(kind)
	local own = DB().othersKinds[kind.key]
	if own ~= nil then return own end
	return not kind.off
end

-- For the settings: what this class can give to others, learned or not.
function K:BuffsForOthers()
	local list = {}
	for _, kind in ipairs(Kinds()) do
		list[#list + 1] = { key = kind[1], name = kind[1] == "blessing" and K.L["A blessing"] or C_Spell.GetSpellName(kind[2][1]) or kind[1], on = not kind.off }
	end
	return list
end

local function Units()
	local list, raid = {}, IsInRaid()
	for i = 1, raid and GetNumGroupMembers() or 4 do
		local unit = (raid and "raid" or "party") .. i
		if UnitExists(unit) and not Is(UnitIsUnit(unit, "player"), true) then list[#list + 1] = unit end
	end
	return list
end

local function There(unit) return Is(UnitIsConnected(unit), true) and Is(UnitIsVisible(unit), true) and Is(UnitIsDeadOrGhost(unit), false) end

local function Has(unit, names, filter)
	for _, name in ipairs(names) do
		if C_UnitAuras.GetAuraDataBySpellName(unit, name, filter) then return true end
	end
	return false
end

local function Fits(unit, kind)
	if kind.role then return Is(UnitGroupRolesAssigned(unit), kind.role) end
	if kind.mana then
		local _, class = UnitClass(unit)
		return class ~= nil and not issecretvalue(class) and not WITHOUT[class]
	end
	return true
end

-- Adds { spell, unit, person, count, name, icon } for each kind somebody in range lacks.
function B.MissingOthers(list)
	if not DB().others or not IsInGroup() or InCombatLockdown() or C_Secrets.ShouldAurasBeSecret() then return end
	local units, now
	for _, kind in ipairs(Kinds()) do
		kind.key = kind[1]
		local names = B.Names(kind[2])
		local spell = B.WantsOthers(kind) and B.Castable(kind.key, B.Names(kind[2], kind[3]))
		if spell then
			units, now = units or Units(), GetTime()
			local filter = kind.own and "HELPFUL|PLAYER" or "HELPFUL"
			local count, first, later, given = 0, nil, nil, kind.single and Has("player", names, "HELPFUL|PLAYER")
			for _, unit in ipairs(units) do
				if There(unit) then
					if kind.single and Has(unit, names, "HELPFUL|PLAYER") then given = true end
					if Fits(unit, kind) and not Has(unit, names, filter) and Is(C_Spell.IsSpellInRange(spell, unit), true) then
						count = count + 1
						if not (tried[unit] and now - tried[unit] < AGAIN) then first = first or unit
						elseif not later or tried[unit] < tried[later] then later = unit end
					end
				end
			end
			local unit = first or later
			if unit and not given then
				local person = UnitName(unit)
				person = person and not issecretvalue(person) and K.State.FullName(unit) or nil
				list[#list + 1] = { key = "others:" .. kind.key, spell = spell, name = person or spell, person = person, unit = unit, count = kind.single and 1 or count, icon = B.IconOf(spell) }
			end
		end
	end
end

-- A click was meant for this one.
function B.Tried(need) if need and need.unit then tried[need.unit] = GetTime() end end
function B.ForgetTried() tried = {} end -- (somebody else may now stand behind the same unit)
