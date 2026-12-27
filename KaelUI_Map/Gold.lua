-- In the line under the map: one's gold. The mouse shows what came and went since logging in, and what all characters have.
local _, M = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

local MOST = 15 -- (characters in the tooltip)
local figure
local last -- the money when it was looked at last

-- [player's GUID] = { name, realm, class, money, since, came, went }
local function All() return K:GetShared("Gold") end

local function Own()
	local guid = UnitGUID("player")
	local own = All()[guid] or { came = 0, went = 0, since = time() }
	All()[guid] = own
	return own
end

-- fresh: just logged in, so a new session begins; a /reload goes on with the old one.
function M.CountGold(fresh)
	local own, money = Own(), GetMoney()
	if fresh then own.came, own.went, own.since = 0, 0, time()
	elseif last and money > last then own.came = own.came + money - last
	elseif last then own.went = own.went + last - money end
	last = money
	own.money, own.name, own.realm, own.class = money, UnitName("player"), GetRealmName(), select(2, UnitClass("player"))
end

function M.DrawGold()
	local money = GetMoney()
	if money >= 100000000 then figure.value:SetText(math.floor(money / 10000000) .. "k") -- (over 10000: "12k")
	else figure.value:SetText(UI.Coins(money >= 10000 and math.floor(money / 10000) * 10000 or money >= 100 and math.floor(money / 100) * 100 or money)) end
	figure.Draw()
end

local function Tooltip()
	local own, r, g, b = Own(), Style.Color("muted")
	local function Line(name, money, key, sign)
		local r2, g2, b2 = Style.Color(key or "ink")
		GameTooltip:AddDoubleLine(name, (sign or "") .. UI.Coins(money), r, g, b, r2, g2, b2)
	end
	GameTooltip:SetText(L["Gold"])
	Line(L["This character"], GetMoney())
	GameTooltip:AddLine(" ")
	local gain = own.came - own.went
	Line(L["This session"], math.abs(gain), gain > 0 and "rep" or gain < 0 and "bad" or "ink", gain > 0 and "+" or gain < 0 and "-" or "")
	Line(L["Earned"], own.came)
	Line(L["Spent"], own.went)
	local list, sum = {}, 0
	for guid, one in pairs(All()) do
		list[#list + 1] = { name = K.NameOf(guid, one.name), class = one.class, money = one.money }
		sum = sum + (one.money or 0)
	end
	table.sort(list, function(x, y)
		if x.money == y.money then return (x.name or "") < (y.name or "") end
		return (x.money or 0) > (y.money or 0)
	end)
	GameTooltip:AddLine(" ")
	Line(L["Whole account"], sum)
	for i = 1, math.min(#list, MOST) do
		local one = list[i]
		local color = one.class and RAID_CLASS_COLORS[one.class]
		local r2, g2, b2 = Style.Color("ink")
		GameTooltip:AddDoubleLine(one.name or "?", UI.Coins(one.money or 0), color and color.r or r2, color and color.g or g2, color and color.b or b2, r2, g2, b2)
	end
	if #list > MOST then GameTooltip:AddLine(L["and %d more"]:format(#list - MOST), r, g, b) end
end

function M.CreateGold()
	figure = M.Figure("map_gold", Tooltip)
	M.gold = figure
	figure:SetPoint("LEFT", M.row.gear, "RIGHT", 6, 0)
	figure:RegisterEvent("PLAYER_ENTERING_WORLD")
	figure:RegisterEvent("PLAYER_MONEY")
	figure:SetScript("OnEvent", function(_, event, login) K.Safe(function()
		if event == "PLAYER_MONEY" and not last then return end -- (the money isn't there yet)
		M.CountGold(event == "PLAYER_ENTERING_WORLD" and login)
		M.DrawGold()
	end) end)
	M.DrawGold()
end
