-- The saved data, KaelUIDB: { version, language, profiles = { name -> { module -> settings } },
-- profileByChar = { GUID -> name }, profileByTree (ProfileSwitch.lua), banks = { GUID or "account" -> the bank as last seen }, addons = the addon manager's }. Only what differs from the defaults is saved.
local K = KaelUI
local VERSION = 1
local STANDARD = "Standard"
K.STANDARD = STANDARD

local attached = {} -- module -> its settings in the active profile
local used = {} -- every settings table handed out this session -> its defaults

-- Lets the defaults show through a saved table. Values of the wrong type are dropped, unknown ones stay.
-- (pairs() over the result lists only saved values.)
local function Attach(saved, defaults)
	for key, default in pairs(defaults) do
		local value = rawget(saved, key)
		if value ~= nil and type(value) ~= type(default) then
			saved[key], value = nil, nil
		end
		if type(default) == "table" then
			if value == nil then
				value = {}
				saved[key] = value
			end
			Attach(value, default)
		end
	end
	return setmetatable(saved, { __index = defaults })
end

-- Takes out what equals the default again, and tables left empty.
local function Strip(saved, defaults)
	setmetatable(saved, nil)
	for key, default in pairs(defaults) do
		local value = saved[key]
		if type(default) == "table" and type(value) == "table" then
			Strip(value, default)
			if next(value) == nil then saved[key] = nil end
		elseif value == default then
			saved[key] = nil
		end
	end
end

local function TableIn(parent, key)
	if type(parent[key]) ~= "table" then parent[key] = {} end
	return parent[key]
end

function K:LoadDB()
	if type(KaelUIDB) ~= "table" then KaelUIDB = { welcome = true } end -- (Welcome.lua)
	local db = KaelUIDB
	if type(db.version) ~= "number" then db.version = VERSION end
	TableIn(TableIn(db, "profiles"), STANDARD)
	TableIn(db, "profileByChar")
	TableIn(db, "addons")
	attached, used = {}, {}
	K:ApplyLanguage()
	K:DropLanguages()
end

-- Data that belongs to no profile, such as what was seen in the bank.
function K:GetShared(name) return TableIn(KaelUIDB, name) end

-- A character's whole name, with the surname; known: what else is known of it.
function K.NameOf(guid, known)
	local char = type(KaelUIDB.addons.chars) == "table" and KaelUIDB.addons.chars[guid]
	return char and char.name or known
end

function K:GetProfile()
	local name = KaelUIDB.profileByChar[UnitGUID("player")]
	if name and type(KaelUIDB.profiles[name]) == "table" then return name end
	return STANDARD
end

function K:GetDB(name)
	if not attached[name] then
		local module = K:GetModule(name)
		local saved = TableIn(KaelUIDB.profiles[K:GetProfile()], name)
		local defaults = module and module.defaults or {}
		attached[name] = Attach(saved, defaults)
		used[saved] = defaults
	end
	return attached[name]
end

-- At logout. (Not on a profile change: in combat, modules keep reading the old profile until they're redrawn.)
function K:CleanDB()
	for saved, defaults in pairs(used) do Strip(saved, defaults) end
	attached, used = {}, {}
end

-- The active profile was emptied or taken away: what is in memory isn't written back.
function K:ForgetDB()
	attached, used = {}, {}
end

-- Switches this character to a profile, made if it's new, and redraws every module.
function K:SetProfile(name)
	attached = {}
	TableIn(KaelUIDB.profiles, name)
	KaelUIDB.profileByChar[UnitGUID("player")] = name
	K:RefreshStyle()
end
