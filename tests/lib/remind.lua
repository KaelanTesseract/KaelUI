-- For the reminder of missing buffs: G.effects { name, left, whole }, G.enchants[slot], G.worn[slot], the spell book. After supplies.lua, group.lua.
return function(G)
	local H, S = G.H, G.H.secret
	Enum.ItemWeaponSubclass = { Axe1H = 0, Axe2H = 1, Mace1H = 4, Mace2H = 5, Sword1H = 7, Staff = 10, Unarmed = 13, Dagger = 15, Fishingpole = 20 }
	Enum.WeaponSlot = { MainHand = 0, OffHand = 1, Ranged = 2 }
	Enum.ItemEnchantType = { None = 0, Permanent = 1, Temporary = 2, Imbue = 3 }
	Enum.SpellBookSpellBank, Enum.SpellBookItemType = { Player = 0, Pet = 1 }, { None = 0, Spell = 1 }
	local NAMES = { [14752] = "Divine Spirit", [19740] = "Blessing of Might", [19742] = "Blessing of Wisdom", [1243] = "Power Word: Fortitude", [21562] = "Prayer of Fortitude", [588] = "Inner Fire", [976] = "Shadow Protection", [8232] = "Windfury Weapon", [8024] = "Flametongue Weapon",
		[324] = "Lightning Shield", [408510] = "Water Shield", [974] = "Earth Shield", [51730] = "Earthliving Weapon", [17627] = "Distilled Wisdom", [883] = "Call Pet", [982] = "Revive Pet", [19705] = "Well Fed", [433] = "Food", [139] = "Renew", [13165] = "Aspect of the Hawk" }
	G.known = { 1243, 588, 976, 139 }
	G.effects, G.enchants, G.worn = {}, {}, {}
	C_Spell.GetSpellName = function(id) return NAMES[id] or id == 40205 and "Mongoose" or nil end
	C_Spell.GetSpellIDForSpellIdentifier = function(name) for id, n in pairs(NAMES) do if n == name then return id end end end
	C_SpellBook = {
		GetNumSpellBookSkillLines = function() return 1 end,
		GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #G.known } end,
		GetSpellBookItemInfo = function(slot) return { name = NAMES[G.known[slot]], spellID = G.known[slot], iconID = 100 + slot, itemType = 1 } end,
		IsSpellBookItemHelpful = function() return true end,
		IsSpellBookItemLowRank = function() return false end,
	}
	C_CVar = { GetCVarBool = function(name) assert(name == "ActionButtonUseKeyDown") return G.onPress == true end }
	function IsMouseButtonDown() return G.pressed == true end
	C_Secrets = { ShouldAurasBeSecret = function() return G.hidden == true end }
	C_UnitAuras = C_UnitAuras or {}
	C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
		assert(unit == "player" and filter == "HELPFUL")
		local e = G.effects[i]
		if not e then return end
		local ends = e[2] and GetTime() + e[2] or 0
		if G.hidden then return { name = S(e[1]), expirationTime = S(ends), duration = S(e[3] or 0) } end
		return { name = e[1], expirationTime = ends, duration = e[3] or 0 }
	end
	C_Item.GetWeaponEnchantInfo = function(slot) return { { hasEnchant = true, enchantType = 1, timeLeft = 0 }, G.enchants[slot] } end
	C_Item.GetItemNameByID = function(id) return "thing " .. id end
	-- 200: food that makes well fed, 201: an oil, 202: a weightstone, 300: a sword, 301: a mace
	for id, own in pairs({ [200] = { 0, 5, "Food", 45, 3 }, [201] = { 0, 6, "Oil", 40, 1 }, [203] = { 0, 3, "Distilled Wisdom", 50, 1 }, [204] = { 0, 2, "Mighty Agility", 45, 1 }, [205] = { 0, 2, "Mongoose", 40, 1 }, [5996] = { 0, 2, "Breathing", 50, 1 }, [3239] = { 0, 6, "Stone", 45, 1 }, [300] = { 2, 7, nil, 1, 1 }, [301] = { 2, 4, nil, 1, 1 }, [302] = { 2, 20, nil, 1, 1 } }) do G.goods[id] = own end
	G.bag = {}
	C_TooltipInfo = C_TooltipInfo or {}
	C_TooltipInfo.GetItemByID = function(id) return { lines = { { leftText = "thing" }, { leftText = id == 200 and "If you spend at least 10 seconds eating you will become Well Fed." or "Restores health." } } } end
	function GetInventoryItemID(_, slot) return G.worn[slot] end
	function IsMounted() return G.mounted == true end
	function UnitOnTaxi() return false end
	function UnitInVehicle() return false end
	function UnitIsDeadOrGhost() return G.dead == true end
	function UnitIsDead() return G.petDead == true end
	function UnitExists(unit) return unit == "pet" and G.pet == true end
	function IsResting() return G.resting == true end
	function IsInInstance() return G.inside == true or type(G.inside) == "string", G.inside == true and "party" or G.inside or "none" end
	-- G.talents = points in Elemental, Enhancement, Restoration
	G.talents = { 0, 0, 0 }
	C_SpecializationInfo = { GetActiveSpecGroup = function() return 1 end, GetCombatConfigIDForSpecGroup = function() return 5 end }
	C_Traits = {
		GetConfigInfo = function() return { treeIDs = { 7 } } end,
		GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, orderIndex = 1, skillLineID = 375 }, { groupID = 3, orderIndex = 3, skillLineID = 374 }, { groupID = 2, orderIndex = 2, skillLineID = 373 } } end,
		GetGroupCurrencyInfo = function(_, ids)
			local list = {}
			for i, id in ipairs(ids) do list[i] = { traitNodeGroupID = id, currencyInfos = { { spent = G.talents[id] } } } end
			return list
		end,
	}
	function IsInGroup() return G.group == true end
	function RegisterStateDriver(f, what, text) assert(what == "visibility" and not InCombatLockdown()) f.driver = text f:Show() end
end
