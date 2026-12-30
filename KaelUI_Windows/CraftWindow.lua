-- The window with the professions: the recipes on the left, the chosen one with its materials, its worth and the making of it on the right.
-- The game's window opens as ever (its key, its button) but unseen, and ours follows it.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, ABOUT, BODY, FOOT, ROW, TOP = M.PAD, 980, 370, 540, 48, 26, 136
local SOURCES = 5 -- (so many places at once)

local window, about, menu, caster
local items, rows, room = {}, {}, 0
local ask = {} -- words, make, points, slot, profit, missing
local chosen, sought, target = {}, {}, {} -- [profession] = recipe, the same among the missing; [recipe] = what to enchant
local folded = {} -- [part's name] = true
local professions, line = {}, nil
local flipped = false -- (the game's own window is shown)

local function Chosen()
	if ask.missing then return line and sought[line] and M.FindMissing(sought[line]) end
	return line and chosen[line] and M.FindCraft(chosen[line])
end

local function Money(copper) return (copper < 0 and "-" or "") .. UI.Coins(math.floor(math.abs(copper) + 0.5)) end

local function RowColor(text, recipe)
	if recipe.missing then return text:SetTextColor(Style.Color(recipe.now and "rep" or "soft")) end
	if M.DB().craftRarity and recipe.quality then return M.NameColor(text, recipe.quality) end
	text:SetTextColor(Style.Color(M.CraftColor(recipe)))
end

local function Link(id, item)
	if not IsModifiedClick("CHATLINK") then return false end
	local link = id and C_TradeSkillUI.GetRecipeLink(id)
	if item then _, link = C_Item.GetItemInfo(item) end
	if link then ChatFrameUtil.InsertLink(link) end
	return true
end

-- ---- the list ---------------------------------------------------------------------------------------------------------------------------
local function Hover(row, on)
	row.hover = on
	UI.Paint(row.back, "ink", row.recipe and row.recipe == Chosen() and 0.12 or on and 0.06 or 0)
end

local function Pick(recipe)
	if recipe.missing then sought[line] = recipe.id else ask.missing, chosen[line] = nil, recipe.id end
	about.count:SetText("1")
	M.DrawCrafts()
end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.pane.sheet)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(18, 18)
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "body")
	row.name:SetWordWrap(false)
	row.worth = UI.Text(row, "note", "muted")
	row.count = UI.Text(row, "note", "ink")
	row.count:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.worth:SetPoint("RIGHT", row, "RIGHT", -44, 0)
	row:SetScript("OnEnter", function()
		Hover(row, true)
		if not row.recipe then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(row.recipe.name)
		if row.recipe.missing then
			GameTooltip:AddLine(L["From skill %d on"]:format(row.recipe.skill), Style.Color("soft"))
			return GameTooltip:Show()
		end
		GameTooltip:AddLine(M.PointWords(row.recipe), Style.Color(M.CraftColor(row.recipe)))
		GameTooltip:AddLine(row.recipe.favorite and L["Right click: no longer a favorite"] or L["Right click: make it a favorite"], Style.Color("soft"))
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		Hover(row, false)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function(_, button)
		if row.fold then
			folded[row.fold] = not folded[row.fold] or nil
			return M.DrawCrafts()
		end
		local recipe = row.recipe
		if not recipe or Link(recipe.id) then return end
		if recipe.missing then return Pick(recipe) end
		if button == "RightButton" then return C_TradeSkillUI.SetRecipeFavorite(recipe.id, not recipe.favorite) end
		Pick(recipe)
	end)
	rows[i] = row
	return row
end

local function Paint()
	local from, n = window.pane:GetVerticalScroll(), 0
	local width = window.pane:GetWidth()
	for _, item in ipairs(items) do
		if item.y + item.height > from and item.y < from + room then
			n = n + 1
			local row, recipe = Row(n), item.recipe
			row.recipe, row.fold = recipe, item.fold
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, item.height - 2)
			row.icon:SetShown(recipe ~= nil)
			Style.Font(row.name, recipe and "body" or "note")
			row.name:SetPoint("LEFT", row, "LEFT", recipe and 32 or 6, 0)
			row.name:SetWidth(width - (recipe and (ask.profit and 170 or 80) or 60))
			row.worth:SetShown(recipe ~= nil and ask.profit == true and not ask.missing)
			if recipe then
				row.icon:SetTexture(recipe.icon)
				row.name:SetText(recipe.name)
				RowColor(row.name, recipe)
				row.count:SetText(recipe.missing and recipe.skill or recipe.count > 0 and recipe.count or "")
				if ask.profit and not ask.missing then row.worth:SetText(recipe.profit and Money(recipe.profit) or L["no price"]) end
			else
				row.name:SetText(item.name)
				row.name:SetTextColor(Style.Color("muted"))
				row.count:SetText(item.count)
			end
			row.count:SetTextColor(Style.Color(recipe and "ink" or "muted"))
			row:Show()
			Hover(row, row:IsMouseOver() and true or false)
		end
	end
	for i = n + 1, #rows do
		rows[i].recipe, rows[i].fold = nil, nil
		rows[i]:Hide()
	end
