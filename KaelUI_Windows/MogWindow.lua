-- The transmog window: the outfits on the left, the figure with its slots in the middle, what can be put on at the right.
-- The game's window opens as ever but unseen, and ours follows it. Nothing is paid before "Save" is clicked.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, TOP, ROOM, FOOT = M.PAD, 52, 560, 48
local LEFT, FIGURE, GAP, SLOT, LINE = 184, 330, 20, 38, 38
local MIDDLE = PAD + LEFT + GAP
local RIGHT = MIDDLE + FIGURE + GAP
local ACROSS, DOWN, TILE, TALL, STEP = 5, 3, 92, 132, 6
local WIDE = ACROSS * (TILE + STEP) - STEP
local SETS, SETTALL = 4, 201 -- (two rows of whole figures)
local SETWIDE = (WIDE - (SETS - 1) * STEP) / SETS
local WIDTH = RIGHT + WIDE + PAD
local TABS = { { "items", "Pieces" }, { "sets", "Sets" }, { "kept", "My looks" }, { "times", "Situations" } }

local window
local flipped = false
local tab, search, page, leaf = "items", "", 1, 1 -- (page of the looks, leaf of the sets)
local slots, chosen = {}, nil -- chosen: the key of the slot looked at
local jump = true -- go to the page of what is worn
local edit -- the outfit being named: { id, name, icon } or { fresh = true }
local sure, note -- what a second click is for; what is said about it
local outfits, buttons, looks, figures, icons, heads, choices = {}, {}, {}, {}, {}, {}, {}

local function Slot()
	for _, own in ipairs(slots) do if own.key == chosen then return own end end
end

local function Again() M.DrawMog() end
local function Ask(key, words) -- true at the second click
	if sure == key then
		sure, note = nil, nil
		return true
	end
	sure, note = key, words
	Again()
end
local function Calm() sure, note = nil, nil end
local function NoSearch() -- (the game keeps its own until told)
	if search ~= "" then C_TransmogCollection.ClearSearch(Enum.TransmogSearchType.Items) end
	search = ""
	window.search:SetText("")
end

local function SlotName(own)
	if own.light then return WEAPON_ENCHANTMENT end
	if own.name == "SHOULDERSLOT" and C_TransmogOutfitInfo.GetSecondarySlotState(own.slot, Enum.TransmogOutfitSlotOption.None) then return own.second and LEFTSHOULDERSLOT or RIGHTSHOULDERSLOT end
	return _G[own.name] or own.name
end

-- ---- outfits ------------------------------------------------------------------------------------------------------------------
local function Pick(id)
	local api = C_TransmogOutfitInfo
	if api.InTransmogEvent() then return api.SetOutfitToOutfit(id) end
	if id == api.GetCurrentlyViewedOutfitID() then return end
	if (api.HasPendingOutfitTransmogs() or api.HasPendingOutfitSituations()) and not Ask("outfit" .. id, L["Your changes get lost. Click again if that is all right."]) then return end
	Calm()
	jump, edit = true, nil
	api.ChangeViewedOutfit(id)
	Again()
end

local function Outfit(i)
	local row = outfits[i]
	if row then return row end
	row = CreateFrame("Button", nil, window.list.sheet)
	outfits[i] = row
	row:SetSize(LEFT, LINE - 4)
	row:SetPoint("TOPLEFT", window.list.sheet, "TOPLEFT", 0, -(i - 1) * LINE)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:RegisterForDrag("LeftButton")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", row, "LEFT", 5, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.mark = row:CreateTexture(nil, "ARTWORK")
	row.mark:SetColorTexture(1, 1, 1, 1)
	row.mark:SetSize(6, 6)
	row.mark:SetPoint("RIGHT", row, "RIGHT", -9, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 39, 0)
	row.name:SetPoint("RIGHT", row, "RIGHT", -20, 0)
	row.name:SetWordWrap(false)
	function row.Draw() UI.Paint(row.back, "ink", row.on and 0.12 or row.hover and 0.08 or 0.03) end
	row:SetScript("OnEnter", function()
		row.hover = true
		row.Draw()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:AddLine(row.own.name, Style.Color("ink"))
		if row.worn then GameTooltip:AddLine(L["You are wearing this one."], Style.Color("rep")) end
		GameTooltip:AddLine(L["Right click: name and picture"], Style.Color("muted"))
		GameTooltip:AddLine(L["Drag: onto an action bar"], Style.Color("muted"))
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		row.hover = false
		row.Draw()
		GameTooltip:Hide()
	end)
	row:SetScript("OnDragStart", function() C_TransmogOutfitInfo.PickupOutfit(row.own.outfitID) end)
	row:SetScript("OnClick", function(_, button)
		if button == "LeftButton" then return Pick(row.own.outfitID) end
		if C_TransmogOutfitInfo.InTransmogEvent() then return end
		Calm()
		edit = { id = row.own.outfitID, name = row.own.name, icon = row.own.icon }
		window.field:SetText(row.own.name)
		Again()
	end)
	return row
