-- The spellbook, macros, and what a click on a secure action button does (Blizzard's SecureTemplates.lua). After lib/group.lua.
return function(G)
	local book = {
		{ "General", { { "Shoot", 5019, harm = true }, { "Endurance", 20550, passive = true } } },
		{ "Restoration", {
			{ "Healing Touch", 5185, "Rank 1", low = true }, { "Healing Touch", 5186, "Rank 2", low = true }, { "Healing Touch", 5187, "Rank 3" },
			{ "Rejuvenation", 774, "Rank 1" }, { "Remove Curse", 2782 }, { "Ancestral Spirit", 2008, "Rank 1", harm = true, low = true }, { "Ancestral Spirit", 20609, "Rank 2", harm = true }, -- (neither helpful)
			 { "Cure Poison", 8946 }, { "Wrath", 5176, "Rank 1", harm = true } } },
	}
	G.book = book
	G.macros = { { "Dispel", 1 }, own = { { "Rebirth", 2 } } }
	Constants = Constants or {}
	Constants.MacroConsts = { MAX_ACCOUNT_MACROS = 120 } -- (there is no global of that name)
	Enum.SpellBookSpellBank, Enum.SpellBookItemType = { Player = 0, Pet = 1 }, { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
	local function at(slot, bank)
		assert(bank == 0)
		for _, line in ipairs(book) do if slot <= #line[2] then return line[2][slot] end slot = slot - #line[2] end
	end
	C_SpellBook = {
		GetNumSpellBookSkillLines = function() return #book end,
		GetSpellBookSkillLineInfo = function(i)
			local before = 0
			for n = 1, i - 1 do before = before + #book[n][2] end
			return { name = book[i][1], itemIndexOffset = before, numSpellBookItems = #book[i][2], shouldHide = false }
		end,
		GetSpellBookItemInfo = function(slot, bank) local s = at(slot, bank) return { name = s[1], spellID = s[2], actionID = s[2], subName = s[3] or "", iconID = 100 + slot, itemType = 1, isPassive = s.passive == true } end,
		IsSpellBookItemHelpful = function(slot, bank) return not at(slot, bank).harm end,
		IsSpellBookItemLowRank = function(slot, bank) return at(slot, bank).low == true end,
	}
	local function byID(id) for _, line in ipairs(book) do for _, s in ipairs(line[2]) do if s[2] == id then return s end end end end
	C_Spell = C_Spell or {}
	C_Spell.GetSpellName = function(id) return byID(id) and byID(id)[1] end
	C_Spell.GetSpellSubtext = function(id) return byID(id) and byID(id)[3] end
	C_Spell.GetSpellTexture = function(id) return byID(id) and 100 end
	function GetNumMacros() return #G.macros, #G.macros.own end
	G.held = {}
	function IsShiftKeyDown() return G.held.shift == true end
	function IsControlKeyDown() return G.held.ctrl == true end
	function IsAltKeyDown() return G.held.alt == true end
	function GetMacroInfo(i)
		if type(i) == "string" then
			for _, m in ipairs(G.macros) do if m[1] == i then return m[1], m[2], "" end end
			for _, m in ipairs(G.macros.own) do if m[1] == i then return m[1], m[2], "" end end
			return
		end
		local m = i > 120 and G.macros.own[i - 120] or G.macros[i] if m then return m[1], m[2], "" end end

	-- G.press(button, 1, "shift-"): what comes out: "spell Rejuvenation party1", "macro Dispel", "target party1", "menu party1"
	function G.press(button, number, prefix)
		prefix = prefix or ""
		local function get(name)
			local a = button.attrs
			for _, key in ipairs({ prefix .. name .. number, "*" .. name .. number, prefix .. name .. "*", "*" .. name .. "*", name }) do if a[key] then return a[key] end end
		end
		local kind, unit = get("type"), tostring(button.attrs.unit)
		if kind == "spell" then return "spell " .. tostring(get("spell")) .. " " .. unit end
		if kind == "macro" then return "macro " .. get("macro") end
		assert(button.attrs.useOnKeyDown == false) -- (else it follows the setting for the action bars)
		if kind then return kind .. " " .. unit end
		return "nothing"
	end
end
