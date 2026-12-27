-- Changing the layer. The game has no command for it: one only moves by joining the group of somebody on another layer, and it tells
-- no addon which layer that is. So: with an addon for layers the button starts its search; else a card asks the guild or somebody of
-- the guild and the friends in the same zone. Their invitation is accepted, and the group left once the game has moved one.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WAIT, STAY, TRY = 90, 3, 25 -- (seconds: for an invitation, in the group after the change, in the group without one)
local ROWS, ROW, WIDE, PAD = 10, 36, 300, 12
local ADDONS = { { "/ls", "swap", "LayerSwap" }, { "/bulo", "switch", "Bulo Layer" }, { "/al", "switch", "AutoLayer" } } -- (their own commands)
local card, from
local wish -- { guid, name or nil: anybody of the guild, till, ours: their invitation was taken, joined }
local asked = 0
local rows = {}
local layer = { rows = rows }
Q.layer = layer

BINDING_NAME_KAELUI_LAYER = L["Change the layer"]

-- ---- who could help --------------------------------------------------------------------------------------------------------
-- The command of an installed addon for layers, and its name.
function layer.Other()
	for _, own in ipairs(ADDONS) do
		for key, run in pairs(SlashCmdList) do
			for i = 1, 5 do
				local word = _G["SLASH_" .. key .. i]
				if not word then break end
				if word:lower() == own[1] then return function() run(own[2]) end, own[3] end
			end
		end
	end
end

local function Plain(value) return value ~= nil and not issecretvalue(value) and value or nil end

