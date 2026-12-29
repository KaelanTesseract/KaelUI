-- The module: which displays there are, where they stand, and which of the game's events redraw what.
local _, UF = ...
local K = KaelUI
local L, Style = K.L, K.Style
local frames = UF.frames

local DEFAULTS = { hideBlizzard = true, scale = 0.72, questsReady = false, questsAll = false, units = {
	player = { enabled = true, size = 1, text = "both", castbar = true },
	target = { enabled = true, size = 1, text = "both", castbar = true, auras = true },
	targettarget = { enabled = true, size = 1 },
	pet = { enabled = true, size = 1 },
} }

local UNITS = {
	{ unit = "player", label = "Player", point = { "TOPRIGHT", "CENTER", -110, -140 } },
	{ unit = "target", label = "Target", point = { "TOPLEFT", "CENTER", 110, -140 }, mirrored = true },
	{ unit = "targettarget", label = "Target of target", point = { "TOPLEFT", "CENTER", 232, -104 }, mirrored = true },
	{ unit = "pet", label = "Pet", point = { "TOPRIGHT", "CENTER", -232, -104 } },
}

local UNIT_EVENTS = {
	UNIT_HEALTH = "health", UNIT_MAXHEALTH = "health", UNIT_CONNECTION = "health",
	UNIT_POWER_FREQUENT = "power", UNIT_MAXPOWER = "power", UNIT_DISPLAYPOWER = "power",
	UNIT_NAME_UPDATE = "identity", UNIT_LEVEL = "identity", UNIT_FACTION = "identity",
	UNIT_CLASSIFICATION_CHANGED = "identity", UNIT_FLAGS = "status",
}

local function Watch(frame)
	local events = CreateFrame("Frame")
	for event in pairs(UNIT_EVENTS) do events:RegisterUnitEvent(event, frame.unit) end
	events:SetScript("OnEvent", function(_, event)
		UF.MarkDirty(frame, UNIT_EVENTS[event])
		if event == "UNIT_FLAGS" then UF.MarkDirty(frame, "health") end -- (dead or alive again: may come after the health)
	end)
end

-- The game sends no events for the target's target: it's looked at three times a second while there is one.
local ticker
local function FollowTargetTarget()
	if ticker or not frames.targettarget or not UnitExists("targettarget") then return end
	UF.MarkAll(frames.targettarget)
	ticker = C_Timer.NewTicker(0.3, function()
		if UnitExists("targettarget") then
			UF.MarkDirty(frames.targettarget, "health")
			UF.MarkDirty(frames.targettarget, "identity")
		else
			ticker:Cancel()
			ticker = nil
		end
	end)
end

local handlers = {
	PLAYER_ENTERING_WORLD = function()
		for _, frame in pairs(frames) do UF.MarkAll(frame) end
		FollowTargetTarget()
	end,
	PLAYER_TARGET_CHANGED = function()
		UF.MarkAll(frames.target)
		FollowTargetTarget()
	end,
	UNIT_TARGET = FollowTargetTarget,
	UNIT_PET = function() UF.MarkAll(frames.pet) end,
	PLAYER_UPDATE_RESTING = function() UF.MarkDirty(frames.player, "status") end,
	PLAYER_LEVEL_CHANGED = function()
		UF.MarkDirty(frames.player, "identity")
		UF.MarkDirty(frames.player, "status")
		UF.MarkDirty(frames.target, "identity")
	end,
}
handlers.PLAYER_ALIVE = function() UF.MarkDirty(frames.player, "health") end
handlers.PLAYER_UNGHOST = handlers.PLAYER_ALIVE
handlers.PLAYER_DEAD = handlers.PLAYER_ALIVE
handlers.PLAYER_REGEN_DISABLED = handlers.PLAYER_UPDATE_RESTING
handlers.PLAYER_REGEN_ENABLED = handlers.PLAYER_UPDATE_RESTING
handlers.RAID_TARGET_UPDATE = function()
	UF.MarkDirty(frames.player, "status")
	UF.MarkDirty(frames.target, "status")
end
handlers.PARTY_LEADER_CHANGED = handlers.RAID_TARGET_UPDATE
handlers.GROUP_ROSTER_UPDATE = handlers.RAID_TARGET_UPDATE

-- Shows and hides by itself with the unit, in combat too.
local function ApplyEnabled()
	for unit, frame in pairs(frames) do
		if UF.DB(unit).enabled then
			RegisterUnitWatch(frame)
		else
			UnregisterUnitWatch(frame)
			frame:Hide()
		end
	end
end

-- Each part on its own: one that fails is reported and leaves the rest working.
local function Build(db)
	UF.RefreshCurves()
	for _, info in ipairs(UNITS) do
		K.Safe(function()
			local frame = UF.Create(info.unit, info.mirrored)
			K:RegisterMover(frame, info.unit, L[info.label], info.point, function() return UF.Scale(info.unit) end)
			if info.unit ~= "targettarget" then Watch(frame) end
		end)
	end
	if not (frames.player and frames.target and frames.pet and frames.targettarget) then return end -- Blizzard's stay
	K.Safe(UF.CreateCastBar, "player")
	K.Safe(UF.CreateCastBar, "target")
	K.Safe(UF.CreateTargetAuras, frames.target)
	K.Safe(UF.CreateClassExtras)
	K.Safe(UF.CreateProgress)
	ApplyEnabled()
	if db.hideBlizzard then
		K.Safe(UF.CreateTimers)
		K.Safe(UF.HideBlizzard)
		if UF.progress.reputation then K.Safe(UF.HideBlizzardProgress) end
	end

	local events = CreateFrame("Frame")
	for event in pairs(handlers) do
		if event == "UNIT_TARGET" then events:RegisterUnitEvent(event, "target")
		elseif event == "UNIT_PET" then events:RegisterUnitEvent(event, "player")
		else events:RegisterEvent(event) end
	end
	events:SetScript("OnEvent", function(_, event) handlers[event]() end)
	handlers.PLAYER_ENTERING_WORLD()
end

K:RegisterModule("UnitFrames", { defaults = DEFAULTS,
	OnEnable = function(db) K:AfterCombat(function() Build(db) end) end,
	OnStyle = function()
		if not frames.player then return end
		UF.RefreshCurves()
		ApplyEnabled()
		UF.StyleCastBars()
		UF.StyleTargetAuras()
		UF.StyleClassExtras()
		UF.DrawProgress()
		for _, frame in pairs(frames) do UF.MarkAll(frame) end
	end })
