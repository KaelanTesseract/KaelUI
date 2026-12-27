-- The ready check in a window of ours: how many are ready, how many are not, who is still missing.
-- The game's question stays where the answer is given: its two buttons lie unseen over ours (only they may answer).
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, ROW, STAY = M.PAD, 360, 22, 10 -- (STAY: seconds the result stays up)
local LOOKS = { card = "card", haze = "haze", short = "card" }
local STATES = { { "ready", "rep", "ready" }, { "notready", "bad", "not ready" }, { "away", "warn", "no answer" }, { "waiting", "muted", "still open" } }
local COLOR = {}
for _, own in ipairs(STATES) do COLOR[own[1]] = own[2] end

local window
local running, ending, example = false, nil, nil -- running: people are still asked; ending: when the result goes away
local answers = {} -- [unit] = "ready" | "notready" | "waiting" | "away"
local taken = {} -- where the game's buttons were

local function Look() return LOOKS[M.DB().ready] and M.DB().ready or "card" end
local function Ours() return M.DB().ready ~= "game" end
local function Asked() return not example and ReadyCheckFrame:IsShown() and ReadyCheckListenerFrame:IsShown() end

local function Units()
	local list, raid = {}, IsInRaid()
	if not raid then list[1] = "player" end
	for i = 1, raid and GetNumGroupMembers() or 4 do
		local unit = (raid and "raid" or "party") .. i
		if UnitExists(unit) then list[#list + 1] = unit end
	end
	return list
end

local function ReadAnswers()
	for _, unit in ipairs(Units()) do
		local state = GetReadyCheckStatus(unit)
		if state and not issecretvalue(state) then answers[unit] = state end
	end
end

local function People()
	if example then return example end
	local list = {}
	for _, unit in ipairs(Units()) do
		local _, class = UnitClass(unit)
		if issecretvalue(class) then class = nil end
		list[#list + 1] = { name = UnitName(unit), class = class, state = answers[unit] or (running and "waiting" or "away") }
	end
	return list
end

-- ---- the game's two buttons ----------------------------------------------------------------------------------------------------------------------
local function Lay(button, face)
	if not taken[button] then taken[button] = { button:GetPoint(1) } taken[button].width, taken[button].height = button:GetWidth(), button:GetHeight() end
	button:ClearAllPoints()
	button:SetAllPoints(face)
end

local function GiveBack()
	for button, was in pairs(taken) do
		button:ClearAllPoints()
		button:SetPoint(was[1], was[2], was[3], was[4], was[5])
		button:SetSize(was.width, was.height)
	end
	taken = {}
end

-- ---- drawing -------------------------------------------------------------------------------------------------------------------------------
local function Name(i)
	local text = window.names[i]
	if text then return text end
	text = UI.Text(window, "note")
	text:SetWordWrap(false)
	text.dot = UI.Shape(window, "ARTWORK", "dot")
	text.dot:SetSize(8, 8)
	text.dot:SetPoint("RIGHT", text, "LEFT", -7, 0)
	window.names[i] = text
	return text
end

function M.DrawReady()
	if not window:IsShown() then return end
	local people, short = People(), Look() == "short"
	local count, shown = { ready = 0, notready = 0, away = 0, waiting = 0 }, {}
	for _, one in ipairs(people) do
		count[one.state] = (count[one.state] or 0) + 1
		if not short or one.state == "notready" or one.state == "away" then shown[#shown + 1] = one end
	end
	local columns = math.max(2, math.min(4, math.ceil(#shown / 10)))
	local width = math.max(WIDTH, columns * 136 + 2 * PAD)
	local inner = width - 2 * PAD
	local lines = math.ceil(#shown / columns)
	local names = lines > 0 and lines * ROW + 14 or 0
	local asked = Asked()
	window.Lay(width, 146 + names + (asked and 46 or 0))
	window.ground.Set(LOOKS[Look()])
	window.cross:SetShown(not asked) -- (as long as one is asked the window stays)

	local x = PAD
	for i, own in ipairs(STATES) do -- (one of the last two is always empty: while it runs nobody is away, after it nobody is open)
		local part, there = window.parts[i], own[1] ~= (running and "away" or "waiting")
		for _, piece in pairs(part) do piece:SetShown(there) end
		if there then
			part.number:ClearAllPoints()
			part.number:SetPoint("TOPLEFT", window, "TOPLEFT", x, -68)
			part.number:SetText(count[own[1]])
			part.number:SetTextColor(Style.Color(count[own[1]] > 0 and own[2] or "muted"))
			part.word:SetTextColor(Style.Color("muted"))
			x = x + inner / 3
		end
	end
	x = PAD
	for i, own in ipairs(STATES) do
		local bar, long = window.bars[i], #people > 0 and inner * count[own[1]] / #people or 0
		bar:SetShown(long > 0)
		if long > 0 then
			bar:ClearAllPoints()
			bar:SetPoint("TOPLEFT", window, "TOPLEFT", x, -122)
			bar:SetSize(long, 4)
			UI.Paint(bar, own[2], own[1] == "waiting" and 0.3 or 1)
			x = x + long
		end
	end
	for i, one in ipairs(shown) do
		local text = Name(i)
		text:ClearAllPoints()
		text:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 15 + ((i - 1) % columns) * inner / columns, -140 - math.floor((i - 1) / columns) * ROW)
		text:SetWidth(inner / columns - 20)
		text:SetText(one.name)
		local color = one.class and RAID_CLASS_COLORS[one.class]
		if color then text:SetTextColor(color.r, color.g, color.b) else text:SetTextColor(Style.Color("ink")) end
		text:SetAlpha(one.state == "waiting" and 0.55 or 1)
		UI.Paint(text.dot, COLOR[one.state] or "muted", one.state == "waiting" and 0.5 or 1)
		text:Show()
		text.dot:Show()
	end
	for i = #shown + 1, #window.names do
		window.names[i]:Hide()
		window.names[i].dot:Hide()
	end
	if not running then window.about:SetText(count.ready == #people and L["Everyone is ready."] or L["Not everyone is ready."]) end
	for _, face in ipairs({ window.yes, window.no }) do
		face:SetShown(asked)
		face:SetWidth((inner - 8) / 2)
	end
end

-- ---- following the game --------------------------------------------------------------------------------------------------------------------
local function Close()
	running, ending, example = false, nil, nil
	window:Hide()
end

function M.FollowReady()
	local ours = Ours()
	ReadyCheckFrame:SetAlpha(ours and 0 or 1) -- (the outer one: the ground that the skins lay hangs on it)
	if not ours then
		GiveBack()
		return Close()
	end
	Lay(ReadyCheckFrameYesButton, window.yes)
	Lay(ReadyCheckFrameNoButton, window.no)
	M.DrawReady()
end

local function Begin(from, left)
	running, ending = true, nil
	answers = {}
	window.till = not issecretvalue(left) and left and GetTime() + left or nil
	window.about:SetFormattedText(READY_CHECK_MESSAGE, from) -- (the name may be a secret: only handed on)
	window.time:SetText("")
	window:Show()
end

local function End()
	for unit, state in pairs(answers) do if state == "waiting" then answers[unit] = "away" end end
	running, window.till, ending = false, nil, GetTime() + STAY
	window.time:SetText("")
	M.DrawReady()
end

-- Made-up people, to look at it alone.
function K:ShowReadyExample()
	if not window or running or not Ours() then return end
	example = {}
	for i, name in ipairs({ "Anduri", "Bruma", "Celest", "Dorgan", "Elwyn", "Faelar", "Grimm", "Hilda", "Ilvara", "Jorek" }) do
		example[i] = { name = name, class = CLASS_SORT_ORDER[(i - 1) % #CLASS_SORT_ORDER + 1], state = i == 4 and "notready" or i > 7 and "waiting" or "ready" }
	end
	Begin("Anduri", STAY)
	M.DrawReady()
end

local function Create()
	window = M.Window("ready", function() return LOOKS[Look()] end, function() M.DrawReady() end, Close)
	M.ready = window
	window.name:SetText(READY_CHECK)
	window.about = UI.Text(window, "note", "soft")
	window.about:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -40)
	window.about:SetPoint("RIGHT", window, "RIGHT", -PAD - 85, 0)
	window.about:SetWordWrap(false)
	window.time = UI.Text(window, "note", "muted")
	window.time:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -40)
	window.parts, window.bars, window.names = {}, {}, {}
	for i, own in ipairs(STATES) do
		local number, word = UI.Text(window, "title"), UI.Text(window, "note", "muted")
		word:SetPoint("TOPLEFT", number, "BOTTOMLEFT", 0, -3)
		word:SetText(L[own[3]])
		window.parts[i] = { number = number, word = word }
		window.bars[i] = window:CreateTexture(nil, "ARTWORK")
		window.bars[i]:SetColorTexture(1, 1, 1, 1)
	end
	for key, word in pairs({ yes = READY, no = NOT_READY }) do -- (only their looks: the game's buttons lie over them)
		local face = UI.SmallButton(window, word, nil, key == "yes")
		face:EnableMouse(false)
		face:SetHeight(32)
		window[key] = face
	end
	window.yes:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 14)
	window.no:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 14)
	window:SetScript("OnUpdate", function()
		local now = GetTime()
		if ending and now >= ending then return Close() end
		if not window.till then return end
		if now >= window.till + (example and 0 or 5) then -- (the game says when it is over; if that word never comes, not forever)
			if example then for _, one in ipairs(example) do if one.state == "waiting" then one.state = "away" end end end
			return End()
		end
		local left = math.max(0, math.ceil(window.till - now))
		if window.left ~= left then
			window.left = left
			window.time:SetText(L["%d s"]:format(left))
		end
	end)
end

function M.StartReady()
	Create()
	hooksecurefunc("ShowReadyCheck", function(from, left)
		if not Ours() or not ReadyCheckFrame:IsShown() then return end
		example = nil
		K.Safe(Begin, from, left)
		K.Safe(ReadAnswers)
		K.Safe(M.FollowReady)
	end)
	ReadyCheckFrame:HookScript("OnHide", function() K.Safe(M.DrawReady) end) -- (one has answered)
	for button, face in pairs({ [ReadyCheckFrameYesButton] = window.yes, [ReadyCheckFrameNoButton] = window.no }) do
		button:HookScript("OnEnter", function() face:GetScript("OnEnter")(face) end)
		button:HookScript("OnLeave", function() face:GetScript("OnLeave")(face) end)
	end
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED", "GROUP_ROSTER_UPDATE", "GROUP_LEFT" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, unit, ready)
		if not window:IsShown() or example then return end
		if event == "GROUP_LEFT" then return Close() end
		if event == "READY_CHECK_FINISHED" then
			if not running then return end
			K.Safe(End)
			for _, state in pairs(answers) do if state == "away" and unit then return Close() end end -- (called off)
			return
		end
		if not running then return end
		if event == "GROUP_ROSTER_UPDATE" then answers = {} end -- (somebody else may now stand behind the same unit)
		K.Safe(ReadAnswers)
		if event == "READY_CHECK_CONFIRM" and not issecretvalue(unit) and not issecretvalue(ready) then answers[unit] = ready and "ready" or "notready" end
		K.Safe(M.DrawReady)
	end)
end
