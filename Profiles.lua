-- The interface's profiles: every setting, place and colour under a name; each character uses one. (The addon manager's
-- profiles, which addons are on, are others: AddonState.lua.) A profile can be handed on as a text.
local K = KaelUI
local L = K.L
local Profiles = {}
K.Profiles = Profiles

local STANDARD = K.STANDARD
local MARK = "KUI1:"
local LONGEST, DEEPEST = 200000, 8 -- (of a text taken in, which may be anyone's)

local function All() return KaelUIDB.profiles end

local function Copy(from, depth) -- plain values only, without the defaults that show through; nil if it is none of ours
	if depth > DEEPEST then return end
	local copy = {}
	for key, value in next, from do
		local kind = type(value)
		if type(key) ~= "string" and type(key) ~= "number" then return end
		if kind == "table" then
			value = Copy(value, depth + 1)
			if not value then return end
		elseif kind ~= "string" and kind ~= "number" and kind ~= "boolean" or value ~= value then return end
		copy[key] = value
	end
	return copy
end

function Profiles.List()
	local names = {}
	for name in pairs(All()) do names[#names + 1] = name end
	table.sort(names, function(a, b)
		if (a == STANDARD) ~= (b == STANDARD) then return a == STANDARD end
		return a:lower() < b:lower()
	end)
	return names
end

-- The names of the characters using a profile, as far as they are known.
function Profiles.Users(name)
	local list = {}
	for guid, char in pairs(KaelUIDB.addons.chars or {}) do
		local own = KaelUIDB.profileByChar[guid]
		local uses = (own and All()[own] and own or STANDARD) == name
		for _, other in pairs(K:GetShared("profileByTree")[guid] or {}) do uses = uses or other == name end
		if uses then list[#list + 1] = char.name end
	end
	table.sort(list)
	return list
end

local function Free(name) -- the name to use, or nil and why not
	name = strtrim(name)
	if name == "" then return nil, L["A profile needs a name."] end
	if All()[name] then return nil, L["There is already a profile with that name."] end
	return name
end

-- from: the one to begin with; none for a fresh one.
function Profiles.Add(name, from)
	local free, why = Free(name)
	if not free then return nil, why end
	All()[free] = from and Copy(All()[from] or {}, 1) or {}
	return free
end

function Profiles.Rename(from, to)
	if from == STANDARD or not All()[from] then return nil, L["This profile keeps its name."] end
	local free, why = Free(to)
	if not free then return nil, why end
	All()[free], All()[from] = All()[from], nil
	for guid, name in pairs(KaelUIDB.profileByChar) do if name == from then KaelUIDB.profileByChar[guid] = free end end
	Profiles.TreesRenamed(from, free)
	return free
end

-- Whoever used it has the standard one again; the standard one itself is only emptied. True if this character needs a /reload.
function Profiles.Delete(name)
	local mine = K:GetProfile() == name
	All()[name] = name == STANDARD and {} or nil
	for guid, own in pairs(KaelUIDB.profileByChar) do if own == name then KaelUIDB.profileByChar[guid] = nil end end
	if name ~= STANDARD then Profiles.TreesRenamed(name) end
	if mine then K:ForgetDB() end
	return mine
end

-- For this character, after a /reload: many parts are only built at login.
function Profiles.Use(name)
	Profiles.Picked(name)
	KaelUIDB.profileByChar[UnitGUID("player")] = name ~= STANDARD and name or nil
end

function Profiles.ToText(name)
	local data = Copy(All()[name] or {}, 1)
	if not data then return end
	return MARK .. C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(C_EncodingUtil.SerializeCBOR({ name = name, settings = data })))
end

-- Makes a profile of such a text, under the name it has or the next free one. Returns the name, or nil and why not.
function Profiles.FromText(text)
	text = text:gsub("%s+", "")
	local wrong = L["This is no profile of KaelUI."]
	if text:sub(1, #MARK) ~= MARK or #text > LONGEST then return nil, wrong end
	local fine, data = pcall(function() return C_EncodingUtil.DeserializeCBOR(C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(text:sub(#MARK + 1)))) end)
	if not fine or type(data) ~= "table" or type(data.name) ~= "string" or type(data.settings) ~= "table" then return nil, wrong end
	local settings = Copy(data.settings, 1)
	if not settings then return nil, wrong end
	for _, part in pairs(settings) do if type(part) ~= "table" then return nil, wrong end end
	local base = strtrim((data.name:gsub("[|%c]", ""))):sub(1, 40) -- (no colour codes)
	if base == "" then base = L["Profile"] end
	local name, n = base, 1
	while All()[name] do n = n + 1; name = base .. " " .. n end
	All()[name] = settings
	return name
end
