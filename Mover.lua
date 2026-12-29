-- /kui move: drag the interface's parts, nudge them with the arrow keys, right-click to reset.
-- Positions are saved per profile, in Style's units (1/1080 of the screen's height).
local K = KaelUI
local L = K.L
local Style = K.Style

local SNAP, GRID = 6, 40
local movers, order = {}, {} -- key -> { frame, label, default, handle }
local moving, selected, overlay = false, nil, nil

local function Saved(key)
	local p = rawget(K:GetDB("Mover"), key)
	if type(p) == "table" and type(p[1]) == "string" and type(p[2]) == "string" and type(p[3]) == "number" and type(p[4]) == "number" then return p end
end

local function Point(key)
	local own = movers[key].default
	return Saved(key) or type(own) == "function" and own() or own
end
-- Where a part stands: { point, UIParent's point, x, y }.
function K:PlaceOf(key) return movers[key] and Point(key) end

local function Place(key)
	local mover = movers[key]
	local p, frame = Point(key), mover.frame
	local size = mover.size()
	frame:SetScale(Style.Scale(size))
	frame:ClearAllPoints()
	frame:SetPoint(p[1], UIParent, p[2], p[3] / size, p[4] / size)
end

local function PlaceAll()
	for _, key in ipairs(order) do Place(key) end
end

-- Those that stand beside another one go with it. (In combat only free windows can be moved: nothing stands beside them, and
-- the group's frames must not be touched.)
local function PlaceWith(key)
	Place(key)
	if InCombatLockdown() then return end
	for _, other in ipairs(order) do
		if other ~= key and type(movers[other].default) == "function" and not Saved(other) then Place(other) end
	end
end

local function MoveTo(key, x, y)
	local p = Point(key)
	K:GetDB("Mover")[key] = { p[1], p[2], x, y }
	PlaceWith(key)
end

function K:ResetPosition(key)
	K:GetDB("Mover")[key] = nil
	PlaceWith(key)
end

function K:NudgePosition(key, dx, dy)
	local p = Point(key)
	MoveTo(key, p[3] + dx, p[4] + dy)
end

-- How far to shift so one of `mine` meets one of `others`; 0 if nothing is near.
local function SnapShift(mine, others)
	local best = 0
	local distance = SNAP + 0.001
	for _, a in ipairs(mine) do
		for _, b in ipairs(others) do
			if math.abs(b - a) < distance then best, distance = b - a, math.abs(b - a) end
		end
	end
	return best
end
K.SnapShift = SnapShift

-- A frame's left/centre/right and bottom/centre/top, in Style's units.
local function Lines(frame, size)
	local x, y = frame:GetCenter()
	if not x then return {}, {} end
	x, y = x * size, y * size
	local w, h = frame:GetWidth() * size / 2, frame:GetHeight() * size / 2
	return { x - w, x, x + w }, { y - h, y, y + h }
end

local function Snap(key)
	local mover = movers[key]
	local xs, ys = Lines(mover.frame, mover.size())
	local toUnits = 1 / Style.Scale(1)
	local allX, allY = { UIParent:GetWidth() / 2 * toUnits }, { UIParent:GetHeight() / 2 * toUnits }
	for _, other in ipairs(order) do
		if other ~= key then
			local ox, oy = Lines(movers[other].frame, movers[other].size())
			for _, v in ipairs(ox) do allX[#allX + 1] = v end
			for _, v in ipairs(oy) do allY[#allY + 1] = v end
		end
	end
	K:NudgePosition(key, SnapShift(xs, allX), SnapShift(ys, allY))
end

-- ---- handles ----------------------------------------------------------------------------------------------------
local NUDGE = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }

local function Cursor()
	local x, y = GetCursorPosition()
	return x * 1080 / 768, y * 1080 / 768
end

local function Select(key)
	selected = key
	for _, other in ipairs(order) do
		local handle = movers[other].handle
		if handle then
			local r, g, b = Style.Color(other == key and "warn" or "mana")
			handle.back:SetColorTexture(r, g, b, 0.35)
		end
	end
end

-- A part of the frame itself moves it, also without /kui move. Only for frames the game doesn't protect: they may move in a fight.
function K:MoveBy(piece, key)
	local function Stop() piece:SetScript("OnUpdate", nil) end
	piece:EnableMouse(true)
	piece:RegisterForDrag("LeftButton")
	piece:SetScript("OnDragStart", function()
		local p = Point(key)
		local cx, cy = Cursor()
		local dx, dy = p[3] - cx, p[4] - cy
		piece:SetScript("OnUpdate", function()
			local x, y = Cursor()
			MoveTo(key, x + dx, y + dy)
		end)
	end)
	piece:SetScript("OnDragStop", Stop)
	piece:SetScript("OnHide", Stop)
end

local function CreateHandle(key)
	local mover = movers[key]
	local handle = CreateFrame("Button", nil, overlay)
	handle:SetAllPoints(mover.frame)
	handle:SetFrameStrata("DIALOG")
	handle:RegisterForClicks("AnyUp")
	handle:RegisterForDrag("LeftButton")
	handle.back = handle:CreateTexture(nil, "BACKGROUND")
	handle.back:SetAllPoints(handle)
	handle.text = Style.Font(handle:CreateFontString(nil, "OVERLAY"), "name")
	handle.text:SetPoint("CENTER", handle, "CENTER", 0, 0)
	handle.text:SetText(mover.label)
	handle:SetScript("OnClick", function(_, button)
		if button == "RightButton" then K:ResetPosition(key) end
		Select(key)
	end)
	handle:SetScript("OnDragStart", function()
		Select(key)
		local p = Point(key)
		local cx, cy = Cursor()
		local dx, dy = p[3] - cx, p[4] - cy
		handle:SetScript("OnUpdate", function() -- only while dragging
			local x, y = Cursor()
			MoveTo(key, x + dx, y + dy)
			Snap(key)
		end)
	end)
	handle:SetScript("OnDragStop", function() handle:SetScript("OnUpdate", nil) end)
	return handle
end

local function CreateOverlay()
	overlay = CreateFrame("Frame", nil, UIParent)
	overlay:SetAllPoints(UIParent)
	overlay:SetFrameStrata("DIALOG")
	overlay.lines = {}
	overlay:SetScript("OnKeyDown", function(self, pressed)
		local step = NUDGE[pressed]
		self:SetPropagateKeyboardInput(not (step and selected))
		if step and selected then K:NudgePosition(selected, step[1], step[2]) end
	end)
end

local function DrawGrid()
	for _, line in ipairs(overlay.lines) do line:Hide() end
	local used = 0
	local function Line(vertical, offset)
		used = used + 1
		local line = overlay.lines[used] or overlay:CreateTexture(nil, "BACKGROUND")
		overlay.lines[used] = line
		line:Show()
		line:ClearAllPoints()
		local r, g, b = Style.Color(offset == 0 and "accent" or "muted")
		line:SetColorTexture(r, g, b, offset == 0 and 0.7 or 0.2)
		if vertical then
			line:SetPoint("TOP", overlay, "TOP", offset, 0)
			line:SetPoint("BOTTOM", overlay, "BOTTOM", offset, 0)
			line:SetWidth(Style.Pixel(overlay, 1))
		else
			line:SetPoint("LEFT", overlay, "LEFT", 0, offset)
			line:SetPoint("RIGHT", overlay, "RIGHT", 0, offset)
			line:SetHeight(Style.Pixel(overlay, 1))
		end
	end
	local step = GRID * Style.Scale(1)
	for _, vertical in ipairs({ true, false }) do
		Line(vertical, 0)
		local half = (vertical and UIParent:GetWidth() or UIParent:GetHeight()) / 2
		for i = 1, math.floor(half / step) do
			Line(vertical, i * step)
			Line(vertical, -i * step)
		end
	end
end

function K:SetMoving(on)
	if on == moving then return end
	if on and InCombatLockdown() then
		K:Print(L["Not in combat."])
		return
	end
	moving = on
	if on then
		if not overlay then CreateOverlay() end
		DrawGrid()
		for _, key in ipairs(order) do
			movers[key].handle = movers[key].handle or CreateHandle(key)
		end
		Select(nil)
		overlay:EnableKeyboard(true)
		overlay:Show()
		K:Print(L["Drag to move, arrow keys for fine steps, right-click to reset. /kui move again when done."])
	else
		for _, key in ipairs(order) do
			if movers[key].handle then movers[key].handle:SetScript("OnUpdate", nil) end
		end
		overlay:EnableKeyboard(false)
		overlay:Hide()
	end
end

function K:IsMoving() return moving end

-- defaultPoint: { point, UIParent's point, x, y } in Style's units, or a function that gives it (beside another part); size(): the part's own size factor (optional).
function K:RegisterMover(frame, key, label, defaultPoint, size)
	if not movers[key] then order[#order + 1] = key end
	local mover = movers[key] or {} -- (the same table again: its handle belongs to it)
	mover.frame, mover.label, mover.default, mover.size = frame, label, defaultPoint, size or function() return 1 end
	movers[key] = mover
	K:AfterCombat(function() Place(key) end)
end

function K:MoverFrame(key) return movers[key] and movers[key].frame end

K:RegisterModule("Mover", { OnStyle = PlaceAll })
K:RegisterCommand("move", "Move the interface's parts", function() K:SetMoving(not moving) end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED") -- (the lockdown starts right after this event)
events:SetScript("OnEvent", function() K:SetMoving(false) end)
