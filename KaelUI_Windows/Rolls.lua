-- Rolling for loot in a group: what it is, need, greed or pass, the time left, and who wants it so far (where the game tells).
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local TINY, MOST = 0.01, 4 -- (at most four at once)
local SHOWN, LATE = 8, 10 -- (seconds: who got it stays; how long after the end one waits for word of it)
local WIDTH, HEIGHT, GAP = 300, 92, 8
local PASS, NEED, GREED, TRANSMOG = 0, 1, 2, 4
local holder
local rolls = {} -- { id, time, ends, number, over, winner }, the oldest first
local wanted = {} -- link -> { need, greed, pass }

local function Name()
	local look = M.DB().rolls
	return (look == "side" or look == "haze") and look or "card"
end

local function Find(id)
	for i, roll in ipairs(rolls) do if roll.id == id then return i, roll end end
end

local function Remove(roll)
	for i, one in ipairs(rolls) do if one == roll then table.remove(rolls, i) break end end
	M.DrawRolls()
end
local function RemoveIn(roll, seconds) C_Timer.After(math.max(0.1, seconds), function() Remove(roll) end) end

-- ---- one of them ----------------------------------------------------------------------------------------------------------
local function CreateCard()
	local card = CreateFrame("Frame", nil, holder)
	card:EnableMouse(true)
	card.ground = M.Ground(card)
	card.tile = UI.Tile(card, 36, function()
		if card.over and card.link then GameTooltip:SetHyperlink(card.link) else GameTooltip:SetLootRollItem(card.id) end
	end, function()
		if card.link and IsModifiedClick() then HandleModifiedItemClick(card.link) end
	end)
	card.tile:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -10)
	card.name = UI.Text(card, "note")
	card.name:SetWordWrap(false)
	card.name:SetPoint("TOPLEFT", card.tile, "TOPRIGHT", 10, -2)
	card.name:SetPoint("RIGHT", card, "RIGHT", -12, 0)
	card.who = UI.Text(card, "quest", "muted")
	card.who:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -3)
	local function Roll(kind) return function() RollOnLoot(card.id, kind == GREED and card.transmog and TRANSMOG or kind) end end
	card.need = UI.SmallButton(card, L["Need"], Roll(NEED), true)
	card.greed = UI.SmallButton(card, L["Greed"], Roll(GREED))
	card.greed:SetPoint("LEFT", card.need, "RIGHT", 6, 0)
	card.pass = UI.SmallButton(card, L["Pass"], Roll(PASS))
	card.pass:SetPoint("LEFT", card.greed, "RIGHT", 6, 0)
	card.result = UI.Text(card, "body")
	card.result:SetPoint("BOTTOM", card, "BOTTOM", 0, 17)
	card.result:SetWidth(WIDTH - 20)
	card.result:SetWordWrap(false)
	card.result:SetJustifyH("CENTER")
	card:SetScript("OnMouseUp", function(_, button) if button == "RightButton" and card.over then Remove(card.roll) end end) -- (seen enough)
	card.time = CreateFrame("StatusBar", nil, card)
	card.time:SetHeight(2)
	card.time:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 3)
	card.time:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -12, 3)
	card.time:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	UI.OnStyle(function() card.time:SetStatusBarColor(Style.Color("cast")) end)
	return card
end

