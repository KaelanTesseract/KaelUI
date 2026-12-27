-- The fishing mode: on and off, and the one key. Each press does what is next: cast or reel in (or first put on a lure, if the settings say so). The key is ours only while someone
-- stands still with the pole; it does its usual work while walking, swimming or riding and as soon as a window is open.
local _, F = ...
local K = KaelUI
local L = K.L

local OFTEN = 0.2
local owner = CreateFrame("Frame")
local button, bound, step
local due = 0
local session = { casts = 0, seen = 0, items = {} }
F.session = session

local function Say(text) UIErrorsFrame:AddMessage(text, 1, 0.8, 0.3) end

-- ---- what is next -------------------------------------------------------------------------------------------------------------
function F.Casting()
	local _, _, _, _, _, _, _, spell = UnitChannelInfo("player")
	return spell ~= nil and not issecretvalue(spell) and F.CASTS[spell] == true
end

-- How much of the time the line stays out is left: of 1, and in seconds. Nothing while it isn't out.
function F.LineLeft()
	if not F.Casting() then return end
	local _, _, _, starts, ends = UnitChannelInfo("player")
	if issecretvalue(starts) or issecretvalue(ends) or not starts or not ends or ends <= starts then return end
	local left = math.max(0, ends / 1000 - GetTime())
	return math.min(1, left * 1000 / (ends - starts)), left
end

function F.Busy() -- (something is open, or wants the keys)
	return GetCurrentKeyBoardFocus() ~= nil or GameMenuFrame:IsShown() or WorldMapFrame:IsShown() or GetUIPanel("left") ~= nil or GetUIPanel("center") ~= nil
		or GetUIPanel("right") ~= nil or GetUIPanel("fullscreen") ~= nil or K.Options ~= nil and K.Options.window:IsShown()
end

local function Next()
	if F.Casting() then return "reel" end
	if UnitIsDeadOrGhost("player") or not F.PoleInHand() or IsPlayerMoving() or IsMounted() or IsSwimming() or F.Busy() then return "wait" end
	return F.WantsLure(F.skill) and "lure" or "cast"
end

-- ---- the key ------------------------------------------------------------------------------------------------------------------
local function Bind()
	if InCombatLockdown() then return end
	local now = F.on and Next() or "off"
	local lure = now == "lure" and F.WantsLure(F.skill) or nil
	local key = F.DB().key
	local all = now .. key .. (lure or "")
	step = now
	if all == bound then return end
	bound = all
	ClearOverrideBindings(owner)
	if now == "reel" then
		SetOverrideBinding(owner, true, key, "INTERACTTARGET")
	elseif now == "cast" or now == "lure" then
		SetOverrideBindingClick(owner, true, key, "KaelUI_FishCast", "LeftButton")
	end
	button:SetAttribute("type", lure and "item" or "spell")
	button:SetAttribute("spell", not lure and F.skill and F.skill.spell or nil)
	button:SetAttribute("item", lure and "item:" .. lure or nil)
	button:SetAttribute("target-slot", lure and tostring(INVSLOT_MAINHAND) or nil)
end
function F.Step() return step end

function F.Update()
	if not F.on then return end
	F.skill = F.Skill() or F.skill
	Bind()
	F.Quiet(F.DB().quiet < 1 and not F.Busy() and not IsAnyBagOpen())
	F.DrawBar()
end

-- ---- on and off ---------------------------------------------------------------------------------------------------------------
function F.Start()
	if F.on then return end
	if InCombatLockdown() then return Say(ERR_NOT_IN_COMBAT) end
	if UnitIsDeadOrGhost("player") then return end
	F.skill = F.Skill()
	if not F.skill then return Say(L["You haven't learned fishing yet. Any fishing trainer teaches it."]) end
	if not F.TakePole(F.skill) then return Say(L["There is no fishing pole in your bags."]) end
	F.on = true
	session.casts, session.seen, session.items = 0, 0, {}
	F.SetGame()
	F.ReadBags(F.skill)
	F.ShowBar(true)
	owner:Show()
	F.Update()
end

-- keep: the hands stay as they are (someone took the pole off).
function F.Stop(keep)
	if not F.on then return end
	F.on = false
	owner:Hide()
	Bind()
	F.Quiet(false, true)
	F.ResetGame()
	F.ShowBar(false)
	if keep then F.KeepHands() else F.WeaponsBack() end
