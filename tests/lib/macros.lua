-- Macros as the game keeps them: two lists sorted by name, G.general and G.special of { name, icon, body }. After character.lua.
return function(G)
	local W = G.W
	Constants = Constants or {}
	Constants.MacroConsts = { MAX_ACCOUNT_MACROS = 120, MAX_CHARACTER_MACROS = 3 }
	MACROS, SLASH_CAST1, SLASH_USE1, SLASH_EQUIP1 = "Macros", "/cast", "/use", "/equip"
	G.general, G.special = { { "Heal", 11, "/cast Heal" }, { "Mount", 12, "/use Wolf" } }, { { "Totem", 13, "/cast Totem" } }
	local function at(i) if i > 120 then return G.special, i - 120 end return G.general, i end
	local function allowed() assert(not G.combat, "blocked in a fight") end
	local function sorted(list, own)
		table.sort(list, function(a, b) return a[1] < b[1] end)
		for i, m in ipairs(list) do if m == own then return i + (list == G.special and 120 or 0) end end
	end
	local function told() W.fireEvent("UPDATE_MACROS") end
	function GetNumMacros() return #G.general, #G.special end
	function GetMacroInfo(i) local list, n = at(i) if list[n] then return unpack(list[n]) end end
	function CreateMacro(name, icon, body, special)
		allowed()
		local list = special and G.special or G.general
		assert(#list < (special and 3 or 120), "too many")
		local own = { name, icon, body or "" }
		list[#list + 1] = own
		local i = sorted(list, own)
		told()
		return i
	end
	function EditMacro(i, name, icon, body)
		allowed()
		local list, n = at(i)
		local own = assert(list[n])
		own[1], own[2], own[3] = name or own[1], icon or own[2], body or own[3]
		i = sorted(list, own)
		told()
		return i
	end
	function DeleteMacro(i) allowed() local list, n = at(i) assert(table.remove(list, n)) told() end
	function PickupMacro(i) allowed() G.picked = i end
	C_Macro = { GetSelectedMacroIcon = function(i) return (select(2, GetMacroInfo(i))) end }
	function strlenutf8(s) return #s end
	local function fill(name, from) _G[name] = function(t) for i = 1, 300 do t[#t + 1] = from + i end end end
	fill("GetLooseMacroIcons", 1000) fill("GetMacroIcons", 2000) fill("GetLooseMacroItemIcons", 3000)
	function GetMacroItemIcons(t) t[#t + 1] = "INV_Sword_01" end
	ChatFrameUtil = ChatFrameUtil or {}
	ChatFrameUtil.InsertLink = function() return false end
	-- The game's window: loaded with the first call.
	function G.openMacros()
		if not MacroFrame then
			MacroFrame = CreateFrame("Frame", "MacroFrame", UIParent)
			MacroFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_MacroUI")
		end
		MacroFrame:Show()
	end
end
