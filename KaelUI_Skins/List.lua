-- The game's windows that are dressed: a key for the settings, the frames by name. (Some load only when first opened.)
local _, M = ...

M.LIST = {
	{ "spells", "Spells and talents", "PlayerSpellsFrame", "ClassTalentLoadoutCreateDialog", "ClassTalentLoadoutEditDialog", "ClassTalentLoadoutImportDialog", "LegacySystemFrame" },
	{ "map", "Quest log and map", "WorldMapFrame", "QuestLogPopupDetailFrame", "FlightMapFrame", "TaxiFrame" },
	{ "friends", "Friends", "FriendsFrame", "SocialUIFrame", "FriendsFriendsFrame", "ChannelFrame", "CreateChannelPopup" },
	{ "guild", "Guild", "CommunitiesFrame", "CommunitiesSettingsDialog", "CommunitiesAvatarPickerDialog", "CommunitiesTicketManagerDialog", "CommunitiesGuildTextEditFrame",
		"CommunitiesGuildLogFrame", "CommunitiesGuildNewsFiltersFrame", "GuildControlUI", "GuildInviteFrame", "GuildRegistrarFrame", "PetitionFrame", "TabardFrame" },
	{ "menu", "Game menu and settings", "GameMenuFrame", "SettingsPanel", "AddonList", "HelpFrame", "ReportCheatingDialog" },
	{ "dialogs", "Questions of the game", "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "StackSplitFrame", "ReadyCheckFrame", "RolePollPopup", "LFDRoleCheckPopup", "LFGInvitePopup",
		"ShardTransferImminentFrame", "ShardTransferImminentMinimizeButton", "BNToastFrame", "TimeAlertFrame" },
	{ "menus", "Right-click menus" }, -- (Menus.lua)
	{ "auctions", "Auction house", "AuctionHouseFrame", "AuctionHouseMultisellProgressFrame" },
	{ "professions", "Professions", "ProfessionsFrame", "ProfessionsBookFrame", "ProfessionsCustomerOrdersFrame", "InspectRecipeFrame", "ItemSocketingFrame" },
	{ "trainer", "Trainer", "ClassTrainerFrame" },
	{ "trade", "Trade with players", "TradeFrame" },
	{ "guildbank", "Guild bank", "GuildBankFrame", "GuildBankPopupFrame" },
	{ "groups", "Group finder", "LFGParentFrame", "PVEFrame", "LFGListApplicationDialog", "LFGListInviteDialog", "LFGDungeonReadyPopup" },
	{ "achievements", "Achievements", "AchievementFrame", "LegacySystemFrame" },
	{ "inspect", "Other players", "InspectFrame", "DressUpFrame", "SideDressUpFrame" },
	{ "character", "The game's character window", "CharacterFrame", "GearManagerPopupFrame", "TokenFramePopup", "CurrencyTransferLog", "CurrencyTransferMenu" },
	{ "collections", "Mounts and pets", "CollectionsJournal", "PetStableFrame", "TransmogFrame" },
	{ "macros", "Macros", "MacroFrame", "MacroPopupFrame" },
	{ "calendar", "Calendar and clock", "CalendarFrame", "CalendarViewHolidayFrame", "CalendarViewRaidFrame", "CalendarViewEventFrame", "CalendarCreateEventFrame",
		"CalendarMassInviteFrame", "CalendarEventPickerFrame", "CalendarTexturePickerFrame", "TimeManagerFrame", "StopwatchFrame" },
	{ "books", "Books and letters", "ItemTextFrame", "GroupLootHistoryFrame" },
	{ "guests", "Small windows of other addons" }, -- (Guests.lua finds them)
	{ "writs", "Craftman's Helper" }, -- (Writs.lua)
}

-- Windows without a ground of ours (they are smaller than their frame says).
M.BARE = { SideDressUpFrame = true, StopwatchFrame = true, LFGDungeonReadyPopup = true }