end

function K:ToggleFishing()
	if not F.ready then return end
	if F.on then F.Stop() else F.Start() end
end

-- ---- casts and catches --------------------------------------------------------------------------------------------------------
local open = false -- (a cast whose catch wasn't counted yet)
local function Cast()
	open = true
	local map = F.Here()
	session.casts = session.casts + 1
	if map then
		local log = F.Log(map, true)
		log.casts = log.casts + 1
		F.AimSpot(map)
	end
end

local function Caught()
	if not open or not IsFishingLoot() then return end
	local map = F.Here()
	local log, some, ids = map and F.Log(map, true), false, {}
	for slot = 1, GetNumLootItems() do
		local link = GetLootSlotLink(slot)
		local id = link and C_Item.GetItemInfoInstant(link)
		if id then
			some, ids[id] = true, true
			local _, _, count = GetLootSlotInfo(slot)
			session.items[id] = (session.items[id] or 0) + (count or 1)
			if log then log.items[id] = (log.items[id] or 0) + 1 end
		end
	end
	if not some then return end
	open = false
	session.seen = session.seen + 1
	if log then
		log.seen = log.seen + 1
		local key = F.NoteSpot(map, ids)
		if key then
			F.TellSpot(map, key)
			F.SpotsChanged()
		end
	end
	F.Changed()
end

-- ---- what happens --------------------------------------------------------------------------------------------------------------
local held -- whether a pole was in hand
local function Hands()
	F.HandsChanged()
	local pole = F.PoleInHand()
	if pole == held then return end
	held = pole
	if F.on and not pole then
		F.Stop(true)
	elseif pole and not F.on and F.DB().auto and not InCombatLockdown() then
		F.Start()
	elseif not pole and not F.Returning() then
		F.KeepHands() -- (put on by hand: nothing to give back any more)
	end
end

local EVENTS = {
	PLAYER_REGEN_DISABLED = function() -- (just before the lockdown)
		if not F.on then return end
		F.Stop()
		Say(L["A fight: the fishing mode is off."])
	end,
	PLAYER_DEAD = function() F.Stop() end,
	PLAYER_ALIVE = function() F.WeaponsBack() end,
	PLAYER_UNGHOST = function() F.WeaponsBack() end,
	PLAYER_LOGOUT = function() F.ResetGame() end,
	PLAYER_CONTROL_LOST = function() F.Stop() end,
	PLAYER_EQUIPMENT_CHANGED = Hands,
	LOOT_READY = Caught,
	LOOT_OPENED = Caught,
	UNIT_SPELLCAST_CHANNEL_START = function()
		if F.Casting() then Cast() end
		F.Update()
	end,
	UNIT_SPELLCAST_CHANNEL_STOP = F.Update,
	PLAYER_STARTED_MOVING = F.Update,
	PLAYER_STOPPED_MOVING = F.Update,
	BAG_UPDATE_DELAYED = function()
		if not F.on then return end
		F.ReadBags(F.skill)
		F.Update()
	end,
	SKILL_LINES_CHANGED = function() F.skill = F.Skill() end,
	ITEM_DATA_LOAD_RESULT = function() F.NamesCame() end,
}

function F.CreateMode()
	button = CreateFrame("Button", "KaelUI_FishCast", F.bar, "SecureActionButtonTemplate")
	button:RegisterForClicks("AnyDown")
	button:SetAttribute("useOnKeyDown", true)
	F.cast = button
	owner:Hide()
	owner:SetScript("OnUpdate", function(_, elapsed)
		due = due - elapsed
		if due > 0 then return end
		due = OFTEN
		K.Safe(F.Update)
	end)
	held = F.PoleInHand()
	F.LookAtHands()
	F.ResetGame() -- (left over from a crash)
	if held then C_Timer.After(2, F.WeaponsBack) end -- (logged out while fishing)
	local events = CreateFrame("Frame")
	for event in pairs(EVENTS) do
		if event:find("^UNIT_") then events:RegisterUnitEvent(event, "player") else events:RegisterEvent(event) end
	end
	events:SetScript("OnEvent", function(_, event) EVENTS[event]() end)
end
