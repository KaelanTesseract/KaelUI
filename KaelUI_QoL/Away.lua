-- Away: while the game marks the player as away, a view over the whole screen. It ends as soon as somebody is there again, or when
-- something needs an answer. What it looks like: AwayViews.lua.
local _, Q = ...
local K = KaelUI
local L = K.L

local HEIGHT = 1080 -- (of the view, whatever the screen has)
local ENTER, LEAVE = 1.8, 0.45 -- (seconds)
local EARLY = 1 -- (so long nothing ends it: the key that asked for it may still be on its way)
local KEPT, SHOWN = 60, 4 -- (of what happened: remembered, and on the screen at once)
local stage
local views = {} -- key -> the view's frame, made when first shown
local own -- what the view is told; nil while there is none
local since -- when the player went away; nil while present
local whispers, last = 0, nil -- (since then; last = { who, what })
local mouseX, mouseY

local function DB() return K:GetDB("Away") end
local function Told(value) if not issecretvalue(value) then return value end end

-- ---- what happened since the login ---------------------------------------------------------------------------------------
-- { gold, bosses, list = { { at, text, note, kind, worth } } }, per character; a /reload keeps it.
local function Day(new)
	local days, guid = K:GetShared("Days"), UnitGUID("player")
	if new or not days[guid] then days[guid] = { gold = GetMoney(), bosses = 0, list = { { at = time(), kind = "login", text = GetRealZoneText() or "" } } } end
	return days[guid]
end
Q.Day = Day

