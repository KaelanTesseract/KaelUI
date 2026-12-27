-- The collection in a window of ours: mounts, pets, toys, appearances and sets; the list at the left, the chosen one to turn about at the right.
-- The game's window opens as ever but unseen, and ours follows it; heirlooms and camps stay in the game's.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, LEFT, GAP, BODY, FOOT, TOP = M.PAD, 740, 320, 24, 480, 48, 112
local ROW, TITLE = 40, 26
local LOOKS = { card = true, side = true, haze = true }
local PAGES = { { "mounts", "Mounts" }, { "pets", "Pets" }, { "toys", "Toys" }, { "looks", "Appearances" }, { "sets", "Sets" } }
local NONE = { mounts = "You have no mounts yet.", pets = "You have no pets yet.", toys = "You have no toys yet.", looks = "You have none for this slot yet.", sets = "There are no sets here yet." }

local window, caster
local page = "mounts"
local lists = { mounts = {}, pets = {}, toys = {}, looks = {}, sets = {} }
local chosen = {} -- [page] = id
local items, room, words = {}, 0, ""
local flipped, shown = false, nil -- shown: the look the model has now
local kind, tried, worn = nil, {}, nil -- the kind of appearance shown; [slot] = what is tried on; what the figure wears now

local function Name() return LOOKS[M.DB().mounts] and M.DB().mounts or "card" end
local function Key() return page == "looks" and "looks" .. (kind and kind.id or "") or page end
local function Chosen() for _, own in ipairs(lists[page]) do if own.id == chosen[Key()] then return own end end end
local function Dressing() return page == "looks" or page == "sets" end

local READ = { mounts = function() return M.ReadMounts() end, pets = function() return M.ReadPets() end, toys = function() return M.ReadToys() end, sets = function() return M.ReadSets() end }
function READ.looks()
	kind = kind or M.LookKinds()[1]
	return M.ReadLooks(kind)
end

local function Read()
	lists[page] = READ[page]()
	if page == "looks" or Chosen() then return end -- (nothing is put on unasked)
	local first
	for _, own in ipairs(lists[page]) do -- (the one that is out, else a favourite, else any one has)
		if own.active then first = own break end
		if own.have and (not first or own.favorite and not first.favorite) then first = own end
	end
	first = first or lists[page][1]
	chosen[Key()] = first and first.id
end

