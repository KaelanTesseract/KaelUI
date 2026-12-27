-- A bar with the consumables in the bags, of the kinds someone chose (for each character its own). The buttons are the game's secure ones: they work in a
-- fight, but which thing is on which button can change only outside. Counts and cooldowns are always up to date.
local _, S = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local TIME_FONT = "KaelUISuppliesTime"
local SIZE, GAP = 32, 4
local MOST = 24
local CHECK = 0.1

local buttons, holder, plus = {}, nil, nil
local fade = { alpha = 1, rest = 0 }
local fighting, since = false, 0

function S.DB() return K:GetDB("Supplies") end

function S.Changed()
	K:AfterCombat(S.Lay)
	if S.DrawChooser then S.DrawChooser() end
end

-- ---- the buttons ----------------------------------------------------------------------------------------------------
local function Create(i)
	local button = CreateFrame("Button", "KaelUI_Supply" .. i, holder, "SecureActionButtonTemplate")
	button:SetSize(SIZE, SIZE)
	button:RegisterForClicks("AnyUp", "AnyDown") -- (the game uses the one its settings ask for)
	button:SetAttribute("type", "item")
	button:SetAttribute("unit2", "player") -- (a bandage by right click: on yourself)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints(button)
	button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local mask = button:CreateMaskTexture()
	mask:SetTexture(MEDIA .. "slot_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(button)
	button.icon:AddMaskTexture(mask)
	button.edge = button:CreateTexture(nil, "BORDER")
	button.light = button:CreateTexture(nil, "HIGHLIGHT")
	for _, ring in ipairs({ button.edge, button.light }) do
		ring:SetTexture(MEDIA .. "slot_ring")
		ring:SetAllPoints(button)
	end
	button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	button.cooldown:SetAllPoints(button)
	button.cooldown:SetSwipeTexture(MEDIA .. "slot_mask", 0, 0, 0, 0.7)
	button.cooldown:SetCountdownFont(TIME_FONT)
	local over = CreateFrame("Frame", nil, button) -- (the count, above the cooldown)
	over:SetAllPoints(button)
	over:SetFrameLevel(button.cooldown:GetFrameLevel() + 1)
	button.count = UI.Text(over, "barCount")
	button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
	button:SetScript("OnEnter", function()
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(button.id)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return button
end

local function Fill(button)
	local count = C_Item.GetItemCount(button.id, false, true)
	button.count:SetText(count > 1 and count or "")
	button.icon:SetDesaturated(count == 0)
	button.icon:SetAlpha(count == 0 and 0.4 or 1)
	local start, duration = C_Item.GetItemCooldown(button.id)
	button.cooldown:SetCooldown(start, duration)
end

function S.Update()
	for _, button in ipairs(buttons) do if button.id and button:IsShown() then Fill(button) end end
end

-- Which things are shown where. Not in combat.
function S.Lay()
	local db, shown = S.DB(), {}
	for i, thing in ipairs(S.Things()) do if i <= MOST then shown[i] = thing.id end end
	local across = math.max(1, math.min(db.across, #shown))
	for i = 1, math.max(#buttons, #shown) do
		local id = shown[i]
		if id and not buttons[i] then buttons[i] = Create(i) end
		local button = buttons[i]
		button.id = id
		button:SetAttribute("item", id and "item:" .. id or nil)
		if id then
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", holder, "TOPLEFT", ((i - 1) % across) * (SIZE + GAP), -math.floor((i - 1) / across) * (SIZE + GAP))
			button.icon:SetTexture(C_Item.GetItemIconByID(id))
			UI.Paint(button.edge, "menu", 0.9)
			UI.Paint(button.light, "ink", 0.6)
		end
		button:SetShown(id ~= nil)
	end
	local down = math.max(1, math.ceil(#shown / across))
	holder:SetSize(across * (SIZE + GAP) - GAP, down * (SIZE + GAP) - GAP)
	S.shown = #shown
	S.DrawPlus()
	S.Update()
end

-- ---- the plus: opens the choice. Beside the bar, seen only with the mouse there; alone it stays, faintly. ----------------------
function S.DrawPlus()
	local open = S.chooser and S.chooser:IsShown()
	local near = holder:IsMouseOver(8, -8, -8, 30) or plus:IsMouseOver()
	local alpha = fighting and 0 or (open or near) and 1 or S.shown == 0 and 0.45 or 0
	plus:SetAlpha(alpha)
	plus:EnableMouse(alpha > 0)
end

local function CreatePlus()
	plus = CreateFrame("Button", nil, holder)
	plus:SetSize(20, 20)
	local back = UI.Shape(plus, "BACKGROUND", "button")
	back:SetAllPoints(plus)
	plus.sign = UI.Text(plus, "body")
	plus.sign:SetPoint("CENTER", plus, "CENTER", 0, 0)
	plus.sign:SetText("+")
	UI.OnStyle(function() UI.Paint(back, "menu", 0.85) end)
	plus:SetScript("OnEnter", function()
		GameTooltip:SetOwner(plus, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Consumables"])
		GameTooltip:AddLine(L["Click: choose which kinds are on the bar."], 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end)
	plus:SetScript("OnLeave", function() GameTooltip:Hide() end)
	plus:SetScript("OnClick", S.Choose)
	plus:SetPoint("LEFT", holder, "RIGHT", 6, 0)
	S.plus = plus
end

-- ---- fading, like the action bars -----------------------------------------------------------------------------------
local function OnUpdate(_, elapsed)
	since = since + elapsed
	local db = S.DB()
	if since >= CHECK then
		since = 0
		fade.shown = S.shown == 0 or S.chooser and S.chooser:IsShown() or K:IsMoving() or UI.NeedsAll() or not UI.FadesNow(db.fade, fighting) or holder:IsMouseOver(4, -4, -4, 28)
		if fade.shown then fade.rest = db.delay end
		S.DrawPlus()
	end
	if UI.FadeStep(fade, elapsed, db.alpha) then holder:SetAlpha(fade.alpha) end
end

local font
local function DressFont()
	font = font or CreateFont(TIME_FONT)
	Style.ApplyFont(font, "barCount")
	font:SetTextColor(Style.Color("ink"))
end

K:RegisterModule("Supplies", {
	defaults = { kinds = {}, across = 12, size = 1, fade = "never", alpha = 0, delay = 4 },
	OnEnable = function()
		DressFont()
		holder = CreateFrame("Frame", "KaelUI_Supplies", UIParent)
		holder:SetSize(SIZE, SIZE)
		S.holder, S.buttons = holder, buttons
		CreatePlus()
		K:RegisterMover(holder, "supplies", L["Consumables"], { "BOTTOM", "BOTTOM", 0, 150 }, function() return S.DB().size end)
		fighting = InCombatLockdown()
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "ITEM_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do holder:RegisterEvent(event) end
		holder:SetScript("OnEvent", function(_, event, id)
			if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
				fighting = event == "PLAYER_REGEN_DISABLED"
			elseif event == "BAG_UPDATE_COOLDOWN" then
				S.Update()
			elseif event == "ITEM_DATA_LOAD_RESULT" and not S.asked[id] then
				return -- (somebody else's)
			else
				S.Update()
				if not S.waiting then -- (once after a fight, however often the bags changed)
					S.waiting = true
					C_Timer.After(0.1, function() K:AfterCombat(function() S.waiting = false; S.Changed() end) end)
				end
			end
		end)
		holder:SetScript("OnUpdate", OnUpdate)
		K:AfterCombat(S.Lay)
	end,
	OnStyle = function()
		if not holder then return end
		DressFont()
		K:AfterCombat(S.Lay)
	end,
})

function K:RedrawSupplies() K:AfterCombat(S.Lay) end
function K:ResizeSupplies() K:AfterCombat(function() K:NudgePosition("supplies", 0, 0) end) end
function K:ChooseSupplies() S.Choose() end