end

local function CanBuy()
	local api, kind = C_TransmogOutfitInfo, Enum.TransmogOutfitEntrySource.PlayerPurchased
	return api.GetNumberOfOutfitsUnlockedForSource(kind) < api.GetMaxNumberOfTotalOutfitsForSource(kind)
end

local function Finish() -- (naming one, or buying a new one)
	if not edit then return end
	local name = strtrim(window.field:GetText())
	if name == "" or not C_TransmogOutfitInfo.IsValidTransmogOutfitName(name) then
		note = L["This name isn't allowed."]
		return Again()
	end
	if edit.fresh then
		if (C_TransmogOutfitInfo.GetNextOutfitCost() or 0) > GetMoney() then
			note = L["You don't have enough gold for this."]
			return Again()
		end
		C_TransmogOutfitInfo.AddNewOutfit(name, edit.icon)
	else
		C_TransmogOutfitInfo.CommitOutfitInfo(edit.id, name, edit.icon)
	end
	edit = nil
	Calm()
	Again()
end

local function Pictures() -- to choose from for an outfit: those of its pieces
	local list, known = {}, {}
	local function Add(icon)
		if icon and not known[icon] then list[#list + 1], known[icon] = icon, true end
	end
	Add(edit.first)
	for _, own in ipairs(slots) do
		local info = not own.light and M.MogInfo(own)
		Add(info and info.texture)
	end
	return list
end

local function DrawEdit(room)
	for _, part in ipairs({ window.field, window.done, window.drop }) do part:SetShown(edit ~= nil) end
	window.buy:SetShown(not edit)
	window.plain:SetShown(not edit)
	local n = 0
	if edit then
		edit.first = edit.first or edit.icon
		local list = Pictures()
		edit.icon = edit.icon or list[1] or 134400
		for i, icon in ipairs(list) do
			n = i
			local tile = icons[i] or UI.Tile(window, 26, function() GameTooltip:AddLine(L["Use this picture"], Style.Color("ink")) end, function(tile)
				edit.icon = tile.own
				Again()
			end)
			icons[i] = tile
			tile.own = icon
			tile.Set(icon)
			tile.icon:SetAlpha(icon == edit.icon and 1 or 0.4)
			tile:ClearAllPoints()
			tile:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + (i - 1) % 6 * 31, -TOP - room + 118 - math.floor((i - 1) / 6) * 31)
			tile:Show()
		end
		local cost = edit.fresh and C_TransmogOutfitInfo.GetNextOutfitCost()
		window.done.Word(cost and L["Buy for %s"]:format(UI.Coins(cost)) or L["Keep name"])
	end
	for i = n + 1, #icons do icons[i]:Hide() end
	return edit and room - 164 or room - 76
end

