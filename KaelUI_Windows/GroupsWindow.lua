-- The group finder in a window of ours: the places at the left (to look for, or to be listed for), at the right who is looking, or our own listing.
-- The game's window opens as ever but unseen, and ours follows it. The description is the game's own field, borrowed: no addon may write one.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, LEFT, GAP, BODY, FOOT, TOP = M.PAD, 740, 236, 22, 460, 48, 106
local ROW, TITLE, PLACE = 46, 26, 24
local LOOKS = { card = true, side = true, haze = true }
local PAGES = { { "find", "Look for a group" }, { "list", "List yourself" } }
local ROLES = { { "TANK", "Tank", "role_tank", "tank" }, { "HEALER", "Healer", "role_healer", "healer" }, { "DAMAGER", "Damage", "role_damage", "dps" } }
local BORDER = { "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex", "BottomTex", "LeftTex", "RightTex", "MiddleTex" }

local window
local page = "find"
local kinds, parts = {}, {} -- the kinds there are; the places of the kind shown
local kind = {} -- [page] = id of the kind
local picks = { find = {}, list = {} } -- [page][id of a place] = true
local style, welcome -- of our listing
local people, places = {}, {} -- what the two panes hold: { y, height, … }
local room = 0
local chosen -- the number of the result chosen
local searching, asked, word = false, false, nil
local flipped = false

local function Name() return LOOKS[M.DB().groups] and M.DB().groups or "card" end
local function Tint(key, text)
	local r, g, b = Style.Color(key)
	return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, text)
end
local function KindNow() for _, own in ipairs(kinds) do if own.id == kind[page] then return own end end end
local function InGroup() return IsInGroup(LE_PARTY_CATEGORY_HOME) end
local function Fixed() local own = KindNow() return page == "list" and (own and own.whole or not M.MayList()) end

-- ---- the game's field for the description ---------------------------------------------------------------------------------------------------
local loan -- { parent, point = { … }, width, height, inner, letters }: how the game had it
local function Note() -- (as the game has just placed it)
	local field = LFGListingComment
	loan.point, loan.width, loan.height = { field:GetPoint(1) }, field:GetWidth(), field:GetHeight()
end

local function Borrow(y, height)
	local field = LFGListingComment
	if not field then return end
	local box = field.EditBox
	if not loan then
		loan = { parent = field:GetParent(), inner = box:GetWidth(), letters = Style.Letters(box) }
		Note()
		field:SetParent(window.form)
		for _, key in ipairs(BORDER) do if field[key] then field[key]:SetAlpha(0) end end
		Style.Font(box, "note")
	end
	field:ClearAllPoints()
	field:SetPoint("TOPLEFT", window.form, "TOPLEFT", 8, -y - 6)
	field:SetSize(window.form:GetWidth() - 34, height - 12)
	box:SetWidth(window.form:GetWidth() - 44)
end

local function GiveBack()
	if not loan then return end
	local field, own = LFGListingComment, loan
	loan = nil
	field:SetParent(own.parent)
	field:ClearAllPoints()
	if own.point[1] then field:SetPoint(unpack(own.point)) end
	field:SetSize(own.width, own.height)
	field.EditBox:SetWidth(own.inner)
	Style.LettersBack(field.EditBox, own.letters)
	for _, key in ipairs(BORDER) do if field[key] then field[key]:SetAlpha(1) end end
end

local function Bare()
	local text = LFGListingComment and LFGListingComment.EditBox:GetText()
	return text ~= nil and not issecretvalue(text) and text == ""
end

-- ---- reading ----------------------------------------------------------------------------------------------------------------------------------
local function ReadPlaces()
	kinds = M.GroupKinds()
	if not KindNow() then
		kind[page] = kinds[1] and kinds[1].id
		picks[page] = {}
	end
	parts = kind[page] and M.GroupPlaces(kind[page]) or {}
	local own = KindNow()
	if page == "list" and own and own.whole then
		picks.list = {}
		for _, part in ipairs(parts) do for _, place in ipairs(part.places) do picks.list[place.id] = true end end
	end
end

-- Our listing as the game has it.
local function ReadListing()
	local own = M.OwnListing()
	if not own then return end
	picks.list, welcome = {}, own.newPlayerFriendly
	for _, id in ipairs(own.activityIDs) do picks.list[id] = true end
	local first = C_LFGList.GetActivityInfoTable(own.activityIDs[1])
	if first then kind.list = first.categoryID end
