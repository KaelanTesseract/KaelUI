-- For shamans: when Reincarnation is ready again, and how many ankhs are left for it.
-- In a fight the game may keep the numbers secret: it counts the time down itself, and what was known stays until it tells more.
local K = KaelUI
local L, UI, Style = K.L, K.UI, K.Style

local _, class = UnitClass("player")
if class ~= "SHAMAN" then return end

local SPELLS = { 20608, 21169 } -- (what one learns, and what is cast when one stands up: they share the hour)
local ANKH = 17030
local SIDE = 38
local holder, cooling, due

local function DB() return K:GetDB("Ankh") end
local function Known(value) return value ~= nil and not issecretvalue(value) end

-- Which of the two is waiting; nil: neither; false: the game doesn't say now.
local function Waiting()
	local told = false
	for _, id in ipairs(SPELLS) do
		local info = C_Spell.GetSpellCooldown(id)
		if info and Known(info.isActive) then
			told = true
			if info.isActive and not (Known(info.isOnGCD) and info.isOnGCD) then return id, info end
		end
	end
	if not told then return false end
end

local Redraw
local function Later(info) -- (no event tells for certain that it is over)
	if not (Known(info.startTime) and Known(info.duration)) then return end
	local over = info.startTime + info.duration
	if due == over then return end
	due = over
	C_Timer.After(math.max(over - GetTime(), 0) + 0.5, function() if due == over then due = nil Redraw() end end)
end

local function Create()
	holder.icon = UI.IconTexture(holder)
	holder.icon:ClearAllPoints()
	holder.icon:SetPoint("TOPLEFT", holder, "TOPLEFT", 1, -1)
	holder.icon:SetSize(SIDE - 2, SIDE - 2)
	holder.icon:SetTexture(C_Spell.GetSpellTexture(SPELLS[1]))
	holder.time = holder:CreateFontString(nil, "OVERLAY")
	holder.time:SetPoint("TOP", holder, "BOTTOM", 0, -2)
	holder.count = holder:CreateFontString(nil, "OVERLAY")
	holder.count:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 1, 0)
	local minutes = C_StringUtil.CreateNumericRuleFormatter()
	minutes:SetBreakpoints({
		{ threshold = 0, step = 1, rounding = Enum.NumericRuleFormatRounding.Up, format = "%ds" },
		{ threshold = 60, format = "%dm", components = { { div = 60, step = 1, rounding = Enum.NumericRuleFormatRounding.Up } } },
	})
	holder.binding = C_DurationUtil.CreateDurationTextBinding()
	holder.binding:SetFormatter(minutes)
	holder.binding:SetFontString(holder.time)
end

function Redraw()
	if not holder then return end
	local db = DB()
	local id, info = Waiting()
	if id ~= false then cooling = id end
	local on = db.show ~= "no" and C_SpellBook.IsSpellKnown(SPELLS[1]) and (db.show == "always" or cooling ~= nil)
	if not on then return holder:Hide() end
	if not holder.icon then Create() end
	Style.ApplyFont(holder.time, "aura")
	Style.ApplyFont(holder.count, "aura")
	holder.time:SetTextColor(Style.Color("ink"))
	local duration = cooling and C_Spell.GetSpellCooldownDuration(cooling, true)
	if duration then holder.binding:SetDuration(duration) end
	holder.binding:SetEnabled(duration ~= nil and duration ~= false)
	holder.time:SetShown(cooling ~= nil)
	holder.icon:SetDesaturated(cooling ~= nil)
	holder.icon:SetAlpha(cooling and 0.6 or 1)
	local left = C_Item.GetItemCount(ANKH)
	holder.count:SetText(left)
	holder.count:SetTextColor(Style.Color(left == 0 and "bad" or "ink"))
	holder:Show()
	if info then Later(info) end
end

K:RegisterModule("Ankh", {
	defaults = { show = "always", size = 1 },
	OnEnable = function()
		holder = CreateFrame("Frame", nil, UIParent)
		holder:SetSize(SIDE, SIDE)
		holder:SetFrameStrata("LOW")
		holder:EnableMouse(false)
		holder:Hide()
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "SPELL_UPDATE_COOLDOWN", "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_REGEN_ENABLED" }) do
			holder:RegisterEvent(event)
		end
		holder:SetScript("OnEvent", function() K.Safe(Redraw) end)
		K:RegisterMover(holder, "ankh", L["Ankh"], { "CENTER", "CENTER", 420, -250 }, function() return DB().size end)
		K.Safe(Redraw)
	end,
	OnStyle = function() K:RedrawAnkh() end,
})

function K:RedrawAnkh()
	if not holder then return end
	K:NudgePosition("ankh", 0, 0)
	Redraw()
end
