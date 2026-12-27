-- A flight: how long it still takes, as a small bar or over the whole screen with everything else faded out. An
-- open window, or a question that needs an answer, brings the interface back for a while; if wanted a whisper too, or
-- moving the mouse. The small bar stands in for the view then.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, EDGE = 260, 12
local HEIGHT = 1080 -- (of the view, whatever the screen has)
local ENTER, LEAVE = 1.6, 1.4 -- (seconds)
local STAY, WHISPER = 3, 10 -- (how long the interface stays after the mouse moved, after a whisper)
local DEMO = 14
local WIDER = 1002 / 668 -- (a map's width to its height)
local bar, stage
local flight -- { from, to, map, stops, asked, began = nil until it is in the air, early = it was cut short }
local own -- what the view is told; see Begin
local views = {} -- key -> the view's frame, made when first shown
local held, mouseX, mouseY = 0, nil, nil
local interface = 1 -- (how much of the interface is to be seen)
local hidMap = false

local function Key(it) return it.from .. " > " .. it.to end
local function Whole(it) return it.demo or K:GetShared("Flights")[Key(it)] end
local function Short(name) return name and (name:match("^([^,]+)") or name) or "?" end

local function Clock(seconds)
	seconds = math.max(0, math.floor(seconds + 0.5))
	return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

function Q.Ease(x)
	x = math.max(0, math.min(1, x))
	return x * x * (3 - 2 * x)
end

-- ---- the way there -------------------------------------------------------------------------------------------------------
-- The places flown over, the first and the last included: { name, x, y, at = how much of the way lies behind there }.
local function Stops(index, from, to)
	local places = {}
	local map = GetTaxiMapID()
	for _, node in ipairs(map and C_TaxiMap.GetAllTaxiNodes(map) or {}) do
		local x, y = node.position:GetXY()
		places[node.slotIndex] = { name = Short(node.name), x = x, y = y }
	end
	local stops = {}
	for route = 1, GetNumRoutes(index) do
		if route == 1 then stops[1] = places[TaxiGetNodeSlot(index, route, true)] end
		stops[#stops + 1] = places[TaxiGetNodeSlot(index, route, false)]
	end
	if #stops < 2 then return { { name = Short(from), at = 0 }, { name = Short(to), at = 1 } } end
	return stops, map
end

local function Far(a, b) return math.sqrt(((a.x - b.x) * WIDER) ^ 2 + (a.y - b.y) ^ 2) end

local function Measure(stops)
	local whole = 0
	for i, stop in ipairs(stops) do
		if i > 1 then whole = whole + (stop.x and stops[i - 1].x and Far(stop, stops[i - 1]) or 1) end
		stop.at = whole
	end
	for _, stop in ipairs(stops) do stop.at = whole > 0 and stop.at / whole or 0 end
end

local function Here(it)
	local spot = it.map and C_Map.GetPlayerMapPosition(it.map, "player")
	if not spot then return end
	local x, y = spot:GetXY()
	if x and not issecretvalue(x) then return { x = x, y = y } end
end

-- How much of the way is done: by the time where it is known, else by the place.
local function Done(it, here)
	local whole = Whole(it)
	local gone = GetTime() - it.began
	if whole then return math.min(1, gone / whole) end
	if not here then return 1 - math.exp(-gone / 120) end
	local best, done = math.huge, 0
	for i = 2, #it.stops do
		local a, b = it.stops[i - 1], it.stops[i]
		if a.x and b.x then
			local dx, dy = (b.x - a.x) * WIDER, b.y - a.y
			local long = dx * dx + dy * dy
			local part = long > 0 and math.max(0, math.min(1, ((here.x - a.x) * WIDER * dx + (here.y - a.y) * dy) / long)) or 0
			local off = Far(here, { x = a.x + (b.x - a.x) * part, y = a.y + (b.y - a.y) * part })
			if off < best then best, done = off, a.at + (b.at - a.at) * part end
		end
	end
	return math.max(own and own.p or 0, done)
end

-- ---- the interface --------------------------------------------------------------------------------------------------------
local function Interface(much)
	if much == interface then return end
	interface = much
	UIParent:SetAlpha(much)
	-- (The map's arrows and dots would stay to be seen.)
	if much < 0.05 and not hidMap and Minimap:IsShown() and not InCombatLockdown() then
		hidMap = true
		Minimap:Hide()
	elseif much >= 0.05 and hidMap then
		hidMap = false
		K:AfterCombat(function() Minimap:Show() end)
	end
end

Q.Interface = Interface
function Q.InFlight() return own ~= nil end

local function Busy()
	return InCombatLockdown() or GetCurrentKeyBoardFocus() ~= nil or GameMenuFrame:IsShown() or WorldMapFrame:IsShown() or IsAnyBagOpen()
		or GetUIPanel("left") ~= nil or GetUIPanel("center") ~= nil or GetUIPanel("right") ~= nil or GetUIPanel("fullscreen") ~= nil
		or K.Options ~= nil and K.Options.window:IsShown()
end

local function Hold(seconds) held = math.max(held, GetTime() + seconds) end

local function Wanted()
	if own.demo then return false end
	local x, y = GetCursorPosition()
	if K:GetDB("QoL").back == "mouse" and mouseX and (math.abs(x - mouseX) > 4 or math.abs(y - mouseY) > 4) then Hold(STAY) end
	mouseX, mouseY = x, y
	if Busy() then Hold(1) end
	return GetTime() < held
end

-- ---- the view ----------------------------------------------------------------------------------------------------------------
local function Finish()
	own = nil
	stage:Hide()
	Interface(1)
end

local function Facing(here)
	local last = own.stops[#own.stops]
	local there = here and last.x and math.deg(math.atan2((last.x - here.x) * WIDER, here.y - last.y)) or own.there or 90
	local facing = GetPlayerFacing()
	if own.demo then facing = -math.rad(there - 40 * math.cos(own.p * 3)) end
	own.there = there % 360
	own.facing = facing and not issecretvalue(facing) and -math.deg(facing) % 360 or own.there
end

local function Words()
	local whole = Whole(own.flight)
	local gone = GetTime() - own.flight.began
	own.clock = whole and Clock(whole - gone) or Clock(gone)
	own.time = whole and L["%s to go"]:format(own.clock) or L["first flight, %s"]:format(own.clock)
end

local function Step(_, elapsed)
	local it = own.flight
	own.t = own.t + elapsed
	if own.left then
		own.left = own.left + elapsed
		if own.left >= LEAVE then return Finish() end
		own.p = 1
	else
		local here = not own.demo and Here(it) or nil
		own.here = here
		local to = Done(it, here)
		own.p = Whole(it) and to or own.p + (to - own.p) * math.min(1, elapsed * 2)
		Words()
		Facing(here)
		if own.demo and own.p >= 1 then own.left = 0 end
	end
	own.v = Q.Ease(own.t / ENTER) * (own.left and 1 - Q.Ease(own.left / LEAVE) or 1)
	local want = (own.left or Wanted()) and 1 or 0
	own.shown = own.shown or 0
	if not own.left then own.shown = math.max(0, math.min(1, own.shown + (want == 1 and elapsed * 4 or -elapsed))) end
	local back = own.left and Q.Ease(own.left / LEAVE) or math.max(1 - Q.Ease(own.t / 1.1), own.shown)
	Interface(math.max(back, own.shown))
	stage:SetAlpha(1 - own.shown)
	Q.VIEWS[own.key].Draw(views[own.key], own)
end

local function Begin(it)
	local key = K:GetDB("QoL").view
	if not Q.VIEWS[key] or it.failed or Q.InAway() then return end
	if not stage then
		stage = CreateFrame("Frame", nil, nil)
		Q.stage = stage
		stage:Hide()
		stage:SetFrameStrata("BACKGROUND")
		stage:SetScale(768 / HEIGHT)
		stage:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		stage:SetScript("OnUpdate", function(_, elapsed)
			if not K.Safe(function() Step(nil, elapsed) return true end) then
				own.flight.failed = true
				Finish() -- (never without an interface)
			end
		end)
	end
	local width, height = GetPhysicalScreenSize()
	width = HEIGHT * width / height
	stage:SetSize(width, HEIGHT)
	if not views[key] then
		views[key] = CreateFrame("Frame", nil, stage)
		views[key]:SetAllPoints(stage)
		Q.VIEWS[key].Build(views[key], width)
	end
	for name, view in pairs(views) do view:SetShown(name == key) end
	own = { key = key, flight = it, demo = it.demo ~= nil, stops = it.stops, map = it.map, from = Short(it.from), to = Short(it.to), t = 0, p = 0, v = 0 }
	mouseX, held = nil, 0
	if Q.VIEWS[key].Start then Q.VIEWS[key].Start(views[key], own) end
	Words()
	stage:Show()
end

local function Land(at) -- (at once: after a loading screen)
	if not own then return end
	if at then Finish() elseif not own.left then own.left = 0 end
end

-- ---- the small bar -------------------------------------------------------------------------------------------------------------
local function Draw()
	local whole = Whole(flight)
	local gone = GetTime() - flight.began
	bar.name:SetText(Short(flight.to))
	bar.time:SetText(whole and Clock(whole - gone) or L["first flight, %s"]:format(Clock(gone)))
	bar.fill:SetValue(whole and math.min(1, gone / whole) or 0)
	bar:SetShown(Q.DB().flights)
	if Q.DB().flights and not own then Begin(flight) elseif not Q.DB().flights and own and not own.demo then Finish() end
end

local function Tick()
	if not flight then return end
	local flying = UnitOnTaxi("player")
	if not flight.began then
		if flying then flight.began = GetTime() elseif GetTime() - flight.asked > 5 then flight = nil return end -- (no money, or in a fight)
	elseif not flying then
		if not flight.early then K:GetShared("Flights")[Key(flight)] = math.floor(GetTime() - flight.began + 0.5) end
		flight = nil
		K:GetShared("QoL").flight = nil
		Land()
		return bar:Hide()
	end
	if flight.began then
		K:GetShared("QoL").flight = flight -- (for a /reload on the way)
		Draw()
	end
	C_Timer.After(0.5, function() K.Safe(Tick) end)
end

local function Depart(index)
	local from
	for i = 1, NumTaxiNodes() do if TaxiNodeGetType(i) == "CURRENT" then from = TaxiNodeName(i) end end
	local to = TaxiNodeName(index)
	if not from or not to then return end
	local running = flight ~= nil
	flight = { from = from, to = to, asked = GetTime() }
	flight.stops, flight.map = Stops(index, from, to)
	Measure(flight.stops)
	if not running then Tick() end
end

function Q.CreateFlight()
	bar = UI.Panel(UIParent, WIDTH, 44, "MEDIUM", "card")
	Q.flight = bar
	bar:EnableMouse(false)
	bar.name = UI.Text(bar, "note", "ink")
	bar.name:SetPoint("TOPLEFT", bar, "TOPLEFT", EDGE, -9)
	bar.name:SetWidth(WIDTH - 2 * EDGE - 90)
	bar.name:SetJustifyH("LEFT")
	bar.name:SetWordWrap(false)
	bar.time = UI.Text(bar, "note", "muted")
	bar.time:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -EDGE, -9)
	bar.fill = CreateFrame("StatusBar", nil, bar)
	Style.Fill(bar.fill)
	bar.fill:SetMinMaxValues(0, 1)
	bar.fill:SetHeight(3)
	bar.fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", EDGE, 9)
	bar.fill:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -EDGE, 9)
	UI.OnStyle(function() bar.fill:SetStatusBarColor(Style.Color("highlight")) end)
	K:RegisterMover(bar, "flight", L["Flight"], { "TOP", "TOP", 0, -90 })
	hooksecurefunc("TakeTaxiNode", function(index) K.Safe(Depart, index) end)
	hooksecurefunc("TaxiRequestEarlyLanding", function() if flight then flight.early = true end end)
end

function K:RedrawFlight() if own then Finish() end end -- (begins anew with the next look at the flight)

-- A made-up flight, to see the view chosen. A click ends it.
function K:ShowFlight()
	if InCombatLockdown() then return K:Print(L["Not in combat."]) end
	if own then return end
	local map = C_Map.GetBestMapForUnit("player")
	local info = map and C_Map.GetMapInfo(map)
	local it = { from = "Stormwind", to = "Booty Bay", demo = DEMO, began = GetTime(), map = info and info.parentMapID and info.parentMapID > 0 and info.parentMapID or map,
		stops = { { name = "Stormwind", x = 0.42, y = 0.40 }, { name = "Sentinel Hill", x = 0.40, y = 0.48 }, { name = "Darkshire", x = 0.52, y = 0.52 },
			{ name = "Nesingwary", x = 0.47, y = 0.62 }, { name = "Booty Bay", x = 0.43, y = 0.70 } } }
	Measure(it.stops)
	Begin(it)
end

-- ---- on the way --------------------------------------------------------------------------------------------------------------------
Q.On("GLOBAL_MOUSE_DOWN", nil, function() if own and own.demo and not own.left and own.t > 0.5 then own.left = 0 end end)
Q.On("PLAYER_REGEN_DISABLED", nil, function() if own and own.demo then Finish() else Hold(STAY) end end)
for _, event in ipairs({ "PARTY_INVITE_REQUEST", "READY_CHECK", "LFG_PROPOSAL_SHOW" }) do Q.On(event, nil, function() Hold(WHISPER) end) end
for _, event in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER" }) do
	Q.On(event, nil, function() if K:GetDB("QoL").back ~= "windows" then Hold(WHISPER) end end)
end

Q.On("PLAYER_ENTERING_WORLD", nil, function(login, reload)
	if own and (own.demo or not UnitOnTaxi("player")) then Land(true) end
	local was = K:GetShared("QoL").flight
	if flight or type(was) ~= "table" or not (login or reload) then return end
	K:GetShared("QoL").flight = nil
	if reload and UnitOnTaxi("player") and was.stops and GetTime() >= was.began then
		flight = was
		Tick()
	end
end)
