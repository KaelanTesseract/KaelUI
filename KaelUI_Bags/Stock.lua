-- What every character has: bags, bank and what is worn, and the guild banks, each as last seen. The game only tells what the
-- character played now has, so it is written down whenever something changed. K:WhoHas(item) is what the tooltips ask.
local _, B = ...
local K = KaelUI
local L = K.L

local WORN = 19 -- (inventory slots)
local GUILD_SLOTS = 98
local dirty, soon = false, false

-- { chars = { GUID -> { name, realm, class, time, bags, worn } }, guilds = { key -> { name, time, bags } } }, bags as in Bank.lua.
local function Saved(part)
	local all = K:GetShared("Stock")
	all[part] = type(all[part]) == "table" and all[part] or {}
	return all[part]
end

-- ---- writing down -----------------------------------------------------------------------------------------------
local function Worn()
	local items = {}
	for slot = 1, WORN do
		local id = GetInventoryItemID("player", slot)
		if id then
			local link = GetInventoryItemLink("player", slot)
			items[slot] = { id = id, count = 1, quality = GetInventoryItemQuality("player", slot), icon = GetInventoryItemTexture("player", slot), name = link and link:match("%[(.-)%]"), link = link, bound = true }
		end
	end
	return { { id = 1, name = L["Worn"], size = WORN, items = items } }
end

function B.SaveStock()
	dirty = false
	local found = B.Scan()
	if #found.items == 0 then return end -- (not there yet, or no longer: a hearthstone at least is always there)
	local guid = UnitGUID("player")
	Saved("chars")[guid] = { name = UnitName("player"), realm = GetRealmName(), class = select(2, UnitClass("player")), time = time(), bags = B.Pack(found), worn = Worn() }
end

local function Changed()
	dirty = true
	if soon then return end
	soon = true
	C_Timer.After(1, function()
		soon = false
		if dirty and not InCombatLockdown() then K.Safe(B.SaveStock) end
		if B.other:IsShown() then K.Safe(B.DrawOther) end
	end)
end

-- The guild bank: the game knows a tab only once it was asked for, so all one may see are asked for, one after the other.
local asked = {}
local function AskGuild()
	asked = {}
	local list = {}
	for tab = 1, GetNumGuildBankTabs() do if select(3, GetGuildBankTabInfo(tab)) then list[#list + 1] = tab end end
	for i, tab in ipairs(list) do
		C_Timer.After(0.4 * i, function()
			if not B.trading[Enum.PlayerInteractionType.GuildBanker] then return end
			asked[tab] = true
			QueryGuildBankTab(tab)
		end)
	end
end

function B.SaveGuild()
	local name, _, _, realm = GetGuildInfo("player")
	if not name then return end
	local key = name .. "-" .. (realm or GetRealmName())
	local was, bags = {}, {}
	for _, bag in ipairs(Saved("guilds")[key] and Saved("guilds")[key].bags or {}) do was[bag.id] = bag end
	for tab = 1, GetNumGuildBankTabs() do
		local title, _, see = GetGuildBankTabInfo(tab)
		if see then
			local items, some = {}, false
			for slot = 1, GUILD_SLOTS do
				local icon, count, _, _, quality = GetGuildBankItemInfo(tab, slot)
				local link = icon and GetGuildBankItemLink(tab, slot)
				local id = link and C_Item.GetItemInfoInstant(link)
				if id then items[slot], some = { id = id, count = count, quality = quality, icon = icon, name = link:match("%[(.-)%]"), link = link }, true end
			end
			-- (an empty one is only believed if it was asked for)
			bags[#bags + 1] = (some or asked[tab]) and { id = tab, name = title and title ~= "" and title or GUILDBANK_TAB_NUMBER:format(tab), size = GUILD_SLOTS, plain = true, items = items } or was[tab]
		end
	end
	if #bags > 0 then Saved("guilds")[key] = { name = name, time = time(), bags = bags } end
end

-- ---- asking -----------------------------------------------------------------------------------------------------
-- Everyone something is known of, this character first: { key, name, class, time, parts = { bags, bank, worn } }, then the
-- account's bank and the guilds with parts = { bank }.
function B.Owners()
	local list, me, banks = {}, UnitGUID("player"), K:GetShared("banks")
	for guid, own in pairs(Saved("chars")) do
		local bank = banks[guid]
		list[#list + 1] = { key = guid, name = K.NameOf(guid, own.name), class = own.class, time = own.time, mine = guid == me, parts = { bags = own.bags, bank = bank and bank.bags, worn = own.worn }, bankTime = bank and bank.time }
	end
	table.sort(list, function(a, b)
		if a.mine ~= b.mine then return a.mine end
		if a.name ~= b.name then return a.name < b.name end
		return a.key < b.key
	end)
	if banks.account then list[#list + 1] = { key = "account", name = L["Account bank"], time = banks.account.time, parts = { bank = banks.account.bags } } end
	local guilds = {}
	for key, own in pairs(Saved("guilds")) do guilds[#guilds + 1] = { key = key, name = own.name, time = own.time, guild = true, parts = { bank = own.bags } } end
	table.sort(guilds, function(a, b) return a.key < b.key end)
	for _, own in ipairs(guilds) do list[#list + 1] = own end
	return list
end

function B.Forget(own)
	if own.guild then Saved("guilds")[own.key] = nil return end
	if own.key ~= "account" then Saved("chars")[own.key] = nil end
	K:GetShared("banks")[own.key] = nil
end

-- How many of each thing lie in some bags; kept until they are written down anew (then they are another table).
local counts = setmetatable({}, { __mode = "k" })
local function CountOf(bags, id)
	if not bags then return 0 end
	local count = counts[bags]
	if not count then
		count = {}
		counts[bags] = count
		for _, bag in ipairs(bags) do for _, item in pairs(bag.items) do count[item.id] = (count[item.id] or 0) + (item.count or 1) end end
	end
	return count[id] or 0
end

-- { { name, class, bags, bank, worn, all }, ... }, and how many altogether.
function K:WhoHas(id)
	local list, total = {}, 0
	for _, own in ipairs(B.Owners()) do
		local parts = own.parts
		local one = { name = own.name, class = own.class, mine = own.mine, bags = CountOf(parts.bags, id), bank = CountOf(parts.bank, id), worn = CountOf(parts.worn, id) }
		one.all = one.bags + one.bank + one.worn
		if one.all > 0 then list[#list + 1], total = one, total + one.all end
	end
	return list, total
end

function B.StartStock()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "GUILDBANKBAGSLOTS_CHANGED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" }) do watch:RegisterEvent(event) end
	local guild = false
	watch:SetScript("OnEvent", function(_, event, with)
		if event == "PLAYER_LOGOUT" then
			if dirty then K.Safe(B.SaveStock) end
		elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
			if guild then return end
			guild = true
			C_Timer.After(0.5, function()
				guild = false
				K.Safe(B.SaveGuild)
			end)
		elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
			if with == Enum.PlayerInteractionType.GuildBanker then C_Timer.After(0.5, function() K.Safe(AskGuild) end) end
		elseif event ~= "PLAYER_REGEN_ENABLED" or dirty then
			Changed()
		end
	end)
end
