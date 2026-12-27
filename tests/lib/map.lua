-- The game's minimap, clock, bags, equipment and quest tracker, as far as KaelUI_Map touches them.
return function(G)
	local W = G.W
	local function Art(parent)
		local texture = parent:CreateTexture()
		texture.texture = "blizzard"
		return texture
	end
	local function Icon(name, parent)
		local button = W.CreateFrame("Button", name, parent)
		button:SetSize(23, 23)
		button.StateTexture, button.AddTexture = Art(button), Art(button)
		return button
	end
	local function Writing(parent, text)
		local writing = parent:CreateFontString()
		writing:SetText(text)
		return writing
	end
	local function Hook(owner, name, after)
		if type(owner) == "string" then owner, name, after = _G, owner, name end
		local before = owner[name]
		assert(before, "nothing to hook: " .. tostring(name))
		owner[name] = function(...) before(...); after(...) end
	end
	hooksecurefunc = Hook

	-- The map.
	local cluster = W.CreateFrame("Frame", "MinimapCluster", UIParent)
	cluster.scale = 1.3 -- (Edit Mode's size must not matter)
	cluster.ZoneTextButton = Icon(nil, cluster)
	MinimapZoneText = Writing(cluster.ZoneTextButton, "Legashi Encampment")
	cluster.Tracking = W.CreateFrame("Frame", nil, cluster)
	cluster.Tracking:SetSize(17, 17)
	cluster.Tracking.Background, cluster.Tracking.Button = Art(cluster.Tracking), Icon(nil, cluster.Tracking)
	cluster.Tracking.Button:SetPoint("CENTER", cluster.Tracking, "CENTER", 0, 0)
	cluster.IndicatorFrame = W.CreateFrame("Frame", nil, cluster)
	cluster.IndicatorFrame:SetSize(32, 24)
	local mail = W.CreateFrame("Frame", nil, cluster.IndicatorFrame)
	mail:SetSize(32, 24)
	mail:SetPoint("TOPLEFT", cluster.IndicatorFrame, "TOPLEFT", 0, 0)
	mail.MailIcon = Art(mail)
	cluster.IndicatorFrame.MailFrame = mail
	cluster.MinimapContainer = W.CreateFrame("Frame", nil, cluster)
	cluster.MinimapContainer.PlayerCoords = W.CreateFrame("Frame", nil, cluster.MinimapContainer)
	local coords = cluster.MinimapContainer.PlayerCoords
	coords.CoordText = Writing(coords, "56.3, 22.5")
	coords.CoordText:SetAllPoints(coords)
	cluster.DielFrame = W.CreateFrame("Frame", nil, cluster.MinimapContainer)
	W.CreateFrame("Frame", "Minimap", cluster.MinimapContainer)
	Minimap.ZoomIn, Minimap.ZoomOut, Minimap.zoom = Icon(nil, Minimap), Icon(nil, Minimap), 0
	function Minimap:SetMaskTexture(t) self.mask = t end
	function Minimap:SetArchBlobRingScalar(v) self.arch = v end
	function Minimap:SetQuestBlobRingScalar(v) self.quest = v end
	function Minimap:GetZoom() return self.zoom end
	function Minimap:SetZoom(v) self.zoom, self.zooms = v, (self.zooms or 0) + 1 end
	MinimapCompassTexture, MinimapCompassTextureUnderlay = Art(Minimap), Art(Minimap)
	Icon("GameTimeFrame", cluster)
	-- Friends: two of the account's online, one of the old list.
	G.friends, G.opened, FRIEND_TAB_FRIENDS = { 2, 1 }, 0, 1
	function BNGetNumFriends() return 9, G.friends[1] end
	C_BattleNet = { GetFriendAccountInfo = function(i) return { accountName = "Friend " .. i, gameAccountInfo = { characterName = "Hero " .. i } } end }
	C_FriendList = { IsLegacyFriendSystemEnabled = function() return true end, GetNumOnlineFriends = function() return G.friends[2] end,
		GetFriendInfoByIndex = function() return { name = "Old friend", area = "Elwynn Forest" } end }
	function ToggleFriendsFrame(tab) G.opened = G.opened + tab end
	Icon("QuickJoinToastButton", UIParent)
	Icon("AddonCompartmentFrame", cluster)
	AddonCompartmentFrame.Text = Writing(AddonCompartmentFrame, "4")
	AddonCompartmentFrame.Text:SetPoint("CENTER", AddonCompartmentFrame, "CENTER", 0, 0)
	-- The group finder's eye; Edit Mode's functions lie over its own and may not be called by us.
	local eye = W.CreateFrame("Button", "QueueStatusButton", UIParent)
	eye:Hide()
	eye.Eye, eye.Highlight, eye.glowLocks = W.CreateFrame("Frame", nil, eye), Art(eye), {}
	function eye:UpdateGlow() end
	for _, name in ipairs({ "SetPoint", "SetScale" }) do
		local plain = eye[name]
		eye[name] = function(...) G.edited = (G.edited or 0) + 1 return plain(...) end
	end
	W.CreateFrame("Frame", "QueueStatusFrame", UIParent):Hide()
	QueueStatusFrame.NineSlice = W.CreateFrame("Frame", nil, QueueStatusFrame)
	W.CreateFrame("Frame", "MinimapBackdrop", Minimap)
	W.CreateFrame("Button", "TimeManagerClockButton", cluster)
	TimeManagerClockButton:SetSize(40, 16)
	TimeManagerClockTicker = Writing(TimeManagerClockButton, "9:45")
	function cluster:SetHeaderUnderneath() self.ZoneTextButton:ClearAllPoints() end
	function cluster:UpdateMinimapConfig() Minimap:SetMaskTexture("blizzard") end
	function MiniMapIndicatorFrame_UpdatePosition() end
	function Minimap_Update() MinimapZoneText:SetTextColor(1, 0.7, 0) end

	-- Buttons of other addons, and a pin.
	function G.addonButton(name)
		local button = W.CreateFrame("Button", name, Minimap)
		button:SetSize(31, 31)
		button.ring, button.icon = button:CreateTexture(), button:CreateTexture()
		button.ring.texture, button.icon.texture = 136430, 5
		for _, texture in ipairs({ button.ring, button.icon }) do function texture:GetTextureFileID() return self.texture end end
		button:SetPoint("CENTER", Minimap, "CENTER", 80, 80)
		return button
	end
	G.addonButton("LibDBIcon10_Questie")
	G.addonButton("NucleusMinimapButton")
	G.addonButton("LibDBIcon10_Hidden"):Hide()
	G.addonButton("QuestieFrame1")

	-- Gold, and where one is. G.log[i] = { id, title, header, text }; G.watched = { id, ... }
	G.money, G.place = 1234567, { "Azeroth", "none", 0 }
	function GetMoney() return G.money end
	time = time or os.time
	UnitName = UnitName or function() return "Kael" end
	UnitClass = UnitClass or function() return "Shaman", "SHAMAN" end
	GetRealmName = GetRealmName or function() return "Realm" end
	RAID_CLASS_COLORS = RAID_CLASS_COLORS or {}
	UnitGUID = UnitGUID or function() return "Player-1" end
	G.log = { { 0, "The Deadmines", true }, { 11, "Red Silk" }, { 0, "Westfall", true }, { 12, "Harvest Watchers", false, "Kill some in Westfall." }, { 13, "Van Cleef", false, "Go into the Deadmines and kill him." }, { 14, "Marked" }, { 15, "Progress" } }
	G.watched, G.onMap = { 11, 12, 13, 14, 15 }, { 14 }
	function GetInstanceInfo() return G.place[1], G.place[2], 1, "", 5, 0, false, G.place[3] end
	function GetRealZoneText() return G.place[1] end
	function GetQuestLogQuestText(i) return G.log[i][4], "" end
	C_Map = C_Map or {}
	C_Map.GetBestMapForUnit = C_Map.GetBestMapForUnit or function() return 55 end
	C_Map.GetMapInfo = C_Map.GetMapInfo or function() return { name = G.place[1] } end
	C_QuestLog = C_QuestLog or {}
	C_QuestLog.GetNumQuestLogEntries = function() return #G.log, 5 end
	C_QuestLog.GetInfo = function(i) return { questID = G.log[i][1], title = G.log[i][2], isHeader = G.log[i][3] or false } end
	C_QuestLog.GetLogIndexForQuestID = function(id) for i, own in ipairs(G.log) do if own[1] == id then return i end end end
	C_QuestLog.GetQuestsOnMap = function() local t = {} for i, id in ipairs(G.onMap) do t[i] = { questID = id } end return t end
	C_QuestLog.GetNumQuestWatches = function() return #G.watched end
	C_QuestLog.GetQuestIDForQuestWatchIndex = function(i) return G.watched[i] end
	C_QuestLog.AddQuestWatch = function(id) assert(not G.combat, "in a fight") G.watched[#G.watched + 1] = id return true end
	C_QuestLog.RemoveQuestWatch = function(id) assert(not G.combat, "in a fight") for i, own in ipairs(G.watched) do if own == id then table.remove(G.watched, i) return true end end return false end

	-- Equipment and bags.
	G.worn = { [1] = { 60, 60 }, [5] = { 90, 100 }, [16] = { 50, 75 } }
	G.free = { [0] = { 7, 0 }, [1] = { 9, 0 }, [2] = { 7, 0 }, [3] = { 14, 1 } }
	NUM_BAG_SLOTS = 4
	function GetInventoryItemDurability(slot) if G.worn[slot] then return unpack(G.worn[slot]) end end
	function GetInventoryItemLink(_, slot) return "[Item " .. slot .. "]" end
	C_Container = { GetContainerNumFreeSlots = function(bag) return unpack(G.free[bag] or { 0 }) end }
	GameTooltip = { lines = {} }
	function GameTooltip:SetOwner() self.lines = {} end
	function GameTooltip:SetText(t) self.lines[1] = t end
	function GameTooltip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " " .. b end
	function GameTooltip:AddLine(a) self.lines[#self.lines + 1] = a end
	function GameTooltip:Show() self.shown = true end
	function GameTooltip:Hide() self.shown = false end

	-- The quest tracker. It lays its lines out as the game does: 20 to the right, 10 between quests, 4 between lines.
	OBJECTIVE_TRACKER_COLOR = { Normal = {}, Complete = {}, Failed = {} }
	Enum.QuestClassification = { Recurring = 5, Normal = 7 }
	C_QuestInfoSystem = C_QuestInfoSystem or {}
	C_QuestInfoSystem.GetQuestClassification = function(id) return id == G.again and 5 or 7 end
	ObjectiveTrackerLineFont, ObjectiveTrackerHeaderFont = UIParent:CreateFontString(), UIParent:CreateFontString()
	ObjectiveTrackerLineFont:Hide()
	ObjectiveTrackerHeaderFont:Hide()
	local tracker = W.CreateFrame("Frame", "ObjectiveTrackerFrame", UIParent)
	tracker.protected = true -- (it holds quest items)
	tracker:SetSize(260, 800)
	tracker:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -10, -20)
	local function Fold(parent)
		local button = W.CreateFrame("Button", nil, parent)
		button:SetSize(18, 19)
		local art = { Art(button), Art(button), Art(button) }
		-- (a picture that hangs on another frame isn't the button's any more)
		local function own(i) return function() return art[i].parent == button and art[i] or nil end end
		button.GetNormalTexture, button.GetPushedTexture = own(1), own(2)
		function button:GetHighlightTexture() return art[3] end
		return button
	end
	local function Header(parent, text, height)
		local header = W.CreateFrame("Frame", nil, parent)
		header:SetSize(260, height)
		header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
		header.Background, header.Text, header.MinimizeButton = Art(header), Writing(header, text), Fold(header)
		header.Text:SetPoint("LEFT", header, "LEFT", 7, 0)
		return header
	end
	tracker.Header = Header(tracker, "All Objectives", 32)
	function tracker:SetCollapsed(v)
		self.isCollapsed = v
		self.Header.MinimizeButton:GetNormalTexture():SetTexture("blizzard")
		self.Header.MinimizeButton:GetPushedTexture():SetTexture("blizzard")
		self.updated = true
	end
	tracker.Header.MinimizeButton:SetScript("OnClick", function() tracker:SetCollapsed(not tracker.isCollapsed) end)
	-- Where it is on the screen: the quests end 10 before the frame does.
	function tracker:GetRight() return (UIParent.width + self.point[4] * self.scale) / self.scale end
	function tracker:GetTop() return (UIParent.height + self.point[5] * self.scale) / self.scale end
	function tracker:GetEffectiveScale() return self.scale * UIParent.scale end
	UIParent.scale = UIParent.scale or 1
	function UIParent:GetRight() return self.width end
	local function Module(name, text)
		local module = W.CreateFrame("Frame", name, tracker)
		module:SetSize(260, 25)
		module:SetPoint("TOPLEFT", tracker, "TOPLEFT", 0, -32)
		module.Header, module.usedBlocks, module.quests = Header(module, text, 26), {}, {}
		function module:Update()
			local blocks = self.usedBlocks.quest or {}
			self.usedBlocks.quest = blocks
			local y = 25
			for id, quest in ipairs(self.quests) do
				local block = blocks[id]
				if not block then
					block = W.CreateFrame("Frame", nil, self)
					block.HeaderText, block.HeaderButton, block.usedLines = Writing(block), W.CreateFrame("Button", nil, block), {}
					function block.HeaderButton:IsMouseOver() return false end
					block.HeaderText:SetPoint("TOPLEFT", block, "TOPLEFT", 0, 0)
					block.HeaderText:SetPoint("RIGHT", block, "RIGHT", 0, 0)
					blocks[id] = block
				end
				if quest.sign then -- (the round button beside it, one of a pool)
					block.poiQuestID, block.poiIsComplete, block.poiIsSuperTracked = id, quest.sign == "done", quest.sign == "on"
					if not block.poiButton then
						local button = W.CreateFrame("Button", nil, block)
						button:SetSize(20, 20)
						button.Glow, button.HighlightTexture, button.NormalTexture, button.PushedTexture = Art(button), Art(button), Art(button), Art(button)
						button.Display = W.CreateFrame("Frame", nil, button)
						button:SetPoint("TOPRIGHT", block.HeaderText, "TOPLEFT", -7, 5)
						block.poiButton = button
					end
				end
				block:ClearAllPoints()
				block:SetPoint("TOPLEFT", self, "TOPLEFT", 20, -y - 10)
				block:SetSize(240, 10)
				block.HeaderText:SetText(quest[1])
				local size = ObjectiveTrackerLineFont.font[2] * 1.2
				block.HeaderText:SetHeight(size)
				local below, height = block.HeaderText, size
				for i = 2, #quest do
					local key, text, color = i - 1, quest[i], OBJECTIVE_TRACKER_COLOR.Normal
					if type(text) == "table" then key, text, color = text[1], text[2], OBJECTIVE_TRACKER_COLOR.Complete end
					local line = block.usedLines[key]
					if not line then
						line = W.CreateFrame("Frame", nil, block)
						line.Text, line.Dash, line.Icon, line.CheckGlow = Writing(line), Writing(line, "- "), Art(line), Art(line)
						block.usedLines[key] = line
					end
					line:ClearAllPoints()
					line:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -4)
					line:SetPoint("RIGHT", block, "RIGHT", 0, 0)
					line:SetHeight(#text > 46 and 2 * size or size)
					line.Text:SetText(text)
					line.Text.colorStyle = color
					below, height = line, height + 4 + line.height
				end
				y = y + 10 + height
			end
			self:SetHeight(y)
		end
		return module
	end
	local quests = Module("QuestObjectiveTracker", "Quests")
	function quests:GetRight() return tracker:GetRight() - 10 end
	local other = Module("AchievementObjectiveTracker", "Achievements")
	other:Hide()
	tracker.modules = { quests, other }
	ObjectiveTrackerManager = { SetTextSize = function() ObjectiveTrackerLineFont:SetFont("blizzard", 13, "") end }
	quests.quests = {
		{ "|cff40c040[56] Threat of the Winterfall|r", "1/8 Winterfall Pathfinder slain", "5/8 Winterfall Den Watcher slain", "0/8 Winterfall Totemic slain" },
		{ "|cff40c040[56] Strange Sources|r", "Discover Darkwhisper Gorge" },
		{ "|cff40c040[56] Falling to Corruption|r", "Search the Deadwood furbolg camp in northern Felwood for a clue." },
		{ "|cff40c040[56] Winterfall Ritual Totem|r", { "QuestComplete", "Ready for turn-in" } },
		{ "|cffffd100[60] The Gods of the Summit (Raid)|r", { 1, "Verdant Labyrinth Explored" }, { 2, "Undergrove Explored" }, "Southern Peaks Explored" },
		{ "|cffffd100[60+] The Gordok Ogre Suit (Dungeon)|r", "Bolt of Runecloth: 4/4", "2/8 Rugged Leather", "1/2 Rune Thread" },
	}
	for i, quest in ipairs(QuestObjectiveTracker.quests) do quest.sign = i == 1 and "on" or type(quest[2]) == "table" and quest[2][1] == "QuestComplete" and "done" or "open" end
	G.again = 2
	ObjectiveTrackerLineFont:SetFont("blizzard", 13, "")
	quests:Update()
end
