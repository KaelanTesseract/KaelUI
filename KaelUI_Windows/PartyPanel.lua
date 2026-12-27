-- The panel at the left edge while one is in a group: who is there, marks, ready check, leaving.
-- Nearly all of it only the game may do. So its own panel stays as it is but unseen, and its buttons lie over what we draw.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, WIDTH, MARK, TALL = 14, 232, 46, 28
local LOOKS = { card = true, haze = true }
local ROLES = { "tank", "healer", "damage" }
local OF = { TANK = "tank", HEALER = "healer", DAMAGER = "damage" }
-- What can be done: the game's button, its word. (Settings, filters and hiding are about the game's own raid frames, which ours replace.)
local ACTS = { { "readyCheckButton", "CRF_READY_CHECK" }, { "rolePollButton", "CRF_ROLE_POLL" }, { "countdownButton", "CRF_COUNTDOWN" }, { "everyoneIsAssistButton", "CRF_ALL_ASSIST" },
	{ "ModeControlDropdown", nil, "Group type" }, { "difficulty", "CRF_DIFFICULTY" }, { "RestrictPingsDropdown", nil, "Who pings" }, { "editMode", "CRF_EDIT_MODE" } }

local panel, small
local faces, was = {}, {} -- faces[button of the game] = what we draw for it; was: where it stood
local waiting = false

local function Look() return LOOKS[M.DB().party] and M.DB().party or "card" end
local function Ours() return M.DB().party ~= "game" end
local function Open(frame) return frame ~= nil and frame:IsShown() end

-- ---- the game's buttons over ours -------------------------------------------------------------------------------------------------------------------
local function Under(button, face)
	if faces[button] then return end
	faces[button] = face
	face:EnableMouse(false)
	button:HookScript("OnEnter", function() if Ours() and face:GetScript("OnEnter") then face:GetScript("OnEnter")(face) end end)
	button:HookScript("OnLeave", function() if Ours() and face:GetScript("OnLeave") then face:GetScript("OnLeave")(face) end end)
end

local function Lay(button)
	local _, on = button:GetPoint(1)
	if on == faces[button] then return end -- (the game puts them back whenever the group changes)
	was[button] = { button:GetPoint(1) }
	was[button].width, was[button].height = button:GetWidth(), button:GetHeight()
	button:ClearAllPoints()
	button:SetAllPoints(faces[button])
end

local function GiveBack()
	for button, place in pairs(was) do
		button:ClearAllPoints()
		if place[1] then button:SetPoint(unpack(place, 1, 5)) end
		button:SetSize(place.width, place.height)
	end
	was = {}
end

-- ---- drawing --------------------------------------------------------------------------------------------------------------------------------
local function CountRoles()
	local count = { tank = 0, healer = 0, damage = 0 }
	local raid = IsInRaid()
	for i = raid and 1 or 0, raid and GetNumGroupMembers() or 4 do
		local unit = i == 0 and "player" or (raid and "raid" or "party") .. i
		if UnitExists(unit) then
			local role = UnitGroupRolesAssigned(unit)
			role = not issecretvalue(role) and OF[role]
			if role then count[role] = count[role] + 1 end
		end
	end
	return count
end

local function DrawCount()
	local text = CompactRaidFrameManager.displayFrame.memberCountLabel:GetText()
	panel.count:SetText(text)
	small.count:SetText(text)
end

local function DrawMarks(y)
	local marks = CompactRaidFrameManager.displayFrame.raidMarkers
	local there = Open(marks)
	local ground = there and marks.activeTab == marks.raidMarkerGroundTab
	panel.unit:SetShown(there)
	panel.floor:SetShown(there)
	for _, face in ipairs(panel.marks) do face:SetShown(there) end
	panel.off:SetShown(there and Open(marks.raidMarkerRemove))
	panel.reset:SetShown(there)
	panel.hint:SetShown(false)
	if not there then return y end
	panel.unit.Set(GROUPMANAGER_UNIT_MARKER, not ground)
	panel.floor.Set(GROUPMANAGER_GROUND_MARKER, ground)
	panel.unit:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD - 7, -y)
	panel.floor:SetPoint("LEFT", panel.unit, "RIGHT", 4, 0)
	y = y + 32
	local target = GetRaidTargetIndex("target")
	if issecretvalue(target) then target = nil end
	for i, face in ipairs(panel.marks) do
		local button = marks["raidMarker" .. i]
		face:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + ((i - 1) % 4) * (MARK + 7), -y - math.floor((i - 1) / 4) * (MARK + 7))
		local on
		if ground then on = IsRaidMarkerActive(WORLD_RAID_MARKER_ORDER[i]) else on = target == button:GetID() end
		if issecretvalue(on) then on = false end
		face.on = on and true or false
		face.Draw()
	end
	y = y + 2 * (MARK + 7) + 3
	panel.off:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y)
	panel.reset:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -y)
	panel.reset.SetUsable(marks.raidMarkerReset:IsEnabled() and true or false)
	if not ground and not marks.raidMarker1:IsEnabled() then -- (the game paints them grey then; ours keep their colours and say why)
		panel.hint:SetShown(true)
		panel.hint:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y - 5)
		panel.reset:Hide()
	end
	return y + TALL + 10
