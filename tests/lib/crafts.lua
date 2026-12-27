-- The game's professions, as far as our window reads them. G.crafts: the recipes of the open one; G.jobs: what was learned.
return function(G)
	local W = G.W
	G.calls = G.calls or {}
	local function call(name) return function(...) local t = { ... } for i, v in ipairs(t) do t[i] = type(v) == "table" and "{}" or tostring(v) end G.calls[#G.calls + 1] = table.concat({ name, unpack(t) }, " ") end end
	-- G.jobs[i] = { name, icon, rank, most, line, spells = { { id, name, icon, opens } } }
	G.jobs, G.crafts, G.goods2, G.have = {}, {}, {}, {}
	G.openLine, G.tracked, G.linked, G.wearables = nil, {}, false, {}
	function GetProfessions() local t = {} for i = 1, #G.jobs do t[i] = i end return unpack(t) end
	function GetProfessionInfo(i) local j = G.jobs[i] return j[1], j[2], j[3], j[4], #j.spells, i * 100, j[5] end
	local book = C_SpellBook and C_SpellBook.GetSpellBookItemInfo
	C_SpellBook = C_SpellBook or {}
	C_SpellBook.GetSpellBookItemInfo = function(slot, bank)
		local job = G.jobs[math.floor(slot / 100)]
		local spell = job and job.spells[slot % 100]
		if spell then return { spellID = spell[1], name = spell[2], iconID = spell[3], isPassive = false } end
		return book and book(slot, bank)
	end
	Enum.TradeskillRecipeType = { Item = 1, Salvage = 2, Enchant = 3, Gathering = 4 }
	-- G.goods2[id] = { name, quality, slot }
	for name, fn in pairs({ GetItemInfo = function(id) local t = G.goods2[id] if t then return t[1], "[" .. t[1] .. "]", t[2] end end, GetItemQualityByID = function(id) return G.goods2[id] and G.goods2[id][2] end,
		GetItemCount = function(id, bank) return G.goods2[id] and (G.have[id] or 0) + (bank and G.have.bank or 0) end, GetItemIconByID = function(id) return G.goods2[id] and (G.goods2[id][4] or 9000 + id) end,
		GetItemInfoInstant = function(id) if G.goods2[id] then return id, "", "", G.goods2[id][3] or "" end end }) do
		local before = C_Item[name]
		C_Item[name] = function(id, ...) if G.goods2[id] then return fn(id, ...) end if before then return before(id, ...) end end
	end
	C_Item.GetItemLinkByGUID = function(guid) return "[" .. guid .. "]" end
	C_Item.GetItemLocation = function(guid) return { guid = guid } end
	INVTYPE_HEAD, INVTYPE_CHEST = "Head", "Chest"
	-- G.crafts[i] = { id, name, hard, category, item, needs = { { item, count } }, count, favorite, enchant, points }
	local function find(id) for _, c in ipairs(G.crafts) do if c.id == id then return c end end end
	local T = {}
	C_TradeSkillUI = T
	T.CanTradeSkillShowCraftingUI = function(spell) for _, j in ipairs(G.jobs) do for _, s in ipairs(j.spells) do if s[1] == spell then return s[4] == true end end end return false end
	T.GetBaseProfessionInfo = function()
		for _, j in ipairs(G.jobs) do if j[5] == G.openLine then return { professionID = j[5], professionName = j[1], skillLevel = j[3], maxSkillLevel = j[4] } end end
		return { professionID = 0, professionName = "", skillLevel = 0, maxSkillLevel = 0 }
	end
	T.IsTradeSkillLinked = function() return G.linked end
	for _, name in ipairs({ "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting", "IsRuneforging", "IsDataSourceChanging" }) do T[name] = function() return false end end
	T.GetFilteredRecipeIDs = function() local t = {} for i, c in ipairs(G.crafts) do t[i] = c.id end return t end
	T.GetRecipeInfo = function(id)
		local c = find(id)
		return c and { recipeID = id, name = c.name, icon = c.icon or 100 + id, relativeDifficulty = c.hard, canSkillUp = c.hard < 3, numSkillUps = c.points or 1, maxTrivialLevel = 290, favorite = c.favorite or false,
			categoryID = c.category, learned = not c.unknown, craftable = true, disabled = false, canCreateMultiple = not c.enchant }
	end
	T.GetRecipeSchematic = function(id)
		local c, slots = find(id), {}
		for i, need in ipairs(c.needs) do slots[i] = { reagents = { { itemID = need[1] } }, quantityRequired = need[2], required = true } end
		return { recipeID = id, outputItemID = c.item, quantityMin = 1, quantityMax = 1, recipeType = c.enchant and 3 or 1, reagentSlotSchematics = slots }
	end
	T.GetCategoryInfo = function(id) return { name = G.categories[id], uiOrder = id } end
	T.GetCraftableCount = function(id) return find(id).count or 0 end
	T.GetRecipeCooldown = function(id) return find(id).wait, false, 0, 0 end
	T.GetRecipeRequirements = function(id) local t = find(id).tool return t and { { name = t[1], met = t[2] } } or {} end
	T.GetRecipeDescription = function(id) local c = find(id) return c and c.text or "" end
	T.GetEnchantItems = function() return G.wearables end
	T.CanStoreEnchantInItem = function(guid) return guid == "Scroll" end
	T.GetRemainingRecasts = function() return G.recasts or 0 end
	T.IsRecipeTracked = function(id) return G.tracked[id] == true end
	T.SetRecipeTracked = function(id, on) G.tracked[id] = on end
	T.SetRecipeFavorite = function(id, on) find(id).favorite = on W.fireEvent("TRADE_SKILL_FAVORITES_CHANGED", on, id) end
	T.GetRecipeLink = function(id) return "[" .. find(id).name .. "]" end
	T.GetTradeSkillListLink = function() return "[Alchemy]" end
	T.CanTradeSkillListLink = function() return true end
	T.CraftRecipe, T.CraftEnchant = call("craft"), call("enchant")
	T.OpenTradeSkill = function(line) assert(not G.combat, "opened in a fight") G.openLine = line W.fireEvent("TRADE_SKILL_SHOW") return true end
	C_AuctionHouse = { GetBrowseResults = function() return G.auctions end, GetNumCommoditySearchResults = function() return 1 end, GetCommoditySearchResultInfo = function() return { unitPrice = 77 } end }
	function GetRealmName() return "Realm" end
	function GameTooltip:SetItemByID(id) G.tip = { "item " .. id } end
	T.GetRecipeSourceText = function(id) return find(id).source end
	IsPlayerSpell = IsPlayerSpell or function() return false end
	UiMapPoint = UiMapPoint or { CreateFromCoordinates = function(map, x, y) return { uiMapID = map, position = { x = x, y = y } } end }
	C_Map = C_Map or {}
	C_Map.CanSetUserWaypointOnMap = function() return true end
	C_Map.SetUserWaypoint = function(point) G.pin = point end
	C_SuperTrack = C_SuperTrack or {}
	C_SuperTrack.SetSuperTrackedUserWaypoint = call("follow pin")
	C_AddOns.EnableAddOn = C_AddOns.EnableAddOn or function() end
	C_Spell.GetSpellInfo = C_Spell.GetSpellInfo or function() return nil end
	C_QuestLog = C_QuestLog or {}
	C_QuestLog.GetTitleForQuestID = C_QuestLog.GetTitleForQuestID or function() end
	-- G.recipeData: what the free data addon holds; loaded when asked for.
	local exists, load = C_AddOns.DoesAddOnExist, C_AddOns.LoadAddOn
	C_AddOns.DoesAddOnExist = function(name) if name == "DaylightRecipes_Data" then return G.recipeData ~= nil end return exists and exists(name) end
	C_AddOns.LoadAddOn = function(name) if name == "DaylightRecipes_Data" then DaylightRecipesData = { format = 1, tables = G.recipeData } return true end return load(name) end
	local close = HideUIPanel
	function HideUIPanel(frame) if frame == ProfessionsFrame then assert(not G.combat, "closed in a fight") frame:Hide() G.openLine = nil else close(frame) end end
	G.asked = {}
	C_TooltipInfo = C_TooltipInfo or {}
	C_TooltipInfo.GetHyperlink = function(link) G.asked[#G.asked + 1] = link end
	IsModifiedClick = IsModifiedClick or function() return false end
	SetItemRef = SetItemRef or function() end
	function issecurevariable(_, key) if key == "SetItemRef" then return false, "OtherAddon" end return true end
	function ShowProfessionsFrame() ShowUIPanel(ProfessionsFrame) end
	function G.openCrafts() -- (loaded when first asked for)
		if not ProfessionsFrame then
			ProfessionsFrame = W.CreateFrame("Frame", "ProfessionsFrame", UIParent)
			ProfessionsFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_Professions")
		end
		ProfessionsFrame:Show()
	end
end
