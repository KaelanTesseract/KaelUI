-- In a group: invitations, resurrections, duels, and gear about to break.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

-- ---- invitations -------------------------------------------------------------------------------------------------------
local accepted = false
function Q.Accept()
	accepted = true
	AcceptGroup()
end
Q.On("PARTY_INVITE_REQUEST", "invites", function(_, tank, healer, damage, _, _, _, guid, session)
	if tank or healer or damage or session or Q.layer.Awaits(guid) or WillAcceptInviteRemoveQueues() or not Q.Knows(guid) then return end
	Q.Accept()
end)
-- The game's question stays until one is in the group; closed any earlier it would decline.
Q.On("GROUP_ROSTER_UPDATE", nil, function()
	if not accepted or not IsInGroup() then return end
	accepted = false
	K:AfterCombat(function()
		local _, dialog = StaticPopup_Visible("PARTY_INVITE")
		if dialog and IsInGroup() then dialog:Hide() end
	end)
end)

-- ---- resurrections ------------------------------------------------------------------------------------------------------
local ASKS = { "RESURRECT", "RESURRECT_NO_SICKNESS", "RESURRECT_NO_TIMER" }

local function Asked()
	for _, name in ipairs(ASKS) do if StaticPopup_Visible(name) then return true end end
	return false
end

local function UnitOf(name)
	for i = 1, GetNumGroupMembers() do
		local unit = (IsInRaid() and "raid" or "party") .. i
		local first, second = UnitName(unit)
		if first and not issecretvalue(first) and (first == name or second and not issecretvalue(second) and (first .. " " .. second == name or first .. "-" .. second == name)) then return unit end
	end
end

local waiting = 0
Q.On("RESURRECT_REQUEST", "raise", function(name)
	if issecretvalue(name) then return end
	waiting = waiting + 1
	local mine, tries = waiting, 0
	local function Look()
		if mine ~= waiting or not Q.DB().raise or not UnitIsDeadOrGhost("player") then return end
		tries = tries + 1
		if tries > 60 or tries > 1 and not Asked() then return end -- (over, or answered by hand)
		local unit = UnitOf(name)
		if not unit then return end
		local fights = UnitAffectingCombat(unit)
		if not issecretvalue(fights) and not fights and GetCorpseRecoveryDelay() <= 0 then return AcceptResurrect() end
		C_Timer.After(1, function() K.Safe(Look) end)
	end
	Look()
end)

-- ---- duels ---------------------------------------------------------------------------------------------------------------
-- The guild's list isn't there after the login until somebody asks for it.
local function Unread()
	if not IsInGuild() or GetNumGuildMembers() > 0 then return false end
	C_GuildInfo.GuildRoster()
	return true
end
Q.On("PLAYER_ENTERING_WORLD", "duels", Unread)
Q.On("DUEL_REQUESTED", "duels", function(name)
	if Q.Knows(nil, name) then return end
	if Unread() then return end -- (perhaps someone of the guild: the question stays)
	CancelDuel()
	if name and not issecretvalue(name) then K:Print(L["Duel with %s declined."]:format(name)) end
end)

-- ---- gear -----------------------------------------------------------------------------------------------------------------
local LOW, STEP = 0.25, 0.1
local card
local hushed = 1 -- (clicked away at this much: again once it is a good deal less)

local function Lowest()
	local least = 1
	for slot = 1, 18 do
		local now, most = GetInventoryItemDurability(slot)
		if now and most and most > 0 then least = math.min(least, now / most) end
	end
	return least
end

function Q.DrawWear()
	local least = Lowest()
	if least > LOW then hushed = 1 end
	card:SetShown(Q.DB().wear and least <= LOW and (hushed == 1 or least <= hushed - STEP or least == 0 and hushed > 0) and not InCombatLockdown())
	card.least = least
	card.text:SetText(least == 0 and L["Something you wear is broken"] or L["Your gear is wearing out: %d %%"]:format(math.max(1, math.floor(least * 100))))
	card.text:SetTextColor(Style.Color(least == 0 and "bad" or "warn"))
	card:SetWidth(card.text:GetStringWidth() + 32)
end

function Q.CreateWear()
	card = CreateFrame("Button", nil, UIParent)
	Q.wear = card
	card:Hide()
	card:SetHeight(32)
	card:SetFrameStrata("MEDIUM")
	local back = UI.Shape(card, "BACKGROUND", "button")
	back:SetAllPoints(card)
	card.text = UI.Text(card, "note", "warn")
	card.text:SetPoint("CENTER", card, "CENTER", 0, 0)
	UI.OnStyle(function() UI.Paint(back, "card", 0.95) end)
	card:SetScript("OnClick", function()
		hushed = card.least
		card:Hide()
	end)
	K:RegisterMover(card, "wear", L["Gear about to break"], { "TOP", "TOP", 0, -144 })
	Q.DrawWear()
end

for _, event in ipairs({ "UPDATE_INVENTORY_DURABILITY", "PLAYER_REGEN_ENABLED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" }) do Q.On(event, nil, Q.DrawWear) end
Q.On("PLAYER_REGEN_DISABLED", nil, function() card:Hide() end)