end

local function Fill()
	local y, first = 0, nil
	items = {}
	for _, part in ipairs(ask.missing and M.MissingParts(ask.words) or M.CraftParts(ask)) do
		items[#items + 1] = { name = part.name, count = #part.entries, fold = part.name, y = y, height = 26 }
		y = y + 26
		for _, recipe in ipairs(part.entries) do
			first = first or recipe
			if ask.words or not folded[part.name] then
				items[#items + 1] = { recipe = recipe, y = y, height = ROW }
				y = y + ROW
			end
		end
	end
	if line and first and not Chosen() then (ask.missing and sought or chosen)[line] = first.id end
	return y
end

-- ---- the chosen one -----------------------------------------------------------------------------------------------------------------------
local function Material(i)
	local own = about.materials[i]
	if own then return own end
	own = CreateFrame("Button", nil, about)
	own:SetHeight(24)
	own.icon = own:CreateTexture(nil, "ARTWORK")
	own.icon:SetSize(20, 20)
	own.icon:SetPoint("LEFT", own, "LEFT", 0, 0)
	own.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	own.name = UI.Text(own, "body")
	own.name:SetPoint("LEFT", own, "LEFT", 28, 0)
	own.name:SetPoint("RIGHT", own, "RIGHT", -80, 0)
	own.name:SetWordWrap(false)
	own.count = UI.Text(own, "note")
	own.count:SetPoint("RIGHT", own, "RIGHT", 0, 0)
	own:SetScript("OnEnter", function()
		GameTooltip:SetOwner(own, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(own.item)
		local bank = C_Item.GetItemCount(own.item, true) - C_Item.GetItemCount(own.item)
		if bank > 0 then GameTooltip:AddLine(L["%d more in the bank"]:format(bank), Style.Color("soft")) end
		local price, when = M.PriceOf(own.item)
		if price then GameTooltip:AddLine((when and L["Auction house"] or L["Vendor"]) .. ": " .. Money(price), Style.Color("soft")) end
		if M.CraftOf(own.item) then GameTooltip:AddLine(L["Click: show its recipe"], Style.Color("soft")) end
		GameTooltip:Show()
	end)
	own:SetScript("OnLeave", function() GameTooltip:Hide() end)
	own:SetScript("OnClick", function()
		if Link(nil, own.item) then return end
		local recipe = M.CraftOf(own.item)
		if recipe then Pick(recipe) end
	end)
	about.materials[i] = own
	return own
end

-- Where a missing one comes from; those with a place set a pin on the map.
local function DrawSources(recipe, y)
	local list = M.SourcesOf(recipe)
	about.where:Show()
	about.where:SetPoint("TOPLEFT", about, "TOPLEFT", 14, y)
	about.where:SetText(#list > 0 and L["Where from"] or L["Nobody knows where from"])
	y = y - 22
	for i = 1, math.min(#list, SOURCES) do
		local own, row = list[i], about.sources[i]
		if not row then
			row = CreateFrame("Button", nil, about)
			row:SetHeight(38)
			row.back = UI.Shape(row, "BACKGROUND", "button")
			row.back:SetAllPoints(row)
			row.name = UI.Text(row, "body")
			row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -2)
			row.name:SetPoint("RIGHT", row, "RIGHT", -70, 0)
			row.name:SetWordWrap(false)
			row.place = UI.Text(row, "note", "muted")
			row.place:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -20)
			row.place:SetPoint("RIGHT", row, "RIGHT", -8, 0)
			row.place:SetWordWrap(false)
			row.more = UI.Text(row, "note", "soft")
			row.more:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -4)
			local function Paint(on) UI.Paint(row.back, "ink", on and row.source.map and 0.1 or 0.04) end
			row.Paint = Paint
			row:SetScript("OnEnter", function()
				Paint(true)
				if not row.source.map then return end
				GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
				GameTooltip:SetText(row.source.name)
				GameTooltip:AddLine(L["Click: mark it on the map"], Style.Color("soft"))
				GameTooltip:Show()
			end)
			row:SetScript("OnLeave", function()
				Paint(false)
				GameTooltip:Hide()
			end)
			row:SetScript("OnClick", function()
				local source = row.source
				if source.map and M.PinSource(source) then K:Print(L["%s is marked on the map: %s."]:format(source.name, source.zone)) end
			end)
			about.sources[i] = row
		end
		row.source = own
		row.name:SetText(own.name)
		row.place:SetText(own.kind .. (own.zone and ", " .. own.zone or "") .. (own.x and (" (%.0f, %.0f)"):format(own.x, own.y) or ""))
		row.more:SetText(type(own.more) == "number" and Money(own.more) or own.more or "")
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", about, "TOPLEFT", 14, y)
		row:SetPoint("RIGHT", about, "RIGHT", -14, 0)
		row.Paint(false)
		row:Show()
		y = y - 41
	end
	if #list > SOURCES then
		about.rest:SetText(L["and %d more"]:format(#list - SOURCES))
		about.rest:SetPoint("TOPLEFT", about, "TOPLEFT", 22, y)
		y = y - 20
	end
	about.rest:SetShown(#list > SOURCES)
	return y - 4
end

local function Count() return math.max(1, math.floor(tonumber(about.count:GetText()) or 1)) end

local function DrawMaking()
	local recipe = Chosen()
	if not recipe or recipe.missing or not about:IsShown() then return end
	local at, all, rest = M.CraftRun()
	local hurdle = M.CraftHurdle(recipe)
	local note = at and L["Making %d of %d, %s left"]:format(at, all, M.Span(rest)) or hurdle or ""
	about.note:SetText(note)
	about.note:SetTextColor(Style.Color(at and "ink" or "bad"))
	about.make.SetUsable(not hurdle)
	local many = recipe.many and not hurdle
	about.all:SetShown(recipe.many and true or false)
	for _, part in ipairs({ about.less, about.count, about.more }) do part:SetShown(recipe.many and true or false) end
	about.all.SetUsable(many)
end

local function DrawAbout()
	local recipe = Chosen()
	for _, part in ipairs(about.parts) do part:SetShown(recipe ~= nil) end
	for _, own in ipairs(about.sources) do own:Hide() end
	about.rest:Hide()
	about.where:Hide()
	about.empty:SetShown(recipe == nil)
	if not recipe then
		for _, own in ipairs(about.materials) do own:Hide() end
		about.empty:SetText(line and L["Choose a recipe."] or #professions > 0 and L["Choose a profession above."] or L["You have learned no profession yet."])
		for _, part in ipairs({ about.less, about.count, about.more, about.all }) do part:Hide() end
		return
	end
	local own, missing = recipe.own, recipe.missing
	about.tile.Set(recipe.icon, own.least)
	about.name:SetText(recipe.name)
	RowColor(about.name, recipe)
	about.chance:SetText(missing and L["From skill %d on"]:format(recipe.skill) or M.PointWords(recipe))
	about.chance:SetTextColor(Style.Color(missing and (recipe.now and "rep" or "warn") or M.CraftColor(recipe)))
	about.favorite.Set(L["Favorite"], recipe.favorite)
	about.track.Set(L["On the quest list"], not missing and C_TradeSkillUI.IsRecipeTracked(recipe.id, false))
	for _, part in ipairs({ about.favorite, about.track, about.make, about.note }) do part:SetShown(not missing) end
	if missing then for _, part in ipairs({ about.less, about.count, about.more, about.all }) do part:Hide() end end
	local y = missing and -72 or -106
	local function Words(text, words, color)
		text:SetShown(words ~= nil)
		if not words then return end
		text:SetText(words)
		text:SetTextColor(Style.Color(color))
		text:ClearAllPoints()
		text:SetPoint("TOPLEFT", about, "TOPLEFT", 14, y)
		text:SetWidth(ABOUT - 28)
		y = y - text:GetStringHeight() - 6
	end
	Words(about.words, M.CraftText(recipe), "soft")
	if missing then y = DrawSources(recipe, y) end
	local tools, met
	if not missing then tools, met = M.CraftTools(recipe) end
	Words(about.tools, tools and L["You need: %s"]:format(tools), met and "muted" or "bad")
	local wait, ready
	if not missing then wait, ready = M.CraftWait(recipe) end
	Words(about.wait, wait, ready and "muted" or "warn")
	about.enchant:SetShown(own.enchant and not missing or false)
	if own.enchant and not missing then
		local on
		for _, thing in ipairs(M.EnchantTargets(recipe)) do if thing.guid == target[recipe.id] then on = thing.name end end
		if not on then target[recipe.id] = nil end
		about.enchant.Set(L["Enchant: %s"]:format(on or L["click on the item"]), true)
		about.enchant:ClearAllPoints()
		about.enchant:SetPoint("TOPLEFT", about, "TOPLEFT", 14, y - 2)
		y = y - 34
	end
	y = y - 6
	Words(about.title, #own.needs > 0 and L["Materials"] or nil, "muted")
	for i, need in ipairs(own.needs) do
		local row, have = Material(i), C_Item.GetItemCount(need.item)
		local name, _, quality = C_Item.GetItemInfo(need.item)
		row.item = need.item
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", about, "TOPLEFT", 14, y)
		row:SetPoint("RIGHT", about, "RIGHT", -14, 0)
		row.icon:SetTexture(C_Item.GetItemIconByID(need.item))
		row.name:SetText(name or "...")
		M.NameColor(row.name, quality)
		row.count:SetText(have .. " / " .. need.count)
		row.count:SetTextColor(Style.Color(have >= need.count and "ink" or "bad"))
		row:Show()
		y = y - 26
	end
	for i = #own.needs + 1, #about.materials do about.materials[i]:Hide() end
	y = y - 8
	local worth, lines = M.CraftWorth(recipe), {}
	if worth.cost and #own.needs > 0 then lines[1] = { L["Materials cost"], Money(worth.cost), "soft" } end
	if worth.sale then lines[#lines + 1] = { L["Sells for, less the fee"], Money(worth.sale), "soft" } end
	if worth.profit then lines[#lines + 1] = { L["Profit"], Money(worth.profit), worth.profit >= 0 and "rep" or "bad" } end
	if worth.lacks and own.item then lines[#lines + 1] = { L["No price yet for %s: look for it at the auction house once."]:format(C_Item.GetItemInfo(worth.lacks) or "..."), "", "muted" }
	elseif worth.old and time() - worth.old > 86400 then lines[#lines + 1] = { L["Prices from %s ago"]:format(M.Span(time() - worth.old)), "", "muted" } end
	for i = 1, 4 do
		local pair, own2 = about.worth[i], lines[i]
		pair[1]:SetShown(own2 ~= nil)
		pair[2]:SetShown(own2 ~= nil)
		if own2 then
			pair[1]:SetText(own2[1])
			pair[1]:SetTextColor(Style.Color("muted"))
			pair[1]:SetPoint("TOPLEFT", about, "TOPLEFT", 14, y)
			pair[1]:SetWidth(own2[2] == "" and ABOUT - 28 or ABOUT - 140)
			pair[2]:SetText(own2[2])
			pair[2]:SetTextColor(Style.Color(own2[3]))
			pair[2]:SetPoint("TOPRIGHT", about, "TOPRIGHT", -14, y)
			y = y - 20
		end
	end
	about.make.Word(own.enchant and L["Enchant"] or recipe.verb or L["Create"])
	if missing then about.make:Hide() end
	DrawMaking()
end

-- ---- professions and their other spells ------------------------------------------------------------------------------------------------------
local function LetGo()
	if caster and not InCombatLockdown() and caster:IsShown() then caster:Hide() end
end

local function OpenLine(own)
	if own.line == line then return end
	if InCombatLockdown() then return K:Print(L["Not in combat."]) end
	C_TradeSkillUI.OpenTradeSkill(own.line)
end

local function DrawTabs()
	local x, n, k = PAD - 7, 0, 0
	for _, own in ipairs(professions) do
		if own.spell then
			n = n + 1
			local chip = window.tabs[n]
			if not chip then
				chip = UI.Chip(window, "", function(self) OpenLine(self.own) end)
				chip:HookScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOP")
					GameTooltip:SetText(self.own.name)
					GameTooltip:AddLine(L["Skill %d of %d"]:format(self.own.rank, self.own.most), Style.Color("soft"))
					GameTooltip:AddLine(L["You unlearn a profession in the game's window (button below)."], Style.Color("muted"))
					GameTooltip:Show()
				end)
				chip:HookScript("OnLeave", function() GameTooltip:Hide() end)
				window.tabs[n] = chip
			end
			chip.own = own
			chip.Set(own.name, own.line == line)
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -40)
			chip:Show()
			x = x + chip:GetWidth() + 4
		end
	end
	for i = n + 1, #window.tabs do window.tabs[i]:Hide() end
	for _, own in ipairs(professions) do
		for _, spell in ipairs(own.abilities) do -- (disenchanting, the campfire and so on)
			k = k + 1
			local tile = window.abilities[k]
			if not tile then
				tile = UI.Tile(window, 24, function(self) GameTooltip:SetSpellByID(self.spell) end, function() K:Print(L["Not in combat."]) end)
				tile:HookScript("OnEnter", function(self)
					if InCombatLockdown() then return end
					caster.tile = self
					caster:SetScale(window:GetScale())
					caster:ClearAllPoints()
					caster:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", self:GetLeft(), self:GetBottom())
					caster:SetSize(self:GetWidth(), self:GetHeight())
					caster:SetAttribute("spell", self.spell)
					caster:Show()
				end)
				window.abilities[k] = tile
			end
			tile.spell = spell.id
			tile.Set(spell.icon)
			tile:ClearAllPoints()
			tile:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD - (k - 1) * 30, -40)
			tile:Show()
		end
	end
	for i = k + 1, #window.abilities do window.abilities[i]:Hide() end
end

-- It hangs on the screen: whatever a secure button hangs on may not be moved in a fight either.
local function CreateCaster()
	caster = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
	caster:Hide()
	caster:SetFrameStrata("DIALOG")
	caster:RegisterForClicks("AnyUp")
	caster:SetAttribute("useOnKeyDown", false)
	caster:SetAttribute("type", "spell")
	caster:SetScript("OnEnter", function()
		GameTooltip:SetOwner(caster, "ANCHOR_RIGHT")
		GameTooltip:SetSpellByID(caster.tile.spell)
		GameTooltip:Show()
	end)
	caster:SetScript("OnLeave", function()
		GameTooltip:Hide()
		LetGo()
	end)
	caster:SetScript("OnUpdate", function() if not caster:IsMouseOver() then LetGo() end end)
	caster:SetScript("OnEvent", LetGo) -- (this comes just before the fight locks it)
	caster:RegisterEvent("PLAYER_REGEN_DISABLED")
	window.caster = caster
end

-- ---- all of it --------------------------------------------------------------------------------------------------------------------------------
function M.DrawCrafts()
	if not window or not window:IsShown() then return end
	local now, name, skill, most = M.OpenProfession()
	line = now
	window.name:SetText(name or L["Professions"])
	DrawTabs()
	window.bar:SetShown(now ~= nil)
	window.fill:SetShown(now ~= nil and skill > 0)
	window.skill:SetText(now and skill .. " / " .. most or "")
	local width = WIDTH - 2 * PAD - ABOUT - 14
	if now then window.fill:SetWidth(math.max(1, (WIDTH - 2 * PAD - 80) * math.min(1, skill / math.max(1, most)))) end
	window.chips.make.Set(L["Have materials"], ask.make)
	window.chips.points.Set(L["Skill points"], ask.points)
	window.chips.profit.Set(L["Profit"], ask.profit)
	window.chips.slot.Set(ask.slot or L["All slots"], ask.slot ~= nil)
	window.chips.missing.Set(L["Missing"], ask.missing)
	for _, key in ipairs({ "make", "points", "profit" }) do window.chips[key]:SetShown(not ask.missing) end
	window.chips.slot:SetShown(not ask.missing and #M.CraftSlots() > 1)
	window.rarity.Set(L["Colors by quality"], M.DB().craftRarity)
	window.writs:SetShown(M.WritsReady() or false)
	window.share:SetShown(now ~= nil and C_TradeSkillUI.CanTradeSkillListLink() and true or false)
	local whole = window.Lay(WIDTH, TOP + BODY + FOOT)
	room = whole - TOP - FOOT
	if ask.missing and now then M.ReadMissing(now, skill) end
	local high = Fill()
	window.pane.Place(PAD, TOP, width, room, high)
	Paint()
	window.none:SetShown(#items == 0 and now ~= nil)
	DrawAbout()
	K.Safe(M.DrawMost)
end

function M.FreshCrafts()
	if not window:IsShown() then return end
	professions = M.Professions()
	M.ReadCrafts()
	M.DrawCrafts()
end

local function Make(all)
	local recipe = Chosen()
	if not recipe or M.CraftHurdle(recipe) then return end
	about.count:ClearFocus()
	if recipe.own.enchant and not target[recipe.id] then K:Print(L["Now click on the item to enchant."]) end
	M.MakeCraft(recipe, all and recipe.count or Count(), target[recipe.id])
	DrawMaking()
end

-- ---- following the game's window ---------------------------------------------------------------------------------------------------------------
function M.FollowCrafts()
	local game = ProfessionsFrame
	if not game then return end
	if not game:IsShown() then flipped, window.closed = false, false end
	local ours = M.DB().crafts ~= "game" and not flipped and not M.ForeignCraft()
	UI.Unseen(game, ours)
	window:SetShown(ours and game:IsShown() and not window.closed or false)
	M.FreshCrafts()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(ProfessionsFrame)
end

-- The game opens an overview when no profession is chosen: we go on to the first one.
local function Opened()
	flipped, window.closed = false, false
	K.Safe(M.FollowCrafts)
	C_Timer.After(0, function() K.Safe(function()
		if not window:IsShown() or M.OpenProfession() or InCombatLockdown() then return end
		for _, own in ipairs(professions) do if own.spell then return C_TradeSkillUI.OpenTradeSkill(own.line) end end
	end) end)
end

-- ---- made once ------------------------------------------------------------------------------------------------------------------------------------
local function CreateAbout()
	about = CreateFrame("Frame", nil, window)
	about:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -TOP + 34)
	about:SetSize(ABOUT, BODY + FOOT + 34 - 12)
	local back = UI.Shape(about, "BACKGROUND", "button")
	back:SetAllPoints(about)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.05) end)
	about.materials, about.worth, about.sources = {}, {}, {}
	about.where = UI.Text(about, "note", "muted")
	about.rest = UI.Text(about, "note", "muted")
	about.rest:Hide()
	about.tile = UI.Tile(about, 44, function()
		local recipe = Chosen()
		if not recipe then return end
		if recipe.own.item then GameTooltip:SetItemByID(recipe.own.item) else GameTooltip:SetSpellByID(recipe.id) end
	end, function()
		local recipe = Chosen()
		if recipe then Link(recipe.id) end
	end)
	about.tile:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -14)
	about.name = UI.Text(about, "title")
	about.name:SetPoint("TOPLEFT", about, "TOPLEFT", 68, -14)
	about.name:SetPoint("RIGHT", about, "RIGHT", -12, 0)
	about.name:SetWordWrap(false)
	about.chance = UI.Text(about, "note")
	about.chance:SetPoint("TOPLEFT", about, "TOPLEFT", 68, -39)
	about.chance:SetPoint("RIGHT", about, "RIGHT", -12, 0)
	about.chance:SetWordWrap(false)
	about.favorite = UI.Chip(about, "", function()
		local recipe = Chosen()
		C_TradeSkillUI.SetRecipeFavorite(recipe.id, not recipe.favorite)
	end)
	about.favorite:SetPoint("TOPLEFT", about, "TOPLEFT", 10, -70)
	about.track = UI.Chip(about, "", function()
		local id = Chosen().id
		C_TradeSkillUI.SetRecipeTracked(id, not C_TradeSkillUI.IsRecipeTracked(id, false), false)
		DrawAbout()
	end)
	about.track:SetPoint("LEFT", about.favorite, "RIGHT", 4, 0)
	for _, key in ipairs({ "words", "tools", "wait", "title" }) do
		about[key] = UI.Text(about, "note")
		about[key]:SetJustifyH("LEFT")
	end
	about.enchant = UI.Chip(about, "", function(chip)
		local recipe = Chosen()
		local list = { { text = L["click on the item"], on = target[recipe.id] == nil } }
		for _, thing in ipairs(M.EnchantTargets(recipe)) do
			if #list < 20 then list[#list + 1] = { text = thing.name, value = thing.guid, on = thing.guid == target[recipe.id] } end
		end
		menu.Choose(chip, list, function(guid)
			target[recipe.id] = guid
			DrawAbout()
		end)
	end)
	for i = 1, 4 do about.worth[i] = { UI.Text(about, "note"), UI.Text(about, "note") } end
	about.empty = UI.Text(about, "body", "muted")
	about.empty:SetPoint("TOPLEFT", about, "TOPLEFT", 14, -16)
	about.note = UI.Text(about, "note")
	about.note:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, 46)
	about.note:SetPoint("RIGHT", about, "RIGHT", -14, 0)
	local function Step(by) return function()
		local recipe = Chosen()
		about.count:SetText(tostring(math.max(1, math.min(math.max(1, recipe.count), Count() + by))))
	end end
	about.less = UI.SmallButton(about, "-", Step(-1))
	about.less:SetPoint("BOTTOMLEFT", about, "BOTTOMLEFT", 14, 12)
	about.count = UI.Field(about, "", nil, function() Make(false) end)
	about.count:SetSize(52, 26)
	about.count:SetMaxLetters(4)
	about.count:SetPoint("LEFT", about.less, "RIGHT", 4, 0)
	about.count:SetText("1")
	about.more = UI.SmallButton(about, "+", Step(1))
	about.more:SetPoint("LEFT", about.count, "RIGHT", 4, 0)
	about.make = UI.SmallButton(about, L["Create"], function() Make(false) end, true)
	about.make:SetPoint("BOTTOMRIGHT", about, "BOTTOMRIGHT", -14, 12)
	about.all = UI.SmallButton(about, L["Create all"], function() Make(true) end)
	about.all:SetPoint("RIGHT", about.make, "LEFT", -6, 0)
	about.parts = { about.tile, about.name, about.chance, about.favorite, about.track, about.words, about.tools, about.wait, about.title, about.enchant, about.note, about.make }
	for _, pair in ipairs(about.worth) do about.parts[#about.parts + 1], about.parts[#about.parts + 2] = pair[1], pair[2] end
	local since = 0
	about:SetScript("OnUpdate", function(_, elapsed)
		since = since + elapsed
		if since < 0.5 then return end
		since = 0
		if M.CraftRun() or about.ran then K.Safe(DrawMaking) end
		about.ran = M.CraftRun() ~= nil
	end)
	window.about = about
end

local function CreateCrafts()
	window = M.Window("crafts", function() return "card" end, function() M.DrawCrafts() end, Close)
	M.crafts = window
	window.tabs, window.abilities, window.chips, window.rows = {}, {}, {}, rows
	window.bar = window:CreateTexture(nil, "ARTWORK")
	window.fill = window:CreateTexture(nil, "ARTWORK", nil, 1)
	for _, part in ipairs({ window.bar, window.fill }) do
		part:SetColorTexture(1, 1, 1, 1)
		part:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -80)
		part:SetSize(WIDTH - 2 * PAD - 80, 3)
	end
	UI.OnStyle(function()
		UI.Paint(window.bar, "ink", 0.12)
		UI.Paint(window.fill, "ink", 0.85)
	end)
	window.skill = UI.Text(window, "note", "muted")
	window.skill:SetPoint("RIGHT", window, "TOPRIGHT", -PAD, -81)
	window.pane = M.Pane(window, function() Paint() end)
	window.search = UI.Field(window, L["Search"], function(text)
		ask.words = text ~= "" and K.Lower(text) or nil
		window.pane.To(0)
		M.DrawCrafts()
	end)
	window.search:SetSize(160, 26)
	window.search:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -TOP + 34)
	local before = window.search
	local function Filter(key, click)
		local chip = UI.Chip(window, "", click or function()
			ask[key] = not ask[key] or nil
			window.pane.To(0)
			M.DrawCrafts()
		end)
		chip:SetPoint("LEFT", before, "RIGHT", 4, 0)
		window.chips[key], before = chip, chip
	end
	Filter("missing")
	Filter("make")
	Filter("points")
	Filter("profit")
	Filter("slot", function(chip)
		local list = { { text = L["All slots"], on = ask.slot == nil } }
		for _, slot in ipairs(M.CraftSlots()) do list[#list + 1] = { text = slot, value = slot, on = slot == ask.slot } end
		menu.Choose(chip, list, function(slot)
			ask.slot = slot
			window.pane.To(0)
			M.DrawCrafts()
		end)
	end)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 6, -TOP - 10)
	window.none:SetText(L["No recipe fits."])
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowCrafts()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.share = UI.SmallButton(window, L["Show in the chat"], function()
		local link = C_TradeSkillUI.GetTradeSkillListLink()
		if link and not ChatFrameUtil.InsertLink(link) then ChatFrameUtil.OpenChat(link) end
	end)
	window.share:SetPoint("LEFT", window.game, "RIGHT", 6, 0)
	window.rarity = UI.Chip(window, "", function()
		local db = M.DB()
		db.craftRarity = not db.craftRarity
		M.DrawCrafts()
	end)
	window.rarity:SetPoint("LEFT", window.share, "RIGHT", 6, 0)
	window.writs = UI.SmallButton(window, L["Writs"], function() M.OpenWrits() end) -- (Writs.lua)
	window.writs:SetPoint("LEFT", window.rarity, "RIGHT", 6, 0)
	window.writs:Hide()
	CreateAbout()
	M.CreateMost(window)
	menu = M.Picker(window)
	window.menuChips = menu.chips
	CreateCaster()
	window:HookScript("OnHide", function()
		menu:Hide()
		GameTooltip:Hide()
		LetGo()
	end)
end

-- ---- somebody's profession, clicked in the chat -----------------------------------------------------------------------------------------------------
-- The game asks the server for it and opens its window once the answer is there, but only when the click was wholly its own (see
-- KaelUI_Chat/Links.lua). Where nothing came of it, it is said what was missing, and noted who had a hand in the click.
local WINDOW, GIVE_UP, NOTES = 1.5, 4, 12
local HANDS = { -- what the game's click goes through
	{ "_G", "SetItemRef" }, { "_G", "ItemRefTooltip" }, { "_G", "EventRegistry" }, { "_G", "LinkUtil" }, { "_G", "C_TooltipInfo" }, { "_G", "ShowUIPanel" },
	{ "ItemRefTooltip", "infoList" }, { "ItemRefTooltip", "processingInfo" }, { "ItemRefTooltip", "SetHyperlink" }, { "ItemRefTooltip", "ItemRefSetHyperlink" },
	{ "ItemRefTooltip", "ProcessInfo" }, { "LinkUtil", "ProcessLink" }, { "EventRegistry", "TriggerEvent" }, { "ChatFrame1", "OnHyperlinkClick" },
}
local function Hands()
	local list = {}
	for _, own in ipairs(HANDS) do
		local where = own[1] == "_G" and _G or _G[own[1]]
		if type(where) == "table" then
			local clean, who = issecurevariable(where, own[2])
			if not clean then list[#list + 1] = own[1] .. "." .. own[2] .. "=" .. tostring(who) end
		end
	end
	return table.concat(list, " ")
end

local function Clicked(link)
	if type(link) ~= "string" or issecretvalue(link) or not link:find("^trade:") or IsModifiedClick() then return end
	local own = { hands = Hands() }
	M.craftLink = own
	local function Shown() return ProfessionsFrame ~= nil and ProfessionsFrame:IsShown() end
	local function Current() return M.craftLink == own end
	C_Timer.After(WINDOW, function() K.Safe(function()
		if Current() and own.came and not Shown() and not InCombatLockdown() then ShowProfessionsFrame() end -- (the answer came, only the window did not)
	end) end)
	C_Timer.After(GIVE_UP, function() K.Safe(function()
		if not Current() then return end
		M.craftLink = nil
		local notes = K:GetShared("CraftLinks")
		table.insert(notes, ("%s came %s shown %s: %s"):format(link:match("^trade:[^:]*:(.*)") or "?", own.came and "yes" or "no", Shown() and "yes" or "no", own.hands))
		while #notes > NOTES do table.remove(notes, 1) end
		if Shown() then return M.FollowCrafts() end
		local said = own.came and L["The profession's recipes came, but the game's window did not open."] or L["The game sent no recipes for this link. Its owner may be offline."]
		K:Print(said)
		UIErrorsFrame:AddMessage(said, 1, 0.8, 0.2, 1)
	end) end)
end

function M.StartCrafts()
	hooksecurefunc("SetItemRef", function(link) K.Safe(Clicked, link) end)
	CreateCrafts()
	M.StartPrices()
	local known = false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not ProfessionsFrame then return end
		known = true
		ProfessionsFrame:HookScript("OnShow", function() K.Safe(Opened) end)
		ProfessionsFrame:HookScript("OnHide", function() K.Safe(M.FollowCrafts) end)
		if ProfessionsFrame:IsShown() then K.Safe(Opened) end
	end
	Know()
	local waiting = false
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_DETAILS_UPDATE",
		"TRADE_SKILL_FAVORITES_CHANGED", "TRACKED_RECIPE_UPDATE", "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_ENABLED" }) do
		watch:RegisterEvent(event)
	end
	for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED" }) do watch:RegisterUnitEvent(event, "player") end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "TRADE_SKILL_SHOW" and M.craftLink then M.craftLink.came = true end
		if event == "PLAYER_REGEN_ENABLED" and window.closed then
			window.closed = false
			return K.Safe(Close)
		end
		if event == "UNIT_SPELLCAST_START" then return K.Safe(M.CraftCast) end
		if event == "UNIT_SPELLCAST_INTERRUPTED" then return M.StopCraft() end
		if event == "UNIT_SPELLCAST_SUCCEEDED" then
			local at, all = M.CraftRun()
			if at and at == all then M.StopCraft() end
			return
		end
		if event == "NEW_RECIPE_LEARNED" then M.ForgetMissing() end
		if waiting or not ProfessionsFrame or not ProfessionsFrame:IsShown() then return end
		waiting = true
		C_Timer.After(0.15, function()
			waiting = false
			K.Safe(M.FollowCrafts)
		end)
	end)
end