-- Those of the guild and the friends who are in the same zone (layers belong to a zone).
function layer.People()
	local list, had, zone = {}, {}, GetRealZoneText()
	local me = UnitGUID("player")
	local function Add(guid, name, area, battle)
		guid, name = Plain(guid), Plain(name)
		if not name or Plain(area) ~= zone or guid == me or had[guid or name] then return end
		had[guid or name] = true
		list[#list + 1] = { guid = guid, name = name, short = Ambiguate(name, "none"), battle = battle }
	end
	for i = 1, (select(2, BNGetNumFriends())) or 0 do
		local friend = C_BattleNet.GetFriendAccountInfo(i)
		local game = friend and friend.gameAccountInfo
		if game and game.isOnline and game.wowProjectID == WOW_PROJECT_ID and game.factionName == UnitFactionGroup("player") then
			Add(game.playerGuid, game.characterName, game.areaName, friend.bnetAccountID)
		end
	end
	for i = 1, C_FriendList.IsLegacyFriendSystemEnabled() and C_FriendList.GetNumOnlineFriends() or 0 do
		local friend = C_FriendList.GetFriendInfoByIndex(i)
		if friend then Add(friend.guid, friend.name, friend.area) end
	end
	for i = 1, IsInGuild() and GetNumGuildMembers() or 0 do
		local name, _, _, _, _, area, _, _, online, _, _, _, _, phone, _, _, guid = GetGuildRosterInfo(i)
		if online and not phone then Add(guid, name, area) end
	end
	table.sort(list, function(a, b) return a.short < b.short end)
	return list
end

-- Why it cannot be done now.
function layer.Fault()
	if InCombatLockdown() or UnitAffectingCombat("player") then return L["Not while you are fighting."] end
	if UnitIsDeadOrGhost("player") then return L["Not while you are dead."] end
	if IsInInstance() then return L["In dungeons and raids there are no layers."] end
	if IsInGroup() and not wish then return L["You are in a group. Leave it first."] end
end

-- ---- the way over -----------------------------------------------------------------------------------------------------------
local function Say(text) K:Print(text) end

local function Leave()
	local own = wish
	wish = nil
	if own and own.ours and Q.DB().layerLeave and IsInGroup() and not IsInRaid() and not IsInInstance() then C_PartyInfo.LeaveParty() end
	if card and card:IsShown() then layer.Draw() end
end

local function Later(seconds, fn)
	local own = wish
	C_Timer.After(seconds, function() if own == wish then K.Safe(fn) end end)
end

local function Wish(guid, name)
	wish = { guid = guid, name = name, till = GetTime() + WAIT }
	Later(WAIT, function()
		if wish.ours then return end
		wish = nil
		Say(L["Nobody has invited you. Try somebody else."])
		if card and card:IsShown() then layer.Draw() end
	end)
	layer.Draw()
end

function layer.Ask(person)
	local fault = layer.Fault()
	if fault then return Say(fault) end
	local words = L["Hi! Could you invite me to your group for a moment? I would like to change the layer."]
	if person.battle then C_BattleNet.SendWhisper(person.battle, words) else C_ChatInfo.SendChatMessage(words, "WHISPER", nil, person.name) end
	Wish(person.guid, person.name)
end
function layer.AskGuild()
	local fault = layer.Fault()
	if fault then return Say(fault) end
	if GetTime() - asked < WAIT and asked > 0 then return end
	asked = GetTime()
	C_ChatInfo.SendChatMessage(L["Could somebody on another layer in %s invite me for a moment?"]:format(GetRealZoneText()), "GUILD")
	Wish()
end

-- Is this invitation the one that was asked for?
function layer.Awaits(guid, name)
	if not wish or wish.ours or GetTime() > wish.till or IsInGroup() then return false end
	guid, name = Plain(guid), Plain(name)
	if wish.guid and guid then return guid == wish.guid end
	if wish.name then return name ~= nil and (name == wish.name or name == Ambiguate(wish.name, "none")) end
	return guid ~= nil and IsPlayerInGuildFromGUID(guid)
end
Q.On("PARTY_INVITE_REQUEST", nil, function(name, _, _, _, _, _, _, guid)
	if not layer.Awaits(guid, name) or WillAcceptInviteRemoveQueues() then return end
	wish.ours = true
	Q.Accept()
end)
Q.On("GROUP_ROSTER_UPDATE", nil, function()
	if not wish or not wish.ours then return end
	if not IsInGroup() then
		if wish.joined then wish = nil end -- (left by hand, or sent out)
	elseif not wish.joined then
		wish.joined = true
		Later(TRY, function()
			if wish.moved then return end
			Say(L["The game has not moved you: probably you both were on the same layer, or you changed too often within the hour."])
			Leave()
		end)
	end
	if card and card:IsShown() then layer.Draw() end
end)
-- The game often waits a while before it moves one; its own button "Refresh now" does this.
Q.On("SHARD_TRANSFER_IMMINENT", nil, function()
	if wish and wish.ours and not wish.moved and not InCombatLockdown() then C_PlayerInteractionManager.ShardTransferConfirm() end
end)
Q.On("SHARD_TRANSFER", nil, function()
	if not wish or not wish.ours or wish.moved then return end
	wish.moved = true
	Say(L["You are on another layer now."])
	Later(STAY, Leave)
end)

-- ---- the card ---------------------------------------------------------------------------------------------------------------
local function Row(i)
	local row = CreateFrame("Button", nil, card)
	row:SetSize(WIDE, ROW)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.name, row.word = UI.Text(row, "body"), UI.Text(row, "note", "muted")
	row.name:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.name:SetWidth(WIDE - 120)
	row.name:SetWordWrap(false)
	row.word:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	function row.Paint() UI.Paint(row.back, "ink", row.hover and 0.12 or 0.04) end
	row:SetScript("OnEnter", function() row.hover = true row.Paint() end)
	row:SetScript("OnLeave", function() row.hover = false row.Paint() end)
	row:SetScript("OnClick", function() K.Safe(layer.Ask, row.person) end)
	rows[i] = row
	return row
end

function layer.Draw()
	if not card then return end
	local _, other = layer.Other()
	local list, fault = layer.People(), layer.Fault()
	local note = wish and (wish.moved and L["You are on another layer now."] or wish.joined and L["In the group: the game moves you in a moment."]
		or wish.name and L["Waiting for %s to invite you."]:format(Ambiguate(wish.name, "none")) or wish and L["Waiting for somebody of the guild to invite you."])
		or fault or L["You move when somebody on another layer takes you into a group. Which layer that is, the game keeps to itself."]
	card.note:SetText(note)
	card.note:SetTextColor(Style.Color(wish and "ink" or fault and "warn" or "muted"))
	local y = -PAD - 30 - card.note:GetStringHeight() - 12
	local function Put(button, shown)
		button:SetShown(shown)
		if not shown then return end
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, y)
		y = y - button:GetHeight() - 6
	end
	card.swap.label:SetText(L["Search with %s"]:format(other or ""))
	Put(card.swap, other ~= nil)
	Put(card.guild, IsInGuild() and true or false)
	card.guild.SetUsable(not wish and not fault)
	y = y - 6
	card.head:ClearAllPoints()
	card.head:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 4, y)
	card.head:SetText(#list > 0 and L["Ask somebody here"] or L["Nobody of your guild or friends is in this zone."])
	y = y - 22
	for i = 1, math.max(#rows, math.min(#list, ROWS)) do
		local row, person = rows[i] or Row(i), i <= ROWS and list[i] or nil
		row.person = person
		if person then
			row.name:SetText(person.short)
			row.word:SetText(wish and wish.name == person.name and L["Asked"] or L["Ask"])
			row.Paint()
		end
		Put(row, person ~= nil)
	end
	card.tip:ClearAllPoints()
	card.tip:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 4, y - 4)
	card.tip:SetShown(other == nil)
	if not other then y = y - card.tip:GetStringHeight() - 6 end
	card:SetHeight(-y + PAD)
end

local function Create()
	card = UI.Panel(UIParent, WIDE + 2 * PAD, 200, "DIALOG", "menu")
	layer.card = card
	card:SetClampedToScreen(true)
	card.title, card.note, card.head, card.tip = UI.Text(card, "name"), UI.Text(card, "note", "muted"), UI.Text(card, "note", "muted"), UI.Text(card, "note", "muted")
	card.title:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 4, -PAD)
	card.title:SetText(L["Change the layer"])
	card.note:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 4, -PAD - 26)
	card.tip:SetText(L["Quicker with an addon for layers, such as LayerSwap: its users invite each other. Once it is installed, this button starts its search."])
	for _, text in ipairs({ card.note, card.tip }) do
		text:SetWidth(WIDE - 8)
		text:SetJustifyH("LEFT")
	end
	card.swap = UI.Button(card, "", function() layer.Swap() end, true)
	card.guild = UI.Button(card, L["Ask in guild chat"], function() K.Safe(layer.AskGuild) end)
	for _, button in ipairs({ card.swap, card.guild }) do button:SetSize(WIDE, 30) end
	card:SetScript("OnShow", function()
		for _, event in ipairs({ "GLOBAL_MOUSE_DOWN", "PLAYER_REGEN_DISABLED", "GUILD_ROSTER_UPDATE", "FRIENDLIST_UPDATE" }) do card:RegisterEvent(event) end
	end)
	card:SetScript("OnHide", function() card:UnregisterAllEvents() end)
	card:SetScript("OnEvent", function(_, event)
		if event == "GUILD_ROSTER_UPDATE" or event == "FRIENDLIST_UPDATE" then return K.Safe(layer.Draw) end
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
end

function layer.Swap()
	local run = layer.Other()
	if not run then return end
	local fault = layer.Fault()
	if fault then return Say(fault) end
	if card then card:Hide() end
	run()
end

-- A click: the search of an addon for layers, if there is one. The right button, or without such an addon: the card.
function K:PickLayer(button, which)
	if card and card:IsShown() then return card:Hide() end
	if which ~= "RightButton" and layer.Other() then return layer.Swap() end
	if InCombatLockdown() then return UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.3, 0.3) end
	if not card then Create() end
	from = button
	if IsInGuild() then C_GuildInfo.GuildRoster() end
	layer.Draw()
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
