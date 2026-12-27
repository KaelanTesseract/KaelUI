-- The spells: by the parts of the book, as a list or as pictures. A click casts, dragging puts a spell on a bar.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PLAYER, PET, KIND = Enum.SpellBookSpellBank.Player, Enum.SpellBookSpellBank.Pet, Enum.SpellBookItemType
local ROW, ICON, TILE, GAP, SECTION = 40, 32, 40, 7, 24
local rows, titles = {}, {} -- (pools)
local part = "all" -- (the part of the book chosen, by name)
local search = ""
local caster -- the one secure button: over the spell under the mouse, only out of a fight

-- ---- what is in the book ----------------------------------------------------------------------------------------------------
local function Add(list, slot, bank, db)
	local info = C_SpellBook.GetSpellBookItemInfo(slot, bank)
	if not info or info.itemType == KIND.None or not info.name or info.name == "" then return end
	local future = info.itemType == KIND.FutureSpell
	if future and not db.future or not db.ranks and C_SpellBook.IsSpellBookItemLowRank(slot, bank) then return end
	if search ~= "" and not info.name:lower():find(search, 1, true) then return end
	list[#list + 1] = { slot = slot, bank = bank, id = info.spellID, name = info.name, rank = info.subName, icon = info.iconID, future = future, passive = info.isPassive,
		casts = not future and not info.isPassive and not info.isOffSpec and info.itemType ~= KIND.Flyout }
end

