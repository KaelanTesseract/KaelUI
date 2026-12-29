-- What the helpers of Quality of Life ask the game for. After bags.lua, loot.lua and talk.lua.
return function(G)
	local W = G.W
	local function note(...) G.calls[#G.calls + 1] = table.concat({ ... }, " ") end
	local function call(name) return function(...) note(name, ...) end end
	G.now, G.shift, G.repeatable, G.group, G.taxi = 100, false, false, 0, false
	function GetTime() return G.now end
	function IsShiftKeyDown() return G.shift end
	function QuestFlagsPVP() return G.pvp or false end
	function GetQuestID() return 77 end
	C_QuestLog = C_QuestLog or {}
	C_QuestLog.IsRepeatableQuest = function() return G.repeatable end
	C_QuestLog.IsOnQuest = function() return not G.handin end
	-- friends and guild
	G.pals, G.mates, G.guids = { Berta = true }, { "Carl-Realm" }, {}
	C_FriendList = { IsFriend = function(guid) return G.guids[guid] == "friend" end, GetFriendInfo = function(name) return G.pals[name] and {} or nil end }
	function IsPlayerInGuildFromGUID(guid) return G.guids[guid] == "guild" end
	C_BattleNet = { GetAccountInfoByGUID = function(guid) return { isFriend = G.guids[guid] == "bnet" } end, GetFriendAccountInfo = function() end }
	function BNGetNumFriends() return 0, 0 end
	function IsInGuild() return true end
	function GetNumGuildMembers() return #G.mates end
	function GetGuildRosterInfo(i) return G.mates[i] end
	function Ambiguate(name) return (name:gsub("%-.*", "")) end
	-- invitations, resurrections, duels
	G.dialogs = {}
	function StaticPopup_Visible(name) local dialog = G.dialogs[name] if dialog and dialog:IsShown() then return name, dialog end end
	function WillAcceptInviteRemoveQueues() return G.queued or false end
	AcceptGroup, AcceptResurrect, CancelDuel = call("join"), call("rise"), call("noduel")
	function IsInGroup() return G.group > 0 end
	function IsInRaid() return false end
	function GetNumGroupMembers() return G.group end
	function UnitIsDeadOrGhost() return G.dead or false end
	function GetCorpseRecoveryDelay() return G.delay or 0 end
	function UnitName(unit) if unit == "party1" then return "Berta", "Kahl" end return "Kael" end
	function UnitAffectingCombat() return G.H.secret and G.hidden and G.H.secret(true) or G.fights or false end
	-- films and flights
	C_Map = C_Map or {}
	C_Map.GetBestMapForUnit = function() return 5 end
	-- For the arrow to a quest: maps are 1000 yards wide and 800 tall, their middle is 0, 0; no quest chosen, none in the list.
	Enum.UIMapType = Enum.UIMapType or { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 }
	function CreateVector2D(x, y) return { x = x, y = y, GetXY = function() return x, y end } end
	C_Map.GetWorldPosFromMapPos = function(map, p) if map ~= 99 then return 0, CreateVector2D(400 - p.y * 800, 500 - p.x * 1000) end end
	C_Map.HasUserWaypoint = function() return G.mark ~= nil end
	C_Map.GetUserWaypoint = function() -- (as in the game: the bare figures, without GetXY)
		return G.mark and { uiMapID = G.mark.uiMapID, position = { x = G.mark.position.x, y = G.mark.position.y } }
	end
	G.questsOn, G.watches, G.steps = {}, {}, {} -- map -> { { questID, x, y } }; the list's quests; quest -> { map, x, y }
	C_QuestLog.GetQuestsOnMap = function(map) return G.questsOn[map] end
	C_QuestLog.GetNextWaypoint = function(id) if G.steps[id] then return unpack(G.steps[id]) end end
	C_QuestLog.GetTitleForQuestID = C_QuestLog.GetTitleForQuestID or function(id) return "Quest " .. id end
	C_QuestLog.GetNumQuestWatches = function() return #G.watches end
	C_QuestLog.GetQuestIDForQuestWatchIndex = function(i) return G.watches[i] end
	function GetQuestUiMapID(id) return G.questMap and G.questMap[id] or 0 end
	C_SuperTrack = C_SuperTrack or {}
	C_SuperTrack.GetSuperTrackedQuestID = function() return G.chosen end
	C_SuperTrack.IsSuperTrackingUserWaypoint = function() return G.toMark == true end
	C_SuperTrack.SetSuperTrackedQuestID = function(id) G.chosen = id end
	C_Minimap = C_Minimap or {}
	C_Minimap.GetViewRadius = function() return 200 end
	C_Minimap.IsInsideQuestBlob = function() return G.inBlob == true end
	C_AddOns.DoesAddOnExist = C_AddOns.DoesAddOnExist or function() return false end
	UnitOnTaxi = UnitOnTaxi or function() return false end
	C_EncodingUtil = C_EncodingUtil or { DecodeBase64 = function(text) return text end, DecompressString = function(text) return text end }
	Enum.CompressionMethod = Enum.CompressionMethod or { Zlib = 1 }
	IsInInstance = IsInInstance or function() return false, "none" end
	UnitAffectingCombat = UnitAffectingCombat or function() return false end
	UnitPosition = UnitPosition or function() return nil end
	GetPlayerFacing = GetPlayerFacing or function() return G.facing or 0 end
	C_Map.GetPlayerMapPosition = function() return { GetXY = function() return G.x or 0.2, 0.3 end } end
	function GetSubZoneText() return G.spot or "Camp" end
	function GetZoneText() return G.area or "Moor" end
	C_PvP = C_PvP or {}
	C_PvP.GetZonePVPInfo = function() return G.land, false, G.owner end
	UnitIsBossMob = UnitIsBossMob or function() return false end
	UnitCanAttack = UnitCanAttack or function() return false end
	C_FriendList.IsLegacyFriendSystemEnabled = C_FriendList.IsLegacyFriendSystemEnabled or function() return true end
	C_FriendList.GetNumOnlineFriends = C_FriendList.GetNumOnlineFriends or function() return 3 end
	UnitLevel = UnitLevel or function() return 60 end
	GetInstanceInfo = GetInstanceInfo or function() return "Moor", "none", 0 end
	GetLFGDungeonNumEncounters = GetLFGDungeonNumEncounters or function() return 0 end
	GetInstanceLockTimeRemaining = GetInstanceLockTimeRemaining or function() return 0, 0, 0 end
	date, time = date or os.date, time or os.time
	CALENDAR_WEEKDAY_NAMES = CALENDAR_WEEKDAY_NAMES or { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
	FACTION_STANDING_CHANGED = FACTION_STANDING_CHANGED or "You are now %s with %s."
	C_Item.GetItemQualityByID = C_Item.GetItemQualityByID or function() return 4 end
	function MoveViewRightStart(speed) assert(speed > 0) G.turning = (G.turning or 0) + 1 end
	function MoveViewRightStop() G.turning = (G.turning or 0) - 1 end
	-- scenes of models: only what is asked of them
	local create = CreateFrame
	function CreateFrame(kind, ...)
		local frame = create(kind == "ModelScene" and "Frame" or kind, ...)
		local function none() end
		if kind == "ModelScene" then
			for _, name in ipairs({ "SetCameraFieldOfView", "SetCameraNearClip", "SetCameraFarClip", "SetLightVisible", "SetLightDirection", "SetLightAmbientColor",
				"SetLightDiffuseColor", "SetCameraPosition", "SetCameraOrientationByYawPitchRoll", "SetFogColor", "SetFogNear", "SetFogFar" }) do frame[name] = none end
			frame.CreateActor = function()
				return { ClearModel = none, SetDesaturation = none, SetAnimation = function(_, id) G.pose = id end, SetScale = function(_, size) assert(size > 0) end, SetModelByFileID = function(_, id) assert(id > 0) return true end, SetModelByUnit = function(_, unit) assert(unit == "player") return true end, SetPosition = none, SetYaw = none, IsLoaded = function() return true end, SetModelByCreatureDisplayID = function() return true end, SetModelByUnitCreatureDisplayID = function() return true end,
					GetActiveBoundingBox = function() return -1, -1, 0, 1, 1, 4 end }
			end
		elseif kind == "PlayerModel" then
			frame.ClearModel, frame.SetCreature, frame.GetDisplayInfo = none, none, function() return 7 end
		end
		return frame
	end
	SANCTUARY_TERRITORY, CONTESTED_TERRITORY, FREE_FOR_ALL_TERRITORY = "(Sanctuary)", "(Contested Territory)", "(PvP Area)"
	COMBAT_ZONE, FACTION_CONTROLLED_TERRITORY = "(Combat Zone)", "(%s Territory)"
	ZoneTextFrame, EventToastManagerFrame = CreateFrame("Frame"), CreateFrame("Frame")
	for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do ZoneTextFrame:RegisterEvent(event) end
	function EventToastManagerFrame:IsCurrentlyToasting() return G.toasts or false end
	function IsInCinematicScene() return G.scene or false end
	function CanCancelScene() return true end
	StopCinematic, CancelScene = call("stopfilm"), call("stopscene")
	MovieFrame = CreateFrame("Frame")
	MovieFrame.CloseDialog = { Buttons = { ConfirmButton = CreateFrame("Button") } }
	MovieFrame.CloseDialog.Buttons.ConfirmButton:SetScript("OnClick", function() note("stopmovie") end)
	local nodes = { "Alpha", "Beta", "Gamma" }
	function NumTaxiNodes() return #nodes end
	function TaxiNodeGetType(i) return i == 1 and "CURRENT" or "REACHABLE" end
	function TaxiNodeName(i) return nodes[i] end
	function TakeTaxiNode() end
	function GetTaxiMapID() return G.noMap and 0 or 1 end
	-- (from Alpha to Beta by way of Gamma, to Gamma directly)
	C_TaxiMap = { GetAllTaxiNodes = function(map)
		if map == 0 then return {} end
		local list = {}
		for i, spot in ipairs({ { 0.2, 0.2 }, { 0.6, 0.6 }, { 0.6, 0.2 } }) do list[i] = { slotIndex = i, name = nodes[i] .. ", Land", position = { GetXY = function() return unpack(spot) end } } end
		return list
	end }
	function GetNumRoutes(i) return i == 2 and 2 or 1 end
	function TaxiGetNodeSlot(i, route, source) if i == 3 then return source and 1 or 3 end return ({ [true] = { 1, 3 }, [false] = { 3, 2 } })[source][route] end
	C_Map.GetMapInfo = function(id) return { parentMapID = 1, mapType = id == 1 and 2 or 3 } end
	C_Map.GetMapArtLayers = function() return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end
	C_Map.GetMapArtLayerTextures = function() local list = {} for i = 1, 12 do list[i] = 7000 + i end return list end
	function GetPlayerFacing() return G.facing end
	function GetCurrentKeyBoardFocus() return G.typing end
	G.mouse = { 5, 5 }
	function GetCursorPosition() return unpack(G.mouse) end
	function GetUIPanel(where) return where == G.panel and {} or nil end
	GameMenuFrame = CreateFrame("Frame")
	GameMenuFrame:Hide()
	WorldMapFrame = WorldMapFrame or CreateFrame("Frame")
	WorldMapFrame:Hide()
	Minimap = Minimap or CreateFrame("Frame")
	function TaxiRequestEarlyLanding() end
	function UnitOnTaxi() return G.taxi end
	-- error texts and pictures
	UIErrorsFrame = CreateFrame("Frame")
	UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
	function UIErrorsFrame:AddMessage(text) note("error", text) end
	function GetGameMessageInfo(kind) return kind == 1 and "ERR_INV_FULL" or "ERR_ABILITY_COOLDOWN" end
	Screenshot = call("picture")
	LootSlot = call("take") -- (LOOT_READY comes before the window opens: taking is allowed already)
	-- durability and stock
	G.gear = {}
	function GetInventoryItemDurability(slot) if G.gear[slot] then return G.gear[slot], 100 end end
	G.carry = {}
	C_Item.GetItemCount = function(id) return G.carry[id] or 0 end
	C_Item.GetItemIconByID = C_Item.GetItemIconByID or function(id) return 1000 + id end
	SOUNDKIT = SOUNDKIT or {}
	UnitClassification = UnitClassification or function() return "normal" end
	PlaySound = PlaySound or function() end
	C_Item.GetItemNameByID = C_Item.GetItemNameByID or function() end
	C_Item.RequestLoadItemDataByID = C_Item.RequestLoadItemDataByID or function() end
	C_QuestLog.IsQuestFlaggedCompleted = C_QuestLog.IsQuestFlaggedCompleted or function() return false end
	function GetMerchantItemMaxStack() return 20 end
	-- the loot list: the game's texts, experience, currencies
	COPPER_AMOUNT = "%d Copper"
	CURRENCY_GAINED = "You receive currency: %s"
	CURRENCY_GAINED_MULTIPLE = "You receive currency: %sx%d"
	FACTION_STANDING_DECREASED = "Reputation with %s decreased by %d."
	FACTION_STANDING_DECREASED_ACCOUNT_WIDE = "Your Account's reputation with %s decreased by %d."
	FACTION_STANDING_INCREASED = "Reputation with %s increased by %d."
	FACTION_STANDING_INCREASED_ACCOUNT_WIDE = "Your Account's reputation with %s increased by %d."
	GOLD_AMOUNT = "%d Gold"
	LOOT_ITEM = "%s receives loot: %s."
	LOOT_ITEM_BONUS_ROLL = "%s receives bonus loot: %s."
	LOOT_ITEM_BONUS_ROLL_MULTIPLE = "%s receives bonus loot: %sx%d."
	LOOT_ITEM_BONUS_ROLL_SELF = "You receive bonus loot: %s"
	LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE = "You receive bonus loot: %sx%d"
	LOOT_ITEM_CREATED_SELF = "You create: %s."
	LOOT_ITEM_CREATED_SELF_MULTIPLE = "You create: %sx%d."
	LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
	LOOT_ITEM_PUSHED_SELF = "You receive item: %s"
	LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d"
	LOOT_ITEM_SELF = "You receive loot: %s"
	LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d"
	SILVER_AMOUNT = "%d Silver"
	SKILL_RANK_UP = "Your skill in %s has increased to %d."
	wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
	G.xp, G.xpMax = 100, 1000
	function UnitXP() return G.xp end
	function UnitXPMax() return G.xpMax end
	C_CurrencyInfo = C_CurrencyInfo or {}
	C_CurrencyInfo.GetCurrencyInfo = C_CurrencyInfo.GetCurrencyInfo or function(id) return { name = "Coin", iconFileID = 5000 + id } end
end
