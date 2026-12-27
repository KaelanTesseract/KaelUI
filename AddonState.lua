-- The addon manager's logic, without a window: which addons there are and are on, what needs what, profiles.
-- Saved in KaelUIDB.addons: { profiles = { name -> { addon -> on } }, assign = { GUID -> profile },
-- chars = { GUID -> { name, class } }, exempt = { addon -> true }, pending = { full name -> profile },
-- undo = { GUID -> what the last Apply changed }, quiet = true (no message at login) }.
local ADDON_NAME = ...
local K = KaelUI
local L = K.L
local State = {}
K.State = State

local function DB(part)
	local db = KaelUIDB.addons
	if type(db[part]) ~= "table" then db[part] = {} end
	return db[part]
end

local function Me() return UnitGUID("player") end

-- ---- what is installed ------------------------------------------------------------------------------------------
-- A title without colours and pictures, for sorting and searching.
function State.Plain(text)
	return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function State.List()
	local list = {}
	for i = 1, C_AddOns.GetNumAddOns() do
		local name, title, _, _, reason = C_AddOns.GetAddOnInfo(i)
		local deps = { C_AddOns.GetAddOnDependencies(i) }
		list[#list + 1] = {
			name = name,
			title = title and title ~= "" and title or name,
			group = C_AddOns.GetAddOnMetadata(i, "Group") or name,
			enabled = C_AddOns.GetAddOnEnableState(i, Me()) > 0,
			reason = reason,
			deps = deps,
		}
	end
	return list
end

local function ByName(list)
	local map = {}
	for _, addon in ipairs(list) do map[addon.name:lower()] = addon end -- (dependencies ignore case)
	return map
end

