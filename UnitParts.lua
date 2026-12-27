-- Pieces for units shared by the displays and the nameplates: what a unit casts, and its effects as icons.
-- Much of it is secret in combat: it's only handed on to bars, texts and Blizzard's own container.
local K = KaelUI
local UI, Style = K.UI, K.Style

-- ---- casts ----------------------------------------------------------------------------------------------------
local formatter
local EVENTS = { "START", "STOP", "FAILED", "INTERRUPTED", "DELAYED", "CHANNEL_START", "CHANNEL_UPDATE", "CHANNEL_STOP",
	"INTERRUPTIBLE", "NOT_INTERRUPTIBLE" }

-- The game counts holder.time down itself.
function UI.PrepareCast(holder, unit)
	if not formatter then
		formatter = C_StringUtil.CreateNumericRuleFormatter()
		formatter:AddBreakpoint({ threshold = 0, step = 0.1, format = "%.1f" })
	end
	holder.binding = C_DurationUtil.CreateDurationTextBinding()
	holder.binding:SetFormatter(formatter)
	holder.binding:SetFontString(holder.time)
	for _, event in ipairs(EVENTS) do holder:RegisterUnitEvent("UNIT_SPELLCAST_" .. event, unit) end
end

function UI.ClearCast(holder)
	holder:Hide()
	holder.binding:SetEnabled(false)
end

-- Draws whatever the unit casts now: a cast, a channel, or nothing. (The bar's ID is never secret.)
-- holder: bar, name, time, and an icon if it has one. Grey: can't be interrupted.
function UI.DrawCast(holder, unit)
	local name, _, icon, _, _, _, _, locked, _, id = UnitCastingInfo(unit)
	local channel = false
	if id == nil then
		name, _, icon, _, _, _, locked, _, _, _, id = UnitChannelInfo(unit)
		channel = true
	end
	if id == nil then return UI.ClearCast(holder) end

	local duration
	if channel then duration = UnitChannelDuration(unit) else duration = UnitCastingDuration(unit) end
	if type(duration) == "nil" then return UI.ClearCast(holder) end -- (type() may look at a secret, `if` may not)
	local direction = Enum.StatusBarTimerDirection
	holder.bar:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate,
		channel and direction.RemainingTime or direction.ElapsedTime)
	holder.name:SetText(name)
	if holder.icon then holder.icon:SetTexture(icon) end
	holder.binding:SetDuration(duration)
	holder.binding:SetEnabled(true)

	local r, g, b = Style.Color("cast")
	if unit ~= "player" and type(locked) ~= "nil" then
		local lr, lg, lb = Style.Color("muted")
		local pick = C_CurveUtil.EvaluateColorValueFromBoolean
		r, g, b = pick(locked, lr, r), pick(locked, lg, g), pick(locked, lb, b)
	end
	holder.bar:SetStatusBarColor(r, g, b)
	holder:Show()
end

-- ---- effects --------------------------------------------------------------------------------------------------
-- A black edge and the picture on `frame`; returns the picture.
function UI.IconTexture(frame)
	local back = frame:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints(frame)
	back:SetColorTexture(0, 0, 0, 1)
	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return icon
end

-- For AddAuraGroup's initializeFrame, which runs once per icon, before the game locks it. The time stands under the
-- icon, readable whatever the picture. ghost: the mouse goes through it.
function UI.AuraIcon(size, fontKey, ghost)
	return function(button)
		button:SetSize(size, size)
		if ghost then button:EnableMouse(false) end
		button:SetIcon(UI.IconTexture(button))
		local time = button:CreateFontString(nil, "OVERLAY")
		Style.ApplyFont(time, fontKey)
		time:SetPoint("TOP", button, "BOTTOM", 0, -1)
		button:SetDurationText(time)
		local count = button:CreateFontString(nil, "OVERLAY")
		Style.ApplyFont(count, fontKey)
		count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
		button:SetApplicationCount(count)
	end
end

-- What the colour of an enemy's level says, as on the game's own nameplates: grey (brings nothing), green, yellow, orange, red.
-- nil: one can't fight it.
function UI.LevelColor(unit)
	if not UnitCanAttack("player", unit) then return end
	local level = UnitEffectiveLevel(unit)
	local more = level - UnitEffectiveLevel("player")
	local color = IMPOSSIBLE_DIFFICULTY_COLOR
	if level > 0 then -- (else it is hidden: far above us)
		if more < -C_QuestLog.GetTrivialRange() then color = TRIVIAL_DIFFICULTY_COLOR
		elseif more <= -3 then color = EASY_DIFFICULTY_COLOR
		elseif more <= 2 then color = FAIR_DIFFICULTY_COLOR
		elseif more <= 4 then color = DIFFICULT_DIFFICULTY_COLOR end
	end
	return color:GetRGB()
end
