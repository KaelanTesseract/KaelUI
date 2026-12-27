-- All library books in a small card: which this character has, and a click leads to one that is missing. Opens at its symbol on the
-- map, or at the mouse with a key (the game's key bindings, KaelUI).
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style
local books = Q.books

local ROW, WIDE, LINES, COLUMNS, PAD, HEAD = 44, 290, 13, 3, 12, 58
local OFTEN = 1
local card, from
local rows = {}
local due = 0

BINDING_NAME_KAELUI_BOOKS = L["All library books"]

local function Paint(row)
	local it = row.it
	UI.Paint(row.back, "ink", row.hover and 0.12 or it.leads and 0.1 or 0)
	UI.Paint(row.tick, "rep", it.state and 1 or 0)
	row.icon:SetDesaturated(it.state ~= nil)
	row.icon:SetAlpha(it.state and 0.45 or 1)
	row.name:SetTextColor(Style.Color(it.state and "muted" or "ink"))
	row.far:SetTextColor(Style.Color(it.state and "rep" or it.leads and "ink" or "muted"))
end

local function Enter(row)
	local it = row.it
	row.hover = true
	Paint(row)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(it.name)
	local r, g, b = Style.Color("muted")
	GameTooltip:AddLine(it.zone, r, g, b)
	GameTooltip:AddLine(it.hint, r, g, b)
	if it.state == "carried" then GameTooltip:AddLine(L["Hand it in to the librarian: Garion Wendell (Stormwind) or Owen Thadd (Undercity)."], r, g, b, true)
	elseif not it.state then GameTooltip:AddLine(it.leads and L["Click: end the way"] or it.far and L["Click: show me the way"] or L["No way from here"], r, g, b) end
	GameTooltip:Show()
end

local function Click(row)
	local it = row.it
	if it.state then return end
	if it.leads then
		books.Stop(it.book)
	elseif books.Go(it.book) then
		GameTooltip:Hide()
		return card:Hide()
	else
		K:Print(L["There is no way from here to %s: it is on another continent, or you are in a dungeon."]:format(it.name))
	end
	books.DrawPick()
end

local function Row(i)
	local row = CreateFrame("Button", nil, card)
	row:SetSize(WIDE, ROW)
	row:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + math.floor((i - 1) / LINES) * (WIDE + PAD), -HEAD - ((i - 1) % LINES) * ROW)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", row, "LEFT", 5, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.tick = UI.Shape(row, "OVERLAY", "tick")
	row.tick:SetSize(18, 18)
	row.tick:SetPoint("CENTER", row.icon, "CENTER", 0, 0)
	row.name, row.note, row.far = UI.Text(row, "body"), UI.Text(row, "note", "muted"), UI.Text(row, "note", "muted")
	row.far:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -6)
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 40, -4)
	row.note:SetPoint("TOPLEFT", row, "TOPLEFT", 40, -23)
	row.note:SetWidth(WIDE - 48)
	for _, text in ipairs({ row.name, row.note }) do
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
	end
	row:SetScript("OnEnter", function() K.Safe(Enter, row) end)
	row:SetScript("OnLeave", function()
		row.hover = false
		Paint(row)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function() K.Safe(Click, row) end)
	return row
end

function books.DrawPick()
	due = OFTEN
	local list, have = K:ListBooks()
	for i, it in ipairs(list) do
		local row = rows[i] or Row(i)
		rows[i], row.it = row, it
		row.icon:SetTexture(it.icon)
		row.name:SetText(it.name)
		row.note:SetText(it.zone .. "  –  " .. it.hint)
		row.far:SetText(it.state == "handed" and L["Handed in"] or it.state and L["You have it"] or it.leads and L["On the way"] or it.far and L["%d yd"]:format(it.far + 0.5) or "")
		row.name:SetWidth(WIDE - 56 - row.far:GetStringWidth())
		Paint(row)
	end
	card.count:SetText(L["%d of %d collected on this character"]:format(have, #list))
	card.done:SetWidth(math.max(0.1, (card:GetWidth() - 2 * PAD) * have / #list))
end

local function Create()
	card = UI.Panel(UIParent, COLUMNS * WIDE + (COLUMNS + 1) * PAD, HEAD + LINES * ROW + PAD, "DIALOG", "menu")
	card:SetClampedToScreen(true)
	card.title, card.count = UI.Text(card, "name"), UI.Text(card, "note", "muted")
	card.title:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 4, -PAD)
	card.title:SetText(L["Library books"])
	card.count:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD - 4, -PAD - 2)
	card.track, card.done = card:CreateTexture(nil, "ARTWORK"), card:CreateTexture(nil, "OVERLAY")
	card.track:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -42)
	card.track:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -42)
	card.done:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -42)
	for _, bar in ipairs({ card.track, card.done }) do
		bar:SetHeight(3)
		bar:SetColorTexture(1, 1, 1, 1)
	end
	UI.OnStyle(function()
		UI.Paint(card.track, "ink", 0.1)
		UI.Paint(card.done, "rep", 0.9)
	end)
	card:SetScript("OnUpdate", function(_, elapsed)
		due = due - elapsed
		if due <= 0 then K.Safe(books.DrawPick) end
	end)
	card:SetScript("OnShow", function()
		card:RegisterEvent("GLOBAL_MOUSE_DOWN")
		card:RegisterEvent("PLAYER_REGEN_DISABLED")
	end)
	card:SetScript("OnHide", function() card:UnregisterAllEvents() end)
	card:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" or not card:IsMouseOver() and not (from and from:IsMouseOver()) then card:Hide() end
	end)
	-- Escape closes it, every other key goes on to the game. (It is never open in a fight, where this would be refused.)
	card:EnableKeyboard(true)
	card:SetPropagateKeyboardInput(true)
	card:SetScript("OnKeyDown", function(_, key)
		if InCombatLockdown() then return end
		card:SetPropagateKeyboardInput(key ~= "ESCAPE")
		if key == "ESCAPE" then card:Hide() end
	end)
	books.pick, books.pickRows = card, rows
end

-- button: hangs under it; without: at the mouse.
function K:PickBook(button)
	if not books.ready then return end
	if card and card:IsShown() then return card:Hide() end
	if InCombatLockdown() then return UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.3, 0.3) end
	if not card then Create() end
	from = button
	books.DrawPick()
	card:ClearAllPoints()
	if button then
		card:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -6)
	else
		local x, y = GetCursorPosition()
		local scale = card:GetEffectiveScale()
		card:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale - 24, y / scale + 20)
	end
	card:SetPropagateKeyboardInput(true)
	card:Show()
end
