-- What only some classes need: totem times (shaman), combo points (druid, rogue), mana while shapeshifted (druid)
-- and the pet's mood (hunter). Points and mana may be secret: bars take them as they are, nothing is counted.
local _, UF = ...
local K = KaelUI
local Style = K.Style

local extras = {} -- name -> function that redraws it
UF.extras = extras

local MANA, COMBO_POINTS = 0, 5
local TOTEM_SLOTS, GAP = 4, 4
local MOODS = { "UI-PetMad", "UI-PetNeutral", "UI-PetHappiness" }

local function Listen(redraw, events, unitEvents)
	local listener = CreateFrame("Frame")
	listener:RegisterEvent("PLAYER_ENTERING_WORLD")
	for _, event in ipairs(events) do listener:RegisterEvent(event) end
	for _, event in ipairs(unitEvents) do listener:RegisterUnitEvent(event, "player") end
	listener:SetScript("OnEvent", function() redraw() end)
end

-- ---- shaman: standing totems, the time counted down by the game ------------------------------------------------
local function Totems(player)
	local formatter = C_StringUtil.CreateNumericRuleFormatter()
	formatter:AddBreakpoint({ threshold = 0, step = 1, format = "%.0f" })
	local size = Style.Size("auraIcon")
	local slots = {}
	for slot = 1, TOTEM_SLOTS do
		local holder = CreateFrame("Frame", nil, player)
		holder:SetSize(size, size)
		holder:SetPoint("TOPLEFT", player, "TOPLEFT", (slot - 1) * (size + GAP), -122)
		holder.icon = K.UI.IconTexture(holder)
		holder.time = Style.Font(holder:CreateFontString(nil, "OVERLAY"), "aura")
		holder.time:SetPoint("TOP", holder, "BOTTOM", 0, -1)
		holder.binding = C_DurationUtil.CreateDurationTextBinding()
		holder.binding:SetFormatter(formatter)
		holder.binding:SetFontString(holder.time)
		holder:Hide()
		slots[slot] = holder
	end
	UF.totems = slots
	function extras.totems()
		for slot, holder in ipairs(slots) do
			local duration = GetTotemDuration(slot)
			local standing = type(duration) ~= "nil"
			if standing then
				local _, _, _, _, icon = GetTotemInfo(slot)
				holder.icon:SetTexture(icon)
				holder.binding:SetDuration(duration)
			end
			holder.binding:SetEnabled(standing)
			holder:SetShown(standing)
		end
	end
	Listen(extras.totems, { "PLAYER_TOTEM_UPDATE" }, {})
end

-- ---- druid, rogue: five segments above the target, while the player has energy ----------------------------------
local function ComboPoints(target)
	local row = CreateFrame("Frame", nil, target)
	row:SetSize(5 * 26 - GAP, Style.Size("thin"))
	row:SetPoint("BOTTOMRIGHT", target, "TOPRIGHT", 0, 6)
	row.points = {}
	for i = 1, COMBO_POINTS do
		local point = Style.Bar(row, "thin")
		point:SetWidth(26 - GAP)
		point:SetPoint("RIGHT", row, "RIGHT", -(i - 1) * 26, 0)
		point:SetMinMaxValues(i - 1, i) -- full once there are i points
		row.points[i] = point
	end
	UF.comboPoints = row
	function extras.combo()
		local _, kind = UnitPowerType("player")
		row:SetShown(kind == "ENERGY")
		for _, point in ipairs(row.points) do
			point:SetStatusBarColor(Style.Color("warn"))
			point:SetValue(GetComboPoints("player", "target"))
		end
	end
	Listen(extras.combo, { "PLAYER_TARGET_CHANGED", "COMBO_TARGET_CHANGED" }, { "UNIT_POWER_FREQUENT", "UNIT_DISPLAYPOWER" })
end

-- ---- druid: mana while another power is in use --------------------------------------------------------------------
local function DruidMana(player)
	local bar = Style.Bar(player, "thin")
	bar:SetPoint("TOPLEFT", player, "TOPLEFT", 0, -120)
	bar:SetPoint("TOPRIGHT", player, "TOPRIGHT", 0, -120)
	bar.text = Style.Font(bar:CreateFontString(nil, "OVERLAY"), "small")
	bar.text:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -3)
	UF.druidMana = bar
	function extras.mana()
		local _, kind = UnitPowerType("player")
		bar:SetShown(kind ~= "MANA")
		bar:SetStatusBarColor(Style.Color("mana"))
		bar.text:SetTextColor(Style.Color("mana"))
		bar:SetMinMaxValues(0, UnitPowerMax("player", MANA))
		bar:SetValue(UnitPower("player", MANA))
		bar.text:SetFormattedText("%d", UnitPower("player", MANA))
	end
	Listen(extras.mana, {}, { "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" })
end

-- ---- hunter: the pet's mood ---------------------------------------------------------------------------------------
local function PetMood(pet)
	local face = pet:CreateTexture(nil, "OVERLAY")
	face:SetSize(18, 18)
	face:SetPoint("TOPRIGHT", pet, "TOPRIGHT", 0, 0)
	UF.petMood = face
	function extras.mood()
		local atlas = MOODS[C_PetInfo.GetPetHappiness() or 0]
		if atlas then face:SetAtlas(atlas) end
		face:SetShown(atlas ~= nil)
	end
	Listen(extras.mood, {}, { "UNIT_PET" })
	local listener = CreateFrame("Frame")
	listener:RegisterUnitEvent("UNIT_HAPPINESS", "pet")
	listener:SetScript("OnEvent", function() extras.mood() end)
end

function UF.CreateClassExtras()
	local frames = UF.frames
	local _, class = UnitClass("player")
	if class == "SHAMAN" then K.Safe(Totems, frames.player) end
	if class == "DRUID" or class == "ROGUE" then K.Safe(ComboPoints, frames.target) end
	if class == "DRUID" then K.Safe(DruidMana, frames.player) end
	if class == "HUNTER" then K.Safe(PetMood, frames.pet) end
	UF.StyleClassExtras()
end

function UF.StyleClassExtras()
	for _, redraw in pairs(extras) do K.Safe(redraw) end
end
