-- The module's start: which of the windows are ours, and how they look ("game": the game's own).
local _, M = ...
local K = KaelUI

local PLACE = { vendorX = 60, vendorY = -150, talkX = 60, talkY = -150, characterX = 60, characterY = -150, spellsX = 60, spellsY = -150, mapX = 60, mapY = -120, peopleX = 60, peopleY = -150, craftsX = 60, craftsY = -150, planX = 860, planY = -150, marketX = 60, marketY = -120, trainerX = 60, trainerY = -150, inspectX = 860, inspectY = -150, vaultX = 60, vaultY = -150, groupsX = 60, groupsY = -150, mountsX = 60, mountsY = -150, legacyX = 60, legacyY = -110, mogX = 60, mogY = -110, calendarX = 60, calendarY = -110, macrosX = 60, macrosY = -150, readyX = 780, readyY = -180 }

function K:RedrawWindows()
	if not M.started then return end
	if K.RedrawMountButton then K:RedrawMountButton() end
	K.Safe(M.FollowVendor)
	K.Safe(M.FollowLoot)
	K.Safe(M.FollowRolls)
	K.Safe(M.FollowTalk)
	K.Safe(M.FollowCharacter)
	K.Safe(M.FollowSpells)
	K.Safe(M.FollowMap)
	K.Safe(M.DrawFlights)
	K.Safe(M.FollowPeople)
	K.Safe(M.FollowCrafts)
	K.Safe(M.FollowMarket)
	K.Safe(M.FollowTrainer)
	K.Safe(M.FollowInspect)
	K.Safe(M.FollowVault)
	K.Safe(M.FollowGroups)
	K.Safe(M.FollowMounts)
	K.Safe(M.FollowReady)
	K.Safe(M.FollowParty)
	K.Safe(M.FollowMacros)
	K.Safe(M.FollowCalendar)
	K.Safe(M.FollowLegacy)
	K.Safe(M.FollowMog)
end

function K:ResetWindows()
	local db = M.DB()
	for key, value in pairs(PLACE) do db[key] = value end
	K:ResetPosition("loot")
	K:ResetPosition("rolls")
	K:ResetPosition("talk")
	K:RedrawWindows()
end

local defaults = { vendor = "card", loot = "card", rolls = "card", talk = "card", character = "card", spells = "card", map = "list", flights = "all", people = "profile", crafts = "card", craftRarity = false, craftMost = false, planWay = "best", market = "card", trainer = "card", inspect = "card", vault = "card", groups = "card", mounts = "card", ready = "card", party = "card", macros = "card", calendar = "card", legacy = "card", mog = "card", mountsUsable = false, mountsMissing = true, vaultKinds = false, marketTime = 3, marketTips = true, marketSpace = true, marketScan = true, writs = true, friendsOff = true, guildOff = false, allOff = false, mapLarge = false, ranks = false, future = false, space = true, edge = "left", scale = 0.9 }
for key, value in pairs(PLACE) do defaults[key] = value end

K:RegisterModule("Windows", {
	defaults = defaults,
	OnEnable = function() -- (each by itself: one that fails must not take the others with it)
		K.Safe(M.StartVendor)
		K.Safe(M.StartLoot)
		K.Safe(M.StartRolls)
		K.Safe(M.StartTalk)
		K.Safe(M.StartCharacter)
		K.Safe(M.StartSpells)
		K.Safe(M.StartMap)
		K.Safe(M.StartFlights)
		K.Safe(M.StartPeople)
		K.Safe(M.StartCrafts)
		K.Safe(M.StartPlan)
		K.Safe(M.StartMarket)
		K.Safe(M.StartWrits)
		K.Safe(M.StartTrainer)
		K.Safe(M.StartInspect)
		K.Safe(M.StartVault)
		K.Safe(M.StartGroups)
		K.Safe(M.StartMounts)
		K.Safe(M.StartReady)
		K.Safe(M.StartParty)
		K.Safe(M.StartMacros)
		K.Safe(M.StartCalendar)
		K.Safe(M.StartLegacy)
		K.Safe(M.StartMog)
		M.started = true
		K:RedrawWindows()
	end,
	OnStyle = function() K:RedrawWindows() end,
})
