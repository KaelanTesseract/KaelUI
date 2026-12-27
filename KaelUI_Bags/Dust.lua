-- Disenchanting. A symbol in the bags' window: one click casts the spell and the next one on a thing takes it, or it opens a list of
-- all that can be disenchanted, where things are ticked off and one button takes the rest, one after the other. The game wants a
-- click (or key) of the player's for every single one, so the button takes one thing each time.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local SPELL = 13262
local WIDE, ROW, PAD, SEEN = 320, 32, 14, 12
local card, one, nextOne -- one: the secure button over the symbol; nextOne: the one over the card's button
local rows, list = {}, {}
local known, refused, finished = {}, {}, {} -- item's GUID -> true: there when the list opened; can't be done; done in this round
local current, casting, looting, done, ended -- the thing being worked on; how many are done, and when the last one was
local dust = { rows = rows }
B.dust = dust

function dust.Can() return C_SpellBook.ContainsAnyDisenchantSpell() end
local function Kept() return K:GetShared("Disenchant") end -- item's GUID -> whether it is ticked, if chosen by hand

-- ---- what can be disenchanted -----------------------------------------------------------------------------------------------
local WEAPON, ARMOR = Enum.ItemClass.Weapon, Enum.ItemClass.Armor
local NEVER = { INVTYPE_BODY = true, INVTYPE_TABARD = true }