end

local function DrawActs(y)
	local shown, half = 0, (WIDTH - 2 * PAD - 6) / 2
	for _, own in ipairs(ACTS) do
		local button = CompactRaidFrameManager.displayFrame[own[1]]
		local face = button and faces[button]
		if face then
			local there = Open(button)
			face:SetShown(there)
			if there then
				face:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + (shown % 2) * (half + 6), -y - math.floor(shown / 2) * (TALL + 6))
				face:SetWidth(half)
				face.SetUsable(button:IsEnabled() and true or false)
				if own[1] == "everyoneIsAssistButton" and button:GetChecked() then face.label:SetTextColor(Style.Color("mana")) end
				shown = shown + 1
			end
		end
	end
	return shown > 0 and y + math.ceil(shown / 2) * (TALL + 6) + 6 or y
end

local function DrawLeaving(y)
	for _, button in ipairs({ CompactRaidFrameManagerLeavePartyButton, CompactRaidFrameManagerLeaveInstanceGroupButton }) do
		local face = faces[button]
		local there = Open(CompactRaidFrameManager.BottomButtons) and Open(button)
		face:SetShown(there)
		if there then
			face:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y)
			face.label:SetText(button:GetText())
			face:SetWidth(WIDTH - 2 * PAD)
			face.SetUsable(button:IsEnabled() and true or false)
			face.Red()
			y = y + TALL + 6
		end
	end
	return y
end

local function Draw()
	local game = CompactRaidFrameManager
	if not Ours() then return end
	local open = game:IsShown() and game.displayFrame:IsShown()
	panel:SetShown(open)
	small:SetShown(game:IsShown() and not open)
	if not game:IsShown() then return end
	local scale = Style.Scale(M.DB().scale)
	for _, own in ipairs({ panel, small }) do
		own:SetScale(scale)
		own:ClearAllPoints()
		own:SetPoint("TOPLEFT", UIParent, "TOPLEFT", own == panel and 8 or 0, -170)
		own.ground.Set(Look())
	end
	DrawCount()
	if open then
		panel.name:SetText(IsInRaid() and RAID or PARTY)
		local count, x = CountRoles(), PAD
		for _, role in ipairs(ROLES) do
			local part, there = panel.roles[role], count[role] > 0
			part.icon:SetShown(there)
			part.count:SetShown(there)
			if there then
				part.icon:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -42)
				part.count:SetText(count[role])
				x = x + 48
			end
		end
		local y = DrawActs(DrawMarks(x > PAD and 70 or 44))
		panel:SetSize(WIDTH, DrawLeaving(y) + PAD - 6)
	end
	for button in pairs(faces) do Lay(button) end
end

-- ---- following the game ---------------------------------------------------------------------------------------------------------------------
local function Later() -- (the game does several things at once)
	if waiting then return end
	waiting = true
	C_Timer.After(0, function()
		waiting = false
		if CompactRaidFrameManager:IsProtected() then K:AfterCombat(Draw) else K.Safe(Draw) end
	end)
end

-- The game takes the marks' colours away while one has no target: they keep them.
local function Colour()
	local marks = CompactRaidFrameManager.displayFrame.raidMarkers
	for i = 1, #panel.marks do marks["raidMarker" .. i].markerTexture:SetDesaturated(false) end
end

function M.FollowParty()
	local game, ours = CompactRaidFrameManager, Ours()
	local function Show()
		game:SetAlpha(ours and 0 or 1)
		game:EnableMouse(not ours) -- (its buttons still take the mouse; the empty ground around them must not)
		if not ours then
			GiveBack()
			panel:Hide()
			small:Hide()
		end
		Colour()
	end
	if game:IsProtected() then K:AfterCombat(Show) else Show() end
	Later()
end