local function Who(link)
	local n = link and wanted[link]
	if not n then return "" end
	local parts = {}
	for i, word in ipairs({ L["Need"], L["Greed"], L["Pass"] }) do if n[i] > 0 then parts[#parts + 1] = word .. " " .. n[i] end end
	return table.concat(parts, ", ")
end

-- (kept: once it is decided the game no longer tells)
local function Info(roll)
	if not roll.name then
		local texture, name, count, quality, _, need, greed, _, _, _, _, _, transmog = GetLootRollItemInfo(roll.id)
		roll.texture, roll.name, roll.count, roll.quality, roll.need, roll.greed, roll.transmog = texture, name, count, quality, need or false, (greed or transmog) or false, transmog
		roll.link = GetLootRollItemLink(roll.id)
	end
	return roll.name ~= nil
end

local WORDS = { need = "Need", greed = "Greed", transmog = "Transmog" }
-- What became of it, and the colour of that.
local function Result(roll)
	local won = roll.winner
	if not won then return roll.over and L["Waiting for the others"] or "", "muted" end
	if won.nobody then return L["Everyone passed"], "muted" end
	local with = (won.kind and L[WORDS[won.kind]] .. " " or "") .. (won.number or "")
	if won.me then return with ~= "" and L["You won: %s"]:format(with) or L["You won"], "rep" end
	local who = won.name
	local color = won.class and not issecretvalue(won.class) and RAID_CLASS_COLORS[won.class]
	if color and color.colorStr then who = ("|c%s%s|r"):format(color.colorStr, who) end
	return with ~= "" and L["%s won: %s"]:format(who, with) or L["%s won"]:format(who), "ink"
end

local function DrawCard(card, roll, name)
	if not Info(roll) then return false end
	card.id, card.link, card.transmog, card.over, card.roll = roll.id, roll.link, roll.transmog, roll.over, roll
	card.ground.Set(name)
	card.tile.Set(roll.texture, roll.count)
	card.name:SetText(roll.name)
	M.NameColor(card.name, roll.quality)
	card.who:SetText(roll.over and roll.number and not (roll.winner and roll.winner.me) and L["Your roll: %d"]:format(roll.number) or Who(roll.link))
	for _, button in ipairs({ card.need, card.greed, card.pass, card.time }) do button:SetShown(not roll.over) end
	card.need.SetUsable(roll.need)
	card.greed.Word(roll.transmog and L["Transmog"] or L["Greed"])
	card.greed.SetUsable(roll.greed)
	local row = card.need:GetWidth() + card.greed:GetWidth() + card.pass:GetWidth() + 2 * 6
	card.need:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", (WIDTH - row) / 2, 12) -- (the three together in the middle, whatever their words)
	local words, color = Result(roll)
	card.result:SetText(words)
	card.result:SetTextColor(Style.Color(color))
	card.time:SetMinMaxValues(0, math.max(1, roll.time))
	card:Show()
	return true
end

function M.DrawRolls()
	if not holder then return end
	local ours, name = M.DB().rolls ~= "game", Name()
	holder:SetShown(ours and #rolls > 0)
	if not ours then return end
	-- Those you still have to decide on come first when there are more than fit.
	local open, spare = 0, 0
	for _, roll in ipairs(rolls) do if not roll.over then open = open + 1 end end
	spare = math.max(0, MOST - open)
	local shown, i = 0, 1
	while shown < MOST and rolls[i] do
		local card = holder.cards[shown + 1] or CreateCard()
		holder.cards[shown + 1] = card
		if rolls[i].over and spare == 0 then
			i = i + 1
		elseif DrawCard(card, rolls[i], name) then
			if rolls[i].over then spare = spare - 1 end
			card:SetSize(WIDTH, HEIGHT)
			card:ClearAllPoints()
			card:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, shown * (HEIGHT + GAP))
			shown, i = shown + 1, i + 1
		else
			table.remove(rolls, i) -- (the game knows it no longer)
		end
	end
	for n = shown + 1, #holder.cards do holder.cards[n]:Hide() end
	holder.more:SetText(#rolls > shown and L["and %d more"]:format(#rolls - shown) or "")
	-- At the side they sit on the edge of the screen; otherwise where they were moved to.
	holder:ClearAllPoints()
	if name == "side" then
		local edge = M.DB().edge == "right" and "RIGHT" or "LEFT"
		holder:SetPoint("BOTTOM" .. edge, UIParent, "BOTTOM" .. edge, 0, 330)
	else
		holder:SetPoint("BOTTOMLEFT", M.rollPlace, "BOTTOMLEFT", 0, 0)
	end
	holder:SetScale(Style.Scale(M.DB().scale))
end

-- ---- what happens ---------------------------------------------------------------------------------------------------------
local function Add(id, time)
	if Find(id) then return end
	time = time or C_Loot.GetLootRollDuration(id) or 60000
	rolls[#rolls + 1] = { id = id, time = time, ends = GetTime() + time / 1000 }
end

-- You have chosen, or the time is over: the card stays until one knows who got it.
local function Over(roll)
	if roll.over then return end
	roll.over = true
	RemoveIn(roll, roll.ends - GetTime() + LATE)
end
local function Decide(roll, winner)
	local known = roll.winner ~= nil
	roll.winner = winner
	roll.over = true
	if not known then RemoveIn(roll, SHOWN) end
end

local function Short(name) return issecretvalue(name) and name or Ambiguate(name, "short") end

-- The game's list of a boss's loot. Two of the same thing have a key each.
local function FromList(drop, key)
	local own
	for _, roll in ipairs(rolls) do if roll.key == key then own = roll end end
	for _, roll in ipairs(rolls) do
		if not own and not roll.key and Info(roll) and M.SameThing(roll.link, drop.itemHyperlink) then own = roll end
	end
	if not own then return end
	own.key = key
	for _, one in ipairs(drop.rollInfos) do if one.isSelf and one.roll then own.number = one.roll end end
	local won = drop.winner
	if won then
		Decide(own, { me = won.isSelf, name = Short(won.playerName), class = won.playerClass, number = won.roll, kind = M.RollKind(won.state) })
	elseif drop.allPassed then
		Decide(own, { nobody = true })
	end
end

-- The chat says it for everything else.
local function FromChat(message)
	if issecretvalue(message) or #rolls == 0 then return end
	local told = M.ReadRoll(message)
	if not told then return end
	for _, roll in ipairs(rolls) do
		if not roll.key and not roll.winner and Info(roll) and M.SameThing(roll.link, told.link) then
			local name = told.name and Short(told.name)
			local me = not name or name == UnitName("player")
			roll.said = roll.said or {}
			if not told.over then
				roll.said[me and 1 or name] = told
				if me then roll.number = told.number end
			elseif told.kind == "passed" then
				Decide(roll, { nobody = true })
			else
				local before = roll.said[me and 1 or name] or told
				local _, class = UnitClass(name or "player")
				Decide(roll, { me = me, name = name, class = class, number = told.number or before.number, kind = told.kind or before.kind })
			end
			return M.DrawRolls()
		end
	end
end

local function ReadWanted(encounter, key)
	local drop = C_LootHistory.GetSortedInfoForDrop(encounter, key)
	if not drop then return end
	local state, n = Enum.EncounterLootDropRollState, { 0, 0, 0 }
	for _, one in ipairs(drop.rollInfos) do
		local i = (one.state == state.NeedMainSpec or one.state == state.NeedOffSpec) and 1 or (one.state == state.Greed or one.state == state.Transmog) and 2 or one.state == state.Pass and 3
		if i then n[i] = n[i] + 1 end
	end
	wanted[drop.itemHyperlink] = n
	FromList(drop, encounter .. ":" .. key)
	M.DrawRolls()
end

local on = {
	START_LOOT_ROLL = function(id, time)
		Add(id, time)
		M.DrawRolls()
	end,
	CANCEL_LOOT_ROLL = function(id)
		local _, roll = Find(id)
		if not roll then return end
		if Info(roll) then Over(roll) M.DrawRolls() else Remove(roll) end
	end,
	CANCEL_ALL_LOOT_ROLLS = function()
		for i = #rolls, 1, -1 do if not rolls[i].winner then table.remove(rolls, i) end end
		wanted = {}
		M.DrawRolls()
	end,
	CHAT_MSG_LOOT = FromChat,
	MAIN_SPEC_NEED_ROLL = function(id, number) -- (whether it wins may still change)
		local _, roll = Find(id)
		if not roll then return end
		roll.number = number
		Over(roll)
		M.DrawRolls()
	end,
	LOOT_HISTORY_UPDATE_DROP = ReadWanted,
	PLAYER_ENTERING_WORLD = function()
		for _, id in ipairs(GetActiveLootRollIDs()) do Add(id) end
		M.DrawRolls()
	end,
}

function M.FollowRolls()
	local ours = M.DB().rolls ~= "game"
	K:AfterCombat(function()
		-- (the game's cards only stand at the container: they belong to the screen itself)
		for _, frame in ipairs({ GroupLootContainer, GroupLootFrame1, GroupLootFrame2, GroupLootFrame3, GroupLootFrame4 }) do
			frame:SetScale(ours and TINY or 1)
			frame:SetAlpha(ours and 0 or 1)
		end
	end)
	M.DrawRolls()
end

function M.StartRolls()
	M.rollPlace = CreateFrame("Frame", nil, UIParent)
	M.rollPlace:SetSize(WIDTH, HEIGHT)
	K:RegisterMover(M.rollPlace, "rolls", L["Rolling for loot"], { "BOTTOM", "BOTTOM", 420, 330 }, function() return M.DB().scale end)
	holder = CreateFrame("Frame", nil, UIParent)
	M.rolls = holder
	holder:Hide()
	holder:SetFrameStrata("HIGH")
	holder:SetSize(WIDTH, HEIGHT)
	holder.cards = {}
	holder.more = UI.Text(holder, "quest", "muted")
	holder.more:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 12, -6)
	local rest = 0
	holder:SetScript("OnUpdate", function(_, elapsed)
		rest = rest - elapsed
		if rest > 0 then return end
		rest = 0.1
		for _, card in ipairs(holder.cards) do
			if card:IsShown() then
				local left = GetLootRollTimeLeft(card.id) or 0
				local _, all = card.time:GetMinMaxValues()
				card.time:SetValue(left > all and 0 or left)
			end
		end
	end)
	local watch = CreateFrame("Frame")
	for event in pairs(on) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, ...) K.Safe(on[event], ...) end)
end
