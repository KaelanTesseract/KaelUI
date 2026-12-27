-- Macros: the list on the left, the one that is chosen beside it. What is written is kept by itself: when another one is chosen,
-- when the window closes, and in any case a moment after the last letter. In a fight the game changes no macros: it is kept after it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, LEFT, TOP, BODY, FOOT = M.PAD, 680, 220, 74, 400, 50
local ROW, CELL, LETTERS, QUESTION = 32, 38, 255, 134400
local RIGHT = PAD + LEFT + 22
local WIDE = WIDTH - RIGHT - PAD
local ACROSS = math.floor(WIDE / CELL)

local window
local flipped = false
local own = false -- the list of this character alone
local chosen -- { index, name }
local dirty, saving, sure, waiting = false, false, false, false
local rows, cells = {}, {}
local icons, source, from = nil, "mine", 0 -- (choosing a symbol: the pictures, whose, the first row seen)

local function Consts() return Constants.MacroConsts end
local function Base() return own and Consts().MAX_ACCOUNT_MACROS or 0 end
local function Most() return own and Consts().MAX_CHARACTER_MACROS or Consts().MAX_ACCOUNT_MACROS end
local function Count() return (select(own and 2 or 1, GetNumMacros())) end

-- ---- reading ------------------------------------------------------------------------------------------------------------------
-- Names move the macros about (the game sorts them), so the number alone isn't to be trusted.
local function Find()
	if not chosen then return end
	if GetMacroInfo(chosen.index) == chosen.name then return chosen.index end
	for i = Base() + 1, Base() + Count() do
		if GetMacroInfo(i) == chosen.name then
			chosen.index = i
			return i
		end
	end
	chosen = nil
end

local function Choose(index)
	local name, _, body = GetMacroInfo(index or 0)
	chosen = name and { index = index, name = name } or nil
	dirty, sure, icons = false, false, nil
	window.title:SetText(name or "")
	window.body:SetText(body or "")
	window.paper.To(0)
end

-- ---- writing ------------------------------------------------------------------------------------------------------------------
-- Whether nothing is left to keep.
local function Save()
	if not dirty then return true end
	local index = Find()
	if not index then dirty = false return true end
	if InCombatLockdown() then return false end
	saving = true
	EditMacro(index, nil, nil, window.body:GetText())
	saving, dirty = false, false
	return true
end

local function Rename()
	local index, name = Find(), strtrim((window.title:GetText():gsub('"', "")))
	if not index or name == chosen.name then return end
	if name == "" or InCombatLockdown() then return window.title:SetText(chosen.name) end
	Save()
	saving = true
	index = EditMacro(index, name, C_Macro.GetSelectedMacroIcon(index)) or index
	saving = false
	chosen = { index = index, name = name }
	Find()
	M.DrawMacros()
end

local function Pick(index)
	Rename()
	if not Save() then return end -- (in a fight: what is written stays in sight until it can be kept)
	Choose(index)
	M.DrawMacros()
end

local function New()
	if InCombatLockdown() or Count() >= Most() then return end
	Rename()
	Save()
	saving = true
	local index = CreateMacro(L["New macro"], QUESTION, "#showtooltip\n", own)
	saving = false
	Choose(index)
	M.DrawMacros()
	window.title:SetFocus()
	window.title:HighlightText()
end

local function Drop()
	local index = Find()
	if not index or InCombatLockdown() then return end
	if not sure then
		sure = true
		return M.DrawMacros()
	end
	dirty, saving = false, true
	DeleteMacro(index)
	saving = false
	local last = Base() + Count()
	Choose(Count() > 0 and math.min(index, last) or nil)
	M.DrawMacros()
end

-- From all characters to this one, or back: a copy there, then the old one goes.
local function Move()
	local index = Find()
	local there = select(own and 1 or 2, GetNumMacros())
	if not index or InCombatLockdown() or there >= (own and Consts().MAX_ACCOUNT_MACROS or Consts().MAX_CHARACTER_MACROS) then return end
	Rename()
	Save()
	index = Find()
	local name, _, body = GetMacroInfo(index)
	saving = true
	local new = CreateMacro(name, C_Macro.GetSelectedMacroIcon(index) or QUESTION, body, not own)
	if new then DeleteMacro(index) end
	saving = false
	if not new then return end
	own = not own
	chosen = { index = new, name = name }
	Choose(Find())
	M.DrawMacros()
end