local function Mark(i)
	local face = CreateFrame("Button", nil, panel)
	face:SetSize(MARK, MARK)
	face.back = UI.Shape(face, "BACKGROUND", "button")
	face.back:SetAllPoints(face)
	face.icon = face:CreateTexture(nil, "ARTWORK")
	face.icon:SetSize(28, 28)
	face.icon:SetPoint("CENTER", face, "CENTER", 0, 0)
	face.icon:SetAtlas("GM-raidMarker" .. i) -- (the game's own picture, in its colours)
	face.icon:SetSize(28, 28)
	function face.Draw() UI.Paint(face.back, face.on and "mana" or "ink", face.on and 0.45 or face.hover and 0.16 or 0.07) end
	face:SetScript("OnEnter", function() face.hover = true face.Draw() end)
	face:SetScript("OnLeave", function() face.hover = false face.Draw() end)
	return face
end

local function Card(name)
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:Hide()
	frame:SetFrameStrata("LOW") -- (under the game's buttons)
	frame:SetFrameLevel(100)
	frame:EnableMouse(true)
	frame.ground = M.Ground(frame)
	frame.count = UI.Text(frame, name and "body" or "note", name and "soft" or nil)
	return frame
end

local function Create()
	local game = CompactRaidFrameManager
	local shown = game.displayFrame
	panel, small = Card(true), Card()
	M.party, M.partySmall = panel, small
	panel.name = UI.Text(panel, "title")
	panel.name:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -11)
	panel.cross = M.Cross(panel)
	panel.cross:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -10)
	panel.count:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -38, -13)
	Under(game.toggleButtonBack, panel.cross)
	small:SetSize(74, 36)
	small.face = CreateFrame("Button", nil, small)
	small.face:SetAllPoints(small)
	small.icon = UI.Shape(small, "ARTWORK", "tab_group")
	small.icon:SetSize(20, 20)
	small.icon:SetPoint("LEFT", small, "LEFT", 10, 0)
	UI.OnStyle(function() UI.Paint(small.icon, "soft") end)
	small.face:SetScript("OnEnter", function() UI.Paint(small.icon, "ink") end)
	small.face:SetScript("OnLeave", function() UI.Paint(small.icon, "soft") end)
	small.count:SetPoint("LEFT", small.icon, "RIGHT", 7, 0)
	Under(game.toggleButtonForward, small.face)

	panel.roles = {}
	for _, role in ipairs(ROLES) do
		local icon, count = UI.Shape(panel, "ARTWORK", "role_" .. role), UI.Text(panel, "body")
		icon:SetSize(18, 18)
		count:SetPoint("LEFT", icon, "RIGHT", 5, 0)
		UI.OnStyle(function() UI.Paint(icon, "muted") end)
		panel.roles[role] = { icon = icon, count = count }
	end
	local marks = shown.raidMarkers
	panel.unit, panel.floor = UI.Chip(panel, GROUPMANAGER_UNIT_MARKER), UI.Chip(panel, GROUPMANAGER_GROUND_MARKER)
	Under(marks.raidMarkerUnitTab, panel.unit)
	Under(marks.raidMarkerGroundTab, panel.floor)
	panel.marks = {}
	for i = 1, 8 do
		panel.marks[i] = Mark(i)
		Under(marks["raidMarker" .. i], panel.marks[i])
	end
	panel.off, panel.reset = UI.SmallButton(panel, L["Take mark off"]), UI.SmallButton(panel, L["Take off all"])
	panel.off:SetWidth((WIDTH - 2 * PAD - 6) / 2)
	panel.reset:SetWidth((WIDTH - 2 * PAD - 6) / 2)
	Under(marks.raidMarkerRemove, panel.off)
	Under(marks.raidMarkerReset, panel.reset)
	panel.hint = UI.Text(panel, "note", "muted")
	panel.hint:SetWidth(WIDTH - 2 * PAD)
	panel.hint:SetText(L["Choose a target to mark it."])
	for _, own in ipairs(ACTS) do
		if shown[own[1]] then Under(shown[own[1]], UI.SmallButton(panel, own[2] and _G[own[2]] or L[own[3]])) end
	end
	for _, button in ipairs({ CompactRaidFrameManagerLeavePartyButton, CompactRaidFrameManagerLeaveInstanceGroupButton }) do
		local face = UI.SmallButton(panel, "")
		function face.Red() if face:IsEnabled() then face.label:SetTextColor(Style.Color("bad")) end end
		for _, script in ipairs({ "OnEnter", "OnLeave" }) do
			local draw = face:GetScript(script)
			face:SetScript(script, function()
				draw(face)
				face.Red()
			end)
		end
		Under(button, face)
	end
	for _, face in pairs(faces) do if face.label then face:SetHeight(TALL) end end
end

function M.StartParty()
	Create()
	for _, name in ipairs({ "UpdateShown", "UpdateOptionsFlowContainer", "Expand", "Collapse" }) do hooksecurefunc("CompactRaidFrameManager_" .. name, Later) end
	hooksecurefunc("CompactRaidFrameManager_UpdateRaidIcons", function()
		K.Safe(Colour)
		Later()
	end)
	hooksecurefunc("CompactRaidFrameManager_UpdateHeaderInfo", function() if Ours() then K.Safe(DrawCount) end end) -- (comes often: only the number)
end