local function Forbidden(bag, slot) -- (what the game's tooltip says about it)
	local tip = C_TooltipInfo.GetBagItem(bag, slot)
	for _, line in ipairs(tip and tip.lines or {}) do
		if line.leftText == ITEM_DISENCHANT_NOT_DISENCHANTABLE then return true end
	end
	return false
end

-- Things in a set, epic ones and what came in after the list was opened are not ticked by themselves.
function dust.Read()
	local found = {}
	for _, bag in ipairs(B.Bags()) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and (info.quality or 0) >= 2 and info.quality <= 4 then
				local _, _, _, place, _, class = C_Item.GetItemInfoInstant(info.itemID)
				if (class == WEAPON or class == ARMOR) and not NEVER[place] and not Forbidden(bag, slot) then
					local guid = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, slot))
					local set = C_Container.GetContainerItemEquipmentSetInfo(bag, slot) or false
					if guid and not refused[guid] and not finished[guid] then
						local ticked = Kept()[guid]
						if ticked == nil then ticked = not set and info.quality < 4 and known[guid] == true end
						found[#found + 1] = { guid = guid, bag = bag, slot = slot, info = info, set = set, ticked = ticked, new = not known[guid] }
					end
				end
			end
		end
	end
	table.sort(found, function(a, b)
		if a.info.quality ~= b.info.quality then return a.info.quality < b.info.quality end
		if a.info.itemName ~= b.info.itemName then return (a.info.itemName or "") < (b.info.itemName or "") end
		return a.guid < b.guid
	end)
	return found
end

local function Next()
	for _, item in ipairs(list) do if item.ticked and not item.info.isLocked then return item end end
end

local function Room()
	for bag = 0, NUM_BAG_SLOTS do
		local free, family = C_Container.GetContainerNumFreeSlots(bag)
		if free > 0 and (family or 0) == 0 then return true end
	end
	return false
end

-- ---- secure buttons lying over ours ---------------------------------------------------------------------------------------------
-- (Never fixed to our frames: those would be locked in a fight as well.)
local function Cover(button)
	local under = button.under
	local x, y, w, h = under:GetLeft(), under:GetBottom(), under:GetWidth(), under:GetHeight()
	if not x or button.x == x and button.y == y and button.w == w and button.h == h then return end
	button.x, button.y, button.w, button.h = x, y, w, h
	button:ClearAllPoints()
	button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
	button:SetSize(w, h)
end
local function Secure(name, under)
	local button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	button.under = under
	button:Hide()
	button:SetFrameStrata("FULLSCREEN")
	button:RegisterForClicks("AnyUp")
	button:SetAttribute("useOnKeyDown", false)
	button:SetAttribute("spell", SPELL)
	button:SetScript("OnEnter", function() under:GetScript("OnEnter")(under) end)
	button:SetScript("OnLeave", function() under:GetScript("OnLeave")(under) end)
	button:RegisterEvent("PLAYER_REGEN_DISABLED") -- (this comes just before the fight locks it)
	return button
end

-- ---- the list ------------------------------------------------------------------------------------------------------------------
local function PaintRow(row)
	local item = row.item
	UI.Paint(row.back, "ink", row.hover and 0.12 or item == card.now and 0.08 or 0)
	row.tick:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\" .. (item.ticked and "quest_done" or "quest_open"))
	UI.Paint(row.tick, item.ticked and "rep" or "muted")
	row.icon:SetDesaturated(not item.ticked)
	row.icon:SetAlpha(item.ticked and 1 or 0.5)
	row.name:SetAlpha(item.ticked and 1 or 0.5)
end
local function Row()
	local row = CreateFrame("Button", nil, card.sheet)
	row:SetSize(WIDE, ROW)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.tick = row:CreateTexture(nil, "ARTWORK")
	row.tick:SetSize(16, 16)
	row.tick:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(24, 24)
	row.icon:SetPoint("LEFT", row, "LEFT", 30, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name, row.why = UI.Text(row, "body"), UI.Text(row, "note", "muted")
	row.why:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name:SetPoint("LEFT", row, "LEFT", 62, 0)
	row.name:SetPoint("RIGHT", row.why, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:SetScript("OnEnter", function()
		row.hover = true
		PaintRow(row)
		GameTooltip:SetOwner(row, "ANCHOR_LEFT")
		GameTooltip:SetBagItem(row.item.bag, row.item.slot)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		row.hover = false
		PaintRow(row)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function()
		Kept()[row.item.guid] = not row.item.ticked
		K.Safe(dust.Draw)
	end)
	return row
end

function dust.Draw()
	if not card or not card:IsShown() then return end
	list = dust.Read()
	local ticked = 0
	for _, item in ipairs(list) do if item.ticked then ticked = ticked + 1 end end
	card.now = Next()
	for i, item in ipairs(list) do
		local row = rows[i] or Row()
		rows[i] = row
		row.item = item
		row.icon:SetTexture(item.info.iconFileID)
		row.name:SetText(item.info.itemName)
		local r, g, b = C_Item.GetItemQualityColor(item.info.quality) -- (a fourth value is a text)
		row.name:SetTextColor(r, g, b)
		row.why:SetText(item.set and L["In a set"] or item.new and L["New"] or item.info.quality == 4 and L["Epic"] or "")
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", card.sheet, "TOPLEFT", 0, -(i - 1) * ROW)
		row:Show()
		PaintRow(row)
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	card.none:SetShown(#list == 0)
	card.count:SetFormattedText(L["%d of %d chosen"], ticked, #list)
	card.all.label:SetText(ticked > 0 and L["Untick all"] or L["Tick all"])
	card.all:SetShown(#list > 0)
	card.go.label:SetText(casting and L["Disenchanting ..."] or card.now and L["Disenchant: %s"]:format(card.now.info.itemName or "")
		or done > 0 and L["Finished: %d disenchanted"]:format(done) or L["Nothing chosen"])
	card.go.SetUsable(card.now ~= nil and not casting)
	local seen = math.max(2, math.min(#list, SEEN)) * ROW
	card.sheet:SetSize(WIDE, math.max(1, #list) * ROW)
	card.scroll:SetHeight(seen)
	card.scroll.seen, card.scroll.all = seen, math.max(seen, #list * ROW)
	card.scroll.To(card.scroll:GetVerticalScroll())
	card:SetHeight(PAD + 52 + seen + 10 + 34 + 8 + card.note:GetStringHeight() + PAD)
end

-- Right before the click counts: what is taken is looked up anew, for the bags may have changed since the list was drawn.
local function Ready(button)
	button:SetAttribute("type1", nil)
	button:SetAttribute("target-bag", nil)
	button:SetAttribute("target-slot", nil)
	if casting or GetTime() - ended < 0.5 then return end -- (what the last one gave is on its way)
	if looting then return UIErrorsFrame:AddMessage(L["Take the loot first."], Style.Color("bad")) end
	if not Room() then return UIErrorsFrame:AddMessage(ERR_INV_FULL, Style.Color("bad")) end
	list = dust.Read()
	current = Next()
	if not current then return end
	button:SetAttribute("target-bag", current.bag)
	button:SetAttribute("target-slot", current.slot)
	button:SetAttribute("type1", "spell")
end

local REFUSALS = { [ERR_CANT_BE_DISENCHANTED] = true, [SPELL_FAILED_CANT_BE_DISENCHANTED] = true, [SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL] = true }
local function Happened(_, event, _, text, spell)
	if event:find("^UNIT_SPELLCAST") and (issecretvalue(spell) or spell ~= SPELL) then return end
	if event == "PLAYER_REGEN_DISABLED" then return card:Hide() end
	if event == "UNIT_SPELLCAST_START" then casting = current ~= nil
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if current and casting then
			finished[current.guid], Kept()[current.guid] = true, nil
			done, current, casting, ended = done + 1, nil, false, GetTime()
		end
	elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then casting = false
	elseif event == "UI_ERROR_MESSAGE" then
		if not (current and not casting and text and not issecretvalue(text) and REFUSALS[text]) then return end
		refused[current.guid], current = true, nil
	elseif event == "LOOT_OPENED" then looting = true
	elseif event == "LOOT_CLOSED" then looting = false end
	K.Safe(dust.Draw)
end

local function Create()
	card = UI.Panel(UIParent, WIDE + 2 * PAD, 300, "DIALOG", "menu")
	card:Hide()
	dust.card = card
	card:SetClampedToScreen(true)
	card.title, card.count = UI.Text(card, "title"), UI.Text(card, "note", "muted")
	card.title:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD)
	card.title:SetText(L["Disenchant"])
	card.count:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD - 26)
	card.close = B.Symbol(card, "close", 14, function() card:Hide() end, function() return L["Close"] end)
	card.close:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD + 6, -PAD + 4)
	card.all = UI.Button(card, "", function()
		local any = false
		for _, item in ipairs(list) do any = any or item.ticked end
		for _, item in ipairs(list) do Kept()[item.guid] = not any and not item.set end -- (things of a set only one by one)
		dust.Draw()
	end)
	card.all:SetSize(112, 22)
	card.all:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -PAD - 24)
	card.scroll = UI.Scroller(card)
	card.scroll:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD - 52)
	card.scroll:SetWidth(WIDE)
	card.sheet = CreateFrame("Frame", nil, card.scroll)
	card.scroll:SetScrollChild(card.sheet)
	card.none = UI.Text(card, "body", "muted")
	card.none:SetPoint("TOP", card.scroll, "TOP", 0, -20)
	card.none:SetText(L["Nothing in your bags can be disenchanted."])
	card.note = UI.Text(card, "note", "muted")
	card.note:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", PAD, PAD)
	card.note:SetWidth(WIDE)
	card.note:SetJustifyH("LEFT")
	card.note:SetText(L["Each click or press of the space bar takes one thing: the game asks for one every time."])
	card.go = UI.Button(card, "", function() end, true)
	card.go:SetSize(WIDE, 34)
	card.go:SetPoint("BOTTOMLEFT", card.note, "TOPLEFT", 0, 8)

	nextOne = Secure("KaelUI_DisenchantNext", card.go)
	dust.next = nextOne
	nextOne:SetScript("OnEvent", nextOne.Hide)
	nextOne:SetScript("PreClick", function(self) if not InCombatLockdown() then K.Safe(Ready, self) end end)
	nextOne:SetScript("OnUpdate", function() if not InCombatLockdown() then Cover(nextOne) end end)

	card:SetScript("OnShow", function()
		for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "UI_ERROR_MESSAGE", "LOOT_OPENED", "LOOT_CLOSED" }) do card:RegisterEvent(event) end
		for _, event in ipairs({ "START", "STOP", "SUCCEEDED", "INTERRUPTED" }) do card:RegisterUnitEvent("UNIT_SPELLCAST_" .. event, "player") end
	end)
	card:SetScript("OnHide", function()
		card:UnregisterAllEvents()
		if InCombatLockdown() then return end -- (the fight's start has closed it already)
		ClearOverrideBindings(card)
		nextOne:Hide()
	end)
	card:SetScript("OnEvent", Happened)
	-- Escape closes it, every other key goes on to the game. (It is never open in a fight, where this would be refused.)
	card:EnableKeyboard(true)
	card:SetPropagateKeyboardInput(true)
	card:SetScript("OnKeyDown", function(_, key)
		if InCombatLockdown() then return end
		card:SetPropagateKeyboardInput(key ~= "ESCAPE")
		if key == "ESCAPE" then card:Hide() end
	end)
end

function dust.Toggle()
	if card and card:IsShown() then return card:Hide() end
	if InCombatLockdown() then return UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, Style.Color("bad")) end
	if not card then Create() end
	wipe(known)
	wipe(refused)
	wipe(finished)
	current, casting, looting, done, ended = nil, false, false, 0, 0
	for _, item in ipairs(dust.Read()) do known[item.guid] = true end
	card:SetScale(B.window:GetScale())
	card:ClearAllPoints()
	card:SetPoint("BOTTOMRIGHT", B.window, "BOTTOMLEFT", -10, 0)
	card:SetPropagateKeyboardInput(true)
	card:Show()
	dust.Draw()
	nextOne:SetScale(card:GetScale())
	Cover(nextOne)
	nextOne:Show()
	SetOverrideBindingClick(card, true, "SPACE", "KaelUI_DisenchantNext", "LeftButton")
end
function dust.Hide() if card then card:Hide() end end

-- ---- the symbol ---------------------------------------------------------------------------------------------------------------
local function Listing() return K:GetDB("Bags").dust == "list" end -- (what the left button does; the right one does the other)

function dust.Create(window)
	local symbol = B.Symbol(window, "bag_dust", 16, function()
		UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, Style.Color("bad")) -- (else the secure button lies over it)
	end, function()
		local single, all = L["pick one thing"], L["list of all"]
		if Listing() then single, all = all, single end
		return L["Disenchant"], L["Click: %s. Right-click: %s."]:format(single, all)
	end)
	dust.symbol = symbol
	symbol:HookScript("OnEnter", function()
		if InCombatLockdown() or one and one:IsShown() then return end
		if not one then
			one = Secure("KaelUI_DisenchantOne", symbol)
			dust.one = one
			local function LetGo()
				if InCombatLockdown() or not one:IsShown() then return end
				one:Hide()
				symbol:GetScript("OnLeave")(symbol)
			end
			one:SetScript("OnLeave", LetGo)
			one:SetScript("OnEvent", LetGo)
			one:SetScript("OnUpdate", function() if not one:IsMouseOver() or not symbol:IsVisible() then LetGo() end end)
			one:HookScript("OnClick", function(_, button) if (button == "RightButton") ~= Listing() then K.Safe(dust.Toggle) end end)
		end
		one:SetAttribute("type1", not Listing() and "spell" or nil)
		one:SetAttribute("type2", Listing() and "spell" or nil)
		one:SetScale(window:GetScale())
		Cover(one)
		one:Show()
	end)
	return symbol
end

-- Shown for whoever can disenchant; the search field takes the room it leaves.
function dust.DrawSymbol()
	local shown = K:GetDB("Bags").dust ~= "off" and dust.Can()
	dust.symbol:SetShown(shown)
	B.window.search:SetPoint("RIGHT", shown and dust.symbol or B.window.people, "LEFT", -6, 0)
	if not shown then dust.Hide() end
end
