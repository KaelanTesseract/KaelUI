-- Another player for the tests. G.other = { name, class, file, level, guild, members, gear = { [slot] = { name, quality, level, charm = id } }, far, honor = { today, ever, rank } };
-- G.stats[thing's name] = { [game's name of the bonus] = value }
return function(G)
	local W, unit = G.W, nil
	G.stats = {}
	ITEM_MOD_STAMINA_SHORT, ITEM_MOD_INTELLECT_SHORT, ITEM_MOD_STRENGTH_SHORT = ITEM_MOD_STAMINA_SHORT or "Stamina", ITEM_MOD_INTELLECT_SHORT or "Intellect", ITEM_MOD_STRENGTH_SHORT or "Strength"
	local function other(who) return who == "target" and G.other or nil end
	local function wrap(name, fn)
		local old = _G[name]
		_G[name] = function(who, ...) local own = other(who) if own then return fn(own, ...) end if old then return old(who, ...) end end
	end
	wrap("GetInventoryItemLink", function(own, slot) local g = own.gear[slot] return g and "item:" .. slot .. ":" .. (g.charm or 0) .. ":[" .. g[1] .. "]" end)
	wrap("GetInventoryItemQuality", function(own, slot) return own.gear[slot] and own.gear[slot][2] end)
	wrap("GetInventoryItemTexture", function(own, slot) return own.gear[slot] and 500 + slot end)
	wrap("UnitExists", function() return true end)
	wrap("UnitClass", function(own) return own.class, own.file end)
	wrap("UnitLevel", function(own) return own.level end)
	wrap("UnitFactionGroup", function() return "Horde", "Horde" end)
	wrap("UnitSex", function() return 2 end)
	wrap("GetUnitName", function(own) return own.name end)
	wrap("UnitInParty", function(own) return own.mate or false end)
	wrap("UnitInRaid", function() return nil end)
	local tip = C_TooltipInfo.GetInventoryItem
	C_TooltipInfo.GetInventoryItem = function(who, slot)
		local own = other(who)
		if not own then return tip(who, slot) end
		local words = own.gear[slot].says or "+7 Stamina"
		return { lines = { { leftText = own.gear[slot][1], type = 0 }, { leftText = ENCHANTED_TOOLTIP_LINE:format(words), type = 0 } } }
	end
	function UnitIsUnit(a, b) return a == b end
	local level = C_Item.GetDetailedItemLevelInfo
	C_Item.GetDetailedItemLevelInfo = function(link) for _, g in pairs(G.other and G.other.gear or {}) do if link:find("[" .. g[1] .. "]", 1, true) then return g[3] end end return level(link) end
	C_Item.GetItemStats = function(link) return G.stats[link:match("%[(.-)%]")] or {} end
	C_PaperDollInfo.GetInspectItemLevel = function(who) return other(who).average or 0 end
	C_PaperDollInfo.GetInspectGuildInfo = function(who) return 0, other(who).members or 0, other(who).guild or "", "" end
	function GetInspectHonorData() local h = G.other.honor if not h then return end return h[1], 0, 0, 0, h[2], 0, h[3], 0, 0 end
	function G.openInspect()
		if not InspectFrame then
			InspectFrame = W.CreateFrame("Frame", "InspectFrame", UIParent)
			InspectFrame:Hide()
			InspectFrame.GetInspectUnit = function() return unit end
			InspectFrame:SetScript("OnHide", function() unit = nil end)
			W.fireEvent("ADDON_LOADED", "Blizzard_InspectUI")
		end
		InspectFrame:Hide()
		unit = "target"
		InspectFrame:Show()
		G.tick()
	end
end
