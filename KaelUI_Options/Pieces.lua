-- The window's pieces: switch, text field, scrolling list, drop-down.
local _, O = ...
local K = KaelUI
local Style = K.Style
local UI = K.UI
K.Options = O

-- ---- switch: "on", "off" or "mixed" --------------------------------------------------------------------------------
function O.Switch(parent, onClick)
	local switch = CreateFrame("Button", nil, parent)
	switch:SetSize(28, 14)
	local back = UI.Shape(switch, "BACKGROUND", "pill")
	back:SetAllPoints(switch)
	local knob = UI.Shape(switch, "ARTWORK", "dot")
	knob:SetSize(10, 10)
	local function Draw()
		local state = switch.state or "off"
		if state == "off" then
			UI.Paint(back, "ink", 0.18)
			UI.Paint(knob, "muted")
		else
			UI.Paint(back, "highlight", state == "on" and 1 or 0.5)
			UI.Paint(knob, state == "on" and "menu" or "ink")
		end
		knob:ClearAllPoints()
		knob:SetPoint("LEFT", switch, "LEFT", state == "on" and 16 or state == "mixed" and 9 or 2, 0)
		switch:SetAlpha(switch:IsEnabled() and 1 or 0.45)
	end
	function switch.Set(state, usable)
		switch.state = state
		switch:SetEnabled(usable ~= false)
		Draw()
	end
	UI.OnStyle(Draw)
	switch:SetScript("OnClick", onClick)
	return switch
end

O.Field = UI.Field

-- ---- list: only the visible rows have frames, reused while scrolling --------------------------------------------------
-- create(row) once per frame, fill(row, item) whenever it shows another item; row.selected = true lights it up.
function O.List(parent, width, visible, rowHeight, create, fill)
	local list = CreateFrame("Frame", nil, parent)
	list:SetSize(width, visible * rowHeight)
	list:EnableMouseWheel(true)
	list.items, list.offset, list.rows = {}, 0, {}
	local thumb = list:CreateTexture(nil, "OVERLAY")
	thumb:SetColorTexture(1, 1, 1, 0.25)
	list.thumb = thumb

	function list.Refresh()
		local most = math.max(0, #list.items - visible)
		list.offset = math.max(0, math.min(list.offset, most))
		for i = 1, visible do
			local item = list.items[list.offset + i]
			local row = list.rows[i]
			if item and not row then
				row = CreateFrame("Button", nil, list)
				row:SetSize(width, rowHeight)
				row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * rowHeight)
				row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				local back = UI.Shape(row, "BACKGROUND", "button")
				back:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
				back:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -8, 1)
				function row.Paint()
					UI.Paint(back, "ink", row.selected and 0.1 or row.hover and not row.item.heading and 0.05 or 0)
				end
				row:SetScript("OnEnter", function() row.hover = true; row.Paint() end)
				row:SetScript("OnLeave", function() row.hover = false; row.Paint() end)
				create(row)
				list.rows[i] = row
			end
			if row then
				row.item = item
				row:SetShown(item ~= nil)
				if item then
					fill(row, item)
					row.Paint()
				end
			end
		end
		thumb:SetShown(most > 0)
		if most > 0 then
			local height = visible * rowHeight
			local size = height * visible / #list.items
			thumb:ClearAllPoints()
			thumb:SetSize(3, size)
			thumb:SetPoint("TOPRIGHT", list, "TOPRIGHT", -2, -(height - size) * list.offset / most)
		end
	end
	function list.Widen(to)
		width = to
		list:SetWidth(to)
		for _, row in pairs(list.rows) do row:SetWidth(to) end
	end
	function list.Set(items)
		list.items = items
		list.Refresh()
	end
	list:SetScript("OnMouseWheel", function(_, delta)
		list.offset = list.offset - delta * 3
		list.Refresh()
	end)
	return list
end

-- Cuts a text that is longer than `most`; leaves the others at their own width.
function O.Fit(text, most)
	text:SetWordWrap(false)
	text:SetWidth(0)
	if text:GetStringWidth() > most then text:SetWidth(most) end
end

-- ---- drop-down: one menu, shared -------------------------------------------------------------------------------------
local MENU_ROWS, MENU_ROW = 10, 30
local MENU_WIDTH, MENU_WIDE = 200, 250 -- (wide: with something at the right of the names)

-- A name and, at the right, what must stay readable (a rank): only the name is cut.
local function Both(text, more, item, most)
	more:SetText(item and item.more or "")
	text:SetText(item and item.text or "")
	O.Fit(text, item and item.more and most - more:GetStringWidth() - 8 or most)
end
local menu

local function BuildMenu()
	local catcher = CreateFrame("Button", nil, O.window) -- a click beside the menu closes it
	catcher:Hide()
	catcher:SetAllPoints(UIParent)
	catcher:SetFrameStrata("FULLSCREEN")
	catcher:SetScript("OnClick", function() catcher:Hide() end)
	menu = CreateFrame("Frame", nil, catcher)
	menu.catcher = catcher
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:EnableMouse(true)
	local back = UI.Shape(menu, "BACKGROUND", "card")
	back:SetAllPoints(menu)
	UI.OnStyle(function() UI.Paint(back, "card") end)
	menu.list = O.List(menu, MENU_WIDTH, MENU_ROWS, MENU_ROW, function(row)
		row.text = UI.Text(row, "body")
		row.text:SetPoint("LEFT", row, "LEFT", 10, 0)
		row.more = UI.Text(row, "body", "muted")
		row.more:SetPoint("RIGHT", row, "RIGHT", -16, 0)
		row:SetScript("OnClick", function()
			local item = row.item
			catcher:Hide()
			menu.pick(item.value)
		end)
	end, function(row, item)
		row.text:SetTextColor(Style.Color(item.value == menu.current and "highlight" or "ink"))
		Both(row.text, row.more, item, menu.wide - 26)
	end)
	menu.list:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4)
	O.menu = menu
