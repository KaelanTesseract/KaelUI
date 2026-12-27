-- Threat: how close everyone is to having the enemy turn on them, 100 % being the one it attacks. Against bosses the numbers
-- are secret: then they stand in the group's order instead of sorted.
local _, M = ...

local WARN = 80 -- (%)

local function Known(value) return not issecretvalue(value) end

-- The enemy: the target, or the one our target fights (healers have a friend as target).
local function Enemy()
	for _, unit in ipairs({ "target", "targettarget" }) do
		if UnitExists(unit) then
			local enemy = UnitCanAttack("player", unit)
			if not Known(enemy) or enemy then return unit end
		end
	end
end

local function Units()
	local units = {}
	if IsInRaid() then
		for i = 1, GetNumGroupMembers() do units[i] = "raid" .. i end
	else
		units[1] = "player"
		for i = 1, 4 do units[#units + 1] = "party" .. i end
	end
	units[#units + 1] = "pet"
	return units
end

local function Entry(unit, enemy)
	if not UnitExists(unit) then return end
	local tanking, _, percent = UnitDetailedThreatSituation(unit, enemy)
	if Known(percent) and not percent then return end
	local _, class = UnitClass(unit)
	local me = UnitIsUnit(unit, "player")
	return { name = UnitName(unit), class = Known(class) and unit ~= "pet" and class or nil, value = percent, max = 100, percent = true,
		me = Known(me) and me or false, tanking = tanking }
end

-- The own number's colour: a warning when it gets close; red when the enemy is on us and that isn't our job.
local function Judge(entry, alone)
	if alone or not Known(entry.value) or not Known(entry.tanking) then return end
	if entry.tanking then
		entry.color = UnitGroupRolesAssigned("player") ~= "TANK" and "bad" or nil
	elseif entry.value >= WARN then
		entry.color = "warn"
	end
end

-- The rows for M.List, and the player's own.
function M.Threat()
	local enemy, entries, own, secret = Enemy(), {}, nil, false
	if not enemy then return entries end
	for _, unit in ipairs(Units()) do
		local entry = Entry(unit, enemy)
		if entry then
			entries[#entries + 1] = entry
			if not Known(entry.value) then secret = true end
			if entry.me then own = entry end
		end
	end
	if own then Judge(own, not IsInGroup()) end
	if not secret then table.sort(entries, function(a, b) return a.value > b.value end) end
	return entries, own
end
