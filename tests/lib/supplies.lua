-- Things to use up, for KaelUI_Supplies. (After bags.lua.)
return function(G)
	Enum.ItemClass = Enum.ItemClass or {}
	for k, v in pairs({ Consumable = 0, Container = 1, Weapon = 2, Armor = 4, Recipe = 9 }) do Enum.ItemClass[k] = v end
	Enum.ItemConsumableSubclass = { Generic = 0, Potion = 1, Elixir = 2, Flasksphials = 3, Scroll = 4, Fooddrink = 5, Itemenhancement = 6, Bandage = 7, Other = 8, ItemenhancementTemporary = 15 }
	-- id -> class, subclass, spell, level it needs, how many
	G.goods = { [100] = { 0, 5, "Food", 45, 12 }, [101] = { 0, 5, "Drink", 45, 1 }, [102] = { 0, 1, "Healing Potion", 35, 5 }, [103] = { 4, 0, "Trinket", 1, 1 }, [104] = { 15, 0, "Hearth", 0, 1 },
		[105] = { 0, 1, "Restore Mana", 41, 3 }, [106] = { 0, 1, "Healing Potion", 45, 2 }, [107] = { 0, 7, "First Aid", 0, 9 }, [108] = { 0, 2, "Agility", 30, 1 }, [109] = { 0, 5, "Food", 58, 4 },
		[110] = { 0, 1, "Restore Mana", 10, 1 }, [5512] = { 0, 8, "Minor Healthstone", 10, 1 } }
	G.bag = { 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 5512 }
	G.uncached = {}
	C_Container.GetContainerNumSlots = function(bag) return bag == 0 and #G.bag + 1 or 0 end
	C_Container.GetContainerItemInfo = function(_, slot) local id = G.bag[slot] return id and { itemID = id, stackCount = 1 } or nil end
	C_Item.GetItemInfoInstant = function(id) return id, "", "", "", 1000 + id, G.goods[id][1], G.goods[id][2] end
	C_Item.GetItemInfo = function(id) return "thing", nil, 1, 1, G.goods[id] and G.goods[id][4] end
	C_Item.GetItemSpell = function(id) return G.goods[id][3], 1 end
	C_Item.GetItemCount = function(id) return G.goods[id][5] end
	C_Item.GetItemCooldown = function() return 0, 0, true end
	C_Item.GetItemIconByID = function(id) return 1000 + id end
	C_Item.IsItemDataCachedByID = function(id) return not G.uncached[id] end
	C_Item.RequestLoadItemDataByID = function(id) G.calls[#G.calls + 1] = "load " .. id end
	C_Spell = C_Spell or {}
	C_Spell.GetSpellName = function(id) return ({ [433] = "Food", [430] = "Drink", [441] = "Healing Potion", [437] = "Restore Mana", [746] = "First Aid" })[id] end
	UnitLevel = function() return 50 end
	CreateFont = CreateFont or function(name) local f = G.W.CreateFrame("Frame", nil, UIParent):CreateFontString() _G[name] = f return f end
	local create = CreateFrame
	function CreateFrame(kind, name, parent, template)
		if kind ~= "Cooldown" then return create(kind, name, parent, template) end
		local swipe = create("Frame", name, parent, template)
		function swipe:SetSwipeTexture(t) self.swipe = t end
		function swipe:SetCountdownFont(font) self.countdown = font end
		function swipe:SetCooldown(start, duration) self.start, self.duration = start, duration end
		return swipe
	end
end
