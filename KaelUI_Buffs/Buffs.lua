-- Our own buffs and debuffs beside the map, in three looks. Blizzard's containers find, sort and fill the icons, because
-- addons may not read effects in combat; a right-click takes a buff away, as in the game's own row.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH = 440 -- (icons wrap to the next line there)
local PALE, CHECK = 0.4, 0.1 -- (the quiet look: how pale, and seconds between two looks at the mouse)
-- buff, debuff: size of the icons. below: what stands under an icon.
local LOOKS = {
	row = { buff = 30, debuff = 38, gap = 6, below = 22, time = true },
	list = { width = 200, buff = 22, debuff = 26, gap = 6, debuffsFirst = true },
	quiet = { buff = 22, debuff = 38, gap = 5, below = { buff = 5, debuff = 22 }, pale = true },
}
local holder, inner
local sets = {} -- look -> { buff, debuff }: made when first chosen
B.sets = sets

local function Below(look, kind) return type(look.below) == "table" and look.below[kind] or look.below or 0 end

-- The line that shortens with the time left.
local function TimeLine(button, kind, width)
	local bar = CreateFrame("StatusBar", nil, button)
	Style.Fill(bar)
	bar:SetStatusBarColor(Style.Color(kind == "debuff" and "bad" or "highlight"))
	bar:SetSize(width, 2)
	button:SetDurationBar(bar, { direction = Enum.StatusBarTimerDirection.RemainingTime })
	return bar
end

local function Text(parent, key)
	local text = parent:CreateFontString(nil, "OVERLAY")
	Style.ApplyFont(text, key)
	text:SetTextColor(Style.Color("ink"))
	return text
end

-- Runs once per icon, before the game locks it.
local function Prepare(look, kind)
	local size = look[kind]
	return function(button)
		if kind == "buff" then button:SetCancelAuraButtons("RightButtonUp") end
		local picture = button
		if look.width then
			button:SetSize(look.width, size)
			picture = CreateFrame("Frame", nil, button)
			picture:SetSize(size, size)
			picture:SetPoint("RIGHT", button, "RIGHT", 0, 0)
		else
			button:SetSize(size, size)
		end
		button:SetIcon(UI.IconTexture(picture))
		local count = Text(picture, "aura")
		count:SetPoint("BOTTOMRIGHT", picture, "BOTTOMRIGHT", -1, 1)
		button:SetApplicationCount(count)
		if look.width then
			local time = Text(button, "note")
			time:SetPoint("RIGHT", picture, "LEFT", -8, 1)
			time:SetTextColor(Style.Color("muted"))
			button:SetDurationText(time)
			local name = Text(button, "note")
			name:SetPoint("RIGHT", picture, "LEFT", -48, 1)
			name:SetPoint("LEFT", button, "LEFT", 0, 1)
			name:SetJustifyH("RIGHT")
			name:SetWordWrap(false)
			button:SetSpellName(name)
			TimeLine(button, kind, look.width - size - 8):SetPoint("BOTTOMRIGHT", picture, "BOTTOMLEFT", -8, -1)
			return
		end
		TimeLine(button, kind, size - 4):SetPoint("TOP", button, "BOTTOM", 0, -2)
		if Below(look, kind) < 20 then return end
		local time = Text(button, "note")
		time:SetPoint("TOP", button, "BOTTOM", 0, -5)
		button:SetDurationText(time)
	end
end

local function Container(look, kind)
	local size = look[kind]
	local row = CreateFrame("AuraContainer", nil, inner, "CustomAuraContainerTemplate")
	row:SetSize(1, 1)
	row:SetFlowLayoutAnchorPoint("TOPRIGHT")
	row:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, AnchorUtil.FlowDirection.Down)
	row:SetFlowLayoutMaximumLineSize(look.width or WIDTH)
	local prepare = Prepare(look, kind)
	local layout = { elementSpacing = look.gap, lineSpacing = look.gap, groupSpacing = look.gap,
		elementWidth = look.width or size, elementHeight = size + Below(look, kind) }
	row:AddAuraGroup(kind, kind == "buff" and "HELPFUL" or "HARMFUL", { maxFrameCount = kind == "buff" and 32 or 16, initializeFrame = prepare, layout = layout })
	if kind == "buff" then -- (poisons, oils and the like on the weapons)
		for _, slot in ipairs({ "MainHand", "OffHand" }) do
			row:AddItemEnchantment(AuraContainerItemEnchantmentSlot[slot], { initializeFrame = prepare })
		end
		row:SetItemEnchantmentLayout(layout)
	end
	row:SetUnit("player")
	return row
end

local function Make(name)
	local look = LOOKS[name]
	local set = { buff = Container(look, "buff"), debuff = Container(look, "debuff") }
	local first, second = set.buff, set.debuff
	if look.debuffsFirst then first, second = second, first end
	first:SetPoint("TOPRIGHT", inner, "TOPRIGHT", 0, 0)
	second:SetPoint("TOPRIGHT", first, "BOTTOMRIGHT", 0, -8) -- (at least one unit high, even when empty)
	return set
end

local fade = { alpha = 1, rest = 0 }
local since = 0
local function Watch(_, elapsed)
	since = since + elapsed
	if since >= CHECK then
		since = 0
		fade.shown = UI.NeedsAll() or inner:IsMouseOver()
		if fade.shown then fade.rest = 1 end
	end
	if UI.FadeStep(fade, elapsed, PALE) then sets.quiet.buff:SetAlpha(fade.alpha) end
end

local function Draw()
	local db = K:GetDB("Buffs")
	local chosen = LOOKS[db.look] and db.look or "row"
	sets[chosen] = sets[chosen] or Make(chosen)
	for name, set in pairs(sets) do
		for _, row in pairs(set) do
			row:SetEnabled(name == chosen)
			row:SetShown(name == chosen)
		end
	end
	inner:SetScale(db.size)
	inner:SetWidth(LOOKS[chosen].pale and 270 or WIDTH) -- (where the mouse wakes the pale ones)
	inner:SetScript("OnUpdate", LOOKS[chosen].pale and Watch or nil)
end

function K:RedrawBuffs() K:AfterCombat(Draw) end

local function HideBlizzard()
	local attic = CreateFrame("Frame")
	attic:Hide()
	for _, frame in ipairs({ BuffFrame, DebuffFrame }) do frame:SetParent(attic) end
end

K:RegisterModule("Buffs", {
	defaults = { look = "row", size = 1 },
	OnEnable = function()
		holder = CreateFrame("Frame", nil, UIParent)
		holder:SetSize(WIDTH, 60)
		inner = CreateFrame("Frame", nil, holder)
		inner:SetSize(WIDTH, 60)
		inner:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
		K:RegisterMover(holder, "buffs", L["Buffs"], { "TOPRIGHT", "TOPRIGHT", -238, -14 }) -- (left of the map)
		K:RedrawBuffs()
		K:AfterCombat(HideBlizzard)
	end,
})
