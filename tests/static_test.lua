-- Static checks: the TOC, the package and the files agree; every file is valid Lua 5.1 (the game's) and reads
-- only the globals it means to - a name missed as code moves between files reads as a nil global otherwise.
-- Run from the repo root: luajit tests/static_test.lua (or nvim -l), or tests/run.sh.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local H = dofile(lib .. "harness.lua")
local check = H.check

-- ---- TOC ---------------------------------------------------------------------------------------------------
local toc = H.read(H.root .. "/" .. H.ADDON .. ".toc")
local listed = {}
for _, file in ipairs(H.allFiles()) do
	listed[file] = true
	local f = io.open(H.root .. "/" .. file)
	check(f ~= nil, "TOC file exists: " .. file)
	if f then f:close() end
end
for _, field in ipairs({ "Interface", "Title", "Version", "SavedVariables", "IconTexture" }) do
	check(toc:match("\n## " .. field .. ": ") or toc:match("^## " .. field .. ": "), "TOC has ## " .. field)
end
check(toc:match("## Interface: 16001"), "TOC targets Interface 16001")
check(toc:match("## Version: @project%-version@"), "TOC version is the packager's (@project-version@)")
local icon = toc:match("## IconTexture: Interface\\AddOns\\" .. H.ADDON .. "\\([^\r\n]+)")
check(icon and io.open(H.root .. "/" .. icon:gsub("\\", "/") .. ".tga") ~= nil, "TOC icon exists")

-- Every Lua file of the addon is in the TOC (one missing from it silently does nothing in the game).
local function luaFiles()
	local out = {}
	local cmd = H.WINDOWS and ('dir /b /s "' .. H.root:gsub("/", "\\") .. '\\*.lua"') or ('find "' .. H.root .. '" -name "*.lua"')
	local p = io.popen(cmd)
	for line in p:lines() do
		local rel = line:gsub("\\", "/"):sub(#H.root + 2)
		if not rel:match("^tests/") and not rel:match("^%.") and not rel:match("^media/") and not rel:match("^prototype/") and not rel:match("^tools/") then out[#out + 1] = rel end
	end
	p:close()
	table.sort(out)
	return out
end
local files = luaFiles()
check(#files > 0, "found the addon's Lua files")
for _, file in ipairs(files) do
	check(listed[file], "listed in the TOC: " .. file)
end

-- The packager (BigWigsMods/packager) matches .pkgmeta keys exactly.
local pkgmeta = H.read(H.root .. "/.pkgmeta"):gsub("\r\n", "\n")
check(pkgmeta:match("^package%-as: " .. H.ADDON .. "\n") ~= nil, ".pkgmeta: package-as " .. H.ADDON)
check(pkgmeta:find("\n  %- tests\n") ~= nil, ".pkgmeta: the tests stay out of the package")
check(pkgmeta:find("\n  %- prototype\n") ~= nil, ".pkgmeta: the prototype stays out of the package")

-- ---- syntax (the game runs Lua 5.1; LuaJIT also refuses over 200 locals or 60 upvalues, as the game does) -
local chunks = {}
for _, file in ipairs(files) do
	local chunk, err = loadfile(H.root .. "/" .. file)
	check(chunk ~= nil, "valid Lua 5.1: " .. file .. (err and (" (" .. err .. ")") or ""))
	chunks[file] = chunk
end

-- ---- the globals each file reads -----------------------------------------------------------------------------
-- The game's API, Lua's library, Blizzard's frames and functions, and the addon's saved variables: anything
-- else read as a global is a mistake (a local renamed or left in another file).
local KNOWN = {}
for name in ([[
	CraftmansHelper CraftmansHelperTutorialCard LibStub
	IsInGuild IsInInstance GetPlayerFacing LOCKED strsplit LE_PARTY_CATEGORY_HOME
	GetBindingText INVSLOT_MAINHAND INVSLOT_OFFHAND IsFishingLoot IsSwimming SetOverrideBinding
	AcceptGroup UnitIsGhost C_DeathInfo AcceptResurrect CancelDuel GetCorpseRecoveryDelay StaticPopup_Visible WillAcceptInviteRemoveQueues GetGuildRosterInfo GetNumGuildMembers
	IsPlayerInGuildFromGUID GetMerchantItemID GetGameMessageInfo Screenshot CanCancelScene CancelScene BossBanner GetLFGDungeonNumEncounters GetLFGDungeonEncounterInfo GetInstanceLockTimeRemaining
	GetInstanceLockTimeRemainingEncounter ShowUIPanel ShowProfessionsFrame issecurevariable GetSubZoneText GetZoneText C_PvP ZoneTextFrame EventToastManagerFrame
	CinematicFrame FACTION_STANDING_CHANGED UnitIsAFK MoveViewRightStart MoveViewRightStop
	SANCTUARY_TERRITORY CONTESTED_TERRITORY FREE_FOR_ALL_TERRITORY COMBAT_ZONE FACTION_CONTROLLED_TERRITORY IsInCinematicScene MovieFrame
	GetCurrentKeyBoardFocus GetNumRoutes GetPlayerFacing UnitPosition IsPlayerMoving GetUnitSpeed GetTaxiMapID GetUIPanel TaxiGetNodeSlot C_TaxiMap WorldMapFrame GameMenuFrame IsAnyBagOpen
	NumTaxiNodes StopCinematic TaxiNodeGetType TaxiNodeName
	CreateFrame InCombatLockdown SlashCmdList UIParent hooksecurefunc print strtrim tinsert _G KaelUIDB KaelUI
	C_IncomingSummon C_AddOns GetLocale UnitGUID geterrorhandler rawget xpcall
	C_Reputation COPPER_AMOUNT CURRENCY_GAINED CURRENCY_GAINED_MULTIPLE FACTION_STANDING_DECREASED FACTION_STANDING_DECREASED_ACCOUNT_WIDE FACTION_STANDING_INCREASED FACTION_STANDING_INCREASED_ACCOUNT_WIDE GOLD_AMOUNT LOOT_ITEM LOOT_ITEM_BONUS_ROLL LOOT_ITEM_BONUS_ROLL_MULTIPLE LOOT_ITEM_BONUS_ROLL_SELF LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE LOOT_ITEM_CREATED_SELF LOOT_ITEM_CREATED_SELF_MULTIPLE LOOT_ITEM_MULTIPLE LOOT_ITEM_PUSHED_SELF LOOT_ITEM_PUSHED_SELF_MULTIPLE LOOT_ITEM_SELF LOOT_ITEM_SELF_MULTIPLE SILVER_AMOUNT SKILL_RANK_UP AlertFrame BossBanner GetMirrorTimerInfo GetMirrorTimerProgress MirrorTimerContainer GetMaxPlayerLevel IsXPUserDisabled StatusTrackingBarManager UnitXP UnitXPMax
	C_CVar CHAT_FRAMES GENERAL_CHAT_DOCK EventRegistry Constants GetChatWindowInfo SetChatWindowDocked
	AddonCompartmentFrame GameTimeFrame GetInventoryItemDurability GetInventoryItemLink GetMinimapShape Minimap MinimapBackdrop QuestObjectiveTracker MinimapCluster MinimapCompassTexture
	MinimapCompassTextureUnderlay MinimapZoneText NUM_BAG_SLOTS OBJECTIVE_TRACKER_COLOR ObjectiveTrackerFrame ObjectiveTrackerHeaderFont
	ObjectiveTrackerLineFont ObjectiveTrackerManager TimeManagerClockButton TimeManagerClockTicker C_Container GameTooltip
	MultiCastActionBarFrame MultiCastFlyoutFrame MultiCastFlyoutFrameCloseButton MultiCastFlyoutFrameOpenButton
	MultiCastRecallSpellButton MultiCastSummonSpellButton BagsBar MainActionBar C_EditMode CopyTable CreateFont CreateFontFamily GameFontNormal EditModeManagerFrame EditModePresetLayoutManager GetActionBarToggles
	MainMenuBarBackpackButton MicroMenu QuickKeybindFrame SetActionBarToggles SpellFlyout
	DBM UnitIsBossMob AbbreviateNumbers C_DamageMeter GetNumGroupMembers IsInGroup IsInRaid MicroMenuContainer UnitCanAttack UnitDetailedThreatSituation UnitGroupRolesAssigned UnitIsUnit
	PanelTemplates_GetSelectedTab FriendsFrame CommunitiesFrame GuildMicroButton IsInGuild GetGuildInfo QueryGuildNews GetNumGuildNews Ambiguate C_Club C_GuildInfo C_ChatInfo C_CreatureInfo C_PartyInfo GetRealZoneText
	LOCALIZED_CLASS_NAMES_MALE LOCALIZED_CLASS_NAMES_FEMALE BNGetNumFriendInvites BNAcceptFriendInvite BNDeclineFriendInvite BNSendFriendInvite BNRemoveFriend BNET_CLIENT_WOW WOW_PROJECT_ID
	C_ToyBox C_ToyBoxInfo PlayerHasToy C_TransmogCollection C_TransmogSets TransmogUtil WardrobeCollectionFrame COLLECTIONS_JOURNAL_TAB_INDEX_MOUNTS COLLECTIONS_JOURNAL_TAB_INDEX_TOYS COLLECTIONS_JOURNAL_TAB_INDEX_APPEARANCES
	CompactRaidFrameManager CompactRaidFrameManagerLeavePartyButton CompactRaidFrameManagerLeaveInstanceGroupButton WORLD_RAID_MARKER_ORDER IsRaidMarkerActive GROUPMANAGER_UNIT_MARKER GROUPMANAGER_GROUND_MARKER RAID PARTY
	ReadyCheckFrame ReadyCheckListenerFrame ReadyCheckFrameYesButton ReadyCheckFrameNoButton READY_CHECK READY_CHECK_MESSAGE READY NOT_READY CLASS_SORT_ORDER
	C_CVar C_MountJournal C_PetJournal CollectionsJournal SetCollectionsJournalShown COLLECTIONS_JOURNAL_TAB_INDEX_PETS
	C_LFGList C_LFGListRoles GetCVarBool SetCVar LE_PARTY_CATEGORY_HOME tContains GROUP_FINDER_GENERAL_PLAYSTYLE1 GROUP_FINDER_GENERAL_PLAYSTYLE2 GROUP_FINDER_GENERAL_PLAYSTYLE3 GROUP_FINDER_GENERAL_PLAYSTYLE4 InitiateRolePoll LFGListingComment LFGListingFrame LFGParentFrame UnitIsGroupAssistant UnitSetRole
	AUCTION_EXPIRED_MAIL_SUBJECT AUCTION_DURATION_ONE AUCTION_DURATION_TWO AUCTION_DURATION_THREE AuctionCategories AuctionHouseFrame ItemRefTooltip AutoStoreGuildBankItem CanWithdrawGuildBankMoney CloseGuildBankFrame DepositGuildBankMoney GUILDBANK_TAB_NUMBER GetCurrentGuildBankTab GetGuildBankItemInfo GetGuildBankItemLink GetGuildBankMoney GetGuildBankMoneyTransaction GetGuildBankTabInfo GetGuildBankText GetGuildBankTransaction GetGuildBankWithdrawMoney GetNumGuildBankMoneyTransactions GetNumGuildBankTabs GetNumGuildBankTransactions GuildBankFrame MAX_GUILDBANK_TABS NO_GUILDBANK_TABS NO_VIEWABLE_GUILDBANK_TABS PickupGuildBankItem QueryGuildBankLog QueryGuildBankTab QueryGuildBankText SetCurrentGuildBankTab SplitGuildBankItem WithdrawGuildBankMoney GetInspectHonorData GetUnitName InspectFrame UnitInParty UnitInRaid UnitIsUnit GetInstanceInfo BuyTrainerService C_PetInfo C_Trainer ClassTrainerFrame GetNumTrainerServices GetTrainerServiceAbilityReq GetTrainerServiceCost GetTrainerServiceInfo GetTrainerServiceNumAbilityReq GetTrainerServiceSkillReq GetTrainerServiceStepIndex GetTrainerServiceTypeFilter GetTrainerTradeskillRankValues SetTrainerServiceTypeFilter C_SuperTrack DaylightRecipesData IsPlayerSpell UiMapPoint C_AuctionHouse C_TradeSkillUI GetMerchantNumItems GetProfessionInfo GetProfessions GetRealmName ProfessionsFrame
	BNGetNumFriends C_BattleNet C_FriendList FRIEND_TAB_FRIENDS QuickJoinToastButton ToggleFriendsFrame
	BankFrame KeyRingButton C_Bank HandleModifiedItemClick IsModifiedClick UnitGUID time
	C_ActionBar C_Item C_MerchantFrame C_NewItems CanMerchantRepair CloseBag ContainerFrameCombinedBags CursorHasItem GetInventoryItemTexture GetKeyRingSize
	GetMoney GetRepairAllCost GetTime IsAnyBagOpen PickupBagFromSlot PutItemInBag PutKeyInKeyRing RepairAllItems
	C_NamePlate UnitNameplateShowsWidgetsOnly UnitThreatSituation
	C_AddOnProfiler ForeverAddonManagerDB ReloadUI
	QueueStatusButton QueueStatusFrame PlayerSpellsFrame C_Traits C_ClassTalents C_SpecializationInfo GetNumSpecGroups ChatFrameUtil HideUIPanel
	C_Spell C_SpellBook GetMacroInfo GetNumMacros GetPartyAssignment UnitGroupRolesAssigned ClickCastFrames CompactRaidFrameContainer CreateUnitHealPredictionCalculator GetReadyCheckStatus PartyFrame RegisterStateDriver
	UnregisterStateDriver UnitGetDetailedHealPrediction UnitInRange UnitIsUnit IsMouseButtonDown SpellCanTargetItem SpellCanTargetItemID SpellIsTargeting UnitHasIncomingResurrection PlaySound SOUNDKIT SpellActivationOverlayFrame wipe UnitIsVisible C_Secrets TradeFrameCancelButton TradeFrameTradeButton UnitThreatSituation
	ATTACHMENTS_MAX_RECEIVE ATTACHMENTS_MAX_SEND C_Mail C_PlayerInteractionManager ClickSendMailItemButton DeleteInboxItem GetInboxHeaderInfo
	GetInboxInvoiceInfo GetInboxItem GetInboxNumItems GetInboxText GetSendMailItem GetSendMailPrice HasInboxItem HasSendMailItem InboxItemCanDelete
	IsShiftKeyDown IsAltKeyDown IsControlKeyDown JiberishIcons MAIL_REPLY_PREFIX MAX_COD_AMOUNT MailFrame ReturnInboxItem SendMail SetSendMailCOD SetSendMailMoney SetSendMailShowing
	TakeInboxItem TakeInboxMoney UNKNOWN ClearOverrideBindings SetOverrideBindingClick date
	AuraContainerInbound AuraContainerItemEnchantmentSlot BuffFrame DebuffFrame TooltipDataProcessor UnitTokenFromGUID
	C_PetInfo GetComboPoints GetTotemDuration GetTotemInfo
	AnchorUtil C_CurveUtil C_DurationUtil C_StringUtil C_Timer CreateColor Enum GetCursorPosition GetPhysicalScreenSize
	C_AutoComplete UnitFactionGroup bit
	CALENDAR_EVENTNAME_FORMAT_RAID_LOCKOUT CALENDAR_EVENTNAME_FORMAT_RAID_RESET CALENDAR_FIRST_WEEKDAY CALENDAR_FULLDATE_MONTH_NAMES CALENDAR_INVITELIST_CLEARMODERATOR
	CALENDAR_INVITELIST_SETMODERATOR CALENDAR_RAID_LOCKOUT_DESCRIPTION CALENDAR_RAID_RESET_DESCRIPTION CALENDAR_WEEKDAY_NAMES C_Calendar C_DateAndTime CalendarFrame
	CanEditGuildEvent FULLDATE FULLDATE_NO_YEAR GameTime_GetFormattedTime GetCurrentRegion GetDifficultyInfo REMOVE
	C_EncodingUtil ColorPickerFrame ShardTransferImminentFrame
	C_TransmogOutfitInfo TransmogFrame TransmogUtil PlayerUtil ItemUtil Model_ApplyUICamera CreateVector3D WEAPON_ENCHANTMENT LEFTSHOULDERSLOT RIGHTSHOULDERSLOT
	C_ContentTracking ContentTrackingUtil EVALUATION_TREE_FLAG_PROGRESS_BAR FormatShortDate GetAchievementCriteriaInfo GetAchievementLink GetAchievementNumCriteria GetCategoryList
	GetFilteredAchievementID GetNumFilteredAchievements LEGACY_BUTTON LEGACY_NO_CHALLENGES LEGACY_POINTS_CURR_MAX LegacyChallengeDefaultCategories LegacySystemFrame LegacyTreeData
	RenownRewardUtil SetAchievementSearchString
	C_Macro CreateMacro DeleteMacro EditMacro PickupMacro MacroFrame MACROS SLASH_CAST1 SLASH_USE1 SLASH_EQUIP1 strlenutf8
	GetLooseMacroIcons GetLooseMacroItemIcons GetMacroIcons GetMacroItemIcons
	C_UnitAuras GetInventoryItemID IsInInstance IsMounted UnitInVehicle UnitIsDead UnitOnTaxi
	GetRaidTargetIndex IsResting PetFrame PlayerCastingBarFrame PlayerFrame RAID_CLASS_COLORS RegisterUnitWatch
	STANDARD_TEXT_FONT TargetFrame UnitAffectingCombat UnitCastingDuration UnitCastingInfo UnitChannelDuration
	UnitChannelInfo UnitClass UnitClassification UnitPlayerControlled UnitCreatureFamily UNIT_SKINNABLE_LEATHER C_VignetteInfo NpcDB UnitExists UnitHealth UnitHealthMax UnitHealthPercent UnitIsConnected
	UnitIsDeadOrGhost UnitIsGroupLeader UnitIsPlayer UnitIsTapDenied UnitLevel UnitName UnitPower UnitPowerMax
	UnitPowerPercent UnitPowerType UnitReaction UnregisterUnitWatch issecretvalue
	error getmetatable ipairs math next pairs pcall select setmetatable string table tonumber tostring type unpack
	MerchantFrame LootFrame GroupLootContainer GroupLootFrame1 GroupLootFrame2 GroupLootFrame3 GroupLootFrame4 MAX_ITEM_COST CurrencyContainerUtil C_CurrencyInfo C_Cursor C_Loot C_LootHistory
	GetMerchantItemCostInfo GetMerchantItemCostItem GetMerchantItemLink GetMerchantItemMaxStack GetMerchantNumItems CanAffordMerchantItem
	GetBuybackItemInfo GetBuybackItemLink GetNumBuybackItems BuybackItem BuyMerchantItem PickupMerchantItem GetMerchantFilter SetMerchantFilter
	LE_LOOT_FILTER_ALL LE_LOOT_FILTER_CLASS CanGuildBankRepair InRepairMode ShowRepairCursor HideRepairCursor GameTooltip_ShowCompareItem
	GetStatisticsCategoryList GetCategoryInfo GetCategoryNumAchievements GetStatistic GetAchievementInfo C_EquipmentSet MAX_EQUIPMENT_SETS_PER_PLAYER EQUIPMENT_SET_IGNORED_SLOT ITEM_SPELL_TRIGGER_ONEQUIP GetCursorInfo ITEM_MOD_STRENGTH_SHORT ITEM_MOD_AGILITY_SHORT ITEM_MOD_STAMINA_SHORT ITEM_MOD_INTELLECT_SHORT ITEM_MOD_SPIRIT_SHORT DURABILITY_TEMPLATE ITEM_MIN_LEVEL EQUIPMENT_SETS ITEM_DELTA_DESCRIPTION ARMOR MANA RAGE ENERGY LEVEL ENCHANTED_TOOLTIP_LINE C_TooltipInfo GetCurrentTitle GetNumTitles GetTitleName IsTitleKnown SetCurrentTitle PLAYER_TITLE_NONE PVP_RANK_0_NAME PVP_RANK_NUMBER_AND_TITLE C_MajorFactions C_SeasonInfo SecondsToTime GetLooseMacroItemIcons GetMacroItemIcons GetLooseMacroIcons GetMacroIcons UnitFactionGroup
	UpdateUIPanelPositions CharacterFrame PaperDollFrame ReputationFrame SkillsFrame HideUIPanel C_PaperDollInfo C_SkillInfo C_Reputation ItemLocation PAPERDOLL_STATINFO PAPERDOLL_STATCATEGORIES
	PaperDollStatTooltip GetAverageItemLevel GetInventoryItemLink GetInventoryItemQuality UnitStat HEALTH SPELL_STAT1_NAME SPELL_STAT3_NAME SPELL_STAT4_NAME GetInventoryItemTexture GetInventoryItemDurability GetInventoryItemsForSlot
	EquipmentManager_GetLocationData PickupInventoryItem ClearCursor MAX_REPUTATION_REACTION GetText UnitSex GetCursorPosition
	QuestFrame GossipFrame QuestFrameGreetingPanel QuestFrameDetailPanel QuestFrameProgressPanel QuestFrameRewardPanel C_GossipInfo C_QuestOffer C_QuestInfoSystem C_SpellBook
	GetTitleText GetQuestText GetProgressText GetRewardText GetGreetingText GetObjectiveText GetQuestID GetSuggestedGroupSize BreakUpLargeNumbers
	GetNumQuestChoices GetNumQuestRewards GetNumQuestItems GetNumQuestCurrencies IsQuestItemHidden GetQuestItemInfo GetQuestItemInfoLootType GetQuestItemLink
	GetRewardMoney GetRewardXP GetRewardHonor GetRewardTitle GetRewardSkillPoints GetQuestMoneyToGet IsQuestCompletable QuestGetAutoAccept QuestFlagsPVP
	AcceptQuest AcknowledgeAutoAcceptQuest CompleteQuest GetQuestReward CloseQuest GetNumActiveQuests GetNumAvailableQuests GetActiveTitle GetAvailableTitle
	IsActiveQuestTrivial GetAvailableQuestInfo SelectActiveQuest SelectAvailableQuest C_QuestLog
	GetLootSlotInfo GetLootSlotType GetLootSlotLink GetNumLootItems LootSlot CloseLoot
	GetLootRollItemInfo GetLootRollItemLink GetLootRollTimeLeft GetActiveLootRollIDs RollOnLoot
	GetXPExhaustion WorldMapFrame QuestMapFrame C_Map C_MapExplorationInfo C_TaxiMap ERR_NEWTAXIPATH C_Minimap C_EncodingUtil UnitOnTaxi CreateVector2D C_SuperTrack GetQuestUiMapID C_PlayerInfo Constants OBJECTIVES_WATCH_TOO_MANY UIErrorsFrame ERR_NOT_IN_COMBAT ERR_CANT_BE_DISENCHANTED ERR_INV_FULL ITEM_DISENCHANT_NOT_DISENCHANTABLE SPELL_FAILED_CANT_BE_DISENCHANTED SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL UnitEffectiveLevel TRIVIAL_DIFFICULTY_COLOR EASY_DIFFICULTY_COLOR FAIR_DIFFICULTY_COLOR DIFFICULT_DIFFICULTY_COLOR IMPOSSIBLE_DIFFICULTY_COLOR ExpandQuestHeader CollapseQuestHeader
	GetQuestLogQuestText GetQuestLogChoiceInfo GetQuestLogRewardInfo GetNumQuestLogChoices GetNumQuestLogRewards GetQuestLogItemLink QuestLogPushQuest IsInGroup
	GetQuestLogRewardMoney GetQuestLogRewardXP GetQuestLogRewardHonor
]]):gmatch("%S+") do KNOWN[name] = true end

local jitOk, jutil = pcall(require, "jit.util")
local vmOk, vmdef = pcall(require, "jit.vmdef")
local bitOk, bit = pcall(require, "bit")
if not (jitOk and vmOk and bitOk) then
	io.write("SKIP the globals check: this Lua has no jit.util / jit.vmdef / bit (LuaJIT's)\n")
else
	-- GGET / GSET: a global read or written by name (a string constant), in a function and those inside it.
	local function opName(ins)
		local op = bit.band(ins, 0xff)
		return vmdef.bcnames:sub(op * 6 + 1, op * 6 + 6):gsub("%s+$", "")
	end
	local function globals(fn, reads, writes)
		local info = jutil.funcinfo(fn)
		for pc = 1, info.bytecodes - 1 do
			local ins = jutil.funcbc(fn, pc)
			local op = opName(ins)
			if op == "GGET" or op == "GSET" then
				local name = jutil.funck(fn, -bit.rshift(ins, 16) - 1)
				local into = op == "GGET" and reads or writes
				into[name] = into[name] or info.currentline or true
			end
		end
		for n = -1, -1000000, -1 do
			local k = jutil.funck(fn, n)
			if k == nil then break end
			if type(k) == "proto" then globals(k, reads, writes) end
		end
	end
	for _, file in ipairs(files) do
		local reads, writes = {}, {}
		if chunks[file] then globals(chunks[file], reads, writes) end
		local unknown = {}
		for name in pairs(reads) do
			if not KNOWN[name] and not writes[name] then unknown[#unknown + 1] = name end
		end
		table.sort(unknown)
		check(#unknown == 0, "reads only known globals: " .. file .. (#unknown > 0 and (" (" .. table.concat(unknown, ", ") .. ")") or ""))
	end
end

H.finish()