end

-- choices() -> { { text, value, more = what stands at the right } }; current() -> value; pick(value).
function O.Dropdown(parent, choices, current, pick)
	local drop = CreateFrame("Button", nil, parent)
	drop:SetHeight(32)
	local back = UI.Shape(drop, "BACKGROUND", "button")
	back:SetAllPoints(drop)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.07) end)
	drop.text = UI.Text(drop, "body")
	drop.text:SetPoint("LEFT", drop, "LEFT", 10, 0)
	drop.more = UI.Text(drop, "body", "muted")
	drop.more:SetPoint("RIGHT", drop, "RIGHT", -26, 0)
	for i = 0, 3 do -- a small arrow, drawn: the font has none
		local line = drop:CreateTexture(nil, "ARTWORK")
		line:SetColorTexture(1, 1, 1, 0.6)
		line:SetSize(8 - 2 * i, 1)
		line:SetPoint("CENTER", drop, "RIGHT", -14, 1 - i)
	end
	function drop.Refresh()
		local now = current()
		local chosen
		for _, choice in ipairs(choices()) do
			if choice.value == now then chosen = choice end
		end
		Both(drop.text, drop.more, chosen, drop:GetWidth() - 36)
	end
	drop:SetScript("OnClick", function()
		if not menu then BuildMenu() end
		local items = choices()
		menu.current, menu.pick = current(), function(value) pick(value); drop.Refresh() end
		menu.wide = MENU_WIDTH
		local at = 1
		for i, item in ipairs(items) do
			if item.more then menu.wide = MENU_WIDE end
			if item.value == menu.current then at = i end
		end
		menu.list.Widen(menu.wide)
		menu:SetSize(menu.wide + 4, math.min(#items, MENU_ROWS) * MENU_ROW + 8)
		menu:ClearAllPoints()
		menu:SetPoint("TOPRIGHT", drop, "BOTTOMRIGHT", 0, -2)
		menu.list.offset = at - MENU_ROWS / 2 -- (a long list opens at what is chosen)
		menu.list.Set(items)
		menu.catcher:Show()
	end)
	return drop
end

-- "No profile" (value false) and every profile.
function O.ProfileChoices()
	local choices = { { text = K.L["No profile"], value = false } }
	for _, name in ipairs(K.State.Profiles()) do choices[#choices + 1] = { text = name, value = name } end
	return choices
end

-- ---- rows: a name at the left, a drop-down at the right -----------------------------------------------------------------
local ROW, DROP = 44, 190

-- What the next lines are about; where these begin. (Not so far down if it is the first of the page.)
function O.Heading(page, word, y)
	if y < -50 then y = y - 12 end
	local text = UI.Text(page, "note", "muted")
	text:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y)
	text:SetText(word)
	return y - 26
end

function O.Rows(page, y, step) -- step: closer rows for a full page
	local rows = { y = y, drops = {} }
	-- choices: a list, or a function that makes it. db() gives the table the choice is kept in, under key; after runs when it changed.
	function rows.Add(label, choices, db, key, after)
		local text = UI.Text(page, "body")
		text:SetPoint("TOPLEFT", page, "TOPLEFT", 4, rows.y - 6)
		text:SetWidth(O.INNER - DROP - 8)
		text:SetText(label)
		O.Mark(page, label, rows.y, rows.word)
		local drop = O.Dropdown(page, type(choices) == "function" and choices or function() return choices end, function() return db()[key] end, function(value)
			db()[key] = value
			if after then after() end
		end)
		drop:SetWidth(DROP)
		drop:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, rows.y)
		rows.drops[#rows.drops + 1] = drop
		rows.y = rows.y - (step or ROW)
	end
	function rows.Head(word)
		rows.y, rows.word = O.Heading(page, word, rows.y), word
	end
	function rows.Refresh()
		for _, drop in ipairs(rows.drops) do drop.Refresh() end
	end
	return rows
end

-- Choices for what fades out (bars, chat).
local L = K.L
O.WHEN = { { text = L["Never"], value = "never" }, { text = L["Out of combat"], value = "ooc" }, { text = L["In combat"], value = "combat" },
	{ text = L["Always, except with the mouse"], value = "always" } }
O.VISIBLE = { { text = "0 %", value = 0 }, { text = "15 %", value = 0.15 }, { text = "30 %", value = 0.3 }, { text = "50 %", value = 0.5 } }
function O.After()
	local list = {}
	for _, seconds in ipairs({ 0, 1, 2, 4, 8, 15, 30 }) do list[#list + 1] = { text = seconds == 0 and L["At once"] or L["%d s"]:format(seconds), value = seconds } end
	return list
end