local function DrawOutfits(room)
	local api = C_TransmogOutfitInfo
	local list = api.GetOutfitsInfo() or {}
	local viewed, active = api.GetCurrentlyViewedOutfitID(), api.GetActiveOutfitID()
	local plain = api.IsEquippedGearOutfitDisplayed()
	local high = DrawEdit(room)
	for i, own in ipairs(list) do
		local row = Outfit(i)
		row.own, row.on, row.worn = own, own.outfitID == viewed, own.outfitID == active and not plain
		row.icon:SetTexture(own.icon)
		row.name:SetText(own.name)
		row.name:SetTextColor(Style.Color(row.on and "ink" or "soft"))
		row.mark:SetShown(row.worn)
		row.mark:SetVertexColor(Style.Color("rep"))
		row.Draw()
		row:Show()
	end
	for i = #list + 1, #outfits do outfits[i]:Hide() end
	window.list.Place(PAD, TOP, LEFT, high, #list * LINE)
	window.buy.SetUsable(CanBuy() and not api.InTransmogEvent())
	window.plain.Set(L["Show my real gear"], plain)
end

-- ---- the figure ---------------------------------------------------------------------------------------------------------------
local function Edge(own, info)
	local kinds = Enum.TransmogOutfitDisplayType
	if info.hasPending then return "xp", 0.9 end
	if info.displayType == kinds.Assigned or info.displayType == kinds.Hidden then return "mana", 0.7 end
	return "ink", 0.12
end

local function SlotTip(button)
	local own = button.own
	local info = M.MogInfo(own)
	if not info then return end
	local kinds = Enum.TransmogOutfitDisplayType
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip:AddLine(SlotName(own), Style.Color("ink"))
	local words
	if info.displayType == kinds.Hidden then words = L["Hidden"]
	elseif info.displayType == kinds.Equipped then words = L["Shows your real gear"]
	elseif info.displayType == kinds.Unassigned then words = L["Stays as it is"]
	elseif own.light then words = (C_TransmogCollection.GetIllusionStrings(info.transmogID))
	else
		local item = C_TransmogCollection.GetSourceItemID(info.transmogID)
		words = item and C_Item.GetItemNameByID(item)
	end
	if words then GameTooltip:AddLine(words, Style.Color("soft")) end
	local r, g, b = Style.Color("bad")
	if info.error ~= Enum.TransmogOutfitSlotError.Ok and info.errorText ~= "" then GameTooltip:AddLine(info.errorText, r, g, b, true) end
	if info.warning ~= Enum.TransmogOutfitSlotWarning.Ok and info.warningText ~= "" then GameTooltip:AddLine(info.warningText, r, g, b, true) end
	if info.hasPending then GameTooltip:AddLine(L["Right click: as it was"], Style.Color("muted")) end
	GameTooltip:Show()
end

local function SlotButton(i)
	local button = buttons[i]
	if button then return button end
	button = CreateFrame("Button", nil, window)
	buttons[i] = button
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button.edge = UI.Shape(button, "BACKGROUND", "button")
	button.edge:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
	button.edge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
	button.back = button:CreateTexture(nil, "BORDER")
	button.back:SetColorTexture(1, 1, 1, 1)
	button.back:SetAllPoints(button)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints(button)
	button.bar = button:CreateTexture(nil, "OVERLAY")
	button.bar:SetColorTexture(1, 1, 1, 1)
	button.bar:SetHeight(3)
	button.bar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
	button.bar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
	button:SetScript("OnEnter", function() SlotTip(button) end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:SetScript("OnClick", function(_, mouse)
		Calm()
		if mouse == "RightButton" then M.RevertMog(button.own) end
		if chosen ~= button.own.key then NoSearch() end
		chosen, tab, jump = button.own.key, "items", true
		Again()
	end)
	return button
end

local function DrawFigure(room)
	slots = M.MogSlots()
	local own = Slot()
	local info = own and M.MogInfo(own)
	if not info or not info.canTransmogrify then
		chosen = nil
		for _, side in ipairs({ "left", "bottom", "right" }) do
			for _, one in ipairs(slots) do
				local state = not chosen and one.place == side and not one.light and M.MogInfo(one)
				if state and state.canTransmogrify then chosen, jump = one.key, true end
			end
		end
	end
	local counts, bottom, at = { left = 0, right = 0, bottom = 0 }, 0, {}
	for _, one in ipairs(slots) do if one.place == "bottom" and not one.light then bottom = bottom + 1 end end
	for i, one in ipairs(slots) do
		local button, state = SlotButton(i), M.MogInfo(one)
		button.own = one
		button:ClearAllPoints()
		button:SetShown(state ~= nil)
		if one.light and at[one.slot] then
			button:SetSize(22, 22)
			button:SetPoint("BOTTOM", at[one.slot], "TOP", 0, 7)
		else
			local n = counts[one.place]
			counts[one.place], at[one.slot] = n + 1, button
			button:SetSize(SLOT, SLOT)
			if one.place == "bottom" then
				button:SetPoint("TOPLEFT", window, "TOPLEFT", MIDDLE + FIGURE / 2 - (bottom * (SLOT + 10) - 10) / 2 + n * (SLOT + 10), -TOP - room + SLOT + 4)
			else
				button:SetPoint("TOPLEFT", window, "TOPLEFT", MIDDLE + (one.place == "right" and FIGURE - SLOT - 2 or 2), -TOP - 8 - n * (SLOT + 9))
			end
		end
		if state then
			button:SetEnabled(state.canTransmogrify)
			if state.texture then
				button.icon:SetTexture(state.texture)
				button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			elseif one.light then
				button.icon:SetAtlas("transmog-appearance-unassigned-enchant")
			else
				button.icon:SetAtlas(C_TransmogOutfitInfo.GetUnassignedAtlasForSlot(one.slot) or "")
			end
			button.icon:SetDesaturated(not state.canTransmogrify)
			button.icon:SetAlpha(not state.canTransmogrify and 0.25 or state.displayType == Enum.TransmogOutfitDisplayType.Hidden and 0.35 or 1)
			UI.Paint(button.edge, Edge(one, state))
			UI.Paint(button.back, "menu", 1)
			UI.Paint(button.bar, state.warning ~= Enum.TransmogOutfitSlotWarning.Ok and "warn" or "ink", one.key == chosen and 0.95 or state.warning ~= Enum.TransmogOutfitSlotWarning.Ok and 0.8 or 0)
		end
	end
	for i = #slots + 1, #buttons do buttons[i]:Hide() end
	window.figure:SetPoint("TOPLEFT", window, "TOPLEFT", MIDDLE + SLOT + 6, -TOP)
	window.figure:SetSize(FIGURE - 2 * SLOT - 12, room - SLOT - 44)
	M.DressMog(window.figure, slots, Slot())
end

-- ---- looks --------------------------------------------------------------------------------------------------------------------
local function Card(pool, i, make, width, height, across)
	local card = pool[i]
	if card then return card end
	card = CreateFrame("Button", nil, window)
	pool[i] = card
	card:SetSize(width, height)
	card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	card:SetPoint("TOPLEFT", window, "TOPLEFT", RIGHT + (i - 1) % across * (width + STEP), -TOP - 66 - math.floor((i - 1) / across) * (height + STEP))
	card.back = UI.Shape(card, "BACKGROUND", "button")
	card.back:SetAllPoints(card)
	card.model = make(card)
	card.model:SetPoint("TOPLEFT", card, "TOPLEFT", 3, -3)
	card.model:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -3, 3)
	card.model:EnableMouse(false)
	card.over = CreateFrame("Frame", nil, card) -- (above the model)
	card.over:SetAllPoints(card)
	card.over:SetFrameLevel(card.model:GetFrameLevel() + 2)
	card.name = UI.Text(card.over, "bagBind")
	card.name:SetPoint("BOTTOMLEFT", card.over, "BOTTOMLEFT", 6, 5)
	card.name:SetPoint("BOTTOMRIGHT", card.over, "BOTTOMRIGHT", -6, 5)
	card.name:SetWordWrap(false)
	card.bar = card.over:CreateTexture(nil, "OVERLAY")
	card.bar:SetColorTexture(1, 1, 1, 1)
	card.bar:SetHeight(3)
	card.bar:SetPoint("BOTTOMLEFT", card.over, "BOTTOMLEFT", 2, 1)
	card.bar:SetPoint("BOTTOMRIGHT", card.over, "BOTTOMRIGHT", -2, 1)
	function card.Draw() UI.Paint(card.back, card.on or "ink", card.on and 0.3 or card.hover and 0.14 or 0.05) end
	card:SetScript("OnEnter", function()
		card.hover = true
		card.Draw()
		GameTooltip:SetOwner(card, "ANCHOR_RIGHT")
		card.Tip()
		GameTooltip:Show()
	end)
	card:SetScript("OnLeave", function()
		card.hover = false
		card.Draw()
		GameTooltip:Hide()
	end)
	return card
end

local function LookCard(i)
	local card = Card(looks, i, M.MogModel, TILE, TALL, ACROSS)
	if card.Tip then return card end
	function card.Tip()
		local source, names, quality = M.MogSource(card.own, card.kind, card.look)
		if card.look.isHideVisual then GameTooltip:AddLine(L["Hidden"], Style.Color("ink"))
		else
			for n, name in ipairs(names) do
				if n == 1 and quality and quality > 1 then GameTooltip:AddLine(name, C_Item.GetItemQualityColor(quality)) else GameTooltip:AddLine(name, Style.Color(n == 1 and "ink" or "soft")) end
				if n == 8 then break end
			end
		end
		if not source then GameTooltip:AddLine(L["You can't use this one."], Style.Color("bad")) end
		if not card.own.light and card.look.isValidForEquippedItem == false then GameTooltip:AddLine(L["Doesn't go with what you have on now."], Style.Color("warn")) end
		if C_TransmogCollection.IsNewAppearance(card.look.visualID) then C_TransmogCollection.ClearNewAppearance(card.look.visualID) end
	end
	card:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then return end
		Calm()
		local source = M.MogSource(card.own, card.kind, card.look)
		if source then M.PutMog(card.own, source) end
		Again()
	end)
	return card
