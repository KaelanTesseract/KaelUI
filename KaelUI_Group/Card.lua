-- A card that tells what each click on the group's frames does: the mouse buttons side by side, Shift, Ctrl and Alt below one
-- another. It only shows, so it may come and go in a fight, and clicks go through it, but for its upper edge, which moves it. While a key is held, its line stands out.
local _, GR = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

BINDING_NAME_KAELUI_CLICKS = L["Show my clicks"]

local BUTTONS = { "Left", "Right", "Middle", "Button 4", "Button 5" }
local ROWS = { { "", "Click" }, { "shift-", "Shift" }, { "ctrl-", "Ctrl" }, { "alt-", "Alt" }, { "ctrl-shift-", "Shift + Ctrl" }, { "alt-shift-", "Shift + Alt" },
	{ "alt-ctrl-", "Ctrl + Alt" } }
local PAD, HEAD, ROW, ICON, GAP = 9, 17, 19, 15, 10
local WIDEST = 120 -- (of a name)

local card, ground
local heads, lines = {}, {}
local forced -- by the key: true or false; nil as the settings say

local function DB() return K:GetDB("Group") end

-- What a click does: picture, name, rank.
local function Meaning(value)
	if value == "target" then return nil, L["Take as target"] end
	if value == "menu" then return nil, L["Menu"] end
	local kind, what = value:match("^(%a+):(.*)$")
	if kind == "macro" then
		local _, picture = GetMacroInfo(what)
		return picture, what
	end
	local id = tonumber(what)
	if not id then return end
	local rank = kind == "rank" and C_Spell.GetSpellSubtext(id) or nil
	return C_Spell.GetSpellTexture(id), C_Spell.GetSpellName(id) or L["Not known"], rank ~= "" and rank or nil
end

local function Cell(line, column)
	local cell = line.cells[column]
	if cell then return cell end
	cell = { icon = card:CreateTexture(nil, "ARTWORK"), name = UI.Text(card, "note") }
	cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	cell.icon:SetSize(ICON, ICON)
	cell.name:SetWordWrap(false)
	line.cells[column] = cell
	return cell
end

local function Line(n)
	local line = lines[n]
	if line then return line end
	line = { cells = {}, name = UI.Text(card, "note", "muted"), light = UI.Shape(card, "BORDER", "button") }
	line.name:SetWordWrap(false)
	UI.Paint(line.light, "highlight", 0.22)
	lines[n] = line
	return line
end

local function Held()
	return (IsAltKeyDown() and "alt-" or "") .. (IsControlKeyDown() and "ctrl-" or "") .. (IsShiftKeyDown() and "shift-" or "")
end

local function Mark()
	local held = Held()
	for _, line in ipairs(lines) do
		local mine = held ~= "" and line.key == held
		line.light:SetShown(line.on and mine)
		local alpha = (held == "" or mine) and 1 or 0.4
		line.name:SetAlpha(alpha)
		for _, cell in pairs(line.cells) do
			cell.icon:SetAlpha(alpha)
			cell.name:SetAlpha(alpha)
		end
	end
end