end

-- again: the same once more, so the list stays where it is.
local tries, PATIENCE = 0, 10
local function Search(again)
	if searching or not kind.find or M.PeopleQuiet() then return end
	searching, asked, word, chosen = true, true, nil, nil
	if not again then window.right.To(0) end
	tries = tries + 1
	local this = tries
	C_Timer.After(PATIENCE, function() -- (never answered: the buttons must not stay locked)
		if not searching or tries ~= this then return end
		searching, word = false, L["The search failed. Wait a moment and try again."]
		M.DrawGroups()
	end)
	M.FindGroups(kind.find, picks.find)
	M.DrawGroups()
end

local function Post()
	local own = KindNow()
	if M.ListingFault(own, picks.list, style, Bare()) then return end
	word = not M.ListUs(picks.list, style, welcome or false) and L["The game didn't take it. Wait a moment and try again."] or nil
	M.DrawGroups()
end

local function Go(name)
	page, word = name, nil
	window.left.To(0)
	if name == "list" then ReadListing() end
	ReadPlaces()
	M.DrawGroups()
end

-- ---- the places at the left ---------------------------------------------------------------------------------------------------------------------
local function PartState(part)
	local n = 0
	for _, place in ipairs(part.places) do if picks[page][place.id] then n = n + 1 end end
	return n == #part.places and 2 or n > 0 and 1 or 0
end

local function PlaceRow()
	local row = CreateFrame("Button", nil, window.left.sheet)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.box = UI.Shape(row, "ARTWORK", "button")
	row.box:SetSize(12, 12)
	row.name = UI.Text(row, "note")
	row.name:SetWordWrap(false)
	row.levels = UI.Text(row, "note", "muted")
	row.levels:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.name:SetPoint("RIGHT", row.levels, "LEFT", -6, 0)
	row:SetScript("OnEnter", function() UI.Paint(row.back, "ink", Fixed() and 0 or 0.06) end)
	row:SetScript("OnLeave", function() UI.Paint(row.back, "ink", 0) end)
	row:SetScript("OnClick", function()
		if Fixed() then return end
		local item, own = row.item, picks[page]
		if item.place then
			own[item.place.id] = not own[item.place.id] or nil
		else
			local on = PartState(item.part) < 2 or nil
			for _, place in ipairs(item.part.places) do own[place.id] = on end
		end
		word = nil
		M.DrawGroups()
	end)
	UI.Paint(row.back, "ink", 0)
	return row
end

local function PaintPlaces()
	local at, width, pool = window.left:GetVerticalScroll(), window.left:GetWidth(), window.places
	pool.n = 0
	for _, item in ipairs(places) do
		if item.y + item.height > at and item.y < at + room then
			local row, place = pool.Next(), item.place
			row.item = item
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.left.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, item.height - 1)
			local on = place and (picks[page][place.id] and 2 or 0) or not place and PartState(item.part)
			row.box:ClearAllPoints()
			row.box:SetPoint("LEFT", row, "LEFT", item.inside and 18 or 5, 0)
			UI.Paint(row.box, on > 0 and "mana" or "ink", on == 2 and 0.9 or on == 1 and 0.4 or 0.14)
			row.name:SetPoint("LEFT", row.box, "RIGHT", 7, 0)
			row.name:SetText(place and place.name or item.part.name)
			row.name:SetTextColor(Style.Color(on > 0 and "ink" or place and "soft" or "ink"))
			local low, high = place and place.low or 0, place and place.high or 0
			row.levels:SetText(low > 0 and high > 0 and low ~= high and low .. "–" .. high or low > 0 and tostring(low) or high > 0 and tostring(high) or "")
		end
	end
	pool.Rest()
end