end

local function DrawPager(n, most, now)
	local last = math.max(1, math.ceil(n / most))
	now = math.max(1, math.min(last, now))
	window.page:SetText(last > 1 and L["Page %d of %d"]:format(now, last) or "")
	window.back:SetShown(last > 1)
	window.next:SetShown(last > 1)
	window.back.SetUsable(now > 1)
	window.next.SetUsable(now < last)
	return now
end

local function DrawItems()
	local own = Slot()
	local parts = { window.asIs, window.real, window.kind, window.option, window.split }
	for _, part in ipairs(parts) do part:SetShown(own ~= nil) end
	window.search:SetShown(own ~= nil and not own.light)
	if not own then
		DrawPager(0, 1, 1)
		return 0
	end
	local kind, kinds = M.MogKind(own)
	if kind and not own.light and window.asked ~= kind then -- (the game searches in one kind at a time)
		window.asked = kind
		C_TransmogCollection.SetSearchAndFilterCategory(kind)
	end
	local list, worn, pending = M.MogLooks(own, kind), M.MogWorn(own)
	if jump then
		page, jump = 1, false
		for i, look in ipairs(list) do if worn == (own.light and look.sourceID or look.visualID) then page = math.ceil(i / (ACROSS * DOWN)) end end
	end
	page = DrawPager(#list, ACROSS * DOWN, page)
	local first = (page - 1) * ACROSS * DOWN
	for i = 1, ACROSS * DOWN do
		local look = list[first + i]
		if look then
			local card = LookCard(i)
			card.own, card.kind, card.look = own, kind, look
			local is = worn == (own.light and look.sourceID or look.visualID)
			card.on = is and (pending and "xp" or "mana") or nil
			card.name:SetText(look.isHideVisual and L["Hidden"] or C_TransmogCollection.IsNewAppearance(look.visualID) and L["new"] or "")
			card.name:SetTextColor(Style.Color(look.isHideVisual and "soft" or "rep"))
			UI.Paint(card.bar, look.isFavorite and "neutral" or "ink", look.isFavorite and 0.8 or 0)
			card.Draw()
			card:Show()
			local key = table.concat({ own.key, kind, look.visualID, look.sourceID or 0, own.light and (M.MogInfo({ slot = own.slot, type = Enum.TransmogType.Appearance }) or {}).transmogID or 0 }, "/")
			if card.shows ~= key then
				card.shows = key
				card.model.Show1(own, kind, look, (M.MogSource(own, kind, look)))
			end
		end
	end
	-- What else can be said about the slot.
	local info, types = M.MogInfo(own), Enum.TransmogOutfitDisplayType
	local list2, _, option = M.MogOptions(own)
	window.asIs.Set(L["As it is"], info ~= nil and info.displayType == types.Unassigned)
	window.real.Set(L["My real gear"], info ~= nil and info.displayType == types.Equipped)
	window.option:SetShown(#list2 > 1)
	window.option.Set(option and option.name or "", false)
	local name
	for _, one in ipairs(kinds or {}) do if one.id == kind then name = one.name end end
	window.kind:SetShown(not own.light and kinds ~= nil and #kinds > 1)
	window.kind.Set(name or "", false)
	local two = not own.light and C_TransmogOutfitInfo.SlotHasSecondary(own.slot)
	window.split:SetShown(two or false)
	if two then window.split.Set(L["Each shoulder by itself"], C_TransmogOutfitInfo.GetSecondarySlotState(own.slot, (select(2, M.MogOptions(own))))) end
	local before = window.real
	for _, part in ipairs({ window.option, window.kind, window.split }) do
		if part:IsShown() then
			part:SetPoint("LEFT", before, "RIGHT", 4, 0)
			before = part
		end
	end
	return #list, search ~= "" and L["Nothing found."] or L["You have no looks for this slot yet."]
end

-- ---- sets ---------------------------------------------------------------------------------------------------------------------
local function SetCard(i)
	local card = Card(figures, i, M.MogSetModel, SETWIDE, SETTALL, SETS)
	if card.Tip then return card end
	function card.Tip()
		local own = card.own
		GameTooltip:AddLine(own.name, Style.Color("ink"))
		if own.more and own.more ~= "" then GameTooltip:AddLine(own.more, Style.Color("soft")) end
		if own.all then GameTooltip:AddLine(L["%d of %d pieces"]:format(own.have, own.all), Style.Color(own.whole and "rep" or "muted")) end
		if own.kept then GameTooltip:AddLine(L["Right click: delete"], Style.Color("muted")) end
	end
	card:SetScript("OnClick", function(_, mouse)
		local own = card.own
		if mouse == "RightButton" then
			if own.kept and Ask("delete" .. own.id, L["Delete %s? Right click it again."]:format(own.name)) then
				C_TransmogCollection.DeleteCustomSet(own.id)
				Again()
			end
			return
		end
		Calm()
		if own.kept then C_TransmogOutfitInfo.SetOutfitToCustomSet(own.id) else C_TransmogOutfitInfo.SetOutfitToSet(own.id) end
		Again()
	end)
	return card
end

local function DrawSets()
	local kept = tab == "kept"
	window.search:SetShown(not kept)
	window.call:SetShown(kept)
	window.keep:SetShown(kept)
	local all, list = kept and M.MogKept() or M.MogSets(), {}
	for _, own in ipairs(all) do if kept or search == "" or own.name:lower():find(search:lower(), 1, true) then list[#list + 1] = own end end
	leaf = DrawPager(#list, SETS * 2, leaf)
	for i = 1, SETS * 2 do
		local own = list[(leaf - 1) * SETS * 2 + i]
		if own then
			local card = SetCard(i)
			card.own = own
			card.name:SetText(own.name)
			card.name:SetTextColor(Style.Color((own.kept or own.whole) and "ink" or "muted"))
			UI.Paint(card.bar, own.favorite and "neutral" or "ink", own.favorite and 0.8 or 0)
			card.Draw()
			card:Show()
			local key = tab .. own.id
			if card.shows ~= key then
				card.shows = key
				card.model.Show1(own.looks)
			end
		end
	end
	return #list, search ~= "" and not kept and L["Nothing found."] or kept and L["You haven't kept a look yet."] or L["You have no pieces of a set yet."]
end

-- ---- situations: when the outfit is put on by itself ----------------------------------------------------------------------------
local function DrawTimes(room)
	local api = C_TransmogOutfitInfo
	local on = api.GetOutfitSituationsEnabled()
	window.auto.Set(L["Change by itself"], on)
	window.auto:Show()
	window.usual:SetShown(on)
	local n, c, y, fine = 0, 0, 0, true
	local sheet = window.times.sheet
	for _, group in ipairs(api.GetUISituationCategoriesAndOptions() or {}) do
		n = n + 1
		local head = heads[n] or UI.Text(sheet, "note", "muted")
		heads[n] = head
		head:SetPoint("TOPLEFT", sheet, "TOPLEFT", 7, -y)
		head:SetText(group.name)
		head:Show()
		y = y + 22
		local x, some = 0, false
		local options = {}
		for _, part in ipairs(group.groupData) do for _, own in ipairs(part.optionData) do options[#options + 1] = own end end
		for _, own in ipairs(options) do
			c = c + 1
			local chip = choices[c] or UI.Chip(sheet, "", function(chip)
				local now = api.GetOutfitSituation(chip.own.option)
				if chip.one then
					if now then return end
					for _, other in ipairs(chip.all) do if api.GetOutfitSituation(other.option) then api.UpdatePendingSituation(other.option, false) end end
				end
				api.UpdatePendingSituation(chip.own.option, not now)
				Again()
			end)
			choices[c] = chip
			chip.own, chip.all, chip.one = own, options, group.isRadioButton
			local is = api.GetOutfitSituation(own.option)
			some = some or is
			chip.Set(own.name, is)
			chip:SetEnabled(on)
			chip:SetAlpha(on and 1 or 0.4)
			if x > 0 and x + chip:GetWidth() > WIDE - 8 then x, y = 0, y + 27 end
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", sheet, "TOPLEFT", x, -y)
			chip:Show()
			x = x + chip:GetWidth() + 4
		end
		if not some then
			fine = false
			head:SetText(group.name .. "  " .. L["(choose one)"])
		end
		y = y + 38
	end
	for i = n + 1, #heads do heads[i]:Hide() end
	for i = c + 1, #choices do choices[i]:Hide() end
	window.times.Place(RIGHT, TOP + 66, WIDE, room - 66 - 40, y)
	local changed = api.HasPendingOutfitSituations()
	window.set:Show()
	window.set.SetUsable(changed and (fine or not on))
	window.unset:SetShown(changed)
	return n, ""
end

-- ---- the window ---------------------------------------------------------------------------------------------------------------
local function DrawCost()
	local cost = C_TransmogOutfitInfo.GetPendingTransmogCost()
	local free = C_TransmogOutfitInfo.IsUsableDiscountAvailable()
	local poor = cost and cost > GetMoney() and not free
	window.cost:SetText(note or cost and (L["Costs %s"]:format(UI.Coins(cost)) .. (poor and "  " .. L["(not enough gold)"] or "")) or "")
	window.cost:SetTextColor(Style.Color(note and "warn" or poor and "bad" or "ink"))
	window.save.SetUsable(cost ~= nil and not poor)
	window.undo:SetShown(cost ~= nil)
end

function M.DrawMog()
	if not window or not window:IsShown() then return end
	local whole = window.Lay(WIDTH, TOP + ROOM + FOOT)
	local room = whole - TOP - FOOT
	window.name:SetText(L["Transmogrify"])
	for _, part in ipairs({ window.asIs, window.real, window.kind, window.option, window.split, window.search, window.call, window.keep, window.auto, window.usual, window.set, window.unset, window.back, window.next }) do part:Hide() end
	window.page:SetText("")
	window.times:SetShown(tab == "times")
	DrawFigure(room)
	DrawOutfits(room)
	for key, chip in pairs(window.tabs) do chip.Set(chip.word, key == tab) end
	local n, none
	local cards = tab == "items" and looks or (tab == "sets" or tab == "kept") and figures
	if tab == "items" then n, none = DrawItems() elseif tab == "times" then n, none = DrawTimes(room) else n, none = DrawSets() end
	for _, pool in ipairs({ looks, figures }) do
		local most = pool == looks and ACROSS * DOWN or SETS * 2
		local seen = pool == cards and math.max(0, math.min(most, n - ((pool == looks and page or leaf) - 1) * most)) or 0
		for i = seen + 1, #pool do pool[i]:Hide() end
	end
	window.none:SetText(n == 0 and none or "")
	DrawCost()
end

function M.FollowMog()
	local game = TransmogFrame
	if not game then return end
	local shown = game:IsShown()
	if not shown then flipped, window.closed = false, false end
	local ours = M.DB().mog ~= "game" and not flipped
	UI.Unseen(game, ours)
	if not (ours and shown) or window.closed then return window:Hide() end
	if not window:IsShown() then
		tab, page, leaf, chosen, jump, edit = "items", 1, 1, nil, true, nil
		window.asked, window.figure.there = nil, nil
		for _, pool in ipairs({ looks, figures }) do for _, card in ipairs(pool) do card.shows, card.model.base = nil, nil end end -- (other gear, another form)
		NoSearch()
		Calm()
		M.ForgetMog()
		window:Show()
	end
	M.DrawMog()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(TransmogFrame)
end

local function Turn(by)
	if tab == "items" then page = page + by else leaf = leaf + by end
	Again()
end

local function Create()
	window = M.Window("mog", function() return M.DB().mog end, function() M.DrawMog() end, Close)
	M.mog = window
	window.outfits, window.slots, window.looks, window.sets, window.choices, window.icons = outfits, buttons, looks, figures, choices, icons
	window.list = M.Pane(window, function() end)
	window.times = M.Pane(window, function() end)
	window.figure = M.TurnModel(window, "DressUpModel")
	window.figure:SetScript("OnModelLoaded", function(figure) -- (what was put on before it was there is lost)
		if not figure.loading then return end
		figure.loading, figure.on = nil, {}
		figure.Put()
	end)

	-- Outfits
	window.plain = UI.Chip(window, "", function()
		Calm()
		if not C_TransmogOutfitInfo.IsEquippedGearOutfitDisplayed() then C_TransmogOutfitInfo.ClearDisplayedOutfit(Enum.TransmogSituationTrigger.Manual, false) end
		Again()
	end)
	window.plain:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD - 7, FOOT + 38)
	window.buy = UI.SmallButton(window, L["New outfit"], function()
		Calm()
		edit = { fresh = true }
		window.field:SetText("")
		window.field:SetFocus()
		Again()
	end)
	window.buy:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, FOOT + 4)
	window.field = UI.Field(window, L["Name"], function() end, Finish)
	window.field:SetHeight(28)
	window.field:SetWidth(LEFT)
	window.field:SetMaxLetters(16)
	window.field:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, FOOT + 124)
	window.done = UI.SmallButton(window, "", Finish, true)
	window.done:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, FOOT + 4)
	window.drop = UI.SmallButton(window, L["Cancel"], function()
		edit = nil
		Calm()
		Again()
	end)
	window.drop:SetPoint("LEFT", window.done, "RIGHT", 6, 0)

	-- What is at the right
	window.tabs = {}
	local before
	for _, own in ipairs(TABS) do
		local chip = UI.Chip(window, "", function()
			Calm()
			tab = own[1]
			NoSearch()
			Again()
		end)
		chip.word = L[own[2]]
		chip:SetPoint("LEFT", before or window, before and "RIGHT" or "TOPLEFT", before and 4 or RIGHT - 7, before and 0 or -TOP - 11)
		window.tabs[own[1]], before = chip, chip
	end
	window.search = UI.Field(window, L["Search"], function(text)
		text = strtrim(text)
		if text == search then return end
		search, page, leaf = text, 1, 1
		if tab == "items" then -- (the game searches; TRANSMOG_SEARCH_UPDATED brings what it found)
			local kind = Enum.TransmogSearchType.Items
			if text == "" then C_TransmogCollection.ClearSearch(kind) else C_TransmogCollection.SetSearch(kind, text) end
		end
		Again()
	end)
	window.search:SetHeight(28)
	window.search:SetWidth(150)
	window.search:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -TOP + 3)
	local function Kind(what) return function()
		local own = Slot()
		if own then M.PutMogKind(own, what) end
		Calm()
		Again()
	end end
	window.asIs = UI.Chip(window, "", Kind("Unassigned"))
	window.asIs:SetPoint("LEFT", window, "TOPLEFT", RIGHT - 7, -TOP - 46)
	window.real = UI.Chip(window, "", Kind("Equipped"))
	window.real:SetPoint("LEFT", window.asIs, "RIGHT", 4, 0)
	local menu = M.Picker(window)
	window.menu = menu
	window.option = UI.Chip(window, "", function(chip)
		local own = Slot()
		local options, now = M.MogOptions(own)
		local list = {}
		for i, option in ipairs(options) do list[i] = { text = option.name, value = option.type, on = option.type == now } end
		menu.Choose(chip, list, function(kind)
			M.SetMogOption(own, kind)
			jump = true
			Again()
		end)
	end)
	window.kind = UI.Chip(window, "", function(chip)
		local own = Slot()
		local now, kinds = M.MogKind(own)
		local list = {}
		for i, kind in ipairs(kinds) do list[i] = { text = kind.name, value = kind.id, on = kind.id == now } end
		menu.Choose(chip, list, function(kind)
			M.SetMogKind(own, kind)
			jump = true
			Again()
		end)
	end)
	window.split = UI.Chip(window, "", function()
		local own = Slot()
		local option = select(2, M.MogOptions(own))
		C_TransmogOutfitInfo.SetSecondarySlotState(own.slot, option, not C_TransmogOutfitInfo.GetSecondarySlotState(own.slot, option))
		Again()
	end)
	window.call = UI.Field(window, L["Name of the look"], function() end, function() window.keep:Click() end)
	window.call:SetHeight(28)
	window.call:SetWidth(200)
	window.call:SetPoint("LEFT", window, "TOPLEFT", RIGHT, -TOP - 46)
	window.keep = UI.SmallButton(window, L["Keep this look"], function()
		Calm()
		note = M.KeepMog(strtrim(window.call:GetText()), window.figure)
		if not note then window.call:SetText("") end
		Again()
	end)
	window.keep:SetPoint("LEFT", window.call, "RIGHT", 6, 0)
	window.auto = UI.Chip(window, "", function()
		C_TransmogOutfitInfo.SetOutfitSituationsEnabled(not C_TransmogOutfitInfo.GetOutfitSituationsEnabled())
		Again()
	end)
	window.auto:SetPoint("LEFT", window, "TOPLEFT", RIGHT - 7, -TOP - 46)
	window.usual = UI.Chip(window, L["As the game suggests"], function()
		C_TransmogOutfitInfo.ResetOutfitSituations()
		Again()
	end)
	window.usual:SetPoint("LEFT", window.auto, "RIGHT", 4, 0)
	window.set = UI.SmallButton(window, L["Keep the situations"], function()
		C_TransmogOutfitInfo.CommitPendingSituations()
		Again()
	end, true)
	window.set:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", RIGHT, FOOT + 4)
	window.unset = UI.SmallButton(window, L["Undo"], function()
		C_TransmogOutfitInfo.ClearAllPendingSituations()
		Again()
	end)
	window.unset:SetPoint("LEFT", window.set, "RIGHT", 6, 0)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", RIGHT + 4, -TOP - 76)
	window.page = UI.Text(window, "note", "muted")
	window.page:SetPoint("BOTTOM", window, "BOTTOMLEFT", RIGHT + WIDE / 2, FOOT + 10)
	window.back = UI.SmallButton(window, "<", function() Turn(-1) end)
	window.back:SetPoint("RIGHT", window.page, "LEFT", -12, 0)
	window.next = UI.SmallButton(window, ">", function() Turn(1) end)
	window.next:SetPoint("LEFT", window.page, "RIGHT", 12, 0)
	window:SetScript("OnMouseWheel", function(_, by)
		if by > 0 and window.back:IsShown() and window.back:IsEnabled() then Turn(-1) elseif by < 0 and window.next:IsShown() and window.next:IsEnabled() then Turn(1) end
	end)

	-- At the bottom
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowMog()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.save = UI.SmallButton(window, L["Save and put on"], function(button)
		Calm()
		local cost = C_TransmogOutfitInfo.GetPendingTransmogCost()
		if not cost then return end
		if cost > 0 and C_TransmogOutfitInfo.IsUsableDiscountAvailable() then
			return menu.Choose(button or window.save, { { text = L["Use the free change"], value = true }, { text = L["Pay with gold"], value = false } }, function(free)
				if not free and cost > GetMoney() then note = L["You don't have enough gold for this."] else C_TransmogOutfitInfo.CommitAndApplyAllPending(free) end
				Again()
			end)
		end
		if cost <= GetMoney() then C_TransmogOutfitInfo.CommitAndApplyAllPending(false) end
		Again()
	end, true)
	window.save:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.undo = UI.SmallButton(window, L["Undo"], function()
		Calm()
		C_TransmogOutfitInfo.ClearAllPendingTransmogs()
		Again()
	end)
	window.undo:SetPoint("RIGHT", window.save, "LEFT", -6, 0)
	window.cost = UI.Text(window, "body")
	window.cost:SetPoint("RIGHT", window.undo, "LEFT", -14, 0)
	window:HookScript("OnHide", function()
		for _, field in ipairs({ window.search, window.field, window.call }) do field:ClearFocus() end
		NoSearch()
		menu:Hide()
		GameTooltip:Hide()
	end)
end

function M.StartMog()
	Create()
	local known, soon = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not TransmogFrame then return end
		known = true
		TransmogFrame:HookScript("OnShow", function() K.Safe(M.FollowMog) end)
		TransmogFrame:HookScript("OnHide", function() K.Safe(M.FollowMog) end)
		hooksecurefunc(C_TransmogCollection, "SetSearchAndFilterCategory", function(kind) -- (the unseen window asked for another kind: ask again)
			if kind ~= window.asked then window.asked = nil end
		end)
		if TransmogFrame:IsShown() then K.Safe(M.FollowMog) end
	end
	Know()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "PLAYER_REGEN_ENABLED", "PLAYER_MONEY", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "TRANSMOG_OUTFITS_CHANGED", "TRANSMOG_DISPLAYED_OUTFIT_CHANGED", "VIEWED_TRANSMOG_OUTFIT_CHANGED",
		"VIEWED_TRANSMOG_OUTFIT_SLOT_REFRESH", "VIEWED_TRANSMOG_OUTFIT_SLOT_SAVE_SUCCESS", "VIEWED_TRANSMOG_OUTFIT_SECONDARY_SLOTS_CHANGED", "VIEWED_TRANSMOG_OUTFIT_SITUATIONS_CHANGED", "TRANSMOG_SEARCH_UPDATED", "TRANSMOG_COLLECTION_UPDATED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" and window.closed then
			window.closed = false
			return K.Safe(Close)
		end
		if soon or not window:IsShown() then return end -- (they come in crowds: drawn once)
		soon = true
		C_Timer.After(0, function()
			soon = false
			K.Safe(M.DrawMog)
		end)
	end)
end
