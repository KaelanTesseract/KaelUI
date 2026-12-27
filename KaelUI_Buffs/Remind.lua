-- Shows what is missing, in three looks. A click puts it right: the buttons are the game's secure ones. In a fight all of it
-- (but a shaman's shield, see Fight.lua) is away (the game itself hides it), because neither can effects be read then nor buttons be changed.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, MOST, REST = 240, 8, 1 -- (REST: seconds between two looks at the time left)
local LOOKS = {
	icons = { width = 68, bare = 42, height = 78, picture = 34, across = true },
	words = { width = WIDTH, height = 24 },
	card = { width = WIDTH - 20, height = 28, picture = 20, top = 34 },
}
local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local holder, ground
local buttons = {}
local waiting, example = false, false
B.buttons = buttons

local function DB() return K:GetDB("Remind") end
local function Look() return LOOKS[DB().look] and DB().look or "icons" end

-- How far it is from one to the next; without names the pictures stand close together.
local function Width(look) return look == "icons" and not DB().names and LOOKS.icons.bare or LOOKS[look].width end

local function Time(left) return left >= 60 and ("%d:%02d"):format(left / 60, left % 60) or L["%d s"]:format(left) end

-- Nothing to do about it now, or not wanted here.
local function Away()
	return UnitIsDeadOrGhost("player") or IsMounted() or UnitOnTaxi("player") or UnitInVehicle("player") or B.Unwanted()
end
function B.Unwanted()
	local db = DB()
	if not db.on then return true end
	return db.when == "away" and IsResting() or db.when == "group" and not IsInGroup() or db.when == "instance" and not (IsInInstance())
end

function B.CreateButton(name, parent, template)
	local button = CreateFrame("Button", name, parent, template)
	button:RegisterForClicks("AnyUp", "AnyDown") -- (the game uses the one its settings ask for)
	button.back = UI.Shape(button, "BACKGROUND", "button")
	button.back:SetAllPoints(button)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local mask = button:CreateMaskTexture()
	mask:SetTexture(MEDIA .. "slot_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(button.icon)
	button.icon:AddMaskTexture(mask)
	button.ring = button:CreateTexture(nil, "OVERLAY")
	button.ring:SetTexture(MEDIA .. "slot_ring")
	button.ring:SetAllPoints(button.icon)
	button.name = UI.Text(button, "note")
	button.state = UI.Text(button, "note", "muted")
	button:SetScript("OnEnter", function()
		button.hover = true
		button.Paint()
		button.Tip()
	end)
	function button.Tip()
		if not button.need or example or button.quiet then return end
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		if button.need.spell then GameTooltip:SetSpellByID(button.need.id) else GameTooltip:SetItemByID(button.need.item) end
		if button.need.person then GameTooltip:AddLine(L["A click gives it to %s."]:format(button.need.person), Style.Color("rep")) end
		GameTooltip:Show()
	end
	button:SetScript("OnLeave", function()
		button.hover = false
		button.Paint()
		GameTooltip:Hide()
	end)
	-- (this comes for the press and the release, the cast only for the one the game's settings ask for)
	button:SetScript("PostClick", function(_, _, down)
		if not example and not button.quiet and (down and true or false) == C_CVar.GetCVarBool("ActionButtonUseKeyDown") then B.Tried(button.need) end
	end)
	function button.Paint()
		local look, soon = Look(), button.need and button.need.left
		UI.Paint(button.back, "ink", look ~= "icons" and button.hover and 0.12 or 0)
		UI.Paint(button.ring, soon and "warn" or button.hover and "ink" or "menu", 0.9)
		button.name:SetTextColor(Style.Color(soon and "warn" or "ink"))
		button.state:SetTextColor(Style.Color(soon and "warn" or button.need and button.need.person and "ink" or "muted"))
	end
	return button
end

local function Dress(button, look)
	local own = LOOKS[look]
	local wide = Width(look)
	local bare = wide == own.bare
	button:SetSize(wide, bare and own.picture or own.height)
	button.name:SetShown(not bare)
	Style.Font(button.name, look == "icons" and "groupTime" or "note")
	for _, part in ipairs({ button.icon, button.name, button.state }) do part:ClearAllPoints() end
	button.icon:SetShown(own.picture ~= nil)
	button.ring:SetShown(own.picture ~= nil)
	button.icon:SetSize(own.picture or 1, own.picture or 1)
	button.name:SetWordWrap(look == "icons")
	button.name:SetWidth(look == "icons" and wide - 2 or look == "card" and own.width - 86 or 0)
	button.name:SetJustifyH(look == "card" and "LEFT" or "CENTER")
	if look == "icons" then
		button.icon:SetPoint("TOP", button, "TOP", 0, 0)
		button.name:SetPoint("TOP", button.icon, "BOTTOM", 0, -4)
		button.state:SetPoint("CENTER", button.icon, "CENTER", 0, 0)
	elseif look == "card" then
		button.icon:SetPoint("LEFT", button, "LEFT", 4, 0)
		button.name:SetPoint("LEFT", button.icon, "RIGHT", 8, 0)
		button.state:SetPoint("RIGHT", button, "RIGHT", -6, 0)
	else
		button.icon:SetPoint("LEFT", button, "LEFT", 0, 0)
		button.name:SetPoint("CENTER", button, "CENTER", 0, 0)
		button.state:SetPoint("LEFT", button.name, "RIGHT", 8, 0)
	end
end

-- What a click does.
local function Give(button, need)
	local real = need and not example
	button:SetAttribute("type", real and (need.spell and "spell" or "item") or nil)
	button:SetAttribute("spell", real and need.spell or nil)
	button:SetAttribute("item", real and need.item and "item:" .. need.item or nil)
	button:SetAttribute("unit", real and need.spell and not need.free and (need.unit or "player") or nil)
	button:SetAttribute("target-slot", real and need.slot or nil)
end

-- Everything about one button but its place.
function B.FillButton(button, need, look)
	Give(button, need)
	Dress(button, look)
	button.icon:SetTexture(need.icon)
	local light = (need.left or (need.count or 1) > 1) and look == "icons" and 0.4 or 1 -- (the time stands on it)
	button.icon:SetVertexColor(light, light, light)
	-- (somebody else: their name, and on the picture how many there are)
	button.name:SetText(need.person and look ~= "icons" and ("%s: %s"):format(need.person, need.spell) or need.name)
	button.name:SetWordWrap(look == "icons")
	button.state:SetText(need.left and Time(need.left) or need.count and need.count > 1 and "×" .. need.count or look == "icons" and "" or L["missing"])
	button.Paint()
end

local EXAMPLE = { { name = "Power Word: Fortitude", icon = 135987 }, { name = "Well Fed", icon = 136000, left = 95 }, { name = "Brilliant Mana Oil", icon = 134727 },
	{ name = "Brogar", person = "Brogar", spell = "Power Word: Fortitude", icon = 135987, count = 3 } }

function B.Look()
	if B.DrawChooser then B.DrawChooser() end
	if InCombatLockdown() then return end
	K.Safe(B.ReadyFight)
	if IsMouseButtonDown() then -- (nobody else may slip under a click that has begun)
		for _, button in ipairs(buttons) do if button.hover and button:IsShown() then return end end
	end
	local look = Look()
	local own = LOOKS[look]
	local list = example and EXAMPLE or Away() and {} or B.Missing()
	if not example and not Away() then B.MissingOthers(list) end
	local n = math.min(#list, MOST)
	for i = 1, math.max(n, #buttons) do
		local need = i <= n and list[i] or nil
		buttons[i] = buttons[i] or B.CreateButton("KaelUI_Remind" .. i, holder, "SecureActionButtonTemplate")
		local button = buttons[i]
		local was = button.need
		button.need = need
		if need and need.spell then need.id = C_Spell.GetSpellIDForSpellIdentifier(need.spell) end
		if not need then Give(button) end
		if need then
			B.FillButton(button, need, look)
			button:ClearAllPoints()
			if own.across then
				button:SetPoint("TOP", holder, "TOP", (i - (n + 1) / 2) * Width(look), 0)
			else
				button:SetPoint("TOP", holder, "TOP", 0, -(own.top or 0) - (i - 1) * own.height)
			end
			if button.hover and not (was and was.spell == need.spell and was.item == need.item and was.unit == need.unit) then button.Tip() end
		end
		button:SetShown(need ~= nil)
	end
	ground:SetShown(look == "card" and n > 0)
	ground:SetHeight((own.top or 0) + n * own.height + 10)
end

local function Soon()
	if waiting then return end
	waiting = true
	C_Timer.After(0.1, function()
		waiting = false
		K.Safe(B.Look)
	end)
end

local EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED", "WEAPON_ENCHANT_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MOUNT_DISPLAY_CHANGED",
	"PLAYER_UPDATE_RESTING", "GROUP_ROSTER_UPDATE", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "SPELLS_CHANGED",
	"PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED", "TRAIT_CONFIG_UPDATED" }
local LEARN = { SPELLS_CHANGED = true, PLAYER_ENTERING_WORLD = true, PLAYER_REGEN_ENABLED = true, PLAYER_TALENT_UPDATE = true, ACTIVE_TALENT_GROUP_CHANGED = true,
	ACTIVE_COMBAT_CONFIG_CHANGED = true, TRAIT_CONFIG_UPDATED = true }

K:RegisterModule("Remind", {
	defaults = { on = true, look = "icons", names = true, size = 1, when = "always", warn = 2, kinds = {}, last = {}, shield = "talents", shieldFight = true,
		foodWhere = "instance", flaskWhere = "instance", elixirWhere = "instance", elixirs = "each", rivals = {}, oilWhere = "always", drinks = { flask = {}, elixir = {} }, others = true, othersKinds = {} },
	OnEnable = function()
		K:AfterCombat(function()
			holder = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
			holder:SetSize(WIDTH, 80)
			holder:SetFrameStrata("MEDIUM")
			B.remind = holder
			ground = UI.Panel(holder, WIDTH, 60, "MEDIUM", "menu")
			ground:SetPoint("TOP", holder, "TOP", 0, 0)
			ground:SetFrameLevel(holder:GetFrameLevel())
			ground.title = UI.Text(ground, "note", "muted")
			ground.title:SetPoint("TOPLEFT", ground, "TOPLEFT", 14, -11)
			ground.title:SetText(L["Missing buffs"])
			B.remindGround = ground
			K:RegisterMover(holder, "remind", L["Missing buffs"], { "CENTER", "CENTER", 0, -130 }, function() return DB().size end)
			RegisterStateDriver(holder, "visibility", "[combat]hide;show")
			for _, event in ipairs(EVENTS) do holder:RegisterEvent(event) end
			for _, event in ipairs({ "UNIT_AURA", "UNIT_PET", "UNIT_SPELLCAST_SUCCEEDED" }) do holder:RegisterUnitEvent(event, "player") end
			-- (the one a click was for has it: on to the next. Everything else can wait for the look once a second.)
			local group = CreateFrame("Frame")
			group:RegisterEvent("UNIT_AURA")
			group:SetScript("OnEvent", function(_, _, unit)
				if InCombatLockdown() or not DB().others or issecretvalue(unit) then return end
				for _, button in ipairs(buttons) do
					if button.need and button.need.unit == unit then return Soon() end
				end
			end)
			holder:SetScript("OnEvent", function(_, event, _, _, spell)
				if InCombatLockdown() then return end
				if event == "GROUP_ROSTER_UPDATE" then B.ForgetTried() end
				if LEARN[event] then K.Safe(B.ReadBook) end
				if event == "UNIT_SPELLCAST_SUCCEEDED" then K.Safe(B.Remember, spell) end
				Soon()
			end)
			C_Timer.NewTicker(REST, function() if DB().on then K.Safe(B.Look) end end)
			B.ReadBook()
			B.Look()
		end)
	end,
	OnStyle = function() if holder then K:AfterCombat(B.Look) end end,
})

function K:RedrawRemind()
	K:AfterCombat(function()
		K:NudgePosition("remind", 0, 0)
		B.Look()
	end)
end
function K:ShowRemindExample()
	example = not example
	K:AfterCombat(B.Look)
end
function K:ChooseReminders() B.Choose() end