local function FillPlaces()
	places = {}
	local y = 0
	for _, part in ipairs(parts) do
		if part.name then
			places[#places + 1] = { part = part, y = y, height = PLACE }
			y = y + PLACE
		end
		for _, place in ipairs(part.places) do
			places[#places + 1] = { place = place, inside = part.name ~= nil, y = y, height = PLACE }
			y = y + PLACE
		end
	end
	return y
end

-- ---- who is looking ---------------------------------------------------------------------------------------------------------------------------------
local function ClassColor(class)
	local color = class and RAID_CLASS_COLORS[class]
	if color then return color.r, color.g, color.b end
	return Style.Color("ink")
end

local function Chosen() for _, item in ipairs(people) do if item.one and item.one.id == chosen then return item.one end end end
local function MayInvite(one) return one and one.solo and not one.self and not one.gone and (not IsInGroup() or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) or false end
local function Whisper(one) if one and one.name and not one.self then ChatFrameUtil.SendTell(one.name) end end

local function Tip(row)
	local one = row.one
	if not one or M.PeopleQuiet() then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(one.name or L["Group"], ClassColor(one.class))
	local r, g, b = Style.Color("ink")
	local mr, mg, mb = Style.Color("muted")
	if one.gone then GameTooltip:AddLine(L["No longer listed"], Style.Color("bad")) end
	if one.welcome then GameTooltip:AddLine(L["New players are welcome"], Style.Color("mana")) end
	if not one.solo then
		for _, own in ipairs(M.GroupPeople(one.id, one.count)) do
			local role = ""
			for _, known in ipairs(ROLES) do if known[1] == own.assignedRole then role = L[known[2]] end end
			local cr, cg, cb = ClassColor(own.classFilename)
			GameTooltip:AddDoubleLine((own.name or own.className or "") .. " " .. (own.level or ""), role, cr, cg, cb, mr, mg, mb)
		end
	end
	for i, name in ipairs(one.places) do
		if i > 12 then
			GameTooltip:AddLine(L["and %d more"]:format(#one.places - 12), mr, mg, mb)
			break
		end
		GameTooltip:AddLine(name, r, g, b)
	end
	if one.comment ~= "" then GameTooltip:AddLine(one.comment, mr, mg, mb, true) end
	local beaten = not one.solo and #one.places == 1 and C_LFGList.GetSearchResultEncounterInfo(one.id)
	if beaten and #beaten > 0 then GameTooltip:AddLine(L["Already defeated: %s"]:format(table.concat(beaten, ", ")), mr, mg, mb, true) end
	GameTooltip:AddLine(L["Listed for %s"]:format(M.Span(one.age)), mr, mg, mb)
	GameTooltip:Show()
end

local function Hover(row, on) UI.Paint(row.back, "ink", row.one and row.one.id == chosen and 0.12 or on and row.one and 0.06 or 0) end

local function PersonRow()
	local row = CreateFrame("Button", nil, window.right.sheet)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.edge = row:CreateTexture(nil, "ARTWORK")
	row.edge:SetColorTexture(1, 1, 1, 1)
	row.edge:SetPoint("TOPLEFT", row, "TOPLEFT", 4, -7)
	row.edge:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 7)
	row.edge:SetWidth(2)
	row.name = UI.Text(row, "body")
	row.name:SetWordWrap(false)
	row.what = UI.Text(row, "note", "muted")
	row.what:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 14, 5)
	row.what:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row.what:SetWordWrap(false)
	row.many = UI.Text(row, "note", "muted")
	row.signs = {}
	for i, own in ipairs(ROLES) do
		local sign = UI.Shape(row, "ARTWORK", own[3])
		sign:SetSize(12, 12)
		sign.many = UI.Text(row, "note", "ink")
		row.signs[i] = sign
	end
	row:SetScript("OnEnter", function()
		Hover(row, true)
		Tip(row)
	end)
	row:SetScript("OnLeave", function()
		Hover(row, false)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function()
		if not row.one then return end
		chosen = row.one.id
		M.DrawGroups()
	end)
	row:SetScript("OnDoubleClick", function() Whisper(row.one) end)
	return row
end

local function PaintPerson(row, one)
	local r, g, b = ClassColor(one.class)
	if one.gone then r, g, b = Style.Color("muted") end
	Style.Font(row.name, "body")
	row.name:ClearAllPoints()
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -4)
	row.name:SetWidth(row:GetWidth() - 190)
	row.name:SetText((one.name or "") .. (one.level and "  " .. Tint("muted", one.level) or "") .. (one.self and "  " .. Tint("mana", L["you"]) or one.gone and "  " .. L["gone"] or one.welcome and "  " .. Tint("mana", L["new players welcome"]) or ""))
	row.name:SetTextColor(r, g, b)
	row.edge:SetVertexColor(r, g, b, one.gone and 0.4 or 0.9)
	local what = #one.places == 1 and one.places[1] or #one.places == 2 and table.concat(one.places, ", ") or one.places[1] and L["%s and %d more"]:format(one.places[1], #one.places - 1) or ""
	row.what:SetText(Tint(one.match and "mana" or "soft", what) .. (one.comment ~= "" and "   " .. one.comment or ""))
	local x = -10
	for i = #ROLES, 1, -1 do -- (from the right)
		local sign, many = row.signs[i], one.roles[ROLES[i][1]]
		sign:SetShown(many ~= nil)
		sign.many:SetShown(many ~= nil and not one.solo)
		if many then
			sign:ClearAllPoints()
			if not one.solo then
				sign.many:ClearAllPoints()
				sign.many:SetPoint("TOPRIGHT", row, "TOPRIGHT", x, -6)
				sign.many:SetText(many)
				sign.many:SetTextColor(Style.Color(many > 0 and "ink" or "muted"))
				x = x - 12
			end
			sign:SetPoint("TOPRIGHT", row, "TOPRIGHT", x, -8)
			UI.Paint(sign, "ink", (one.solo or many > 0) and not one.gone and 0.85 or 0.25)
			x = x - 22
		end
	end
	row.many:Show()
	row.many:ClearAllPoints()
	row.many:SetPoint("TOPRIGHT", row, "TOPRIGHT", x - 4, -6)
	row.many:SetText(one.solo and "" or one.most > 0 and one.count .. "/" .. one.most or tostring(one.count))
end

local function PaintPeople()
	local at, width, pool = window.right:GetVerticalScroll(), window.right:GetWidth(), window.people
	pool.n = 0
	for _, item in ipairs(page == "find" and people or {}) do
		if item.y + item.height > at and item.y < at + room then
			local row, one = pool.Next(), item.one
			row.one = one
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", window.right.sheet, "TOPLEFT", 0, -item.y)
			row:SetSize(width, item.height - 2)
			row.edge:SetShown(one ~= nil)
			if one then
				PaintPerson(row, one)
			else
				Style.Font(row.name, "note")
				row.name:ClearAllPoints()
				row.name:SetPoint("LEFT", row, "LEFT", 4, 0)
				row.name:SetWidth(width - 20)
				row.name:SetText(item.title)
				row.name:SetTextColor(Style.Color("muted"))
				row.what:SetText("")
				row.many:Hide()
				for _, sign in ipairs(row.signs) do
					sign:Hide()
					sign.many:Hide()
				end
			end
			Hover(row, row:IsMouseOver() and true or false)
		end
	end
	pool.Rest()
end

local function FillPeople()
	people = {}
	local groups, alone = M.GroupsFound(picks.find)
	local y = 0
	for _, part in ipairs({ { L["Groups: %d"], groups }, { L["On their own: %d"], alone } }) do
		if #part[2] > 0 then
			people[#people + 1] = { title = part[1]:format(#part[2]), y = y, height = TITLE }
			y = y + TITLE
			for _, one in ipairs(part[2]) do
				people[#people + 1] = { one = one, y = y, height = ROW }
				y = y + ROW
			end
		end
	end
	return y
end

-- ---- our listing ----------------------------------------------------------------------------------------------------------------------------------------
local function DrawForm(width)
	local form, own, y = window.form, KindNow(), 0
	local listed, mine = C_LFGList.HasActiveEntryInfo(), M.MayList()
	form:ClearAllPoints()
	form:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + LEFT + GAP, -TOP)
	form:SetSize(width, room)
	local function Head(i, text)
		local head = form.heads[i]
		head:SetText(text)
		head:SetShown(text ~= nil)
		if not text then return end
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", form, "TOPLEFT", 0, -y)
		y = y + 22
	end
	local function Line(chips)
		local x = -7
		for _, chip in ipairs(chips) do
			if x > 0 and x + chip:GetWidth() > width then x, y = -7, y + 26 end
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", form, "TOPLEFT", x, -y)
			x = x + chip:GetWidth() + 4
		end
		y = y + 42
	end
	-- The roles: alone all that one can play, in a group the one that one has.
	Head(1, InGroup() and L["Your role in the group"] or L["What you can play"])
	local roles, now = C_LFGListRoles.GetRoles(), UnitGroupRolesAssigned("player")
	for i, role in ipairs(ROLES) do
		local on = roles[role[4]]
		if InGroup() then on = now == role[1] end
		form.roles[i].Set(L[role[2]], on or false)
	end
	form.poll:SetShown(InGroup() and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) or false)
	Line(form.roles)
	local open = mine and not listed
	local names = { GROUP_FINDER_GENERAL_PLAYSTYLE1, GROUP_FINDER_GENERAL_PLAYSTYLE2, GROUP_FINDER_GENERAL_PLAYSTYLE3, GROUP_FINDER_GENERAL_PLAYSTYLE4 }
	Head(2, open and L["How you like to play"] or nil)
	for i, chip in ipairs(form.styles) do
		chip:SetShown(open)
		chip.Set(names[i], style == i)
	end
	if open then Line(form.styles) end
	form.welcome:SetShown(mine)
	form.field:SetShown(mine and LFGListingComment ~= nil)
	Head(3, mine and L["New players"] or nil)
	if mine then
		form.welcome.Set(L["New players are welcome"], welcome or false)
		Line({ form.welcome })
	end
	Head(4, mine and (own and own.whole and L["Description"] or L["Description (if you like)"]) or nil)
	if mine and LFGListingComment then
		form.field:ClearAllPoints()
		form.field:SetPoint("TOPLEFT", form, "TOPLEFT", 0, -y)
		form.field:SetSize(width, 92)
		Borrow(y, 92)
		y = y + 104
	else
		GiveBack()
	end
	local fault = M.ListingFault(own, picks.list, style, Bare())
	form.say:ClearAllPoints()
	form.say:SetPoint("TOPLEFT", form, "TOPLEFT", 0, -y - 4)
	form.say:SetWidth(width)
	form.say:SetText(word or fault or listed and L["You are listed. Changes count once you press “Update”."] or L["Ready. Others find you as soon as you are listed."])
	form.say:SetTextColor(Style.Color(word and "bad" or "muted"))
	window.post.Word(listed and L["Update"] or InGroup() and L["List the group"] or L["List yourself"])
	window.post.SetUsable(fault == nil)
	window.off:SetShown(listed and mine)
end

-- ---- all of it --------------------------------------------------------------------------------------------------------------------------------------------
function M.DrawGroups()
	if not window or not window:IsShown() then return end
	local whole = window.Lay(WIDTH, TOP + BODY + FOOT)
	local width = WIDTH - 2 * PAD - LEFT - GAP
	local listed, find = C_LFGList.HasActiveEntryInfo(), page == "find"
	room = whole - TOP - FOOT
	local x = PAD - 7
	local function Put(chip, y)
		chip:Show()
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
		x = x + chip:GetWidth() + 4
	end
	for i, own in ipairs(PAGES) do
		local text = own[1] == "list" and (listed and L["Your listing"] or InGroup() and L["List the group"]) or L[own[2]]
		window.pages[i].Set(text, page == own[1])
		Put(window.pages[i], -40)
	end
	if M.DB().people ~= "game" and FriendsFrame then Put(window.players, -40) else window.players:Hide() end
	window.state:SetText(listed and L["You are listed"] or "")
	x = PAD - 7
	for i, own in ipairs(kinds) do
		local chip = window.kinds[i] or UI.Chip(window, "", function(chip) window.PickKind(chip.id) end)
		window.kinds[i], chip.id = chip, own.id
		chip.Set(own.name, own.id == kind[page])
		Put(chip, -72)
	end
	for i = #kinds + 1, #window.kinds do window.kinds[i]:Hide() end
	window.left.Place(PAD, TOP, LEFT, room, FillPlaces())
	PaintPlaces()
	window.levels.Set(L["All levels"], M.AllLevels())
	window.right:SetShown(find)
	window.right.Place(PAD + LEFT + GAP, TOP, width, room, find and FillPeople() or 0)
	PaintPeople()
	window.form:SetShown(not find)
	if find then GiveBack() else DrawForm(width) end
	for _, button in ipairs({ window.search, window.whisper, window.invite }) do button:SetShown(find) end
	window.post:SetShown(not find)
	window.again:SetShown(find)
	window.state:SetPoint("TOPRIGHT", window, "TOPRIGHT", find and -PAD - window.again:GetWidth() - 10 or -PAD, -45)
	if find then
		window.again.SetUsable(not searching and kind.find ~= nil and not M.PeopleQuiet())
		window.off:Hide()
		local one = Chosen()
		window.search.Word(searching and L["Searching …"] or L["Search"])
		window.search.SetUsable(not searching and kind.find ~= nil)
		window.whisper.SetUsable(one ~= nil and one.name ~= nil and not one.self)
		window.invite.SetUsable(MayInvite(one))
	end
	window.none:SetShown(find and #people == 0)
	window.none:SetText(#kinds == 0 and L["The game has nothing to list right now."] or M.PeopleQuiet() and L["The game allows no messages right now."] or searching and L["Searching …"] or word
		or asked and L["Nobody is looking for this right now. List yourself, then others find you."] or L["Choose a kind above, or press “Search”."])
end

local function Fresh()
	ReadPlaces()
	M.DrawGroups()
end

-- ---- following the game's window --------------------------------------------------------------------------------------------------------------------------
function M.FollowGroups()
	local game = LFGParentFrame
	if not game then return end
	local open = game:IsShown()
	if not open then flipped, window.closed = false, false end
	local ours = M.DB().groups ~= "game" and not flipped
	UI.Unseen(game, ours)
	if not (ours and open) or window.closed then return window:Hide() end
	if not window:IsShown() then
		window:Show()
		word = nil
		ReadListing()
	end
	Fresh()
end

local function Close()
	if InCombatLockdown() then -- (the game's window may not be closed by us now; after the fight it is)
		window.closed = true
		return window:Hide()
	end
	HideUIPanel(LFGParentFrame)
end

local function CreateForm()
	local form = CreateFrame("Frame", nil, window)
	form.heads, form.roles, form.styles = {}, {}, {}
	for i = 1, 4 do form.heads[i] = UI.Text(form, "note", "muted") end
	for i, role in ipairs(ROLES) do
		form.roles[i] = UI.Chip(form, "", function()
			if InGroup() then
				if not InCombatLockdown() then UnitSetRole("player", role[1]) end
			else
				local roles = C_LFGListRoles.GetRoles()
				roles[role[4]] = not roles[role[4]]
				C_LFGListRoles.SetRoles({ tank = roles.tank, healer = roles.healer, dps = roles.dps })
			end
			M.DrawGroups()
		end)
	end
	form.poll = UI.SmallButton(form, L["Ask for the roles"], function() InitiateRolePoll() end)
	form.poll:SetPoint("TOPRIGHT", form, "TOPRIGHT", 0, -18)
	for i = 1, 4 do
		form.styles[i] = UI.Chip(form, "", function()
			style = i
			M.DrawGroups()
		end)
	end
	form.welcome = UI.Chip(form, "", function()
		welcome = not welcome
		M.DrawGroups()
	end)
	form.field = UI.Shape(form, "BACKGROUND", "button")
	UI.OnStyle(function() UI.Paint(form.field, "ink", 0.07) end)
	form.say = UI.Text(form, "note", "muted")
	return form
end

local function Create()
	window = M.Window("groups", Name, function() M.DrawGroups() end, Close)
	M.groups = window
	window.name:SetText(L["Group finder"])
	window.pages, window.kinds = {}, {}
	for i, own in ipairs(PAGES) do window.pages[i] = UI.Chip(window, "", function() Go(own[1]) end) end
	window.players = UI.Chip(window, L["Players"], function()
		if InCombatLockdown() then return end
		if not FriendsFrame:IsShown() then ToggleFriendsFrame(FRIEND_TAB_FRIENDS) end
		M.PeopleTab("who")
	end)
	window.state = UI.Text(window, "note", "mana")
	window.again = UI.SmallButton(window, L["Refresh"], function() Search(true) end)
	window.again:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -39)
	function window.PickKind(id)
		if page == "list" and not M.MayList() then return end
		if kind[page] ~= id then kind[page], picks[page] = id, {} end
		word = nil
		window.left.To(0)
		ReadPlaces()
		if page == "find" then Search() end
		M.DrawGroups()
	end
	window.left = M.Pane(window, PaintPlaces)
	window.right = M.Pane(window, PaintPeople)
	window.places, window.people = M.Pool(PlaceRow), M.Pool(PersonRow)
	window.none = UI.Text(window, "body", "muted")
	window.none:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + LEFT + GAP + 4, -TOP - 6)
	window.none:SetWidth(WIDTH - 2 * PAD - LEFT - GAP - 10)
	window.form = CreateForm()
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowGroups()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.levels = UI.Chip(window, "", function()
		SetCVar("disableSuggestedLevelActivityFilter", M.AllLevels() and "0" or "1")
		Fresh()
	end)
	window.levels:SetPoint("LEFT", window.game, "RIGHT", 8, 0)
	window.search = UI.SmallButton(window, L["Search"], function() Search() end, true)
	window.search:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.invite = UI.SmallButton(window, L["Invite"], function()
		local one = Chosen()
		if MayInvite(one) then C_PartyInfo.InviteUnit(one.name) end
	end)
	window.invite:SetPoint("RIGHT", window.search, "LEFT", -6, 0)
	window.whisper = UI.SmallButton(window, L["Whisper"], function() Whisper(Chosen()) end)
	window.whisper:SetPoint("RIGHT", window.invite, "LEFT", -6, 0)
	window.post = UI.SmallButton(window, "", Post, true)
	window.post:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.off = UI.SmallButton(window, L["Take it off"], function() C_LFGList.RemoveListing() end)
	window.off:SetPoint("RIGHT", window.post, "LEFT", -6, 0)
	window:HookScript("OnHide", function()
		GiveBack()
		GameTooltip:Hide()
	end)
end

local EVENTS = { "ADDON_LOADED", "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_FAILED", "LFG_LIST_SEARCH_RESULT_UPDATED", "LFG_LIST_ACTIVE_ENTRY_UPDATE", "LFG_LIST_ENTRY_CREATION_FAILED",
	"LFG_LIST_AVAILABILITY_UPDATE", "LFG_LIST_SHOW_SEARCH", "LFG_LIST_ROLE_UPDATE", "PLAYER_ROLES_ASSIGNED", "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED" }

local function Heard(event, first)
	if event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then
		searching, asked, word = false, true, nil
	elseif event == "LFG_LIST_SEARCH_FAILED" then
		searching, word = false, L["The search failed. Wait a moment and try again."]
	elseif event == "LFG_LIST_ENTRY_CREATION_FAILED" then
		word = L["The game didn't take it. Wait a moment and try again."]
	elseif event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" then
		word = nil
		ReadListing()
		if first and C_LFGList.HasActiveEntryInfo() then -- (newly listed: the game looks for the same at once, so show who else does)
			page, kind.find, picks.find = "find", kind.list, {}
			for id in pairs(picks.list) do picks.find[id] = true end
		end
	elseif event == "LFG_LIST_SHOW_SEARCH" and first then -- (a quest's or a map's "find a group")
		local info = first[1] and C_LFGList.GetActivityInfoTable(first[1])
		if info then
			page, kind.find, picks.find = "find", info.categoryID, {}
			for _, id in ipairs(first) do picks.find[id] = true end
		end
	end
end

function M.StartGroups()
	Create()
	local known, waiting = false, false
	local function Know() -- (the game loads its window when it is needed)
		if known or not LFGParentFrame then return end
		known = true
		LFGParentFrame:HookScript("OnShow", function() K.Safe(M.FollowGroups) end)
		LFGParentFrame:HookScript("OnHide", function() K.Safe(M.FollowGroups) end)
		LFGListingFrame.ActivityView:HookScript("OnShow", function() -- (the game places its field anew)
			if not loan then return end
			Note()
			M.DrawGroups()
		end)
		LFGListingComment.EditBox:HookScript("OnTextChanged", function() if loan then M.DrawGroups() end end)
		if LFGParentFrame:IsShown() then K.Safe(M.FollowGroups) end
	end
	Know()
	local watch = CreateFrame("Frame")
	for _, event in ipairs(EVENTS) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, first)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" then
			if not window.closed then return end
			window.closed = false
			return K.Safe(Close)
		end
		K.Safe(Heard, event, first)
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0.1, function() -- (several come at once)
			waiting = false
			if window:IsShown() then K.Safe(Fresh) end
		end)
	end)
end
