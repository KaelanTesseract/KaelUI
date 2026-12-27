-- The game's group panel for the tests. G.lead, G.marked (the target's mark), G.markable, G.floor[id]; G.panel(open): what the game does when the group changes
return function(G)
	local W = G.W
	G.floor = {}
	local function create(kind, parent, name)
		local f = W.CreateFrame(kind, name, parent)
		if name then _G[name] = f end
		function f:IsProtected() return false end
		return f
	end
	RAID, PARTY, GROUPMANAGER_UNIT_MARKER, GROUPMANAGER_GROUND_MARKER = "Raid", "Party", "Unit", "Ground"
	CRF_READY_CHECK, CRF_ROLE_POLL, CRF_COUNTDOWN, CRF_ALL_ASSIST, CRF_DIFFICULTY, CRF_EDIT_MODE = "Ready Check", "Role Poll", "Countdown", "Everyone Is Assist", "Difficulty", "Edit Mode"
	WORLD_RAID_MARKER_ORDER = { 8, 4, 1, 7, 2, 3, 6, 5 }
	GetRaidTargetIndex = GetRaidTargetIndex or function() return G.marked end
	IsRaidMarkerActive = function(id) return G.floor[id] or false end
	UnitGroupRolesAssigned = UnitGroupRolesAssigned or function() return "NONE" end
	IsInRaid = IsInRaid or function() return false end
	GetNumGroupMembers = GetNumGroupMembers or function() return 0 end
	UnitExists = UnitExists or function() return false end
	local game = create("Frame", UIParent, "CompactRaidFrameManager")
	game:Hide()
	local shown = create("Frame", game)
	game.displayFrame = shown
	shown:Hide()
	shown.memberCountLabel = shown:CreateFontString()
	game.toggleButtonBack, game.toggleButtonForward, game.BottomButtons = create("Button", game), create("Button", game), create("Frame", game)
	local function button(parent, what, kind)
		local b = create(kind or "Button", parent)
		b:SetSize(32, 32)
		b:SetScript("OnClick", function() G.calls[#G.calls + 1] = what end)
		return b
	end
	for _, name in ipairs({ "readyCheckButton", "rolePollButton", "countdownButton", "everyoneIsAssistButton", "ModeControlDropdown", "difficulty", "RestrictPingsDropdown", "editMode" }) do shown[name] = button(shown, name, name == "everyoneIsAssistButton" and "CheckButton" or nil) end
	for name, text in pairs({ LeaveParty = "Leave Party", LeaveInstanceGroup = "Leave Instance Group" }) do
		local b = button(game.BottomButtons, name)
		b:SetText(text)
		_G["CompactRaidFrameManager" .. name .. "Button"] = b
	end
	local marks = create("Frame", shown)
	shown.raidMarkers = marks
	marks.raidMarkerUnitTab, marks.raidMarkerGroundTab = button(marks, "unit"), button(marks, "ground")
	marks.activeTab = marks.raidMarkerUnitTab
	for i = 1, 8 do
		local b = button(marks, "mark " .. i)
		b:SetID(9 - i)
		b.markerTexture = b:CreateTexture()
		marks["raidMarker" .. i] = b
	end
	marks.raidMarkerRemove, marks.raidMarkerReset = button(marks, "off"), button(marks, "reset")
	function CompactRaidFrameManager_UpdateRaidIcons()
		local unit = marks.activeTab == marks.raidMarkerUnitTab
		for i = 1, 8 do
			marks["raidMarker" .. i].markerTexture:SetDesaturated(unit and not G.markable)
			marks["raidMarker" .. i]:SetEnabled(not unit or G.markable and true or false)
		end
		marks.raidMarkerRemove:SetShown(unit and G.marked ~= nil)
		marks.raidMarkerReset:SetEnabled(not unit or G.marked ~= nil)
	end
	marks.raidMarkerGroundTab:SetScript("OnClick", function() marks.activeTab = marks.raidMarkerGroundTab CompactRaidFrameManager_UpdateRaidIcons() end)
	function CompactRaidFrameManager_UpdateHeaderInfo() shown.memberCountLabel:SetText(G.heads or "5/5") end
	function CompactRaidFrameManager_UpdateOptionsFlowContainer()
		local lead, raid = G.lead or false, IsInRaid()
		for _, name in ipairs({ "readyCheckButton", "rolePollButton", "countdownButton", "ModeControlDropdown", "RestrictPingsDropdown", "difficulty" }) do shown[name]:SetShown(lead) end
		shown.everyoneIsAssistButton:SetShown(raid)
		marks:SetShown(not raid or lead)
		CompactRaidFrameManagerLeaveInstanceGroupButton:SetEnabled(false)
		for _, name in ipairs({ "readyCheckButton", "editMode" }) do shown[name]:ClearAllPoints() shown[name]:SetPoint("TOPLEFT", shown, "TOPLEFT", 10, -48) end
	end
	function CompactRaidFrameManager_UpdateShown() CompactRaidFrameManager_UpdateOptionsFlowContainer() end
	local function open(on)
		shown:SetShown(on)
		game.toggleButtonBack:SetShown(on)
		game.toggleButtonForward:SetShown(not on)
		game.BottomButtons:SetShown(on)
	end
	function CompactRaidFrameManager_Expand() open(true) end
	function CompactRaidFrameManager_Collapse() open(false) end
	open(false)
	game.toggleButtonForward:SetScript("OnClick", function() CompactRaidFrameManager_Expand() end)
	game.toggleButtonBack:SetScript("OnClick", function() CompactRaidFrameManager_Collapse() end)
	function G.grouped(on)
		game:SetShown(on)
		CompactRaidFrameManager_UpdateShown()
		CompactRaidFrameManager_UpdateHeaderInfo()
		CompactRaidFrameManager_UpdateRaidIcons()
	end
end
