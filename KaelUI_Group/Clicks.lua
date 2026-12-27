-- What a click on a party or raid frame does. Kept per class: { ["shift-1"] = "spell:774" }, the modifiers as the game
-- writes them (alt-ctrl-shift-), then the mouse button. A value is one of
--   spell:ID   the highest rank known      rank:ID   exactly this rank      macro:NAME   one of the player's macros
--   target, menu
-- Without one, the left button targets and the right one opens the menu.
local _, GR = ...
local K = KaelUI
local L = K.L

local BUTTONS = 5
local MODIFIERS = { "", "shift-", "ctrl-", "alt-", "ctrl-shift-", "alt-shift-", "alt-ctrl-" }
GR.MODIFIERS = MODIFIERS
local PLAIN = { ["1"] = "target", ["2"] = "menu" }

local function Clicks()
	local clicks = K:GetDB("Group").clicks
	local _, class = UnitClass("player")
	if type(clicks[class]) ~= "table" then clicks[class] = {} end
	return clicks[class]
end

-- ---- what the game is told ---------------------------------------------------------------------------------------
local function Attributes(prefix, button, value, add)
	local kind, what = value:match("^(%a+):?(.*)$")
	if kind == "spell" or kind == "rank" then
		-- By name the game takes the highest rank, by number exactly that one.
		add(prefix .. "type" .. button, "spell")
		add(prefix .. "spell" .. button, kind == "spell" and C_Spell.GetSpellName(tonumber(what)) or tonumber(what))
	elseif kind == "macro" then
		add(prefix .. "type" .. button, "macro")
		add(prefix .. "macro" .. button, what)
	elseif kind == "target" then
		add(prefix .. "type" .. button, "target")
	elseif kind == "menu" then
		add(prefix .. "type" .. button, "togglemenu")
	end
end

