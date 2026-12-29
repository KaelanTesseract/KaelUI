-- While somebody's name is written: who it may be, in a list under the field. Our own characters, friends, the guild and who
-- got letters before; the names come from the game's own completion, the look is ours. Arrow keys and Enter, or a click.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local MOST, ROW, EDGE = 8, 26, 5
local WORDS = { own = "Own character", friend = "Friend", guild = "Guild", other = "Known" }
local COLORS = { own = "xp", friend = "mana", guild = "rep", other = "muted" }
local RANK = { own = 1, friend = 2, guild = 3, other = 4 }
local field, list, onPick
local rows, chosen = {}, 1

-- The part of a player's GUID that names the realm.
local function Realm(guid) return (guid or ""):match("^Player%-(%w+)%-") end

local function Kind(priority)
	local P = Enum.AutoCompletePriority
	if priority == P.AccountCharacter or priority == P.AccountCharacterSameRealm then return "own" end
	return priority == P.Friend and "friend" or priority == P.Guild and "guild" or "other"
end

-- typed: begins the first or the last name.
local function Fits(name, typed)
	name = K.Lower(name)
	return name:sub(1, #typed) == typed or name:find(" " .. typed, 1, true) ~= nil
end

-- { name, kind }, the nearest first.
function M.Suggest(text)
	local typed, found, at = K.Lower(strtrim(text)), {}, {}
	if typed == "" then return found end
	local me, realm = K.State.FullName("player"), Realm(UnitGUID("player"))
	local function Add(name, kind)
		if not name or name == "" or issecretvalue(name) or name == me then return end
		local had = at[name]
		if had then
			if RANK[kind] < RANK[had.kind] then had.kind = kind end
			return
		end
		at[name] = { name = name, kind = kind }
		found[#found + 1] = at[name]
	end
	for _, char in ipairs(K.State.Characters()) do
		if Realm(char.guid) == realm and Fits(char.name, typed) then Add(char.name, "own") end
	end
	local flags = Enum.AutoCompleteEntryFlag
	local all = bit.bor(flags.InGroup, flags.InGuild, flags.Friend, flags.InteractedWith, flags.Online, flags.InAOI, flags.AccountCharacter, flags.RecentPlayer)
	for _, one in ipairs(C_AutoComplete.GetAutoCompleteResults(text, 3 * MOST, #text, true, all, flags.Bnet)) do Add(Ambiguate(one.name, "mail"), Kind(one.priority)) end
	-- The game leaves out Battle.net friends: the character they are on now, if it can get our letters.
	for i = 1, (BNGetNumFriends()) do
		local friend = C_BattleNet.GetFriendAccountInfo(i)
		local game = friend and friend.gameAccountInfo
		if game and game.isOnline and game.wowProjectID == WOW_PROJECT_ID and Realm(game.playerGuid) == realm and game.factionName == UnitFactionGroup("player")
			and game.characterName and not issecretvalue(game.characterName) and Fits(game.characterName, typed) then Add(game.characterName, "friend") end
	end
	for _, name in ipairs(K:GetShared("Mail").names or {}) do if Fits(name, typed) then Add(name, "other") end end
	table.sort(found, function(a, b)
		if a.kind ~= b.kind then return RANK[a.kind] < RANK[b.kind] end
		return a.name < b.name
	end)
	for i = #found, MOST + 1, -1 do found[i] = nil end
	if #found == 1 and K.Lower(found[1].name) == typed then found[1] = nil end -- (it stands there already)
	return found
end

local function Mark()
	for i, row in ipairs(rows) do UI.Paint(row.back, "ink", i == chosen and 0.12 or 0) end
end

function M.HideNames() if list then list:Hide() end end

local function Pick(one)
	M.HideNames()
	field:SetText(one.name)
	field:SetCursorPosition(#one.name)
	onPick()
end

local function Row(i)
	local row = CreateFrame("Button", nil, list)
	row:SetHeight(ROW)
	row:SetPoint("TOPLEFT", list, "TOPLEFT", EDGE, -EDGE - (i - 1) * ROW)
	row:SetPoint("RIGHT", list, "RIGHT", -EDGE, 0)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.kind = UI.Text(row, "note", "muted")
	row.kind:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.name:SetPoint("RIGHT", row.kind, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:SetScript("OnEnter", function() chosen = i; Mark() end)
	row:SetScript("OnClick", function() Pick(row.one) end)
	return row
end

function M.DrawNames()
	local found = M.Suggest(field:GetText())
	if #found == 0 then return M.HideNames() end
	chosen = 1
	for i = 1, math.max(#found, #rows) do
		rows[i] = rows[i] or Row(i)
		local row, one = rows[i], found[i]
		row.one = one
		row:SetShown(one ~= nil)
		if one then
			row.name:SetText(one.name)
			row.kind:SetText(L[WORDS[one.kind]])
			row.kind:SetTextColor(Style.Color(COLORS[one.kind]))
		end
	end
	list.count = #found
	list:SetSize(field:GetWidth(), #found * ROW + 2 * EDGE)
	list:SetFrameLevel(field:GetFrameLevel() + 20)
	list:Show()
	Mark()
end

-- Gives a field the list. next: the field to go on with.
function M.NamesFor(own, page, next)
	field = own
	onPick = function() next:SetFocus() end
	list = UI.Panel(page, 200, 40, "HIGH", "menu")
	list:SetPoint("TOPLEFT", field, "BOTTOMLEFT", 0, -3)
	list.rows = rows
	M.names = list
	field:SetAltArrowKeyMode(false) -- (else the arrows belong to the character)
	field:HookScript("OnTextChanged", function(_, byHand) if byHand then K.Safe(M.DrawNames) else M.HideNames() end end)
	field:HookScript("OnEditFocusLost", M.HideNames)
	field:SetScript("OnArrowPressed", function(_, key)
		if not list:IsShown() or key ~= "UP" and key ~= "DOWN" then return end
		chosen = (chosen - 1 + (key == "DOWN" and 1 or -1)) % list.count + 1
		Mark()
	end)
	local function Take()
		if list:IsShown() then Pick(rows[chosen].one) else next:SetFocus() end
	end
	field:SetScript("OnEnterPressed", Take)
	field:SetScript("OnTabPressed", Take)
	field:SetScript("OnEscapePressed", function()
		if list:IsShown() then M.HideNames() else field:ClearFocus() end
	end)
end
