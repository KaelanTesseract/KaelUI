-- Faster looting, no red error texts in a fight, and a picture of great moments.
local _, Q = ...

-- ---- looting --------------------------------------------------------------------------------------------------------------
local last = 0
Q.On("LOOT_READY", "loot", function(auto)
	if not auto or GetTime() - last < 0.2 then return end
	last = GetTime()
	for slot = GetNumLootItems(), 1, -1 do
		if not select(6, GetLootSlotInfo(slot)) then LootSlot(slot) end -- (not what is locked)
	end
end)

-- ---- error texts -----------------------------------------------------------------------------------------------------------
local ERROR = "UI_ERROR_MESSAGE"
local KEPT = { "ERR_INV_", "ERR_BAG_", "ERR_QUEST_", "ERR_LOOT_", "ERR_ITEM_MAX", "ERR_NOT_ENOUGH_MONEY", "ERR_SPELL_FAILED_REAGENTS" }
local quiet = false

local function Quiet(on)
	if on == quiet then return end
	quiet = on
	if on then UIErrorsFrame:UnregisterEvent(ERROR) else UIErrorsFrame:RegisterEvent(ERROR) end
end

Q.On("PLAYER_REGEN_DISABLED", nil, function() Quiet(Q.DB().errors) end)
Q.On("PLAYER_REGEN_ENABLED", nil, function() Quiet(false) end)
Q.On(ERROR, nil, function(kind, message)
	if not quiet or issecretvalue(kind) then return end
	local name = GetGameMessageInfo(kind)
	for _, start in ipairs(name and KEPT or {}) do
		if name:sub(1, #start) == start then return UIErrorsFrame:AddMessage(message, 1, 0.1, 0.1, 1) end
	end
end)

-- ---- pictures ---------------------------------------------------------------------------------------------------------------
local due = false
local function Picture()
	if due then return end
	due = true
	C_Timer.After(1, function() -- (until the game shows what happened)
		due = false
		Screenshot()
	end)
end
Q.On("PLAYER_LEVEL_UP", "pictures", Picture)
Q.On("ACHIEVEMENT_EARNED", "pictures", function(_, before) if not before then Picture() end end)