local function Like(own)
	own.sure = M.LikeMount(own)
	if own.sure then
		chosen[Key()] = own.id
		return M.DrawMounts()
	end
	C_Timer.After(0.1, function() -- (the game doesn't always tell of it)
		if not window:IsShown() then return end
		Read()
		M.DrawMounts()
	end)
end

-- ---- the list -------------------------------------------------------------------------------------------------------------------------------
local function Hover(row, on)
	UI.Paint(row.back, "ink", row.own and row.own.id == chosen[Key()] and 0.12 or on and row.own and 0.06 or 0)
	local own = row.own
	row.star:SetShown(own ~= nil and (own.have or own.how and own.how.incomplete) and (own.favorite or on) or false)
	UI.Paint(row.star.shape, own and own.favorite and "mana" or "ink", own and own.favorite and 1 or 0.3)
end

local function Row()
	local row = CreateFrame("Button", nil, window.pane.sheet)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:RegisterForDrag("LeftButton")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(28, 28)
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name = UI.Text(row, "body")
	row.name:SetWordWrap(false)
	row.state = UI.Text(row, "note", "muted")
	row.state:SetPoint("RIGHT", row, "RIGHT", -34, 0)
	row.star = CreateFrame("Button", nil, row)
	row.star:SetSize(26, 26)
	row.star:SetPoint("RIGHT", row, "RIGHT", -4, 0)
	row.star.shape = UI.Shape(row.star, "ARTWORK", "star")
	row.star.shape:SetSize(14, 14)
	row.star.shape:SetPoint("CENTER", row.star, "CENTER", 0, 0)
	row.star:SetScript("OnClick", function() Like(row.own) end)
	row.star:SetScript("OnEnter", function() Hover(row, true) end)
	row.star:SetScript("OnLeave", function() Hover(row, row:IsMouseOver()) end)
	row:SetScript("OnEnter", function() Hover(row, true) end)
	row:SetScript("OnLeave", function() Hover(row, row:IsMouseOver()) end) -- (over its star one is still on it)
	row:SetScript("OnClick", function(_, button)
		if not row.own then return end
		if button == "RightButton" then return Like(row.own) end
		M.lookAsked, row.own.sure = nil, nil
		chosen[Key()] = row.own.id
		if row.own.fresh then
			row.own.fresh = nil
			C_TransmogCollection.ClearNewAppearance(row.own.id)
		end
		if page == "looks" then
			row.own.how.Know(row.own)
			tried[kind.slot] = row.own.item
		end
		M.DrawMounts()
	end)
	row:SetScript("OnDoubleClick", function(_, button) if button == "LeftButton" then M.UseMount(row.own) end end)
	row:SetScript("OnDragStart", function() M.TakeMount(row.own) end)
	return row
end

local function Paint()
	local at, width, pool = window.pane:GetVerticalScroll(), window.pane:GetWidth(), window.rows
	pool.n = 0
	for _, item in ipairs(items) do
		if item.y + item.height > at and item.y < at + room then
			local row, own = pool.Next(), item.own
			row.own = own
			if own and own.how and own.how.Know then own.how.Know(own) end
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.pane.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, item.height - 2)
			row.icon:SetShown(own ~= nil)
			row.name:ClearAllPoints()
			row.name:SetPoint("LEFT", row, "LEFT", own and 44 or 6, 0)
			row.name:SetWidth(width - (own and 150 or 20))
			Style.Font(row.name, own and "body" or "note")
			if own then
				row.icon:SetTexture(own.icon)
				row.icon:SetDesaturated(not own.have)
				row.icon:SetAlpha(own.have and 1 or 0.5)
				row.name:SetText(own.name)
				row.name:SetTextColor(Style.Color(own.have and (own.usable or own.active) and "ink" or "muted"))
				row.state:SetText((own.new or own.fresh) and L["new"] or own.active and L["active"] or own.pieces and own.got .. "/" .. #own.pieces or "")
				row.state:SetTextColor(Style.Color(own.pieces and "muted" or "mana"))
			else
				row.name:SetText(item.title)
				row.name:SetTextColor(Style.Color("muted"))
				row.state:SetText("")
			end
			Hover(row, row:IsMouseOver() and true or false)
		end
	end
	pool.Rest()
end

local function Fill()
	items = {}
	local db, y = M.DB(), 0
	local liked, mine, begun, missing = {}, {}, {}, {}
	for _, own in ipairs(lists[page]) do
		if (words == "" or M.MountFits(own, words)) and (own.usable or own.active or not db.mountsUsable) then
			table.insert(own.favorite and liked or own.have and mine or own.begun and begun or missing, own)
		end
	end
	for _, part in ipairs({ { L["Favorites"], liked }, { L["Yours"], mine }, { L["Started"], begun }, { L["Still missing"], db.mountsMissing and missing or {} } }) do
		if #part[2] > 0 then
			items[#items + 1] = { title = ("%s: %d"):format(part[1], #part[2]), y = y, height = TITLE }
			y = y + TITLE
			for _, own in ipairs(part[2]) do
				items[#items + 1] = { own = own, y = y, height = ROW }
				y = y + ROW
			end
		end
	end
	return y
end

-- ---- the chosen one ----------------------------------------------------------------------------------------------------------------------------
-- The figure in one's own gear with what was tried on, or in the pieces of a set alone. Only when it changes: it takes a moment each time.
local function Dress(own)
	local figure, list = window.view.figure, {}
	if page == "sets" then
		for _, piece in ipairs(own and own.pieces or {}) do list[#list + 1] = piece.appearanceID end
	else
		for slot = 1, 19 do if tried[slot] then list[#list + 1] = tried[slot] end end
	end
	local now = page .. table.concat(list, ",")
	if worn == now then return end
	worn = now
	function figure.Put()
		if page == "sets" then figure:Undress() end
		for _, item in ipairs(list) do figure:TryOn(item) end
	end
	figure.loading = true
	figure:SetUnit("player")
	figure.Turn()
	figure.Put()
end

local function DrawPieces(own)
	local view = window.view
	for i, piece in ipairs(own and own.pieces or {}) do
		local tile = view.tiles[i] or UI.Tile(view, 32, function(tile)
			local info = C_TransmogCollection.GetAppearanceSourceInfo(tile.item)
			if info and info.itemLink then GameTooltip:SetHyperlink(info.itemLink) end
		end)
		view.tiles[i] = tile
		tile.item = piece.appearanceID
		tile:ClearAllPoints()
		tile:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", ((i - 1) % 10) * 36, 4 + math.floor((i - 1) / 10) * 36)
		tile.Set(C_TransmogCollection.GetSourceIcon(piece.appearanceID))
		tile.icon:SetDesaturated(not piece.collected)
		tile.icon:SetAlpha(piece.collected and 1 or 0.4)
		tile:Show()
	end
	for i = #(own and own.pieces or {}) + 1, #view.tiles do view.tiles[i]:Hide() end
end

local function DrawChosen(width)
	local own, view = Chosen(), window.view
	local dressing = Dressing()
	view:SetShown(own ~= nil or page == "looks")
	window.use:SetShown(own ~= nil and own.have and not dressing)
	if not own and page ~= "looks" then return end
	local tall = page == "toys" and 96 or math.min(room - 170, 460)
	view:ClearAllPoints()
	view:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + LEFT + GAP, -TOP)
	view:SetSize(width, room)
	view.figure:SetSize(width, tall)
	view.figure:SetShown(dressing)
	if dressing then Dress(own) end
	DrawPieces(own)
	view.icon:SetShown(page == "toys")
	local display, source, story, fault
	if own then display, source, story, fault = M.MountDetails(own) end
	view.model:SetSize(width, tall)
	view.model:SetShown(display ~= nil)
	if display and shown ~= display then
		shown = display
		view.model:SetDisplayInfo(display)
		view.model.Turn()
	end
	view.name:SetPoint("TOPLEFT", view, "TOPLEFT", 0, -tall - 8)
	view.name:SetText(own and own.name or "")
	M.NameColor(view.name, own and own.quality)
	view.icon:SetTexture(own and own.icon)
	view.icon:SetDesaturated(own ~= nil and not own.have)
	local about = {}
	if own and own.alias then about[#about + 1] = own.alias end
	if own and not own.have and not own.pieces then about[#about + 1] = L["You don't have this one yet."] end
	if own and source ~= "" then about[#about + 1] = source end
	view.source:SetText(table.concat(about, "\n"))
	view.story:SetText(own and story or L["Click one to try it on. What you click in other slots stays on."])
	view.fault:SetText(own and (own.have or own.sure) and not own.active and fault or "")
	if not own then return end
	window.use.Word(own.new and L["Unwrap"] or page == "toys" and L["Use"] or own.active and (own.mount and L["Dismount"] or L["Send away"]) or own.mount and L["Mount up"] or L["Call"])
	window.use.SetUsable(own.new or own.active or own.usable and not (page == "toys" and fault) or false)
end

-- ---- using a toy: only a secure button may, so one lies over ours while the pointer is there -------------------------------------------------
local function LetGo()
	if InCombatLockdown() or not caster:IsShown() then return end
	caster:Hide()
	window.use:GetScript("OnLeave")(window.use)
end

local function Over()
	local own = page == "toys" and Chosen()
	if not own or own.new or not window.use:IsEnabled() or InCombatLockdown() then return end
	caster:SetScale(window:GetScale())
	caster:ClearAllPoints()
	caster:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", window.use:GetLeft(), window.use:GetBottom())
	caster:SetSize(window.use:GetWidth(), window.use:GetHeight())
	caster:SetAttribute("toy", own.id)
	caster:Show()
end

local function CreateCaster()
	caster = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
	caster:Hide()
	caster:SetFrameStrata("DIALOG")
	caster:RegisterForClicks("AnyUp")
	caster:SetAttribute("useOnKeyDown", false)
	caster:SetAttribute("type", "toy")
	caster:SetScript("OnEnter", function() window.use:GetScript("OnEnter")(window.use) end)
	caster:SetScript("OnLeave", LetGo)
	caster:SetScript("OnUpdate", function() if not caster:IsMouseOver() or not window:IsShown() then LetGo() end end)
	caster:HookScript("OnClick", function() C_Timer.After(0.5, function() M.DrawMounts() end) end) -- (its cooldown has begun)
	caster:SetScript("OnEvent", LetGo) -- (this comes just before the fight locks it)
	caster:RegisterEvent("PLAYER_REGEN_DISABLED")
	M.toyCaster = caster
end

function M.DrawMounts()
	if not window or not window:IsShown() then return end
	local whole = window.Lay(WIDTH, TOP + BODY + FOOT)
	local db, only = M.DB(), true -- (only: the game tells of none that are missing)
	room = whole - TOP - FOOT
	local x = PAD - 7
	local have, free = 0, false
	for _, own in ipairs(lists[page]) do
		if own.have then have = have + 1 else only = false end
		if own.have and own.usable and not own.active then free = true end
	end
	local function Put(chip, text, on, y)
		chip.Set(text, on)
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
		x = x + chip:GetWidth() + 4
	end
	for i, own in ipairs(PAGES) do Put(window.pages[i], L[own[2]], page == own[1], -40) end
	window.count:SetText(only and L["You have %d"]:format(have) or L["You have %d of %d"]:format(have, #lists[page]))
	x = PAD + LEFT + GAP - 7
	window.kind:SetShown(page == "looks" and kind ~= nil)
	if page == "looks" and kind then Put(window.kind, kind.name, true, -76) end
	Put(window.usable, Dressing() and L["Only what I can wear"] or L["Only what can come here"], db.mountsUsable, -76)
	Put(window.missing, L["Missing ones too"], db.mountsMissing, -76)
	window.missing:SetShown(not only)
	window.pane.Place(PAD, TOP, LEFT, room, Fill())
	Paint()
	window.none:SetShown(#items == 0)
	window.none:SetText(words ~= "" and L["Nothing found."] or db.mountsUsable and #lists[page] > 0 and L["Nothing can come here right now."] or L[NONE[page]])
	DrawChosen(WIDTH - 2 * PAD - LEFT - GAP)
	window.any:SetShown(page ~= "toys" and page ~= "sets")
	window.any.Word(page == "looks" and L["My own gear again"] or L["Surprise me"])
	window.any.SetUsable(page == "looks" and next(tried) ~= nil or page ~= "looks" and free)
end

local function Fresh()
	Read()
	M.DrawMounts()
end

-- The game's own list of appearances is set to one kind; ours changes it and gives it back when it closes.
local function SetKind(own)
	kind = own
	if own then C_TransmogCollection.SetSearchAndFilterCategory(own.id) end
end
local function GiveKindBack()
	local game = WardrobeCollectionFrame and WardrobeCollectionFrame.ItemsCollectionFrame
	local was = kind and game and game:GetActiveCategory()
	if was then C_TransmogCollection.SetSearchAndFilterCategory(was) end
end

function M.MountPage(key)
	page = key
	if key == "toys" then M.OpenToys() end
	if key == "looks" then SetKind(kind or M.LookKinds()[1]) end
	window.pane.To(0)
	Fresh()
end

-- ---- following the game's window -------------------------------------------------------------------------------------------------------------
function M.FollowMounts()
	local game = CollectionsJournal
	if not game then return end
	local open = game:IsShown()
	if not open then flipped, window.closed = false, false end
	local ours = M.DB().mounts ~= "game" and not flipped
	UI.Unseen(game, ours)
	if not (ours and open) or window.closed then
		if window:IsShown() then GiveKindBack() end
		return window:Hide()
	end
	if not window:IsShown() then
		window:Show()
		shown, worn, tried = nil, nil, {}
		if kind then chosen["looks" .. kind.id] = nil end
		if page == "toys" then M.OpenToys() elseif page == "looks" then SetKind(kind or M.LookKinds()[1]) end
		Read() -- (emptying the search already draws)
		window.search:SetText("")
	end
	Fresh()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(CollectionsJournal)
end

local function Switch(key)
	return UI.Chip(window, "", function()
		M.DB()[key] = not M.DB()[key]
		window.pane.To(0)
		M.DrawMounts()
	end)
end

local function Create()
	window = M.Window("mounts", Name, function() M.DrawMounts() end, Close)
	M.mounts = window
	window.name:SetText(L["Collection"])
	window.pages = {}
	for i, own in ipairs(PAGES) do window.pages[i] = UI.Chip(window, "", function() M.MountPage(own[1]) end) end
	window.count = UI.Text(window, "note", "muted")
	window.count:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -45)
	window.search = UI.Field(window, L["Search"], function(text)
		words = strtrim(text):lower()
		window.pane.To(0)
		M.DrawMounts()
	end)
	window.search:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -72)
	window.search:SetWidth(LEFT)
	window.usable, window.missing = Switch("mountsUsable"), Switch("mountsMissing")
	local menu = M.Picker(window)
	window.kind = UI.Chip(window, "", function(chip)
		local list = {}
		for _, own in ipairs(M.LookKinds()) do
			local count = C_TransmogCollection.GetCategoryCollectedCount(own.id)
			if count > 0 or own == kind then list[#list + 1] = { text = ("%s: %d"):format(own.name, count), value = own, on = own == kind } end
		end
		menu.Choose(chip, list, function(own)
			SetKind(own)
			window.pane.To(0)
			Fresh()
		end)
	end)
	window.menu = menu
	window.pane = M.Pane(window, Paint)
	window.rows = M.Pool(Row)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 6, -TOP - 8)
	window.none:SetWidth(LEFT - 12)
	local view = CreateFrame("Frame", nil, window)
	window.view = view
	view.model = M.TurnModel(view)
	view.model:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	view.figure = M.TurnModel(view, "DressUpModel")
	view.figure:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	view.figure:SetScript("OnModelLoaded", function(figure) -- (what was put on before it was there is lost)
		if not figure.loading then return end
		figure.loading = nil
		figure.Put()
	end)
	view.icon = view:CreateTexture(nil, "ARTWORK")
	view.icon:SetSize(80, 80)
	view.icon:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
	view.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	view.tiles = {}
	view.name = UI.Text(view, "title")
	view.name:SetPoint("RIGHT", view, "RIGHT", 0, 0)
	view.name:SetWordWrap(false)
	local above = view.name
	for _, own in ipairs({ { "source", "soft" }, { "story", "muted" }, { "fault", "bad" } }) do
		local text = UI.Text(view, "note", own[2])
		text:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -6)
		text:SetPoint("RIGHT", view, "RIGHT", 0, 0)
		view[own[1]], above = text, text
	end
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowMounts()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.use = UI.SmallButton(window, "", function() M.UseMount(Chosen()) end, true)
	window.use:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.use:HookScript("OnEnter", Over)
	window.any = UI.SmallButton(window, L["Surprise me"], function()
		if page ~= "looks" then return M.UseAnyMount(lists[page]) end
		tried = {}
		for key in pairs(chosen) do if key:find("^looks") then chosen[key] = nil end end
		M.DrawMounts()
	end)
	window.any:SetPoint("LEFT", window.game, "RIGHT", 6, 0)
end

local EVENTS = { "ADDON_LOADED", "NEW_MOUNT_ADDED", "MOUNT_JOURNAL_USABILITY_CHANGED", "MOUNT_JOURNAL_SEARCH_UPDATED", "COMPANION_UPDATE", "COMPANION_LEARNED", "COMPANION_UNLEARNED", "PET_JOURNAL_LIST_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
	"TOYS_UPDATED", "TRANSMOG_COLLECTION_UPDATED", "TRANSMOG_COLLECTION_ITEM_UPDATE", "TRANSMOG_COLLECTION_ITEM_FAVORITE_UPDATE", "TRANSMOG_SEARCH_UPDATED", "TRANSMOG_SETS_UPDATE_FAVORITE" }

function M.ShowLook(item)
	local info = C_TransmogCollection.GetAppearanceSourceInfo(item)
	if not info or not window:IsShown() then return end
	kind = M.LookKind(info.category)
	chosen["looks" .. kind.id], tried[kind.slot] = info.itemAppearanceID, item
	M.MountPage("looks")
end

function M.StartMounts()
	Create()
	CreateCaster()
	local known, waiting = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not CollectionsJournal then return end
		known = true
		CollectionsJournal:HookScript("OnShow", function() K.Safe(M.FollowMounts) end)
		CollectionsJournal:HookScript("OnHide", function() K.Safe(M.FollowMounts) end)
		if TransmogUtil then hooksecurefunc(TransmogUtil, "OpenCollectionToItem", function(item) K.Safe(M.ShowLook, item) end) end -- (a link in the chat)
		if CollectionsJournal:IsShown() then K.Safe(M.FollowMounts) end
	end
	Know()
	if SetCollectionsJournalShown then hooksecurefunc("SetCollectionsJournalShown", function(open, tab) -- (someone wants a certain page: those we don't have are the game's)
		if not open or not tab or not CollectionsJournal then return end
		local key = ({ [COLLECTIONS_JOURNAL_TAB_INDEX_MOUNTS] = "mounts", [COLLECTIONS_JOURNAL_TAB_INDEX_PETS] = "pets", [COLLECTIONS_JOURNAL_TAB_INDEX_TOYS] = "toys", [COLLECTIONS_JOURNAL_TAB_INDEX_APPEARANCES] = "looks" })[tab]
		flipped = not key
		if key and window:IsShown() then K.Safe(M.MountPage, key) elseif key then page = key end
		K.Safe(M.FollowMounts)
	end) end
	local watch = CreateFrame("Frame")
	for _, event in ipairs(EVENTS) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" and window.closed then
			window.closed = false
			return K.Safe(Close)
		end
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0.1, function() -- (several come at once)
			waiting = false
			if window:IsShown() then K.Safe(Fresh) end
		end)
	end)
end
