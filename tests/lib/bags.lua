-- The game's bags, as far as KaelUI_Bags touches them. G.put(bag, slot, id, more) fills a slot from G.things.
return function(G)
	GetInventoryItemDurability = GetInventoryItemDurability or function() end
	local H, W = G.H, G.W
	Enum.BagIndex = { Keyring = -1, ReagentBag = 5, Characterbanktab = -2, CharacterBankTab_1 = 6, AccountBankTab_1 = 15 }
	Enum.BankType = { Character = 0, Guild = 1, Account = 2 }
	Enum.PlayerInteractionType = { TradePartner = 1, Merchant = 5, Banker = 8, MailInfo = 17, Auctioneer = 21, GuildBanker = 10 }
	NUM_BAG_SLOTS = 4
	-- id = { name, quality, class, kind, price }
	G.things = { [6948] = { "Ruhestein", 1, 15, "Sonstiges", 0 }, [1] = { "Heiltrank", 1, 0, "Verbrauchbar", 50 }, [2] = { "Wolfspelz", 0, 15, "Plunder", 12 },
		[3] = { "Kolben", 2, 2, "Waffe", 900 }, [4] = { "Robe", 3, 4, "Rüstung", 1200 }, [5] = { "Leder", 1, 7, "Handwerk", 5 }, [6] = { "Brief", 1, 12, "Quest", 0 },
		[7] = { "Helm", 3, 4, "Rüstung", 700 }, [8] = { "Schlüssel", 1, 13, "Schlüssel", 0 } }
	G.bags = { [0] = { size = 16 }, [1] = { size = 8 }, [2] = { size = 6, family = 32 }, [3] = { size = 0 }, [4] = { size = 0 }, [5] = { size = 0 }, [-1] = { size = 4 },
		[-2] = { size = 9 }, [6] = { size = 12 }, [7] = { size = 6 }, [8] = { size = 0 }, [15] = { size = 10 } }
	Enum.ItemBind = { None = 0, OnAcquire = 1, OnEquip = 2, OnUse = 3 }
	G.things[4].binds, G.things[7].binds = 2, 1
	G.fresh, G.sets, G.calls, G.keyring = {}, {}, {}, true
	local function call(name) return function(...) G.calls[#G.calls + 1] = table.concat({ name, ... }, " ") end end
	function G.put(bag, slot, id, more)
		local item = { id = id, count = 1 }
		for k, v in pairs(more or {}) do item[k] = v end
		G.bags[bag][slot] = item
	end
	C_Container = {
		GetContainerNumSlots = function(bag) return G.bags[bag].size end,
		GetContainerNumFreeSlots = function(bag)
			local free = 0
			for slot = 1, G.bags[bag].size do if not G.bags[bag][slot] then free = free + 1 end end
			return free, G.bags[bag].family or 0
		end,
		GetContainerItemInfo = function(bag, slot)
			local item = G.bags[bag][slot]
			if not item then return end
			local t = G.things[item.id]
			return { iconFileID = 1000 + item.id, stackCount = item.count, isLocked = item.locked or false, isBound = item.bound or false, quality = t[2], itemID = item.id, itemName = t[1], hasNoValue = t[5] == 0, hyperlink = t[1] }
		end,
		GetContainerItemQuestInfo = function(bag, slot) local item = G.bags[bag][slot] return { isQuestItem = item ~= nil and G.things[item.id][3] == 12 } end,
		GetContainerItemEquipmentSetInfo = function(bag, slot) return G.sets[G.bags[bag][slot].id] or false end,
		GetContainerItemCooldown = function(bag, slot) local c = G.bags[bag][slot] and G.bags[bag][slot].cooldown return c and 10 or 0, c or 0, 1 end,
		GetBagName = function(bag) return G.bags[bag].size > 0 and "Beutel " .. bag or nil end,
		ContainerIDToInventoryID = function(bag) return 30 + bag end,
		PickupContainerItem = call("pickup"), SortBags = call("sort"), SortBank = call("sortbank"),
	}
	UnitIsAFK = UnitIsAFK or function() return false end
	GetRealZoneText = GetRealZoneText or function() return G.area or "Moor" end
	C_Item = {
		GetItemInfoInstant = function(id) local t = G.things[id] return id, t[4], "", "", 1000 + id, t[3], 0 end,
		GetItemInfo = function(id)
			for n, t in pairs(G.things) do if t[1] == id then id = n end end -- (by its link too)
			return G.things[id][1], nil, nil, nil, nil, nil, nil, nil, nil, nil, G.things[id][5], nil, nil, G.things[id].binds or 0
		end,
		GetItemMaxStackSizeByID = function(id) return (id == 3 or id == 4 or id == 7 or id == 6948) and 1 or 20 end,
		GetItemQualityColor = function(q) return q / 10, 0.5, 1, "ff" end,
	}
	-- disenchanting
	Enum.ItemClass = Enum.ItemClass or {}
	Enum.ItemClass.Weapon, Enum.ItemClass.Armor = 2, 4
	ITEM_DISENCHANT_NOT_DISENCHANTABLE = "Cannot be disenchanted"
	ERR_CANT_BE_DISENCHANTED, SPELL_FAILED_CANT_BE_DISENCHANTED, SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL = "Item cannot", "Item cannot", "Skill too low"
	ERR_INV_FULL = ERR_INV_FULL or "Inventory is full."
	ItemLocation = ItemLocation or {}
	ItemLocation.CreateFromBagAndSlot = ItemLocation.CreateFromBagAndSlot or function(_, bag, slot) return { bag = bag, slot = slot } end
	C_Item.GetItemGUID = function(at) local item = G.bags[at.bag][at.slot] return item and (item.guid or "Item-" .. item.id) end
	C_TooltipInfo = C_TooltipInfo or {}
	C_TooltipInfo.GetBagItem = C_TooltipInfo.GetBagItem or function(bag, slot)
		local item = G.bags[bag][slot]
		return { lines = { { leftText = item and item.solid and ITEM_DISENCHANT_NOT_DISENCHANTABLE or "Name" } } }
	end
	C_SpellBook = C_SpellBook or {}
	C_SpellBook.ContainsAnyDisenchantSpell = function() return G.disenchants == true end
	G.keys = {}
	UIErrorsFrame = UIErrorsFrame or { AddMessage = function() end }
	function SetOverrideBindingClick(_, _, key, button) G.keys[key] = button end
	function ClearOverrideBindings() G.keys = {} end
	C_NewItems = { IsNewItem = function(bag, slot) return G.fresh[bag .. "." .. slot] == true end, RemoveNewItem = function(bag, slot) G.fresh[bag .. "." .. slot] = nil end }
	C_ActionBar = { ShouldShowKeyring = function() return G.keyring end }
	C_MerchantFrame = { IsSellAllJunkEnabled = function() return true end, GetNumJunkItems = function() return G.junk or 0 end, SellAllJunkItems = call("sell") }
	function GetKeyRingSize() return G.bags[-1].size end
	G.time, G.money = 100, 5007577
	function GetTime() return G.time end
	function GetMoney() return G.money end
	function CanMerchantRepair() return true end
	G.repair = 1250
	function GetRepairAllCost() return G.repair, G.repair > 0 end
	RepairAllItems, PutItemInBag, PickupBagFromSlot, PutKeyInKeyRing = call("repair"), call("put"), call("take"), call("key")
	function CursorHasItem() return G.cursor == true end
	function GetInventoryItemTexture(_, slot) if slot < 30 then return G.wears[slot] and 1000 + G.wears[slot] end if G.bags[slot - 30].size > 0 then return 500 + slot end end
	-- The bank: its contents can be read only at a banker, as in the game.
	G.boughtTabs = 2
	C_Bank = { CanViewBank = function(kind) return G.atBank == true and (kind == 0 or G.account == true) end,
		FetchPurchasedBankTabIDs = function(kind) return kind == 0 and { 6, 7 } or { 15 } end,
		FetchMaxNumBankTabs = function() return 4 end, FetchNumPurchasedBankTabs = function() return G.boughtTabs end,
		CloseBankFrame = function() G.calls[#G.calls + 1] = "closebank" G.leaveBank() end }
	W.CreateFrame("Frame", "BankFrame", UIParent):Hide()
	local size = C_Container.GetContainerNumSlots
	function C_Container.GetContainerNumSlots(bag) return bag >= 6 and not G.atBank and 0 or size(bag) end
	function G.visitBank() G.atBank = true OpenAllBags() BankFrame:Show() end
	function G.leaveBank() CloseAllBags() BankFrame:Hide() G.atBank = false end
	function UnitName() return "Kael" end
	function GetRealmName() return "Realm" end
	G.wears = {} -- [slot] = item (what is worn, for Stock.lua)
	local function worn(slot, i) local id = G.wears[slot] return id and G.things[id][i] end
	GetInventoryItemID = GetInventoryItemID or function(_, slot) return G.wears[slot] end
	GetInventoryItemLink = GetInventoryItemLink or function(_, slot) local name = worn(slot, 1) return name and "item:" .. G.wears[slot] .. ":[" .. name .. "]" end
	GetInventoryItemQuality = GetInventoryItemQuality or function(_, slot) return worn(slot, 2) end
	G.now = 1000000
	function time() return G.now end
	function IsModifiedClick() return G.modified == true end
	function HandleModifiedItemClick(link) G.calls[#G.calls + 1] = "link " .. link end
	GameTooltip = GameTooltip or W.CreateFrame("Frame")
	G.tip = {}
	function GameTooltip:SetOwner() G.tip = {} end
	function GameTooltip:SetText(t) G.tip[1] = t end
	function GameTooltip:AddLine(t) G.tip[#G.tip + 1] = t end
	function GameTooltip:SetInventoryItem(_, slot) if G.bags[slot - 30].size > 0 then G.tip[1] = "Beutel" return true end return false end

	function GameTooltip:SetHyperlink(link) G.tip[1] = link end
	function GameTooltip:SetBagItem(bag, slot) if G.bags[bag][slot] then G.tip[1] = "Banktasche" return true end return false end

	-- The game's windows and the functions that open them.
	function hooksecurefunc(owner, name, after)
		if type(owner) == "string" then owner, name, after = _G, owner, name end
		local before = owner[name]
		rawset(owner, name, function(...) before(...) after(...) end)
	end
	W.CreateFrame("Button", "KeyRingButton", UIParent)
	W.CreateFrame("Frame", "ContainerFrameCombinedBags", UIParent):Hide()
	for i = 1, 7 do W.CreateFrame("Frame", "ContainerFrame" .. i, UIParent):Hide() end
	function IsAnyBagOpen() return ContainerFrameCombinedBags.shown == true end
	function OpenAllBags() ContainerFrameCombinedBags:Show() end
	function CloseAllBags() ContainerFrameCombinedBags:Hide() end
	function ToggleAllBags() if IsAnyBagOpen() then ContainerFrameCombinedBags:Hide() else ContainerFrameCombinedBags:Show() end end

	-- The game's bag button: it reads its bag and slot like this.
	local create = CreateFrame
	function CreateFrame(kind, name, parent, template)
		if kind ~= "ItemButton" then return create(kind, name, parent, template) end
		assert(template == "ContainerFrameItemButtonTemplate")
		local button = create("Button", name, parent)
		button:SetSize(37, 37)
		button:Hide()
		button.icon = button:CreateTexture(nil, "BORDER")
		button.NewItemTexture, button.BattlepayItemTexture = button:CreateTexture(), button:CreateTexture() -- (both shown, as in the template)
		button.Cooldown = create("Frame", nil, button)
		function button.Cooldown:SetCooldown(start, duration) self.start, self.duration = start, duration end
		button.where = function(self) return self:GetParent():GetID(), self:GetID() end
		return button
	end
end
