-- What the helpers share. Each is off until switched on, and asks for its switch every time.
local _, Q = ...
local K = KaelUI

local on = {} -- event -> { { key, fn }, ... }

function Q.DB() return K:GetDB("QoL") end

-- fn runs at the event while the switch key is on; without a key always.
function Q.On(event, key, fn)
	on[event] = on[event] or {}
	table.insert(on[event], { key = key, fn = fn })
end

function Q.Start()
	local watch = CreateFrame("Frame")
	for event in pairs(on) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, ...)
		for _, own in ipairs(on[event]) do
			if not own.key or Q.DB()[own.key] then K.Safe(own.fn, ...) end
		end
	end)
end

-- Is it a friend, a Battle.net friend or someone of the guild? guid or name, whichever is known.
function Q.Knows(guid, name)
	if guid then
		if issecretvalue(guid) then return false end
		if C_FriendList.IsFriend(guid) or IsPlayerInGuildFromGUID(guid) then return true end
		local account = C_BattleNet.GetAccountInfoByGUID(guid)
		return account ~= nil and account.isFriend == true
	end
	if not name or issecretvalue(name) then return false end
	if C_FriendList.GetFriendInfo(name) then return true end
	for i = 1, IsInGuild() and GetNumGuildMembers() or 0 do
		local member = GetGuildRosterInfo(i)
		if member and Ambiguate(member, "none") == name then return true end
	end
	for i = 1, (BNGetNumFriends()) do
		local friend = C_BattleNet.GetFriendAccountInfo(i)
		local game = friend and friend.gameAccountInfo
		if game and game.characterName and not issecretvalue(game.characterName) and game.characterName == name then return true end
	end
	return false
end