local function Happened(kind, worth, text, note)
	local list = Day().list
	if #list >= KEPT then table.remove(list, 2) end
	list[#list + 1] = { at = time(), kind = kind, worth = worth, text = text, note = note }
end

-- The first and the most important of the rest, in the order they happened.
function Q.DayRows()
	local list, best = Day().list, {}
	for i = 2, #list do best[#best + 1] = i end
	table.sort(best, function(a, b)
		if list[a].worth ~= list[b].worth then return list[a].worth > list[b].worth end
		return a > b
	end)
	for i = #best, SHOWN + 1, -1 do best[i] = nil end
	table.sort(best)
	local rows = { list[1] }
	for _, i in ipairs(best) do rows[#rows + 1] = list[i] end
	return rows
end

local OWN = {}
for _, text in ipairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF_MULTIPLE, LOOT_ITEM_SELF, LOOT_ITEM_PUSHED_SELF }) do OWN[#OWN + 1] = Q.Reader(text) end
Q.On("CHAT_MSG_LOOT", nil, function(message)
	if not Told(message) then return end
	for _, read in ipairs(OWN) do
		local link = read(message)
		if link then
			local quality, name = C_Item.GetItemQualityByID(link), link:match("%[(.-)%]")
			if name and quality and quality >= 3 and quality <= 5 then Happened("item" .. quality, quality == 3 and 1 or quality, name) end
			return
		end
	end
end)
Q.On("ENCOUNTER_END", nil, function(_, name, _, _, success)
	if Told(success) ~= 1 then return end
	local day = Day()
	day.bosses = day.bosses + 1
	if Told(name) then Happened("boss", 3, L["%s defeated"]:format(name), GetRealZoneText()) end
end)
Q.On("PLAYER_LEVEL_UP", nil, function(level) Happened("level", 6, L["Level %d reached"]:format(level)) end)
local Standing = Q.Reader(FACTION_STANDING_CHANGED)
Q.On("CHAT_MSG_SYSTEM", nil, function(message)
	if not Told(message) then return end
	local standing, faction = Standing(message)
	if standing then Happened("rep", 2, faction, L["now %s"]:format(standing)) end
end)
Q.On("ACHIEVEMENT_EARNED", nil, function(id)
	local _, name = GetAchievementInfo(id)
	if name then Happened("feat", 2, name, L["Achievement"]) end
end)

-- ---- the view ---------------------------------------------------------------------------------------------------------------
local function Finish()
	if own and own.view.Stop then own.view.Stop(views[own.key]) end
	own = nil
	stage:Hide()
	Q.Interface(1)
end

local function End(at)
	if not own then return end
	if at then Finish() elseif not own.left then own.left = 0 end
end

local function Present() -- (somebody is there)
	if own and own.t > EARLY then End() end
end

local function Learn()
	own.minutes = math.floor((GetTime() - own.since) / 60)
	own.clock = date("%H:%M")
	own.place = GetSubZoneText()
	own.zone = GetRealZoneText() or ""
	if not own.place or own.place == "" then own.place = own.zone end
	own.weekday = CALENDAR_WEEKDAY_NAMES[tonumber(date("%w")) + 1]
	own.evening = tonumber(date("%H")) >= 17
	own.whispers, own.last = whispers, last
	if own.demo then own.minutes, own.whispers, own.last = 12, 2, { "Thalia", L["Are you coming to the raid?"] } end
	own.away = own.minutes < 1 and L["Away since just now"] or own.minutes == 1 and L["Away for a minute"] or L["Away for %d minutes"]:format(own.minutes)
	own.view.Words(views[own.key], own)
end

local function Step(elapsed)
	if own.t == 0 and own.view.Start then own.view.Start(views[own.key], own) end -- (here, where a mistake is caught)
	own.t = own.t + elapsed
	if own.left then
		own.left = own.left + elapsed
		if own.left >= LEAVE then return Finish() end
	end
	own.v = Q.Ease(own.t / ENTER) * (own.left and 1 - Q.Ease(own.left / LEAVE) or 1)
	if DB().mouse and not own.demo then
		local x, y = GetCursorPosition()
		if own.t <= EARLY then mouseX, mouseY = x, y elseif math.abs(x - mouseX) > 4 or math.abs(y - mouseY) > 4 then End() end
	end
	if own.t >= own.next then
		own.next = own.t + 1
		Learn()
	end
	stage:SetAlpha(own.v)
	Q.Interface(1 - own.v)
	own.view.Draw(views[own.key], own, elapsed)
end

local function Create()
	stage = CreateFrame("Frame", nil, nil)
	Q.awayStage = stage
	stage:Hide()
	stage:SetFrameStrata("FULLSCREEN_DIALOG") -- (above the unseen interface: a click there would use something)
	stage:SetScale(768 / HEIGHT)
	stage:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	stage:EnableMouse(true)
	stage:SetPropagateKeyboardInput(true) -- (every key still does what it does)
	stage:EnableKeyboard(true)
	stage:SetScript("OnMouseDown", Present)
	stage:SetScript("OnKeyDown", function(_, key) if key ~= "PRINTSCREEN" then Present() end end)
	stage:SetScript("OnUpdate", function(_, elapsed)
		if not K.Safe(function() Step(elapsed) return true end) then
			DB().failed = true
			Finish() -- (never without an interface)
		end
	end)
end

local function Begin(demo)
	local key = DB().look
	if own or InCombatLockdown() or Q.InFlight() or MovieFrame:IsShown() or CinematicFrame and CinematicFrame:IsShown() then return end
	if not Q.AWAY[key] then key = "fire" end
	if not stage then Create() end
	local width, height = GetPhysicalScreenSize()
	width = HEIGHT * width / height
	stage:SetSize(width, HEIGHT)
	if not views[key] then
		views[key] = CreateFrame("Frame", nil, stage)
		views[key]:SetAllPoints(stage)
		Q.AWAY[key].Build(views[key], width)
	end
	for name, view in pairs(views) do view:SetShown(name == key) end
	own = { key = key, view = Q.AWAY[key], demo = demo, since = since or GetTime(), t = 0, v = 0, next = 0 }
	stage:SetAlpha(0)
	stage:Show()
end

function Q.InAway() return own ~= nil end

-- A look at the one chosen, without being away. A click ends it.
function K:ShowAway()
	if InCombatLockdown() then return K:Print(L["Not in combat."]) end
	DB().failed = nil
	Begin(true)
end
function K:RedrawAway() if own then Finish() end end

-- ---- there and away ---------------------------------------------------------------------------------------------------------------
local function Look()
	local away = Told(UnitIsAFK("player"))
	if away == nil then return end
	if not away then
		since = nil
		if own and not own.demo then End() end
	elseif not since then
		since, whispers, last = GetTime(), 0, nil
		if DB().on and not DB().failed then Begin() end
	end
end
Q.On("PLAYER_FLAGS_CHANGED", nil, function(unit) if unit == "player" then Look() end end)
Q.On("PLAYER_ENTERING_WORLD", nil, function(login)
	Day(login)
	DB().failed = nil
	End(true)
	Look()
end)
-- (These need the interface, at once or soon.)
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_DEAD", "PLAY_MOVIE", "CINEMATIC_START" }) do Q.On(event, nil, function() End(true) end) end
for _, event in ipairs({ "PARTY_INVITE_REQUEST", "GUILD_INVITE_REQUEST", "READY_CHECK", "ROLE_POLL_BEGIN", "LFG_PROPOSAL_SHOW", "CONFIRM_SUMMON", "RESURRECT_REQUEST",
	"DUEL_REQUESTED", "TRADE_SHOW", "PLAYER_CAMPING", "PLAYER_QUITING" }) do Q.On(event, nil, function() End() end) end

local function Whispered(what, who)
	if not since and not own then return end
	whispers = whispers + 1
	last = Told(what) and Told(who) and { Ambiguate(who, "none"), what } or nil
	if own then own.next = 0 end
end
Q.On("CHAT_MSG_WHISPER", nil, Whispered)
Q.On("CHAT_MSG_BN_WHISPER", nil, Whispered)

K:RegisterModule("Away", { defaults = { on = true, look = "fire", mouse = true } })