-- Some suites are many addons that don't name a common group ("DBM-Core", "DBM-Raids-Vanilla"): those that share the
-- word before the first dash or underscore become one group.
local function Merge(groups)
	local sharing, merged, byPrefix = {}, {}, {}
	local function Prefix(group) return group.key:match("^(%w+)[-_]") or group.key end
	for _, group in ipairs(groups) do sharing[Prefix(group)] = (sharing[Prefix(group)] or 0) + 1 end
	for _, group in ipairs(groups) do
		local prefix = Prefix(group)
		local into = byPrefix[prefix]
		if sharing[prefix] == 1 then
			merged[#merged + 1] = group
		elseif not into then
			into = { key = prefix, title = group.key == prefix and group.title or group.members[1].name:sub(1, #prefix), members = group.members }
			byPrefix[prefix] = into
			merged[#merged + 1] = into
		else
			local leads = group.key == prefix
			if leads then into.title = group.title end
			for i, addon in ipairs(group.members) do table.insert(into.members, leads and i or #into.members + 1, addon) end
		end
	end
	return merged
end

-- on(addon): whether it counts as on (the window passes its unsaved changes); the saved state otherwise.
function State.Groups(list, on)
	on = on or function(addon) return addon.enabled end
	local groups, byKey = {}, {}
	for _, addon in ipairs(list) do
		local key = addon.group:lower()
		local group = byKey[key]
		if not group then
			group = { key = key, title = addon.group, members = {} }
			byKey[key] = group
			groups[#groups + 1] = group
		end
		if addon.name:lower() == key then
			group.title = addon.title
			table.insert(group.members, 1, addon) -- the addon the group is named after leads it
		else
			group.members[#group.members + 1] = addon
		end
	end
	groups = Merge(groups)
	for _, group in ipairs(groups) do
		local count = 0
		for _, addon in ipairs(group.members) do if on(addon) then count = count + 1 end end
		if #group.members == 1 then group.title = group.members[1].title end
		group.on = count
		group.state = count == 0 and "off" or count == #group.members and "on" or "mixed"
		group.sort = State.Plain(group.title):lower()
	end
	table.sort(groups, function(a, b)
		if a.sort ~= b.sort then return a.sort < b.sort end
		return a.key < b.key
	end)
	return groups
end

-- ---- what needs what --------------------------------------------------------------------------------------------
-- Everything `name` needs, directly or not (itself first), and what of it isn't installed.
function State.WithDependencies(name, list)
	local map = ByName(list)
	local names, missing, seen = {}, {}, {}
	local function Visit(wanted)
		local key = wanted:lower()
		if seen[key] then return end
		seen[key] = true
		local addon = map[key]
		if not addon then
			missing[#missing + 1] = wanted
			return
		end
		names[#names + 1] = addon.name
		for _, dep in ipairs(addon.deps) do Visit(dep) end
	end
	Visit(name)
	return names, missing
end

-- The addons that need `name`, directly or not.
function State.Dependents(name, list)
	local found = {}
	for _, addon in ipairs(list) do
		if addon.name:lower() ~= name:lower() then
			for _, needed in ipairs((State.WithDependencies(addon.name, list))) do
				if needed:lower() == name:lower() then
					found[#found + 1] = addon.name
					break
				end
			end
		end
	end
	return found
end

-- The core and this manager's own window stay on.
function State.CanDisable(name) return name ~= ADDON_NAME and name ~= "KaelUI_Options" end

-- ---- changing ---------------------------------------------------------------------------------------------------
-- What a profile would change. unknown: installed, but new to the profile; missing: in it, but not installed.
function State.Diff(profile, list)
	local states = DB("profiles")[profile] or {}
	local exempt = DB("exempt")
	local diff = { enable = {}, disable = {}, unknown = {}, missing = {} }
	local installed = {}
	for _, addon in ipairs(list) do
		installed[addon.name] = true
		local want = states[addon.name]
		if want == nil then
			diff.unknown[#diff.unknown + 1] = addon.name
		elseif not exempt[addon.name] and want ~= addon.enabled then
			if want then
				diff.enable[#diff.enable + 1] = addon.name
			elseif State.CanDisable(addon.name) then
				diff.disable[#diff.disable + 1] = addon.name
			end
		end
	end
	for name in pairs(states) do
		if not installed[name] then diff.missing[#diff.missing + 1] = name end
	end
	table.sort(diff.missing)
	return diff
end

function State.DiffChanges(diff)
	local changes = {}
	for _, name in ipairs(diff.enable) do changes[name] = true end
	for _, name in ipairs(diff.disable) do changes[name] = false end
	return changes
end

local function Write(changes)
	for name, on in pairs(changes) do
		if on then C_AddOns.EnableAddOn(name, Me()) else C_AddOns.DisableAddOn(name, Me()) end
	end
	C_AddOns.SaveAddOns()
end

-- changes: { addon -> on }. Also kept in this character's profile. It takes a /reload to show.
-- assign: a profile to give the character first, false for none, nil to leave it.
function State.Apply(changes, assign)
	if InCombatLockdown() then return false, L["Not in combat."] end
	local before = DB("assign")[Me()]
	if assign ~= nil then DB("assign")[Me()] = assign or nil end
	local profile = DB("assign")[Me()]
	local states = profile and DB("profiles")[profile]
	local undo = { changes = {}, profile = profile, before = before, known = {} }
	local todo = {}
	for _, addon in ipairs(State.List()) do
		local want = changes[addon.name]
		if want ~= nil and (want or State.CanDisable(addon.name)) then
			if want ~= addon.enabled then
				todo[addon.name] = want
				undo.changes[addon.name] = addon.enabled
			end
			if states then
				undo.known[addon.name] = states[addon.name] == nil and "new" or states[addon.name]
				states[addon.name] = want
			end
		end
	end
	Write(todo)
	DB("undo")[Me()] = undo
	return true
end

function State.CanUndo() return DB("undo")[Me()] ~= nil end

function State.Undo()
	local undo = DB("undo")[Me()]
	if not undo then return false end
	if InCombatLockdown() then return false, L["Not in combat."] end
	Write(undo.changes)
	local states = undo.profile and DB("profiles")[undo.profile]
	if states then
		for name, known in pairs(undo.known) do
			if known == "new" then states[name] = nil else states[name] = known end
		end
	end
	DB("assign")[Me()] = undo.before and DB("profiles")[undo.before] and undo.before or nil
	DB("undo")[Me()] = nil
	return true
end

-- ---- profiles ---------------------------------------------------------------------------------------------------
function State.Profiles()
	local names = {}
	for name in pairs(DB("profiles")) do names[#names + 1] = name end
	table.sort(names, function(a, b) return a:lower() < b:lower() end)
	return names
end

local function FreeName(name)
	name = strtrim(name or "")
	if name == "" then return nil, L["A profile needs a name."] end
	if DB("profiles")[name] then return nil, L["There is already a profile with that name."] end
	return name
end

-- The addons' present state as a profile; an existing one of that name is brought up to date if `replace`.
function State.SaveProfile(name, replace)
	local why
	if not (replace and DB("profiles")[name]) then
		name, why = FreeName(name)
		if not name then return false, why end
	end
	local states = DB("profiles")[name] or {} -- (what isn't installed now is kept)
	for _, addon in ipairs(State.List()) do states[addon.name] = addon.enabled end
	DB("profiles")[name] = states
	return true
end

function State.CopyProfile(from, to)
	local source = DB("profiles")[from]
	if not source then return false end
	local name, why = FreeName(to)
	if not name then return false, why end
	local copy = {}
	for addon, on in pairs(source) do copy[addon] = on end
	DB("profiles")[name] = copy
	return true
end

local function Reassign(from, to)
	for _, part in ipairs({ "assign", "pending" }) do
		for who, profile in pairs(DB(part)) do
			if profile == from then DB(part)[who] = to end
		end
	end
	for _, undo in pairs(DB("undo")) do
		if undo.profile == from then undo.profile = to end
		if undo.before == from then undo.before = to end
	end
end

function State.RenameProfile(from, to)
	if not DB("profiles")[from] then return false end
	local name, why = FreeName(to)
	if not name then return false, why end
	DB("profiles")[name], DB("profiles")[from] = DB("profiles")[from], nil
	Reassign(from, name)
	return true
end

function State.DeleteProfile(name)
	if not DB("profiles")[name] then return false end
	DB("profiles")[name] = nil
	Reassign(name, nil)
	return true
end

-- ---- characters -------------------------------------------------------------------------------------------------
function State.FullName(unit)
	local name, surname = UnitName(unit)
	return surname and surname ~= "" and (name .. " " .. surname) or name
end

-- At login: remembers the character and takes up an assignment imported by name.
function State.SeeCharacter()
	local name = State.FullName("player")
	local _, class = UnitClass("player")
	DB("chars")[Me()] = { name = name, class = class }
	local profile = DB("pending")[name]
	DB("pending")[name] = nil
	if profile and DB("profiles")[profile] and not DB("assign")[Me()] then DB("assign")[Me()] = profile end
end

function State.Characters()
	local list = {}
	for guid, char in pairs(DB("chars")) do
		list[#list + 1] = { guid = guid, name = char.name, class = char.class, profile = DB("assign")[guid] }
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

function State.Assign(guid, profile)
	DB("assign")[guid] = profile
end

function State.Assigned() return DB("assign")[Me()] end

function State.IsExempt(name) return DB("exempt")[name] == true end
function State.SetExempt(name, on) DB("exempt")[name] = on and true or nil end

-- ---- ForeverAddonManager's saved profiles -------------------------------------------------------------------------
-- Takes over the profiles this list doesn't have yet, and who uses which. Returns how many profiles.
function State.ImportFAM(db)
	if type(db) ~= "table" or type(db.profiles) ~= "table" then return 0 end
	local count = 0
	for name, profile in pairs(db.profiles) do
		if type(name) == "string" and type(profile) == "table" and type(profile.states) == "table" and not DB("profiles")[name] then
			local states = {}
			for addon, on in pairs(profile.states) do
				if type(addon) == "string" and type(on) == "boolean" then states[addon] = on end
			end
			DB("profiles")[name] = states
			count = count + 1
		end
	end
	if type(db.assignment) == "table" then
		for who, profile in pairs(db.assignment) do
			local name = type(who) == "string" and who:match("^(.-) %- .*$") -- "Name Surname - Realm"
			if name and DB("profiles")[profile] then DB("pending")[name] = profile end
		end
	end
	State.SeeCharacter()
	return count
end
