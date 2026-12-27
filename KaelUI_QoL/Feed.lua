-- The loot list: what has just come in - items, money, experience, reputation, skills - a line for each, which fades after a while.
-- It is told by the game's chat messages, whether a chat window shows them or not. In some fights the game hides these from addons:
-- what comes in then is left out.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, FADING, LINGER = 250, 0.6, 2 -- (LINGER: seconds a line stays once the mouse has left it)
local GOOD = 3 -- (what of the others' loot is worth telling: rare and better)
local LOOKS = { plain = { row = 26, icon = 20, gap = 0, left = 0 }, cards = { row = 30, icon = 20, gap = 4, left = 7 }, haze = { row = 28, icon = 20, gap = 1, left = 7 } }
local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local holder
local rows, news = {}, {} -- (news: newest first)
Q.feed = { rows = rows, news = news }

local function DB() return K:GetDB("Feed") end
local function Look() return LOOKS[DB().look] and DB().look or "plain" end

-- ---- reading the messages ------------------------------------------------------------------------------------------------------
-- One of the game's texts ("You receive loot: %sx%d") as a pattern, and which capture is which value (some languages turn them round).
local function Reader(text, open)
	if not text then return function() end end
	local order, n = {}, 0
	local pattern = text:gsub("|4[^;]*;", "\1"):gsub("%%(%d*)%$?([sd])", function(place, kind)
		n = n + 1
		order[n] = tonumber(place) or n
		return kind == "s" and "\2" or "\3"
	end)
	pattern = pattern:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", ".-"):gsub("\2", "(.+)"):gsub("\3", "(%%d+)")
	pattern = open and pattern or "^" .. pattern .. "$"
	return function(message)
		local found = { message:match(pattern) }
		if #found == 0 then return end
		local values = {}
		for i, value in ipairs(found) do values[order[i] or i] = value end
		return values[1], values[2], values[3]
	end
end

Q.Reader = Reader
local function Readers(...)
	local list = {}
	for i = 1, select("#", ...) do list[i] = Reader((select(i, ...))) end
	return list
end

-- (those with a number first: the others would take it for a part of the name)
local OWN = Readers(LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF_MULTIPLE, LOOT_ITEM_CREATED_SELF_MULTIPLE, LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE,
	LOOT_ITEM_SELF, LOOT_ITEM_PUSHED_SELF, LOOT_ITEM_CREATED_SELF, LOOT_ITEM_BONUS_ROLL_SELF)
local OTHERS = Readers(LOOT_ITEM_MULTIPLE, LOOT_ITEM_BONUS_ROLL_MULTIPLE, LOOT_ITEM, LOOT_ITEM_BONUS_ROLL)
local CURRENCY = Readers(CURRENCY_GAINED_MULTIPLE, CURRENCY_GAINED)
local COINS = { { Reader(GOLD_AMOUNT, true), 10000 }, { Reader(SILVER_AMOUNT, true), 100 }, { Reader(COPPER_AMOUNT, true), 1 } }
local MORE = Readers(FACTION_STANDING_INCREASED, FACTION_STANDING_INCREASED_ACCOUNT_WIDE)
local LESS = Readers(FACTION_STANDING_DECREASED, FACTION_STANDING_DECREASED_ACCOUNT_WIDE)
local SKILL = Reader(SKILL_RANK_UP)

local function First(readers, message)
	for _, read in ipairs(readers) do
		local a, b, c = read(message)
		if a then return a, b, c end
	end
end

-- ---- drawing --------------------------------------------------------------------------------------------------------------------
local function Create(i)
	local row = CreateFrame("Frame", nil, holder)
	row:EnableMouse(true)
	row:SetMouseClickEnabled(false) -- (clicks go to the world behind it)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.haze = row:CreateTexture(nil, "BACKGROUND")
	row.haze:SetColorTexture(1, 1, 1, 1)
	row.haze:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local mask = row:CreateMaskTexture()
	mask:SetTexture(MEDIA .. "slot_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(row.icon)
	row.icon:AddMaskTexture(mask)
	row.name = UI.Text(row, "note")
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.more = UI.Text(row, "tipSmall", "muted")
	row:SetScript("OnEnter", function()
		local one = row.one
		if not one then return end
		one.held = true
		if not one.link then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(one.link)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		local one = row.one
		if one then one.held, one.ends = nil, math.max(one.ends, GetTime() + LINGER) end
		GameTooltip:Hide()
	end)
	rows[i] = row
	return row
end

local function Fill(row, one)
	local name, r, g, b = one.name, Style.Color(one.color or "ink")
	if one.link then
		local known, _, quality = C_Item.GetItemInfo(one.link)
		quality = quality or one.quality
		name = known or one.link:match("%[(.-)%]") or one.link
		if quality and not one.currency then r, g, b = C_Item.GetItemQualityColor(quality) end
	end
	if one.count and one.count > 1 then name = name .. "  x" .. one.count end
	row.name:SetText(name)
	row.name:SetTextColor(r, g, b)
	local more = one.who or one.more or ""
	if one.item and not one.who and DB().total then
		local all = C_Item.GetItemCount(one.link)
		more = all and all > (one.count or 1) and tostring(all) or ""
	end
	row.more:SetText(more)
	row.icon:SetTexture(one.icon)
end

local function Alpha(one)
	if one.held then return 1 end
	return math.max(0, math.min(1, (one.ends - GetTime()) / FADING))
end

local function Draw()
	local look, db = Look(), DB()
	local own = LOOKS[look]
	local step = own.row + own.gap
	holder:SetSize(WIDTH, step * db.lines)
	for i = #news, db.lines + 1, -1 do news[i] = nil end
	for i, one in ipairs(news) do
		local row = rows[i] or Create(i)
		row.one = one
		row:SetSize(WIDTH, own.row)
		row:ClearAllPoints()
		if db.newest == "top" then
			row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(i - 1) * step)
		else
			row:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, (i - 1) * step)
		end
		row.back:SetShown(look == "cards")
		row.haze:SetShown(look == "haze")
		UI.Paint(row.back, "card", 0.9)
		local r, g, b = Style.Color("menu")
		row.haze:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.85), CreateColor(r, g, b, 0))
		row.icon:SetSize(own.icon, own.icon)
		row.icon:ClearAllPoints()
		row.icon:SetPoint("LEFT", row, "LEFT", own.left, 0)
		row.more:ClearAllPoints()
		row.more:SetPoint("RIGHT", row, "RIGHT", -8, 0)
		row.name:ClearAllPoints()
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
		row.name:SetPoint("RIGHT", row.more, "LEFT", -6, 0)
		Fill(row, one)
		row:SetAlpha(Alpha(one))
		row:Show()
	end
	for i = #news + 1, #rows do
		rows[i].one = nil
		rows[i]:Hide()
	end
	holder:SetScript("OnUpdate", #news > 0 and Q.FeedStep or nil)
end

function Q.FeedStep()
	local gone = false
	for i = #news, 1, -1 do
		local alpha = Alpha(news[i])
		if alpha <= 0 then
			table.remove(news, i)
			gone = true
		elseif rows[i] then
			rows[i]:SetAlpha(alpha)
		end
	end
	if gone then Draw() end
end

-- ---- what comes in ----------------------------------------------------------------------------------------------------------------
-- key: the same again while its line is still there adds to that line.
local function Add(key, one)
	if not holder or not DB().on then return end
	for i, old in ipairs(news) do
		if old.key == key then
			one.count = one.count and one.count + (old.count or 1)
			one.sum = one.sum and old.sum and one.sum + old.sum
			table.remove(news, i)
			break
		end
	end
	if one.sum then one.name = one.Say(one.sum) end
	one.key, one.ends = key, GetTime() + DB().stays
	table.insert(news, 1, one)
	Draw()
end

local function Item(link, count, who)
	local id = C_Item.GetItemInfoInstant(link)
	if not id then return end
	local _, _, quality = C_Item.GetItemInfo(link)
	if who and (DB().others == "none" or DB().others == "good" and (quality or 1) < GOOD) then return end
	if not who and (not DB().items or quality == 0 and not DB().junk) then return end
	Add((who or "") .. link, { link = link, item = true, icon = C_Item.GetItemIconByID(id), count = tonumber(count) or 1, who = who, quality = quality })
	if not quality then C_Timer.After(1, function() if holder then Draw() end end) end -- (the game had to ask for it first)
end

local function Money(sum)
	if sum > 0 and DB().money then Add("money", { sum = sum, Say = UI.Coins, icon = 133784 }) end
end

local function Hears(event, read)
	Q.On(event, nil, function(message, ...)
		if not issecretvalue(message) and DB().on then read(message, ...) end
	end)
end

Hears("CHAT_MSG_LOOT", function(message)
	local link, count = First(OWN, message)
	if link then return Item(link, count) end
	local who
	who, link, count = First(OTHERS, message)
	if who and link:find("|H", 1, true) then Item(link, count, Ambiguate(who, "short")) end
end)
Hears("CHAT_MSG_CURRENCY", function(message)
	local link, count = First(CURRENCY, message)
	local id = link and link:match("currency:(%d+)")
	local info = id and C_CurrencyInfo.GetCurrencyInfo(tonumber(id))
	if info and DB().items then Add(link, { link = link, currency = true, icon = info.iconFileID, count = tonumber(count) or 1 }) end
end)
Hears("CHAT_MSG_MONEY", function(message)
	local sum = 0
	for _, coin in ipairs(COINS) do sum = sum + (tonumber((coin[1](message))) or 0) * coin[2] end
	Money(sum)
end)
Q.On("QUEST_TURNED_IN", nil, function(_, _, money) Money(money or 0) end)

local function Standing(readers, sign, color)
	return function(message)
		local faction, value = First(readers, message)
		if not faction then return false end
		if DB().rep then
			Add("rep" .. sign .. faction, { sum = tonumber(value), Say = function(sum) return sign .. sum end, more = faction, color = color, icon = 236681 })
		end
		return true
	end
end
local Rises, Falls = Standing(MORE, "+", "rep"), Standing(LESS, "-", "bad")
Hears("CHAT_MSG_COMBAT_FACTION_CHANGE", function(message) if not Rises(message) then Falls(message) end end)
Hears("CHAT_MSG_SKILL", function(message)
	local skill, value = SKILL(message)
	if skill and DB().skills then Add("skill" .. skill, { name = skill .. " " .. value, color = "xp", icon = 136243 }) end
end)

-- Experience: what the bar has gained since the last look.
local had, most
local function Experience(silent)
	local now, all = UnitXP("player"), UnitXPMax("player")
	if issecretvalue(now) or issecretvalue(all) then return end
	local gain = had and (all == most and now - had or most - had + now) or 0
	had, most = now, all
	if not silent and gain > 0 and DB().xp then
		Add("xp", { sum = gain, Say = function(sum) return "+" .. sum .. " " .. L["XP"] end, color = "xp", icon = 894556 })
	end
end
Q.On("PLAYER_XP_UPDATE", nil, function(unit) if not unit or unit == "player" then Experience() end end)
Q.On("PLAYER_ENTERING_WORLD", nil, function() Experience(true) end)
Q.On("BAG_UPDATE_DELAYED", nil, function() if holder and #news > 0 and DB().total then Draw() end end)

-- ---- other notices of loot: the game's own, and OneForAll's list -------------------------------------------------------------------------------------------------
-- They are not sent for while ours are wanted: the pop-ups at the bottom, and the list in the banner after a boss.
local NOTICES = {
	AlertFrame = { "LOOT_ITEM_ROLL_WON", "SHOW_LOOT_TOAST", "SHOW_LOOT_TOAST_UPGRADE", "SHOW_LOOT_TOAST_LEGENDARY_LOOTED", "SHOW_PVP_FACTION_LOOT_TOAST", "QUEST_LOOT_RECEIVED" },
	BossBanner = { "ENCOUNTER_LOOT_RECEIVED" },
}
local GUEST = "OneForAllLootFeed" -- (that addon makes it at the first loot; its settings stay as they are)
local unseen
local function Guest()
	local frame, away = _G[GUEST], DB().on and DB().hideGame
	if not frame or not (away or unseen) then return end
	unseen = away
	frame:SetAlpha(away and 0 or 1)
end

local taken = {} -- event -> the frame that gets it back
local function Notices()
	local away = DB().on and DB().hideGame
	for name, events in pairs(NOTICES) do
		local frame = _G[name]
		for _, event in ipairs(events) do
			if away and frame and frame:IsEventRegistered(event) then
				frame:UnregisterEvent(event)
				taken[event] = frame
			elseif not away and taken[event] then
				taken[event]:RegisterEvent(event)
				taken[event] = nil
			end
		end
	end
	Guest()
end
for _, event in ipairs({ "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "CHAT_MSG_SKILL", "PLAYER_MONEY" }) do Q.On(event, nil, function() if holder then C_Timer.After(0, Guest) end end) end

-- ---- the module -------------------------------------------------------------------------------------------------------------------
K:RegisterModule("Feed", {
	defaults = { on = true, look = "plain", lines = 8, stays = 8, size = 1, newest = "bottom", items = true, junk = true, total = true, money = true, xp = true, rep = true, skills = true,
		others = "none", hideGame = true },
	OnEnable = function()
		holder = CreateFrame("Frame", nil, UIParent)
		Q.feed.holder = holder
		holder:SetFrameStrata("LOW")
		K:RegisterMover(holder, "feed", L["Loot list"], { "BOTTOMLEFT", "CENTER", -690, -240 }, function() return DB().size end)
		Notices()
		Draw()
	end,
	OnStyle = function() K:RedrawFeed() end,
})

function K:RedrawFeed()
	if not holder then return end
	if not DB().on then wipe(news) end
	K:NudgePosition("feed", 0, 0)
	Notices()
	Draw()
end

-- As if some things had just come in.
function K:ShowFeedExample()
	if not holder or not DB().on then return end
	wipe(news)
	local ends = GetTime() + math.max(DB().stays, 8)
	local function Put(one)
		one.ends = ends
		table.insert(news, 1, one)
	end
	local db = DB()
	if db.skills then Put({ name = L["Fishing"] .. " 120", color = "xp", icon = 136243 }) end
	if db.rep then Put({ name = "+75", more = L["Example faction"], color = "rep", icon = 236681 }) end
	if db.xp then Put({ name = "+340 " .. L["XP"], color = "xp", icon = 894556 }) end
	if db.money then Put({ name = UI.Coins(1284), icon = 133784 }) end
	if db.items then
		if db.junk then Put({ name = L["Broken tooth"], color = "muted", count = 2, icon = 133725 }) end
		Put({ name = L["Linen"], count = 3, more = db.total and "24" or nil, icon = 132889 })
		Put({ name = L["Blade of the example"], color = "mana", icon = 135274 })
	end
	if db.others ~= "none" then Put({ name = L["Ring of the example"], color = "mana", more = "Berta", icon = 133345 }) end
	Draw()
end
