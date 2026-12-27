-- A library book nearby that this character doesn't have yet: a card with its name, how far it is and a button that sends the arrow
-- of Way.lua there. A book is done once its quest is handed in or it lies in the bags or the bank; the game tells both for each
-- character. One that was seen in the bags stays done even while the bank is closed.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local OFTEN, LEAVE = 1, 1.25 -- (seconds between two looks; the card goes at so many times the distance it comes at)
local WIDE, HIGH, ICON, PAD = 340, 92, 34, 12
local hints -- how to spot a book, in the words of the chosen language (known only once the addon runs)
local function Hint(kind)
	hints = hints or {
		tower = L["At the top of the tower"], table = L["Inside, on a table"], table_out = L["On a table outside the cave"], shelf = L["Inside, on a shelf"], up = L["Inside, upstairs"],
		inside = L["Inside, on the floor"], ground = L["On the ground"], cave = L["In the cave"], deep = L["Deep in the cave, before the dungeon"], crypt = L["Down in the crypt"],
		tent = L["At the tent"], temple = L["On top of the temple"], mountain = L["Inside the mountain"], box = L["On a box"], ruin = L["In the ruined house"], stone = L["A painted stone"],
		rig = L["In the control room at the top"], barrel = L["In the small hut, on a barrel"], stairs = L["In the ruins, down the stairs"], hut = L["In the largest hut, on the floor"],
		tunnel = L["In the tunnel, by the bridge"],
	}
	return hints[kind]
end
local card, runner
local skipped, asked = {}, {} -- (sent away or already led to: not again until the next login)
local shown, demo
local due = 0
local books = { watchers = {} }
Q.books = books

local function DB() return K:GetDB("Books") end

-- ---- which are missing -----------------------------------------------------------------------------------------------------
local function Kept()
	local all, me = K:GetShared("books"), UnitGUID("player")
	all[me] = all[me] or {}
	return all[me]
end

-- "handed": given to the librarian; "carried": in the bags or the bank; nothing: still out there.
function books.State(book)
	local item, kept = book[1], Kept()
	if C_QuestLog.IsQuestFlaggedCompleted(book[2]) then
		kept[item] = nil
		return "handed"
	end
	if C_Item.GetItemCount(item, true) > 0 then kept[item] = true end
	return kept[item] and "carried" or nil
end

function books.Name(book)
	local name = C_Item.GetItemNameByID(book[1])
	if not name and not asked[book[1]] then
		asked[book[1]] = true
		C_Item.RequestLoadItemDataByID(book[1])
	end
	return name or book[6]
end

-- The places of a book, once the game knows its maps.
local function Spots(book)
	if book.spots then return book.spots end
	local list = { Q.way.Spot(book[3], book[4] / 100, book[5] / 100) }
	if list[1] then list[1].hint, list[1].map = Hint(book[7]), book[3] end
	local also = book.also
	local more = also and Q.way.Spot(also[1], also[2] / 100, also[3] / 100)
	if more then
		more.hint, more.map = Hint(also[4]), also[1]
		list[#list + 1] = more
	end
	if #list == (also and 2 or 1) then book.spots = list end
	return list
end

-- The nearer place of a book and how far it is; no distance to another continent.
function books.Where(book, n, w, cont)
	local best, least
	for _, spot in ipairs(Spots(book)) do
		local far = n and spot.cont == cont and math.sqrt((spot.n - n) ^ 2 + (spot.w - w) ^ 2) or nil
		if not best or far and (not least or far < least) then best, least = spot, far end
	end
	return best, least
end

local function Nearest()
	local n, w, cont = Q.way.Me()
	if not n then return end
	local best, where, least
	for _, book in ipairs(Q.BOOKS) do
		if not skipped[book[1]] then
			local spot, far = books.Where(book, n, w, cont)
			local reach = DB().reach * (book == shown and LEAVE or 1)
			if far and far <= reach and (not least or far < least) and not books.State(book) then best, where, least = book, spot, far end
		end
	end
	return best, where, least
end

-- ---- the card --------------------------------------------------------------------------------------------------------------
local function Create()
	card = CreateFrame("Frame", nil, UIParent)
	books.card = card
	card:Hide()
	card:SetSize(WIDE, HIGH)
	card:SetFrameStrata("MEDIUM")
	card:EnableMouse(true)
	local back = UI.Shape(card, "BACKGROUND", "card")
	back:SetAllPoints(card)
	card.icon = card:CreateTexture(nil, "ARTWORK")
	card.icon:SetSize(ICON, ICON)
	card.icon:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD)
	card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	card.name, card.note = UI.Text(card, "body"), UI.Text(card, "note", "muted")
	card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10, -1)
	card.note:SetPoint("BOTTOMLEFT", card.icon, "BOTTOMRIGHT", 10, 0)
	for _, text in ipairs({ card.name, card.note }) do
		text:SetWidth(WIDE - ICON - 2 * PAD - 10)
		text:SetWordWrap(false)
	end
	card.go = UI.Button(card, L["Show me the way"], function() books.Go(shown) end, true)
	card.go:SetSize(WIDE - 2 * PAD - 98, 26)
	card.go:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", PAD, PAD - 2)
	card.off = UI.Button(card, L["Not now"], function() books.Skip() end)
	card.off:SetSize(90, 26)
	card.off:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -PAD, PAD - 2)
	UI.OnStyle(function() UI.Paint(back, "card", 0.95) end)
	K:RegisterMover(card, "books", L["Book nearby"], { "TOP", "TOP", 0, -46 }, function() return DB().size end)
