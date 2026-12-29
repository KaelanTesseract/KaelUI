-- On a creature that can be skinned: the skill it takes, green if one has it, red if not.
local _, M = ...
local K = KaelUI
local L = K.L
local Style = K.Style

local SKINNING, BOSS = 393, 63 -- (the profession; the level counted for a boss, whose own is hidden)
-- The families that have a hide: wolf, cat, bear, boar, crocolisk, gorilla, raptor, tallstrider, scorpid, turtle, bat, hyena, wind serpent, core hound, fox.
local FAMILIES = { [1] = true, [2] = true, [4] = true, [5] = true, [6] = true, [9] = true, [11] = true, [12] = true, [20] = true, [21] = true, [24] = true, [25] = true,
	[27] = true, [312] = true, [319] = true }

local function Known(value) return value ~= nil and not issecretvalue(value) end

-- One's own skill with what is worn for it; nil without the profession.
local function Skill()
	for _, index in pairs({ GetProfessions() }) do
		local _, _, rank, _, _, _, line, more = GetProfessionInfo(index)
		if line == SKINNING then return rank + (more or 0) end
	end
end

function M.SkinSkill(level)
	if level <= 0 then level = BOSS end
	if level <= 10 then return 1 end
	return level <= 20 and (level - 10) * 10 or level * 5
end

-- The game says on a corpse that it can be skinned: remembered for the next one of its kind.
local function Says(data)
	for _, line in ipairs(data.lines or {}) do
		if Known(line.leftText) and line.leftText == UNIT_SKINNABLE_LEATHER then return true end
	end
	return false
end

local function Skinnable(unit, data)
	local player, owned = UnitIsPlayer(unit), UnitPlayerControlled(unit)
	if issecretvalue(player) or issecretvalue(owned) or player or owned then return false end
	local id = Known(data.guid) and tonumber(data.guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
	local learned = K:GetShared("Skins")
	if Says(data) then
		if id and not M.SKINS[id] then learned[id] = true end
		return true
	end
	if id and (M.SKINS[id] or learned[id]) then return true end
	local _, family = UnitCreatureFamily(unit)
	return Known(family) and FAMILIES[family] or false
end

function M.AddSkin(tooltip, unit, data)
	local wish = K:GetDB("Tooltips").skinning
	if wish == "no" then return end
	local skill = Skill()
	if not skill and wish ~= "always" then return end
	if not Skinnable(unit, data) then return end
	local level = UnitLevel(unit)
	if not Known(level) then return end
	local need = M.SkinSkill(level)
	local r, g, b = Style.Color(not skill and "muted" or skill >= need and "rep" or "bad")
	local lacks = skill and skill < need
	tooltip:AddLine(lacks and L["Skinning %d (you have %d)"]:format(need, skill) or L["Skinning %d"]:format(need), r, g, b)
end
