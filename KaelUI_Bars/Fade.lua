-- Bars that fade out: per group never, out of combat, in combat, or always except under the mouse. Only transparency changes,
-- so it works in a fight, and faded buttons keep working. The module's start is here too.
local _, B = ...
local K = KaelUI
local UI = K.UI

local CHECK = 0.1 -- (seconds between two looks at the mouse)

local groups = {
	left = { "MultiBarBottomRight" },
	right = { "MultiBarRight" },
	middle = { "MainActionBar", "MultiBarBottomLeft", "StanceBar", "PetActionBar", "PossessActionBar", "MultiCastActionBarFrame" },
	menu = { "MicroMenuContainer", "BagsBar", "KaelUI_MeterPanel" },
	slots = B.SLOTS, -- (the bags: only under the mouse)
}

-- (hidden bags come out over the backpack alone: above it is KaelUI_Meter's window)
local BACKPACK, BAGS = { "MainMenuBarBackpackButton" }, { "BagsBar" }

local state = {} -- group -> { alpha, rest = seconds left before it fades }
local fighting, dragging, since = false, false, 0

local function Under(names)
	for _, name in ipairs(names) do
		local frame = _G[name]
		if frame and frame:IsVisible() then
			local over = frame:IsMouseOver()
			if not issecretvalue(over) and over then return true end
		end
	end
end

-- (A dragged spell needs every bar too.)
local function Needed() return dragging or UI.NeedsAll() end

local function Shown(key, db)
	local mode = key == "slots" and "always" or db.fade[key]
	if not UI.FadesNow(mode, fighting) then return true end
	-- An open flyout belongs to the bar it came from: that one stays.
	if SpellFlyout and SpellFlyout:IsShown() and state[key].alpha > 0 then return true end
	if key == "middle" and MultiCastFlyoutFrame and MultiCastFlyoutFrame:IsVisible() and state[key].alpha > 0 then return true end
	return Under(key == "slots" and (state.slots.alpha > 0 and BAGS or BACKPACK) or groups[key])
end

local function Apply(key)
	for _, name in ipairs(groups[key]) do
		local frame = _G[name]
		if frame then
			frame:SetAlpha(state[key].alpha)
			-- Hidden bags mustn't catch the mouse in front of the window behind them.
			if key == "slots" and not (InCombatLockdown() and frame:IsProtected()) then frame:EnableMouse(state.slots.alpha > 0) end
		end
	end
end

local function Step(key, elapsed, now)
	local db, own = K:GetDB("Bars"), state[key]
	if now then
		own.shown = Needed() or Shown(key, db) or false
		if own.shown then own.rest = key == "slots" and 0.3 or db.delay end
	end
	if UI.FadeStep(own, elapsed, key == "slots" and 0 or db.alpha) then Apply(key) end
end

local function Update(_, elapsed)
	since = since + elapsed
	local now = since >= CHECK
	if now then since = 0 end
	for key in pairs(groups) do Step(key, elapsed, now) end
end

local function Paint()
	B.PaintButtons()
	B.PaintTotems()
	B.PaintMenu()
end

K:RegisterModule("Bars", {
	defaults = { fade = { left = "ooc", right = "ooc", middle = "never", menu = "never" }, alpha = 0, delay = 4, managerOff = {} },
	OnEnable = function()
		for key in pairs(groups) do state[key] = { alpha = 1, rest = K:GetDB("Bars").delay } end
		fighting = InCombatLockdown()
		Paint()
		K:HideCooldownManagerOnce()
		local watch = CreateFrame("Frame")
		for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ACTIONBAR_SHOWGRID", "ACTIONBAR_HIDEGRID",
			"PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED", "BAG_UPDATE_DELAYED", "UPDATE_MULTI_CAST_ACTIONBAR" }) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event)
			if event == "PLAYER_REGEN_DISABLED" then
				fighting = true
			elseif event == "PLAYER_REGEN_ENABLED" then
				fighting = false
			elseif event == "ACTIONBAR_SHOWGRID" then
				dragging = true
			elseif event == "ACTIONBAR_HIDEGRID" then
				dragging = false
			else
				if event == "PLAYER_ENTERING_WORLD" then K:CheckBars() end
				C_Timer.After(0, function() K:AfterCombat(event == "BAG_UPDATE_DELAYED" and B.PaintMenu or Paint) end)
			end
		end)
		watch:SetScript("OnUpdate", Update)
		B.watch = watch
	end,
	OnStyle = function() if B.watch then Paint() end end,
})
