-- The names above the chat: lasting windows in one row, and over it a small button with a cross for each whisper.
-- The buttons are the game's own tabs, only placed and painted by us: its code opens, selects and closes them.
local _, C = ...
local K = KaelUI
local UI = K.UI

local ICONS = 48 -- (room for the two icons at the end of the row)
local TAB_ROOM = 24 -- (beside a tab's name)
local CHIP_ROOM, CHIP, GAP = 44, 22, 4 -- (beside a whisper's name: the dot and the cross)
local SECRET_NAME = 66
local CROSS = 9

local chips = {} -- tab -> its whisper button's parts
local pending

-- The name's full width. (A name can be secret and then can't be measured.)
local function NameWidth(tab)
	tab.Text:SetWidth(0)
	local width = tab.Text:GetStringWidth()
	if issecretvalue(width) then
		tab.Text:SetWidth(SECRET_NAME)
		return SECRET_NAME
	end
	return width
end

local function LayTabs(dock, frames)
	local widths, total = {}, 0
	for i, frame in ipairs(frames) do
		widths[i] = NameWidth(_G[frame:GetName() .. "Tab"]) + TAB_ROOM
		total = total + widths[i]
	end
	local room = dock:GetWidth() - ICONS
	local x = 0
	for i, frame in ipairs(frames) do
		local tab = _G[frame:GetName() .. "Tab"]
		if total > room then
			widths[i] = widths[i] * room / total
			tab.Text:SetWidth(math.max(widths[i] - TAB_ROOM, 1))
		end
		tab:SetParent(dock)
		tab:SetWidth(widths[i])
		tab:ClearAllPoints()
		tab:SetPoint("BOTTOMLEFT", dock, "BOTTOMLEFT", x, 0)
		x = x + widths[i]
	end
end

function C.PaintChip(tab, selected)
	local chip = chips[tab]
	if not chip then return end
	UI.Paint(chip.back, selected and "highlight" or "card", selected and 0.25 or 0.9)
	UI.Paint(chip.cross, "muted")
end

-- The cross is a secure button that middle-clicks the tab, the game's own way to close a whisper. It hangs on the screen,
-- not on the tab: that would lock the tab in combat.
local function Chip(tab, selected)
	if chips[tab] then return chips[tab] end
	local chip = {}
	chips[tab] = chip
	chip.back = UI.Shape(tab, "BACKGROUND", "button")
	chip.back:SetAllPoints(tab)
	chip.cross = tab:CreateTexture(nil, "ARTWORK")
	chip.cross:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\close")
	chip.cross:SetSize(CROSS + 5, CROSS + 5)
	chip.cross:SetPoint("RIGHT", tab, "RIGHT", -5, 0)
	tab:SetHeight(CHIP)
	tab.Text:ClearAllPoints()
	tab.Text:SetPoint("LEFT", tab, "LEFT", 9, 0)
	tab.glow:ClearAllPoints()
	tab.glow:SetPoint("LEFT", tab.Text, "RIGHT", 3, 4)
	C.PaintChip(tab, selected)
	return chip
end

local function CloseButton(tab, chip)
	if not chip.close then
		local close = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
		close:SetFrameStrata("HIGH")
		close:SetSize(CHIP, CHIP)
		close:RegisterForClicks("AnyUp", "AnyDown") -- (the game uses the one its settings ask for)
		close:SetAttribute("type", "macro")
		close:SetAttribute("macrotext", "/click " .. tab:GetName() .. " MiddleButton")
		close:SetScript("OnEnter", function() UI.Paint(chip.cross, "ink") end)
		close:SetScript("OnLeave", function() UI.Paint(chip.cross, "muted") end)
		chip.close = close
	end
	return chip.close
end

-- In combat the crosses can't move: buttons already there stay, new ones join at the end and get theirs after the fight.
local function LayChips(dock, frames)
	local fighting = InCombatLockdown()
	local room = dock:GetWidth()
	local x, row, open = 0, 0, {}
	for _, frame in ipairs(frames) do open[_G[frame:GetName() .. "Tab"]] = true end
	for tab, chip in pairs(chips) do
		if not open[tab] or not fighting then
			chip.x = nil
		elseif chip.x and (chip.row > row or chip.row == row and chip.x + chip.width + GAP > x) then
			x, row = chip.x + chip.width + GAP, chip.row
		end
		if not fighting and chip.close then chip.close:Hide() end
	end
	for _, frame in ipairs(frames) do
		local tab = _G[frame:GetName() .. "Tab"]
		local chip = Chip(tab, frame:IsShown())
		if not chip.x then
			chip.width = NameWidth(tab) + CHIP_ROOM
			if x > 0 and x + chip.width > room then x, row = 0, row + 1 end
			chip.x, chip.row = x, row
			x = x + chip.width + GAP
		else
			NameWidth(tab)
		end
		local y = 5 + chip.row * (CHIP + GAP)
		tab:SetParent(dock)
		tab:SetWidth(chip.width)
		tab:ClearAllPoints()
		tab:SetPoint("BOTTOMLEFT", dock, "TOPLEFT", chip.x, y)
		if not fighting and dock:GetLeft() then
			local close = CloseButton(tab, chip)
			close:ClearAllPoints()
			close:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", dock:GetLeft() + chip.x + chip.width, dock:GetTop() + y)
			close:Show()
		end
	end
	if fighting and not pending then
		pending = true
		K:AfterCombat(function()
			pending = nil
			C.LayRow()
		end)
	end
end

function C.LayRow()
	local dock = GENERAL_CHAT_DOCK
	local lasting, whispers = {}, {}
	for _, frame in ipairs(dock.DOCKED_CHAT_FRAMES) do
		if C.IsDressed(frame) then table.insert(frame.isTemporary and whispers or lasting, frame) end
	end
	LayTabs(dock, lasting)
	LayChips(dock, whispers)
	dock.overflowButton:Hide() -- (everything is in sight)
end
