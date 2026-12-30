-- The game's tooltips, as far as KaelUI_Tooltips touches them.
return function(G)
	local W = G.W
	G.calls_tip = {}
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1" }) do
		local tip = W.CreateFrame("Frame", name, UIParent)
		_G[name] = tip
		tip.NineSlice = W.CreateFrame("Frame", nil, tip)
		function tip:GetName() return name end
		tip.written = {}
		function tip:NumLines() return #tip.written end
		local function Put(left, right, r, g, b, offset)
			local n = #tip.written + 1
			for _, side in ipairs({ "TextLeft", "TextRight" }) do
				local text = _G[name .. side .. n] or tip:CreateFontString()
				_G[name .. side .. n] = text
				text.fontObject = text.fontObject or (n == 1 and GameTooltipHeaderText or GameTooltipText)
				text.GetFontObject = function() return text.fontObject end
				text.SetFontObject = function(_, font) text.given = font if text.fontObject ~= font then text.fontObject, text.font = font, { font:GetFont() } end end -- (as in the game: the same font again undoes no SetFont)
				text.GetLineHeight = function() return 14 end
				text:SetText(side == "TextLeft" and left or right or "")
			end
			tip.written[n] = { left, right, color = { r, g, b }, offset = offset }
		end
		function tip:AddLine(left, r, g, b, _, offset) Put(left, nil, r, g, b, offset) end
		function tip:AddDoubleLine(left, right, r, g, b) Put(left, right, r, g, b) end
		function tip:SetMinimumWidth(v) tip.least = v end
		if name == "GameTooltip" then
			tip.StatusBar = W.CreateFrame("StatusBar", nil, tip)
			tip.StatusBar.scripts.OnValueChanged = function(bar) bar:SetStatusBarColor(0, 1, 0) end
		end
	end
	hooksecurefunc = hooksecurefunc or function(name, after)
		local before = assert(_G[name], name)
		_G[name] = function(...) before(...) after(...) end
	end
	GameTooltip.IsForbidden = function() return false end
	function GameTooltip:SetOwner(parent, anchor) self.owner, self.anchor = parent, anchor end
	function GameTooltip_SetDefaultAnchor(tip, parent) tip:SetOwner(parent, "ANCHOR_NONE") end
	local function Font() return { GetFont = function(f) return f.file, f.size, "" end, SetFont = function(f, file, size) f.file, f.size = file, size return true end, SetShadowOffset = function() end, SetShadowColor = function() end } end
	GameTooltipHeaderText, GameTooltipText = Font(), Font()
	Enum.TooltipDataType = { Item = 0, Spell = 1, Unit = 2 }
	TooltipDataProcessor = { AllTypes = "ALL", AddTooltipPostCall = function(kind, fn) G.calls_tip[kind] = fn end, AddTooltipPreCall = function(kind, fn) assert(kind == "ALL") G.pre_tip = fn end,
		AddLinePreCall = function(kind, fn) assert(kind == "ALL") G.pre_line = fn end }
	Enum.TooltipDataLineType = { None = 0, Blank = 1, GemSocket = 3, SellPrice = 11, ItemEnchantmentPermanent = 15, NestedBlock = 19, ItemBinding = 20, EquipSlot = 21, ItemName = 22, ItemLevel = 31, UsageRequirement = 43 }
	ITEM_MOD_STRENGTH_SHORT, ITEM_MOD_AGILITY_SHORT, ITEM_MOD_STAMINA_SHORT, ITEM_MOD_INTELLECT_SHORT, ITEM_MOD_SPIRIT_SHORT = "Strength", "Agility", "Stamina", "Intellect", "Spirit"
	DURABILITY_TEMPLATE, ITEM_MIN_LEVEL, EQUIPMENT_SETS, ENCHANTED_TOOLTIP_LINE = "Durability %d / %d", "Requires Level %d", "Equipment Sets: |cFFFFFFFF%s|r", "Enchanted: %s"
	ITEM_DELTA_DESCRIPTION, ARMOR, MANA, RAGE, ENERGY, LEVEL = "If you replace this item", "Armor", "Mana", "Rage", "Energy", "Level"
	-- as the game fills a tooltip: what is written comes back as { { left, right }, ... }
	function G.fill(tip, data)
		tip.scripts.OnTooltipCleared(tip)
		tip.written = {}
		G.pre_tip(tip, data)
		for _, line in ipairs(data.lines) do if not G.pre_line(tip, line) then tip:AddLine(line.leftText) end end
		if G.calls_tip[data.type] then G.calls_tip[data.type](tip, data) end
		return tip.written
	end
	AuraContainerInbound = { SetTooltipTextureSlice = function(o) assert(o.asset and o.color and o.anchorOffsets.left); G.effectTip = o end }
	GetProfessions = GetProfessions or function() end
	function UnitTokenFromGUID(guid) return guid == "wolf" and "target" or nil end
	C_Item = C_Item or {}
	function C_Item.GetItemInfo(item) if item == "blue" then return "Hammer", "[Hammer]", 3, 60, 58, "", "", G.stack or 1, "", 1, 71978 / (G.stack or 1) end end
	function C_Item.GetItemQualityByID(item) return item == "blue" and 3 or nil end
	function C_Item.GetItemQualityColor(q) assert(q) return 0.2, 0.3, 0.9, "ff" end
end