end

local function Fill(book, spot, far)
	card.icon:SetTexture(C_Item.GetItemIconByID(book[1]))
	card.name:SetText(books.Name(book))
	card.note:SetText(L["%d yd"]:format(far + 0.5) .. "  –  " .. (spot.hint or ""))
end

-- Not while something else counts: a fight, a flight, death, a dungeon (which tells no positions anyway).
local function Busy() return UnitAffectingCombat("player") or UnitOnTaxi("player") or UnitIsDeadOrGhost("player") or IsInInstance() end

function books.Look()
	due = OFTEN
	if demo then
		Fill(Q.BOOKS[1], { hint = Hint("tower") }, 120)
		return card:Show()
	end
	local book, spot, far
	if DB().on and not Busy() then book, spot, far = Nearest() end
	if book then
		Fill(book, spot, far)
		if book ~= shown and DB().sound == "game" then PlaySound(SOUNDKIT.MAP_PING) end
	end
	shown = book
	card:SetShown(book ~= nil)
end

function books.Skip()
	if demo then demo = nil elseif shown then skipped[shown[1]] = true end
	books.Look()
end

-- The arrow leads to a book until it is taken. False: it lies on another continent.
function books.Go(book)
	if demo or not book then
		demo = nil
		return books.Look()
	end
	local n, w, cont = Q.way.Me()
	local spot, far = books.Where(book, n, w, cont)
	if not far then return false end
	skipped[book[1]] = true
	books.goal = book
	Q.way.Own({ key = "book" .. book[1], name = books.Name(book), cont = spot.cont, n = spot.n, w = spot.w })
	books.Look()
	return true
end

function books.Stop(book)
	Q.way.Own(nil, "book" .. book[1])
	books.goal = nil
end

-- The arrow has done its work once the book is taken.
local function Taken()
	if books.goal and books.State(books.goal) then
		Q.way.Own(nil, "book" .. books.goal[1])
		books.goal = nil
	end
	books.Look()
	for _, fn in ipairs(books.watchers) do fn() end
end

K:RegisterModule("Books", {
	defaults = { on = true, reach = 200, sound = "game", size = 1 },
	OnEnable = function()
		Create()
		runner = CreateFrame("Frame")
		books.runner = runner
		runner:SetScript("OnUpdate", function(_, elapsed)
			due = due - elapsed
			if due <= 0 then K.Safe(books.Look) end
		end)
		local watch, waiting = CreateFrame("Frame"), false
		for _, event in ipairs({ "BAG_UPDATE_DELAYED", "QUEST_TURNED_IN", "PLAYER_REGEN_DISABLED" }) do watch:RegisterEvent(event) end
		watch:SetScript("OnEvent", function(_, event)
			if event == "PLAYER_REGEN_DISABLED" then return card:Hide() end
			if waiting then return end
			waiting = true
			C_Timer.After(0.3, function()
				waiting = false
				K.Safe(Taken)
			end)
		end)
		books.ready, due = true, 3 -- (the login has enough to do)
		runner:SetShown(DB().on)
	end,
})

function K:RedrawBooks()
	if not books.ready then return end
	K:NudgePosition("books", 0, 0)
	runner:SetShown(DB().on or demo ~= nil)
	books.Look()
end
function K:ShowBookExample()
	demo = not demo or nil
	K:RedrawBooks()
end

-- All of them for the settings: the missing ones first, the nearest at the top.
function K:ListBooks()
	local n, w, cont = Q.way.Me()
	local list, have = {}, 0
	for _, book in ipairs(Q.BOOKS) do
		local spot, far = books.Where(book, n, w, cont)
		local info = spot and C_Map.GetMapInfo(spot.map)
		local state = books.State(book)
		if state then have = have + 1 end
		list[#list + 1] = { book = book, name = books.Name(book), state = state, far = far, leads = not state and Q.way.Leads("book" .. book[1]), zone = info and info.name or "", hint = spot and spot.hint or "", icon = C_Item.GetItemIconByID(book[1]) }
	end
	local order = { carried = 2, handed = 3 }
	table.sort(list, function(a, b)
		local x, y = order[a.state] or 1, order[b.state] or 1
		if x ~= y then return x < y end
		if (a.far or math.huge) ~= (b.far or math.huge) then return (a.far or math.huge) < (b.far or math.huge) end
		return a.book[1] < b.book[1]
	end)
	return list, have
end
function K:GoToBook(book) return books.Go(book) end
function K:WatchBooks(fn) books.watchers[#books.watchers + 1] = fn end