local wanted = {} -- list of { attribute, value }
local function Collect()
	wanted = {}
	local clicks = Clicks()
	for button = 1, BUTTONS do
		for _, prefix in ipairs(MODIFIERS) do
			local value = clicks[prefix .. button] or PLAIN[prefix .. button]
			if type(value) == "string" then
				Attributes(prefix, button, value, function(name, what) wanted[#wanted + 1] = { name, what } end)
			end
		end
	end
end

-- One button, out of combat: what it had goes, what is wanted comes.
local function Give(button)
	for _, name in ipairs(button.kaelClicks or {}) do button:SetAttribute(name, nil) end
	button.kaelClicks = {}
	for i, one in ipairs(wanted) do
		button:SetAttribute(one[1], one[2])
		button.kaelClicks[i] = one[1]
	end
end

-- Buttons made later, perhaps in combat, read theirs from their header (see SETUP in Headers.lua).
local function Leave(header)
	header:SetAttribute("_ignore", "clicks")
	header:SetAttribute("clicks", #wanted)
	for i, one in ipairs(wanted) do
		header:SetAttribute("clickname" .. i, one[1])
		header:SetAttribute("clickvalue" .. i, one[2])
	end
	header:SetAttribute("_ignore", nil)
end

-- For a button its header has just made: which ones it already got.
function GR.NoteClicks(button)
	button.kaelClicks = {}
	for i, one in ipairs(wanted) do button.kaelClicks[i] = one[1] end
end

local function Apply()
	Collect()
	GR.EachHeader(function(header)
		Leave(header)
		local n = 1
		while header:GetAttribute("child" .. n) do
			Give(header:GetAttribute("child" .. n))
			n = n + 1
		end
	end)
end
function GR.ApplyClicks()
	K:AfterCombat(Apply)
	GR.DrawCard()
end

-- ---- for the settings -----------------------------------------------------------------------------------------------
function K:GetClick(click) return Clicks()[click] or PLAIN[click] or "none" end
local function Used(what)
	local clicks = Clicks()
	for click, plain in pairs(PLAIN) do if plain == what and not clicks[click] then return true end end
	for _, value in pairs(clicks) do if value == what then return true end end
	return false
end
function K:SetClick(click, value)
	local clicks = Clicks()
	if value == "none" or value == PLAIN[click] then value = nil end
	-- A heal takes the place of target or menu: that moves to the same button with Shift (or Ctrl, Alt), if it's nowhere else.
	local moved = value and not clicks[click] and PLAIN[click]
	clicks[click] = value
	if moved and not Used(moved) then
		for _, prefix in ipairs({ "shift-", "ctrl-", "alt-" }) do
			if not clicks[prefix .. click] then
				clicks[prefix .. click] = moved
				break
			end
		end
	end
	GR.ApplyClicks()
end
function K:ClearClicks()
	local clicks = Clicks()
	for click in pairs(clicks) do clicks[click] = nil end
	GR.ApplyClicks()
end
-- How many clicks of this mouse button were given something.
function K:CountClicks(button)
	local n = 0
	for _, prefix in ipairs(MODIFIERS) do if Clicks()[prefix .. button] then n = n + 1 end end
	return n
end

local function Named(icon, name) return icon and ("|T%s:18:18:0:0:64:64:5:59:5:59|t %s"):format(tostring(icon), name) or name end

-- Bringing back the dead isn't "helpful" to the game. One number each (Shaman, Priest, Paladin, Druid); by its name every rank is found.
local REVIVE = { 2008, 2006, 7328, 20484, 50769 }
-- Nor is what helps a friend and harms an enemy: Dispel Magic, Holy Shock, Penance.
local BOTH = { 527, 20473, 402174, 47540 }
local function Names(ids)
	local names = {}
	for _, id in ipairs(ids) do
		local name = C_Spell.GetSpellName(id)
		if name then names[name] = true end
	end
	return names
end
function GR.Revives() return Names(REVIVE) end

-- The player's spells that go on others, by name; lower ranks below their spell.
local function Spells(ranks)
	local list, bank, revives, both = {}, Enum.SpellBookSpellBank.Player, Names(REVIVE), Names(BOTH)
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if info and not info.shouldHide then
			for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
				if item and item.itemType == Enum.SpellBookItemType.Spell and item.spellID and not item.isPassive
					and (C_SpellBook.IsSpellBookItemHelpful(slot, bank) or revives[item.name] or both[item.name]) then
					local low = C_SpellBook.IsSpellBookItemLowRank(slot, bank)
					if ranks or not low then
						list[#list + 1] = { name = item.name, icon = item.iconID, id = item.spellID, low = low, rank = item.subName or "" }
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.name ~= b.name then return a.name < b.name end
		if a.low ~= b.low then return not a.low end
		local x, y = tonumber(a.rank:match("%d+")) or 0, tonumber(b.rank:match("%d+")) or 0
		if x ~= y then return x > y end
		return a.id > b.id
	end)
	return list
end

-- What one click can be given: { { text, value, more = the rank } }.
function K:ClickChoices(click)
	local list, now, found = {}, K:GetClick(click), false
	local function Add(text, value, rank)
		list[#list + 1] = { text = text, value = value, more = rank and rank ~= "" and rank or nil }
		found = found or value == now
	end
	if not PLAIN[click] then Add(L["Nothing"], "none") end
	Add(L["Take as target"], "target")
	Add(L["Menu"], "menu")
	local mine = now:match("^spell:(%d+)$")
	mine = mine and C_Spell.GetSpellName(tonumber(mine)) -- (kept with the number of an older rank: still the same spell)
	for _, spell in ipairs(Spells(K:GetDB("Group").ranks)) do
		local value = (spell.low and "rank:" or "spell:") .. spell.id
		if not spell.low and spell.name == mine then value = now end
		Add(Named(spell.icon, spell.name), value, spell.low and spell.rank)
	end
	local account, own = GetNumMacros()
	local function Macros(first, count)
		for i = first, first + count - 1 do
			local name, icon = GetMacroInfo(i)
			if name and name:find("%S") then Add(Named(icon, L["Macro: %s"]:format(name)), "macro:" .. name) end
		end
	end
	Macros(1, account)
	Macros(Constants.MacroConsts.MAX_ACCOUNT_MACROS + 1, own)
	if not found then -- (a lower rank that isn't listed, a spell not known any more, a macro that is gone)
		local kind, what = now:match("^(%a+):(.*)$")
		local id = kind ~= "macro" and tonumber(what)
		local name = id and C_Spell.GetSpellName(id) or what or now
		local rank = kind == "rank" and C_Spell.GetSpellSubtext(id)
		Add(kind == "macro" and L["Macro: %s"]:format(name) or Named(id and C_Spell.GetSpellTexture(id), name), now, rank)
	end
	return list
end
