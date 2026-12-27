-- The guild bank for the tests. G.vault.tabs[i] = { name, see, put, left, note, items = { [slot] = { id, count, quality, name, class, locked } }, log = { { kind, who, link, count, from, to, y, m, d, h } } };
-- what lies in a tab is known only once it was asked for. .money, .limit (-1: all), .mayTake, .gold = { { kind, who, amount, y, m, d, h } }
return function(G)
	local W = G.W
	local known, current = {}, 1
	G.vault = { tabs = {}, money = 0, limit = 0, mayTake = false, gold = {} }
	local function note(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end G.calls[#G.calls + 1] = table.concat(t, " ") end
	local function item(tab, slot) return known[tab] and G.vault.tabs[tab] and G.vault.tabs[tab].items[slot] end
	MAX_GUILDBANK_TABS, GUILDBANK_TAB_NUMBER = 8, "Tab %d"
	NO_GUILDBANK_TABS, NO_VIEWABLE_GUILDBANK_TABS = "no tabs bought", "no tabs to see"
	UNKNOWN = UNKNOWN or "Unknown"
	GetGuildInfo = function() return "Nachtwache", "Mitglied", 3 end
	function GetNumGuildBankTabs() return #G.vault.tabs end
	function GetCurrentGuildBankTab() return current end
	function SetCurrentGuildBankTab(tab) assert(type(tab) == "number") current = tab end
	function GetGuildBankTabInfo(i) local t = G.vault.tabs[i] if t then return t.name, 100 + i, t.see, t.put, 10, t.left end return "", nil, false, false, 0, 0 end
	function GetGuildBankItemInfo(tab, slot) local own = item(tab, slot) if own then return 700 + own[1], own[2], own[6] or false, false, own[3] end return nil, 0, false, false, nil end
	function GetGuildBankItemLink(tab, slot) local own = item(tab, slot) return own and "item:" .. own[1] .. ":[" .. own[4] .. "]" end
	local instant = C_Item.GetItemInfoInstant
	C_Item.GetItemInfoInstant = function(link)
		for _, t in ipairs(G.vault.tabs) do for _, own in pairs(t.items) do if link == "item:" .. own[1] .. ":[" .. own[4] .. "]" then return own[1], "", "", "", 700 + own[1], own[5], 0 end end end
		return instant(link)
	end
	function QueryGuildBankTab(tab) note("query", tab) known[tab] = true W.fireEvent("GUILDBANKBAGSLOTS_CHANGED") end
	function QueryGuildBankLog(tab) note("log", tab) W.fireEvent("GUILDBANKLOG_UPDATE") end
	function QueryGuildBankText(tab) note("text", tab) W.fireEvent("GUILDBANK_UPDATE_TEXT", tab) end
	function GetGuildBankText(tab) return G.vault.tabs[tab] and G.vault.tabs[tab].note or "" end
	function GetNumGuildBankTransactions(tab) return #(G.vault.tabs[tab] and G.vault.tabs[tab].log or {}) end
	function GetGuildBankTransaction(tab, i) return unpack(G.vault.tabs[tab].log[i], 1, 10) end
	function GetNumGuildBankMoneyTransactions() return #G.vault.gold end
	function GetGuildBankMoneyTransaction(i) return unpack(G.vault.gold[i], 1, 7) end
	function GetGuildBankMoney() return G.vault.money end
	function GetGuildBankWithdrawMoney() return G.vault.limit end
	function CanWithdrawGuildBankMoney() return G.vault.mayTake end
	function DepositGuildBankMoney(money) note("deposit", money) end
	function WithdrawGuildBankMoney(money) note("withdraw", money) end
	function PickupGuildBankItem(tab, slot) note("pick", tab, slot) end
	function AutoStoreGuildBankItem(tab, slot) note("store", tab, slot) end
	function SplitGuildBankItem(tab, slot, count) note("split", tab, slot, count) end
	function CloseGuildBankFrame() note("close") GuildBankFrame:Hide() end
	function GetCursorInfo() if G.held then return unpack(G.held) end end
	function CursorHasItem() return G.held ~= nil and G.held[1] == "item" end
	function GameTooltip:SetGuildBankItem(tab, slot) G.tip = { "vault " .. tab .. " " .. slot } end
	function G.openVault()
		if not GuildBankFrame then
			GuildBankFrame = W.CreateFrame("Frame", "GuildBankFrame", UIParent)
			GuildBankFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_GuildBankUI")
		end
		GuildBankFrame:Show()
		for _ = 1, 3 do G.tick() end
	end
end
