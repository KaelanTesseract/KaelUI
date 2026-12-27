-- Waters, poles, weapons and the game's settings, for KaelUI_Fishing. (After bags.lua and supplies.lua.)
return function(G)
	local W = G.W
	local f = { skill = { 60, 75, 0 }, bags = {}, worn = { [16] = 900, [17] = 901 }, bound = {}, map = 1411, lure = 0, isFish = true, loot = {},
		cvars = { Sound_EnableAllSound = "1", Sound_EnableSFX = "1", Sound_SFXVolume = "0.7", Sound_MusicVolume = "0.4", Sound_AmbienceVolume = "0.6", autoLootDefault = "0", SoftTargetInteract = "1", SoftTargetInteractArc = "0",
			SoftTargetInteractRange = "10" } }
	G.fish = f
	local POLES = { [6256] = true, [6365] = true, [6367] = true }
	INVSLOT_MAINHAND, INVSLOT_OFFHAND, NUM_BAG_SLOTS = 16, 17, 4
	ERR_NOT_IN_COMBAT = "Not in combat"
	Enum.ItemClass.Weapon = 2
	Enum.ItemWeaponSubclass = { Fishingpole = 20 }
	Enum.WeaponSlot = { MainHand = 0 }
	Enum.ItemEnchantType = { Temporary = 2 }
	Enum.UIMapType = { Zone = 3 }
	Enum.SpellBookSpellBank = { Player = 0 }
	local function Id(what) return tonumber(what) or tonumber(tostring(what):match("item:(%d+)")) end
	local function List() local t = {} for id, n in pairs(f.bags) do if n > 0 then t[#t + 1] = id end end table.sort(t) return t end
	C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 20 or 0 end
	C_Container.GetContainerItemInfo = function(bag, slot) local id = bag == 0 and List()[slot] return id and { itemID = id, hyperlink = "item:" .. id, stackCount = f.bags[id], hasLoot = f.loots[id] ~= nil } or nil end
	C_Item.GetItemInfoInstant = function(what) local id = Id(what) return id, "", "", "", 1000 + id, POLES[id] and 2 or 4, POLES[id] and 20 or 0 end
	C_Item.GetItemCount = function(what) return f.bags[Id(what)] or 0 end
	C_Item.GetItemNameByID = function(id) return "Item " .. id end
	C_Item.GetItemIconByID = function(id) return 1000 + id end
	C_Item.GetWeaponEnchantInfo = function() return { { hasEnchant = f.lure > 0, enchantType = 2, timeLeft = f.lure * 1000 } } end
	C_Item.EquipItemByName = function(link, slot)
		if G.combat then error("equipped in a fight") end
		f.equip(Id(link), slot)
	end
	-- A pole takes both hands: what was in the other one goes to the bags.
	function f.equip(id, slot)
		slot = slot or id == 901 and 17 or 16
		if (f.bags[id] or 0) == 0 or slot == 17 and POLES[f.worn[16]] then return end
		local function Off(at) local was = f.worn[at] if was then f.bags[was] = (f.bags[was] or 0) + 1 f.worn[at] = nil end end
		f.bags[id] = f.bags[id] - 1
		Off(slot)
		if POLES[id] then Off(17) end
		f.worn[slot] = id
		W.fireEvent("PLAYER_EQUIPMENT_CHANGED", slot, false)
	end
	function GetInventoryItemID(_, slot) return f.worn[slot] end
	function GetInventoryItemLink(_, slot) return f.worn[slot] and "item:" .. f.worn[slot] end
	function GetProfessions() return nil, nil, nil, f.skill and 4 or nil end
	function GetProfessionInfo() return "Fishing", 1, f.skill[1], f.skill[2], 2, 40, 356, f.skill[3] end
	C_SpellBook = C_SpellBook or {}
	-- (Two spells called Fishing: the first opens the profession's window, the second casts.)
	C_SpellBook.GetSpellBookItemInfo = function(slot) return ({ [41] = { spellID = 1240948, name = "Fishing" }, [42] = { spellID = 7731, name = "Fishing" } })[slot] end
	C_SpellBook.IsSpellKnown = function() return false end
	local SPELLS = { [6529] = 8087, [6530] = 8088, [6533] = 8089, [5476] = 1249505, [8957] = 1249514 }
	C_Item.GetItemSpell = function(id) if SPELLS[id] then return "Use", SPELLS[id] end end
	C_UnitAuras = C_UnitAuras or {}
	C_UnitAuras.GetPlayerAuraBySpellID = function(id) return id == 1249521 and f.fed and { expirationTime = GetTime() + f.fed, points = { f.adds or 18 } } or nil end
	C_CVar = { GetCVar = function(name) return f.cvars[name] end, SetCVar = function(name, value) f.cvars[name] = value end }
	C_Map = C_Map or {}
	C_Map.GetBestMapForUnit = function() return f.map end
	C_Map.GetMapInfo = function(map) return { name = "Map " .. map, mapType = 3, parentMapID = 0 } end
	f.at = { 0.5, 0.5 }
	C_Map.GetPlayerMapPosition = function() return f.at and { GetXY = function() return f.at[1], f.at[2] end } end
	function GetPlayerFacing() return f.face end
	C_Map.GetMapWorldSize = function() return 1000, 667 end
	-- Guild and group, and what addons say to each other: f.said = { { prefix, text, way } }, f.answer = what the game says to a message.
	f.said, f.guild, f.group = {}, true, nil
	LE_PARTY_CATEGORY_HOME = 1
	function IsInGuild() return f.guild end
	function IsInGroup() return f.group ~= nil end
	function IsInRaid() return f.group == "RAID" end
	function IsInInstance() return f.inside == true, "none" end
	Enum.SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3, ChannelThrottle = 8, AddOnMessageLockdown = 11 }
	C_ChatInfo = C_ChatInfo or {}
	C_ChatInfo.InChatMessagingLockdown = function() return f.locked == true end
	C_ChatInfo.RegisterAddonMessagePrefix = function(prefix) f.prefix = prefix return 0 end
	C_ChatInfo.SendAddonMessage = function(prefix, text, way)
		assert(#text <= 255 and #prefix <= 16 and not text:find("|"), "a message the game refuses")
		if f.answer then return f.answer end
		f.said[#f.said + 1] = { prefix, text, way }
		return 0
	end
	function strsplit(mark, text)
		local parts = {}
		for part in (text .. mark):gmatch("(.-)" .. mark) do parts[#parts + 1] = part end
		return unpack(parts)
	end
	C_TooltipInfo = C_TooltipInfo or {}
	LOCKED = "Locked"
	f.loots = {} -- (item -> true, or "locked")
	C_TooltipInfo.GetBagItem = function(_, slot) return { lines = { { leftText = "Thing" }, { leftText = f.loots[List()[slot]] == "locked" and LOCKED or "" } } } end
	C_TooltipInfo.GetItemByID = function() return { lines = {} } end
	function ClearOverrideBindings() if G.combat then error("bound in a fight") end wipe(f.bound) end
	function SetOverrideBinding(_, _, key, command) f.bound[key] = command end
	function SetOverrideBindingClick(_, _, key, name) f.bound[key] = "CLICK " .. name end
	function GetBindingText(key) return key end
	function UnitChannelInfo() if f.channel then return "Fishing", "Fishing", 1, (f.out or 0) * 1000, (f.out or 0) * 1000 + 30000, false, false, f.channel end end
	function UnitIsDeadOrGhost() return f.dead == true end
	function IsPlayerMoving() return f.moving == true end
	function IsMounted() return false end
	function IsSwimming() return false end
	function GetUIPanel() end
	function GetCurrentKeyBoardFocus() end
	function GetCursorPosition() return 0, 0 end
	function IsFishingLoot() return f.isFish end
	function GetNumLootItems() return #f.loot end
	function GetLootSlotLink(slot) return "item:" .. f.loot[slot][1] end
	function GetLootSlotInfo(slot) return 1, "Fish", f.loot[slot][2] end
	wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
	for _, name in ipairs({ "GameMenuFrame", "WorldMapFrame", "Minimap", "ChatFrame1", "GameTooltip" }) do
		if not _G[name] then _G[name] = W.CreateFrame("Frame", name, UIParent) end
	end
	local sheet = W.CreateFrame("Frame", nil, WorldMapFrame)
	sheet:SetSize(1000, 667)
	WorldMapFrame.ScrollContainer = WorldMapFrame.ScrollContainer or { Child = sheet }
	WorldMapFrame.GetMapID = function() return f.map end
	GameTooltip.AddDoubleLine = GameTooltip.AddDoubleLine or function() end
	GameTooltip.SetItemByID = GameTooltip.SetItemByID or function() end
	GameMenuFrame:Hide()
	WorldMapFrame:Hide()
	UIErrorsFrame = { AddMessage = function(_, text) f.told = text end, GetParent = function() end }
end
