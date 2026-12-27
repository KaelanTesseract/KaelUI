-- For tools/preview.lua: three tooltips filled the way the game does it, their lines laid out below each other.
return function(G, K)
	G.stack = 2 -- (what a vendor pays: for one and for all)
	local T = Enum.TooltipDataLineType
	local white, green, red = { r = 1, g = 1, b = 1 }, { r = 0, g = 1, b = 0 }, { r = 1, g = 0.3, b = 0.3 }
	C_Item.GetItemIconByID = function() return "Interface\\Buttons\\WHITE8X8" end
	local function L(text, right, kind, color, wrap) return { type = kind or 0, leftText = text, rightText = right, leftColor = color or white, rightColor = white, wrapText = wrap } end
	local hammer = { type = 0, hyperlink = "blue", lines = {
		L("Hammer of the Grand Crusader", nil, T.ItemName, { r = 0, g = 0.44, b = 0.87 }), L("Soulbound", nil, T.ItemBinding), L("Two-Hand", "Mace", T.EquipSlot),
		L("86 - 130 Damage", "Speed 2.70"), L("(40.0 damage per second)"), L("+10 Stamina"), L("+26 Intellect"), L("+17 Spirit"),
		L("Enchanted: Healing Spells +100, Damage Spells +34", nil, 15, green), L("Durability 100 / 100"), L("Requires Level 58", nil, T.UsageRequirement),
		L("Equip: Increases healing done by up to 135 and damage done by up to 45 for all magical spells and effects.", nil, 0, green, true),
		L("Equipment Sets: Heal"), { type = T.SellPrice, leftText = "", price = 71978 } } }
	local wave = { type = 1, lines = { L("Healing Wave", "Rank 10"), L("620 Mana", "40 yd range"), L("2.5 sec cast"), L("Heals a friendly target for 1620 to 1850.", nil, 0, nil, true) } }
	local furbolg = { type = 2, guid = "Creature-0-1", lines = { L("Winterfall Pathfinder", nil, 2, red), L("Level 56 Humanoid", nil, 47), L("Winterfall Activity", nil, 0, { r = 1, g = 0.82, b = 0 }), L(" - 1/8 Winterfall Pathfinder slain") } }
	G.units.target = { reaction = 2, name = "Wolf", level = 5, health = 1, max = 1 }
	local function Fill(name, data, more, width, right, top)
		local tip = _G[name]
		tip:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", right, top)
		tip:SetSize(width, 100)
		tip:Show()
		G.fill(tip, data)
		for _, text in ipairs(more) do tip:AddLine(text, 0.6, 0.63, 0.68) end -- (another addon's)
		local y = -10
		for n, line in ipairs(tip.written) do
			local tall
			for _, side in ipairs({ "TextLeft", "TextRight" }) do
				local f = _G[name .. side .. n]
				if not f.font or f.given then
					local font = n == 1 and GameTooltipHeaderText or GameTooltipText
					f:SetFont(font.file, font.size, "")
				end
				f:ClearAllPoints()
				if side == "TextLeft" then
					f:SetPoint("TOPLEFT", tip, "TOPLEFT", 10 + (line.offset or 0), y)
					f:SetJustifyH("LEFT")
				else
					f:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -10, y)
				end
				local c = line.color
				f:SetTextColor(c[1] or 1, c[2] or 1, c[3] or 1)
				if side == "TextRight" then f:SetTextColor(Style and 1 or 0.95, 0.94, 0.92) end
				local size = f.font[2]
				local rows = side == "TextLeft" and math.max(1, math.ceil(#line[1] * size * 0.36 / (width - 20 - (line.offset or 0)))) or 1
				if rows > 1 then f:SetWidth(width - 20 - (line.offset or 0)) end
				tall = math.max(tall or 0, rows * size * 1.2)
			end
			y = y - tall - 2
		end
		tip:SetHeight(8 - y)
		tip.scripts.OnSizeChanged(tip)
	end
	Fill("ItemRefTooltip", hammer, { "Drops from: Balnazzar (Stratholme: Living)", "BiS Pre Raid: Holy Paladin" }, 230, -260, -60)
	Fill("ShoppingTooltip1", wave, {}, 200, -520, -60)
	Fill("GameTooltip", furbolg, {}, 200, -520, -190)
end
