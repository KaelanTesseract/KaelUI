-- Cast bars for the player and the target: where they stand, and when they're drawn (UI.DrawCast).
local _, UF = ...
local K = KaelUI
local L, Style, UI = K.L, K.Style, K.UI
local bars = {}
UF.castBars = bars

local PLACES = {
	player = { label = "Cast bar", width = 280, point = { "TOP", "CENTER", 0, -236 } },
	target = { label = "Target's cast bar", width = 310, point = { "TOPLEFT", "CENTER", 110, -50 } },
}
local function Refresh(holder)
	if UF.DB(holder.unit).castbar then UI.DrawCast(holder, holder.unit) else UI.ClearCast(holder) end
end

function UF.CreateCastBar(unit)
	local place = PLACES[unit]
	local holder = CreateFrame("Frame", nil, UIParent)
	holder.unit = unit
	holder:SetSize(place.width, 36)
	holder.icon = holder:CreateTexture(nil, "ARTWORK")
	holder.icon:SetSize(Style.Size("castIcon"), Style.Size("castIcon"))
	holder.icon:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	holder.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	holder.name = Style.Font(holder:CreateFontString(nil, "OVERLAY"), "name")
	holder.name:SetPoint("LEFT", holder.icon, "RIGHT", 8, 0)
	holder.name:SetWidth(place.width - 90)
	holder.name:SetJustifyH("LEFT")
	holder.name:SetWordWrap(false)
	holder.time = Style.Font(holder:CreateFontString(nil, "OVERLAY"), "name")
	holder.time:SetPoint("RIGHT", holder, "TOPRIGHT", 0, -13)
	holder.bar = Style.Bar(holder, "thin")
	holder.bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -31)
	holder.bar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, -31)

	UI.PrepareCast(holder, unit)
	holder:RegisterEvent("PLAYER_ENTERING_WORLD")
	if unit == "target" then holder:RegisterEvent("PLAYER_TARGET_CHANGED") end
	holder:SetScript("OnEvent", Refresh)
	K:RegisterMover(holder, "cast_" .. unit, L[place.label], place.point, function() return UF.Scale(unit) end)
	bars[unit] = holder
	Refresh(holder)
	return holder
end

function UF.StyleCastBars()
	for _, holder in pairs(bars) do
		holder.icon:SetSize(Style.Size("castIcon"), Style.Size("castIcon"))
		Refresh(holder)
	end
end

-- ---- breath, fatigue and the like: how long it lasts, in place of the game's bars -----------------------------------------------
local WIDTH, HEIGHT, MOST = 220, 34, 3 -- (the game has three such timers at most)
local COLORS = { BREATH = "mana", EXHAUSTION = "warn", DEATH = "bad", FEIGNDEATH = "xp" }
local LOW = 0.25 -- (of its length: from here on it is red)
local place
local lines, running = {}, {} -- running: { name, most, label }, in the order they came
UF.timers = lines

local function Step()
	for i, own in ipairs(running) do
		local line = lines[i]
		local left = math.max(0, GetMirrorTimerProgress(own.name) or 0)
		line.bar:SetValue(left)
		line.time:SetText(("%d"):format(math.ceil(left / 1000)))
		local color = left < own.most * LOW and "bad" or COLORS[own.name] or "ink"
		line.bar:SetStatusBarColor(Style.Color(color))
		line.time:SetTextColor(Style.Color(color == "bad" and "bad" or "ink"))
	end
end

local function Arrange()
	for i, line in ipairs(lines) do
		local own = running[i]
		line:SetShown(own ~= nil)
		if own then
			line.name:SetText(own.label)
			line.bar:SetMinMaxValues(0, own.most)
		end
	end
	place:SetScript("OnUpdate", #running > 0 and Step or nil)
	Step()
end

local function Ends(name)
	for i = #running, 1, -1 do if running[i].name == name then table.remove(running, i) end end
end
local function Begins(name, _, most, _, _, label)
	if not name or name == "UNKNOWN" or not most or most <= 0 then return end
	for _, own in ipairs(running) do
		if own.name == name then
			own.most, own.label = most, label
			return
		end
	end
	if #running < MOST then running[#running + 1] = { name = name, most = most, label = label } end
end

function UF.CreateTimers()
	place = CreateFrame("Frame", nil, UIParent)
	UF.timerPlace = place
	place:SetSize(WIDTH, HEIGHT)
	for i = 1, MOST do
		local line = CreateFrame("Frame", nil, place)
		line:SetSize(WIDTH, HEIGHT)
		line:SetPoint("TOP", place, "TOP", 0, -(i - 1) * HEIGHT)
		line.name = Style.Font(line:CreateFontString(nil, "OVERLAY"), "name")
		line.name:SetPoint("TOPLEFT", line, "TOPLEFT", 0, 0)
		line.time = Style.Font(line:CreateFontString(nil, "OVERLAY"), "name")
		line.time:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, 0)
		line.bar = Style.Bar(line, "thin")
		line.bar:SetPoint("TOPLEFT", line, "TOPLEFT", 0, -22)
		line.bar:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, -22)
		lines[i] = line
	end
	for _, event in ipairs({ "MIRROR_TIMER_START", "MIRROR_TIMER_STOP" }) do place:RegisterEvent(event) end
	place:SetScript("OnEvent", function(_, event, ...)
		if event == "MIRROR_TIMER_START" then Begins(...) else Ends((...)) end
		Arrange()
	end)
	for i = 1, MOST do Begins(GetMirrorTimerInfo(i)) end -- (already under water)
	Arrange()
	K:RegisterMover(place, "timers", L["Breath and fatigue"], { "TOP", "TOP", 0, -190 }, function() return UF.Scale("player") end)
end