local function TakeIcon(icon)
	local index = Find()
	if not index or InCombatLockdown() then return end
	Save()
	saving = true
	EditMacro(index, chosen.name, icon)
	saving = false
	icons = nil
	M.DrawMacros()
end

-- Shift-click on a spell or a thing while the text is being written: its name goes in, as in the game's window.
local function Link(text)
	if not window:IsShown() or not text or issecretvalue(text) or not window.body:HasFocus() then return end
	local body, name = window.body, text:match("%[(.-)%]") or text
	local at, line = body:GetCursorPosition(), nil
	if at == 0 or body:GetText():sub(at, at) == "\n" then
		line = not text:find("item:", 1, true) and SLASH_CAST1 or C_Item.GetItemSpell(text) and SLASH_USE1 or SLASH_EQUIP1
	end
	body:Insert(line and line .. " " .. name .. "\n" or name)
	dirty = true
	M.DrawMacros()
end

-- ---- choosing a symbol --------------------------------------------------------------------------------------------------------
local function ReadIcons()
	icons, from = { QUESTION }, 0
	if source == "mine" then
		local seen = {}
		for _, part in ipairs(M.Book()) do
			for _, spell in ipairs(part) do
				if spell.icon and not seen[spell.icon] then
					seen[spell.icon] = true
					icons[#icons + 1] = spell.icon
				end
			end
		end
	elseif source == "spells" then
		GetLooseMacroIcons(icons)
		GetMacroIcons(icons)
	else
		GetLooseMacroItemIcons(icons)
		GetMacroItemIcons(icons)
	end
end

local function DrawIcons(room)
	local down = math.floor(room / CELL)
	local most = math.max(0, math.ceil(#icons / ACROSS) - down)
	from = math.max(0, math.min(from, most))
	for i = 1, math.max(down * ACROSS, #cells) do
		if not cells[i] then
			cells[i] = UI.Tile(window, CELL - 4, function(tile) GameTooltip:SetText(tile.icon_ == QUESTION and L["By itself: the picture of the spell"] or L["Take this symbol"]) end, function(tile) TakeIcon(tile.icon_) end)
			cells[i]:EnableMouseWheel(true)
			cells[i]:SetScript("OnMouseWheel", function(_, delta) window.Wheel(delta) end)
		end
		local cell, icon = cells[i], i <= down * ACROSS and icons[from * ACROSS + i] or nil
		cell:SetShown(icon ~= nil)
		if icon then
			icon = tonumber(icon) or icon
			cell.icon_ = icon
			cell.Set(type(icon) == "string" and "Interface\\Icons\\" .. icon or icon)
			cell:SetPoint("TOPLEFT", window, "TOPLEFT", RIGHT + (i - 1) % ACROSS * CELL, -(TOP + 86 + math.floor((i - 1) / ACROSS) * CELL))
		end
	end
end

-- ---- drawing ------------------------------------------------------------------------------------------------------------------
local function Row(i)
	local row = CreateFrame("Button", nil, window.pane.sheet)
	row:SetSize(LEFT, ROW - 3)
	row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -(i - 1) * ROW)
	row:RegisterForDrag("LeftButton")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(23, 23)
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 36, 0)
	row.name:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	function row.Draw() UI.Paint(row.back, "ink", row.on and 0.12 or row.hover and 0.07 or 0) end
	row:SetScript("OnEnter", function() row.hover = true; row.Draw() end)
	row:SetScript("OnLeave", function() row.hover = false; row.Draw() end)
	row:SetScript("OnClick", function() Pick(row.index) end)
	row:SetScript("OnDragStart", function() if not InCombatLockdown() then PickupMacro(row.index) end end)
	return row
end

local function DrawText()
	local fight = InCombatLockdown()
	window.count:SetText(L["%d of %d letters"]:format(strlenutf8(window.body:GetText()), LETTERS))
	window.note:SetText(fight and (dirty and L["Kept after the fight."] or L["Not in combat."]) or L["Drag it onto a bar."])
end

function M.DrawMacros()
	if not window or not window:IsShown() then return end
	local whole = window.Lay(WIDTH, TOP + BODY + FOOT)
	local room = whole - TOP - FOOT
	local index, all, mine = Find(), GetNumMacros()
	window.name:SetText(MACROS)
	window.all.Set(L["All characters"] .. "  " .. all .. "/" .. Consts().MAX_ACCOUNT_MACROS, not own)
	window.mine.Set(K.State.FullName("player") .. "  " .. mine .. "/" .. Consts().MAX_CHARACTER_MACROS, own)
	local n = Count()
	for i = 1, math.max(n, #rows) do
		rows[i] = rows[i] or Row(i)
		local row = rows[i]
		row:SetShown(i <= n)
		if i <= n then
			row.index = Base() + i
			local name, icon = GetMacroInfo(row.index)
			row.name:SetText(name)
			row.icon:SetTexture(icon)
			row.on = row.index == index
			row.Draw()
		end
	end
	window.pane.Place(PAD, TOP, LEFT, room, n * ROW)
	window.none:SetShown(n == 0)

	local fight, there = InCombatLockdown(), index ~= nil
	for _, part in ipairs({ window.symbol, window.title, window.drop, window.move }) do part:SetShown(there) end
	for _, part in ipairs({ window.paper, window.count, window.note }) do part:SetShown(there and not icons) end
	for i, chip in ipairs(window.sources) do
		chip:SetShown(there and icons ~= nil)
		chip.Set(chip.word, chip.key == source)
		chip:SetPoint("TOPLEFT", i == 1 and window or window.sources[i - 1], i == 1 and "TOPLEFT" or "TOPRIGHT", i == 1 and RIGHT - 7 or 4, i == 1 and -(TOP + 54) or 0)
	end
	if there then window.symbol.Set((select(2, GetMacroInfo(index)))) end
	if there and icons then DrawIcons(room - 86) else for _, cell in ipairs(cells) do cell:Hide() end end
	window.paper:SetHeight(room - 54 - 26)
	window.body:SetHeight(room - 54 - 26)
	window.new.SetUsable(not fight and n < Most())
	window.drop.Word(sure and L["Really delete?"] or L["Delete"])
	window.drop.SetUsable(not fight)
	window.move.Word(own and L["To all characters"] or L["To this character"])
	window.move.SetUsable(not fight and (own and all < Consts().MAX_ACCOUNT_MACROS or not own and mine < Consts().MAX_CHARACTER_MACROS))
	DrawText()
end

local function Show(which)
	Rename()
	if not Save() then return end
	own = which
	Choose(Count() > 0 and Base() + 1 or nil)
	window.pane.To(0)
	M.DrawMacros()
end

-- ---- following the game's window ----------------------------------------------------------------------------------------------
function M.FollowMacros()
	local game = MacroFrame
	if not game then return end
	local open = game:IsShown()
	if not open then flipped, window.closed = false, false end
	local ours = M.DB().macros ~= "game" and not flipped
	UI.Unseen(game, ours)
	if not (ours and open) or window.closed then
		if window:IsShown() then -- (after the game's window has kept what it had)
			Rename()
			Save()
		end
		return window:Hide()
	end
	if not window:IsShown() then
		window:Show()
		if not dirty then
			own = false
			Choose(Count() > 0 and 1 or nil)
		end
	end
	M.DrawMacros()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(MacroFrame)
end

local function Create()
	window = M.Window("macros", function() return M.DB().macros end, function() M.DrawMacros() end, Close)
	M.macros = window
	window.rows, window.cells = rows, cells
	window.all = UI.Chip(window, "", function() Show(false) end)
	window.all:SetPoint("TOPLEFT", window, "TOPLEFT", PAD - 7, -40)
	window.mine = UI.Chip(window, "", function() Show(true) end)
	window.mine:SetPoint("LEFT", window.all, "RIGHT", 4, 0)
	window.pane = M.Pane(window, function() end)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 4, -TOP - 6)
	window.none:SetText(L["No macros yet."])

	window.symbol = UI.Tile(window, 40, function() GameTooltip:SetText(L["Click: choose another symbol"]) end, function()
		if icons then icons = nil elseif not InCombatLockdown() then ReadIcons() end
		M.DrawMacros()
	end)
	window.symbol:SetPoint("TOPLEFT", window, "TOPLEFT", RIGHT, -TOP)
	window.symbol:RegisterForDrag("LeftButton")
	window.symbol:SetScript("OnDragStart", function() if Find() and not InCombatLockdown() then PickupMacro(Find()) end end)
	window.title = UI.Field(window, L["Name"])
	window.title:SetMaxLetters(16)
	window.title:SetPoint("LEFT", window.symbol, "RIGHT", 10, 0)
	window.title:SetWidth(WIDE - 50)
	window.title:HookScript("OnEditFocusLost", function() K.Safe(Rename) end)
	window.title:SetScript("OnTabPressed", function() window.body:SetFocus() end)

	window.paper = UI.Scroller(window)
	window.paper:SetPoint("TOPLEFT", window, "TOPLEFT", RIGHT, -(TOP + 54))
	window.paper:SetWidth(WIDE)
	local back = UI.Shape(window.paper, "BACKGROUND", "button")
	back:SetAllPoints(window.paper)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.07) end)
	local body = CreateFrame("EditBox", nil, window.paper)
	window.body = body
	body:SetMultiLine(true)
	body:SetAutoFocus(false)
	body:SetMaxLetters(LETTERS)
	body:SetCountInvisibleLetters(true)
	body:SetTextInsets(12, 12, 9, 9)
	body:SetWidth(WIDE)
	Style.Font(body, "body")
	window.paper:SetScrollChild(body)
	window.paper:EnableMouse(true)
	window.paper:SetScript("OnMouseDown", function() body:SetFocus() end)
	body:SetScript("OnEscapePressed", function() body:ClearFocus() end)
	body:SetScript("OnCursorChanged", function(_, _, y, _, height) -- (keeps the written line in sight)
		local top, room = window.paper:GetVerticalScroll(), window.paper:GetHeight()
		if -y < top then window.paper.To(-y) elseif -y + height + 14 > top + room then window.paper.To(-y + height + 14 - room) end
	end)
	body:SetScript("OnTextChanged", function(_, byHand)
		if not byHand then return end
		dirty = true
		DrawText()
		if waiting then return end
		waiting = true
		C_Timer.After(2, function()
			waiting = false
			if dirty then K.Safe(Save) end
		end)
	end)
	body:SetScript("OnEditFocusLost", function() K.Safe(Save) end)
	window.count = UI.Text(window, "note", "muted")
	window.count:SetPoint("TOPRIGHT", window.paper, "BOTTOMRIGHT", 0, -7)
	window.note = UI.Text(window, "note", "muted")
	window.note:SetPoint("TOPLEFT", window.paper, "BOTTOMLEFT", 0, -7)

	window.sources = {}
	for i, one in ipairs({ { "mine", "My spells" }, { "spells", "All spells" }, { "items", "Things" } }) do
		local chip = UI.Chip(window, "", function(chip)
			source = chip.key
			ReadIcons()
			M.DrawMacros()
		end)
		chip.key, chip.word = one[1], L[one[2]]
		window.sources[i] = chip
	end
	function window.Wheel(delta)
		if not icons then return end
		from = from - delta * 2
		M.DrawMacros()
	end
	window:SetScript("OnMouseWheel", function(_, delta) window.Wheel(delta) end)

	window.new = UI.SmallButton(window, L["New macro"], New, true)
	window.new:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.game = UI.SmallButton(window, L["The game's window"], function()
		Rename()
		if not Save() then return end
		flipped = true
		M.FollowMacros()
	end)
	window.game:SetPoint("LEFT", window.new, "RIGHT", 6, 0)
	window.drop = UI.SmallButton(window, L["Delete"], Drop)
	window.drop:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.move = UI.SmallButton(window, "", Move)
	window.move:SetPoint("RIGHT", window.drop, "LEFT", -6, 0)
	window:HookScript("OnHide", function()
		icons, sure = nil, false
		body:ClearFocus()
		window.title:ClearFocus()
		GameTooltip:Hide()
	end)
end

function M.StartMacros()
	Create()
	local known = false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not MacroFrame then return end
		known = true
		MacroFrame:HookScript("OnShow", function() K.Safe(M.FollowMacros) end)
		MacroFrame:HookScript("OnHide", function() K.Safe(M.FollowMacros) end)
		if MacroFrame:IsShown() then K.Safe(M.FollowMacros) end
	end
	Know()
	hooksecurefunc(ChatFrameUtil, "InsertLink", function(text) K.Safe(Link, text) end)
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "UPDATE_MACROS", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" then
			K.Safe(Save)
			if window.closed then
				window.closed = false
				return K.Safe(Close)
			end
		end
		if saving or not window:IsShown() then return end
		if event == "UPDATE_MACROS" and not dirty and not window.body:HasFocus() and not window.title:HasFocus() and not icons then K.Safe(Choose, Find() or Count() > 0 and Base() + 1 or nil) end
		K.Safe(M.DrawMacros)
		if event == "PLAYER_REGEN_DISABLED" then C_Timer.After(0.1, function() K.Safe(M.DrawMacros) end) end -- (the event comes just before)
	end)
end