-- The buttons and keys in use, each column as wide as its longest name.
local function Draw()
	local names = DB().cardLook ~= "icons"
	local columns, rows = {}, {}
	for button = 1, #BUTTONS do
		for _, row in ipairs(ROWS) do
			if K:GetClick(row[1] .. button) ~= "none" then
				columns[button] = true
				rows[row[1]] = true
			end
		end
	end
	local used, side = 0, 0
	for _, row in ipairs(ROWS) do
		if rows[row[1]] then
			used = used + 1
			local line = Line(used)
			line.key, line.on = row[1], true
			line.name:SetText(L[row[2]])
			line.name:ClearAllPoints()
			line.name:SetPoint("LEFT", card, "TOPLEFT", PAD, -(PAD + HEAD + (used - 0.5) * ROW))
			line.name:Show()
			side = math.max(side, line.name:GetStringWidth())
		end
	end
	for i = used + 1, #lines do
		local line = lines[i]
		line.on = false
		line.name:Hide()
		line.light:Hide()
	end
	local x = PAD + side + GAP
	for button = 1, #BUTTONS do
		heads[button] = heads[button] or UI.Text(card, "note", "muted")
		local head = heads[button]
		head:SetShown(columns[button] == true)
		local wide = 0
		for i, line in ipairs(lines) do
			local cell = Cell(line, button)
			local value = line.on and columns[button] and K:GetClick(line.key .. button) or "none"
			local shown = value ~= "none"
			local icon, name, rank
			if shown then icon, name, rank = Meaning(value) end
			cell.icon:SetShown(icon ~= nil)
			cell.name:SetShown(shown and (names or not icon))
			if shown then
				local y = -(PAD + HEAD + (i - 0.5) * ROW)
				if icon then cell.icon:SetTexture(icon) end
				cell.icon:ClearAllPoints()
				cell.icon:SetPoint("LEFT", card, "TOPLEFT", x, y)
				local before = icon and ICON + 5 or 0
				cell.name:SetWidth(0)
				cell.name:SetText(rank and name .. " " .. (rank:match("%d+") or rank) or name)
				cell.name:SetTextColor(Style.Color(icon and "ink" or "muted"))
				local width = math.min(cell.name:GetStringWidth() + 2, WIDEST)
				cell.name:SetWidth(width)
				cell.name:ClearAllPoints()
				cell.name:SetPoint("LEFT", card, "TOPLEFT", x + before, y)
				wide = math.max(wide, (names or not icon) and before + width or ICON)
			end
		end
		if columns[button] then
			head:SetText(L[BUTTONS[button]])
			head:ClearAllPoints()
			head:SetPoint("LEFT", card, "TOPLEFT", x, -(PAD + HEAD / 2 - 3))
			x = x + math.max(wide, head:GetStringWidth()) + GAP
		end
	end
	local width = x - GAP + PAD
	for i, line in ipairs(lines) do
		line.light:ClearAllPoints()
		line.light:SetPoint("TOPLEFT", card, "TOPLEFT", PAD - 5, -(PAD + HEAD + (i - 1) * ROW))
		line.light:SetSize(width - 2 * PAD + 10, ROW)
	end
	card:SetSize(width, 2 * PAD + HEAD + used * ROW - 2)
	Mark()
end

local function Wanted()
	if not DB().on then return false end
	if forced ~= nil then return forced end
	local when = DB().card
	return when == "always" or when == "fight" and InCombatLockdown() or when == "group" and IsInGroup() or false
end

function GR.DrawCard()
	if not card then return end
	local shown = Wanted()
	card:SetShown(shown)
	if shown then Draw() end
end
function K:RedrawClickCard()
	forced = nil
	K:RegisterMover(card, "clicks", L["My clicks"], { "LEFT", "CENTER", 200, -150 }, function() return DB().cardScale end)
	Draw() -- (hidden too: its handle for moving takes its size)
	GR.DrawCard()
end

-- The key: there or gone, in a fight too.
function K:ToggleClickCard()
	if not card then return end
	forced = not card:IsShown()
	GR.DrawCard()
end
K:RegisterCommand("clicks", "Show or hide what your clicks do", function() K:ToggleClickCard() end)

function GR.CreateCard()
	card = CreateFrame("Frame", nil, UIParent)
	GR.card, GR.cardLines, GR.cardHeads = card, lines, heads
	card:Hide()
	card:SetFrameStrata("MEDIUM")
	card:SetSize(200, 100)
	ground = UI.Shape(card, "BACKGROUND", "card")
	ground:SetAllPoints(card)
	card:SetClampedToScreen(true)
	local grip = CreateFrame("Frame", nil, card)
	grip:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
	grip:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, 0)
	grip:SetHeight(PAD + HEAD - 2)
	K:MoveBy(grip, "clicks")
	grip:SetScript("OnEnter", function() for _, head in pairs(heads) do head:SetTextColor(Style.Color("ink")) end end) -- (it can be taken here)
	grip:SetScript("OnLeave", function() for _, head in pairs(heads) do head:SetTextColor(Style.Color("muted")) end end)
	GR.cardGrip = grip
	UI.OnStyle(function()
		UI.Paint(ground, "menu", 0.86)
		for _, line in ipairs(lines) do UI.Paint(line.light, "highlight", 0.22) end
	end)
	card:RegisterEvent("MODIFIER_STATE_CHANGED")
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "SPELLS_CHANGED", "UPDATE_MACROS" }) do card:RegisterEvent(event) end
	card:SetScript("OnEvent", function(_, event)
		if event == "MODIFIER_STATE_CHANGED" then
			if card:IsShown() then Mark() end
			return
		end
		-- (The lock comes just after the first of these.)
		if event == "PLAYER_REGEN_DISABLED" then C_Timer.After(0, function() K.Safe(GR.DrawCard) end) else K.Safe(GR.DrawCard) end
	end)
	K:RedrawClickCard()
end