function M.Book()
	local db, book = M.DB(), {}
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if info and not info.shouldHide and info.numSpellBookItems > 0 then
			local own = { name = info.name }
			for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do Add(own, slot, PLAYER, db) end
			book[#book + 1] = own
		end
	end
	local pets = C_SpellBook.HasPetSpells()
	if pets and pets > 0 then
		local own = { name = L["Pet"] }
		for slot = 1, pets do Add(own, slot, PET, db) end
		book[#book + 1] = own
	end
	return book
end

-- ---- a spell under the mouse --------------------------------------------------------------------------------------------------
local function PickUp(spell)
	if not InCombatLockdown() and not spell.future and not spell.passive then C_SpellBook.PickupSpellBookItem(spell.slot, spell.bank) end
end

local function Link(spell)
	if not IsModifiedClick("CHATLINK") then return end
	local link = C_SpellBook.GetSpellBookItemLink(spell.slot, spell.bank)
	if link then ChatFrameUtil.InsertLink(link) end
end

local function Under(row, on)
	row.hover = on
	UI.Paint(row.back, "ink", on and 0.1 or 0)
	local spell = row.spell
	if not on then return GameTooltip:Hide() end
	if M.ShowDetails(row, function(details)
		local cost = C_SpellBook.GetSpellBookItemPowerCost(spell.slot, spell.bank)
		local words = {}
		if spell.rank and spell.rank ~= "" then words[1] = spell.rank end
		if cost and cost[1] and cost[1].cost > 0 then words[#words + 1] = cost[1].cost .. " " .. (_G[cost[1].name] or "") end
		details(spell.icon, spell.name, table.concat(words, ", "), C_SpellBook.GetSpellBookItemDescription(spell.slot, spell.bank))
	end) then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetSpellBookItem(spell.slot, spell.bank)
	GameTooltip:Show()
end

function M.LetGo() -- (the secure button leaves its spell)
	if caster and caster.row and not InCombatLockdown() then
		local row = caster.row
		caster.row = nil
		caster:Hide()
		if row.hover then Under(row, false) end
	end
end

local function CreateCaster()
	caster = CreateFrame("Button", "KaelUI_SpellCaster", UIParent, "SecureActionButtonTemplate")
	caster:Hide()
	caster:SetFrameStrata("DIALOG")
	caster:RegisterForClicks("AnyUp")
	caster:RegisterForDrag("LeftButton")
	caster:SetAttribute("useOnKeyDown", false) -- (pressed and dragged must not cast)
	caster:SetAttribute("shift-type1", "none") -- (shift: into the chat)
	caster:SetScript("OnEnter", function() if caster.row then Under(caster.row, true) end end)
	caster:SetScript("OnLeave", M.LetGo)
	caster:SetScript("OnDragStart", function() if caster.row then PickUp(caster.row.spell) end end)
	caster:HookScript("OnClick", function() if caster.row then Link(caster.row.spell) end end)
	caster:SetScript("OnUpdate", function() if not caster:IsMouseOver() then M.LetGo() end end)
	caster:SetScript("OnEvent", M.LetGo) -- (this comes just before the fight locks it)
	caster:RegisterEvent("PLAYER_REGEN_DISABLED")
	M.caster = caster
end

-- It hangs on the screen, not on the row: whatever a secure button hangs on may not be moved in a fight either.
local function Over(row)
	local spell = row.spell
	if not spell.casts or InCombatLockdown() then return end
	local scroll = M.spells.pane
	local top, bottom = math.min(row:GetTop(), scroll:GetTop()), math.max(row:GetBottom(), scroll:GetBottom())
	if top <= bottom then return end
	caster.row = row
	caster:SetScale(M.spells:GetScale())
	caster:ClearAllPoints()
	caster:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", row:GetLeft(), bottom)
	caster:SetSize(row:GetWidth(), top - bottom)
	local pet = spell.bank == PET
	caster:SetAttribute("type", "spell")
	caster:SetAttribute("spell", pet and spell.name or spell.id)
	caster:SetAttribute("type2", pet and "macro" or "spell")
	caster:SetAttribute("macrotext2", pet and "/petautocasttoggle " .. spell.name or nil)
	caster:Show()
end

-- ---- drawing ------------------------------------------------------------------------------------------------------------------
local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, M.spells.pane.sheet)
	rows[i] = row
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "note")
	row.name:SetWordWrap(false)
	row.name:SetJustifyH("LEFT")
	row.sub = UI.Text(row, "tipSmall", "muted")
	row:RegisterForDrag("LeftButton")
	row:SetScript("OnEnter", function()
		Under(row, true)
		Over(row)
	end)
	row:SetScript("OnLeave", function() Under(row, false) end)
	row:SetScript("OnDragStart", function() PickUp(row.spell) end)
	row:SetScript("OnClick", function() Link(row.spell) end)
	return row
end

local function Draw(row, spell, x, y, width, tile)
	row.spell = spell
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", M.spells.pane.sheet, "TOPLEFT", x, -y)
	row:SetSize(width, tile and TILE or ROW - 2)
	row.icon:ClearAllPoints()
	row.icon:SetPoint("LEFT", row, "LEFT", tile and 1 or 4, 0)
	row.icon:SetSize(tile and TILE - 2 or ICON, tile and TILE - 2 or ICON)
	row.icon:SetTexture(spell.icon)
	row.icon:SetDesaturated(spell.future)
	row.icon:SetAlpha(spell.future and 0.45 or 1)
	row.name:SetShown(not tile)
	row.sub:SetShown(not tile)
	UI.Paint(row.back, "ink", 0)
	row:Show()
	if tile then return end
	local words = spell.rank or ""
	if spell.future then
		local level = C_SpellBook.GetSpellBookItemLevelLearned(spell.slot, spell.bank)
		if level and level > 0 then words = L["From level %d"]:format(level) end
	elseif spell.passive and words == "" then
		words = L["Passive"]
	end
	row.name:ClearAllPoints()
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", ICON + 13, words == "" and -10 or -3)
	row.name:SetWidth(width - ICON - 18)
	row.name:SetText(spell.name)
	row.name:SetTextColor(Style.Color(spell.future and "muted" or "ink"))
	row.sub:SetPoint("TOPLEFT", row, "TOPLEFT", ICON + 13, -20)
	row.sub:SetText(words)
end

-- Draws the spells into a room of this width; columns: of the list, nil: pictures. Returns the height and the parts.
function M.DrawSpells(width, columns)
	M.LetGo()
	local book = M.Book()
	local found = false
	for _, own in ipairs(book) do found = found or own.name == part end
	if not found then part = "all" end
	local y, n, t = 0, 0, 0
	local wide = columns and math.floor(width / columns) or TILE + GAP
	local across = columns or math.floor((width + GAP) / wide)
	for _, own in ipairs(book) do
		if #own > 0 and (part == "all" or part == own.name) then
			t = t + 1
			titles[t] = titles[t] or UI.Text(M.spells.pane.sheet, "note", "muted")
			titles[t]:SetPoint("TOPLEFT", M.spells.pane.sheet, "TOPLEFT", 4, -y - 2)
			titles[t]:SetText(own.name)
			titles[t]:Show()
			y = y + SECTION
			for i, spell in ipairs(own) do
				n = n + 1
				local column, line = (i - 1) % across, math.floor((i - 1) / across)
				Draw(Row(n), spell, column * wide, y + line * (columns and ROW or TILE + GAP), columns and wide - 6 or TILE, not columns)
			end
			y = y + math.ceil(#own / across) * (columns and ROW or TILE + GAP) + 8
		end
	end
	for i = n + 1, #rows do rows[i]:Hide() end
	for i = t + 1, #titles do titles[i]:Hide() end
	M.spells.nothing:SetShown(n == 0)
	return y, book, part
end

function M.HideSpells()
	M.LetGo()
	for _, row in ipairs(rows) do row:Hide() end
	for _, title in ipairs(titles) do title:Hide() end
	M.spells.nothing:Hide()
end

function M.SpellPart(name)
	part = name
	M.spells.pane.To(0)
	M.DrawSpellWindow()
end

function M.SearchSpells(text)
	search = strtrim(text):lower()
	M.DrawSpellWindow()
end

function M.CreateSpells(window)
	window.nothing = UI.Text(window, "body", "muted")
	window.nothing:SetPoint("TOP", window.pane, "TOP", 0, -40)
	window.nothing:SetText(L["Nothing found."])
	window.rows = rows
	CreateCaster()
end
