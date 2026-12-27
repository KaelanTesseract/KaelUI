-- Small windows of other addons in our looks. Only pictures, fonts, colours and places are touched; what they say, their clicks
-- and where they were dragged to stay theirs.
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local WIDTH, EDGE, LINE, HEAD = 280, 14, 20, 38

-- OneForAll's timetable of ships and zeppelins: where to on the left, when on the right.
local function Timetable(frame)
	local ours = {} -- (our own pictures)
	local back = UI.Shape(frame, "BACKGROUND", "card")
	back:SetAllPoints(frame)
	ours[back] = true
	local cross
	local close
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsObjectType("Button") then close = child else child:Hide() end -- (the golden rim is a frame above the rest)
	end
	if close then
		for _, part in ipairs({ close:GetRegions() }) do part:Hide() end
		for _, part in ipairs({ close:GetChildren() }) do part:Hide() end
		cross = UI.Shape(close, "OVERLAY", "close")
		cross:SetSize(12, 12)
		cross:SetPoint("CENTER", close, "CENTER", 0, 0)
		close:HookScript("OnEnter", function() UI.Paint(cross, "ink") end)
		close:HookScript("OnLeave", function() UI.Paint(cross, "muted") end)
	end

	local function Bare()
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:GetObjectType() == "Texture" and not ours[region] then region:Hide() end -- (it colours them anew now and then: transparency alone would not last)
		end
		local scale = Style.Scale()
		UI.Paint(back, "menu", 0.95)
		if cross then UI.Paint(cross, "muted") end
		frame:SetWidth(WIDTH * scale)
		if frame.title then
			Style.ApplyFont(frame.title, "tipTitle", scale, "light")
			frame.title:SetTextColor(Style.Color("ink"))
			frame.title:ClearAllPoints()
			frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", EDGE * scale, -12 * scale)
		end
	end

	-- What a line is, told by the colour it was given; one that still has ours is what it was.
	local known = {}
	local function Kind(line)
		local r, g, b = line:GetTextColor()
		local before = known[line]
		if before and math.abs(before[1] - r) + math.abs(before[2] - g) + math.abs(before[3] - b) < 0.01 then return before[4] end
		if r < 0.6 and g > 0.9 then return "leaves" end
		local grey = math.abs(r - g) < 0.02 and math.abs(g - b) < 0.02
		return grey and r < 0.7 and "note" or grey and r < 0.8 and "arrives" or "place"
	end
	local COLORS = { leaves = "rep", arrives = "soft", note = "muted", place = "ink" }
	local function Dye(line, kind)
		local r, g, b = Style.Color(COLORS[kind])
		line:SetTextColor(r, g, b)
		known[line] = { r, g, b, kind }
	end

	local busy = false
	-- It writes its lines once a second and then sets its height: that is when they are put in their places.
	local function Arrange()
		if busy or type(frame.lines) ~= "table" then return end
		busy = true
		local scale, row, place = Style.Scale(), 0, nil
		for _, line in ipairs(frame.lines) do
			if line:IsShown() then
				local kind = Kind(line)
				line:ClearAllPoints()
				if place and (kind == "leaves" or kind == "arrives") then -- (when: beside the place above)
					line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -EDGE * scale, -(HEAD + (row - 1) * LINE) * scale)
					line:SetJustifyH("RIGHT")
					place:SetPoint("RIGHT", line, "LEFT", -10 * scale, 0)
					Style.ApplyFont(line, "tip", scale, "light")
					place = nil
				else
					local note = kind == "note"
					line:SetPoint("TOPLEFT", frame, "TOPLEFT", EDGE * scale, -(HEAD + row * LINE) * scale)
					line:SetJustifyH("LEFT")
					Style.ApplyFont(line, note and "tipSmall" or "tip", scale, "light")
					row, place = row + 1, not note and line or nil
				end
				Dye(line, kind)
			end
		end
		frame:SetHeight((HEAD + row * LINE + 10) * scale)
		busy = false
	end
	hooksecurefunc(frame, "SetHeight", function() K.Safe(Arrange) end)
	frame:HookScript("OnShow", function() K.Safe(Bare) end)
	UI.OnStyle(function() K.Safe(Bare) end)
	K.Safe(Arrange)
end

local GUESTS = { { addon = "OneForAll", frame = "OneForAllDockTimer", dress = Timetable } }

-- Such a window is made when it is first needed, and nobody says so: looked for once a second until it is there.
function M.TakeGuests()
	for _, guest in ipairs(GUESTS) do
		if not guest.waiting and M.DB().guests and C_AddOns.IsAddOnLoaded(guest.addon) then
			guest.waiting = C_Timer.NewTicker(1, function(ticker)
				local frame = _G[guest.frame]
				if not frame then return end
				ticker:Cancel()
				if not frame:IsForbidden() then K.Safe(guest.dress, frame) end
			end)
		end
	end
end
