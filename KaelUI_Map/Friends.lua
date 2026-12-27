-- In the line under the map: how many friends are online. The mouse shows who, a click opens the friends list. The game's
-- own yellow button beside the chat goes away for it.
local _, M = ...
local K = KaelUI
local L = K.L
local Style = K.Style

local MOST = 20 -- (names in the tooltip)
local button

local function OldList() return C_FriendList.IsLegacyFriendSystemEnabled() and C_FriendList.GetNumOnlineFriends() or 0 end

local function Online()
	local _, battle = BNGetNumFriends()
	return (battle or 0) + OldList(), battle or 0
end

function M.DrawFriends()
	local count = Online()
	button.value:SetText(count)
	button.value:SetTextColor(Style.Color(count > 0 and "ink" or "muted"))
	button.Draw()
end

local function Tooltip()
	local count, battle = Online()
	GameTooltip:SetText(L["Friends online: %d"]:format(count))
	local r, g, b = Style.Color("muted")
	for i = 1, math.min(battle, MOST) do -- (those online come first)
		local friend = C_BattleNet.GetFriendAccountInfo(i)
		local game = friend and friend.gameAccountInfo
		if game then GameTooltip:AddDoubleLine(friend.accountName, game.characterName or game.richPresence, 1, 1, 1, r, g, b) end
	end
	for i = 1, math.min(OldList(), MOST) do
		local friend = C_FriendList.GetFriendInfoByIndex(i)
		if friend then GameTooltip:AddDoubleLine(friend.name, friend.area, 1, 1, 1, r, g, b) end
	end
	GameTooltip:AddLine(L["Click: friends list"], r, g, b)
end

function M.CreateFriends()
	button = M.Figure("map_friends", Tooltip, "Button")
	M.friends = button
	button:SetPoint("RIGHT", M.row.free, "LEFT", -6, 0)
	button:SetScript("OnClick", function() ToggleFriendsFrame(FRIEND_TAB_FRIENDS) end)
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "FRIENDLIST_UPDATE", "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE", "BN_FRIEND_LIST_SIZE_CHANGED",
		"BN_CONNECTED", "BN_DISCONNECTED" }) do button:RegisterEvent(event) end
	button:SetScript("OnEvent", function() K.Safe(M.DrawFriends) end)
	M.DrawFriends()

	if QuickJoinToastButton then
		local attic = CreateFrame("Frame")
		attic:Hide()
		QuickJoinToastButton:SetParent(attic)
		QuickJoinToastButton:HookScript("OnShow", function() QuickJoinToastButton:SetParent(attic) end) -- (after a cinematic the game takes it back)
	end
end
