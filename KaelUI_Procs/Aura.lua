-- The light itself: shown while a proc is ready, in its colour, with the pictures of the spells it helps.
local _, P = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local COLORS = { usable = "fire", instant = "xp", free = "water", faster = "rep", alert = "neutral" }
local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local MOST, ICON, GAP, ABOVE = 3, 32, 8, 196 -- (how many pictures, how big, and how far above the middle)
local PAUSE, BEAT = 0.05, 0.5 -- (seconds: several events become one look; in a fight one looks at least this often)
local COMES, GOES = 0.2, 0.35
local EXAMPLE = 12

local holder, stage
local made, icons = {}, {} -- look -> its frame; the pictures above
local waiting, beating, up, kind = false, false, false, nil
local light, clock = 0, 0 -- how far it is faded in; its own time
local example

local function DB() return K:GetDB("Procs") end
local function LookKey() return P.LOOKS[DB().look] and DB().look or "arcs" end

local function Color()
	local way = DB().color
	if way == "class" then return Style.Color("accent") end
	if way == "highlight" then return Style.Color("highlight") end
	return Style.Color(COLORS[kind] or "neutral")
end

local function Stage()
	local key = LookKey()
	for other, frame in pairs(made) do if other ~= key then frame:Hide() end end
	if not made[key] then
		local frame = CreateFrame("Frame", nil, holder)
		frame:SetAllPoints(holder)
		frame.parts, frame.look = P.LOOKS[key].Make(frame), P.LOOKS[key]
		made[key] = frame
	end
	stage = made[key]
	stage:Show()
	P.stage = stage
end

local function Icon(i)
	local icon = icons[i]
	if icon then return icon end
	icon = CreateFrame("Frame", nil, holder)
	icon:SetSize(ICON, ICON)
	icon.picture = icon:CreateTexture(nil, "ARTWORK")
	icon.picture:SetAllPoints(icon)
	icon.picture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local mask = icon:CreateMaskTexture()
	mask:SetTexture(MEDIA .. "slot_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(icon.picture)
	icon.picture:AddMaskTexture(mask)
	icon.ring = icon:CreateTexture(nil, "OVERLAY")
	icon.ring:SetTexture(MEDIA .. "slot_ring")
	icon.ring:SetAllPoints(icon.picture)
	icons[i] = icon
	return icon
end

local function Paint(spells)
	Stage()
	local r, g, b = Color()
	for _, part in ipairs(stage.parts) do -- (the hot ones in a lighter shade of it: fire turns yellow, blue nearly white)
		if part.hot then part:SetVertexColor(r ^ 0.65, g ^ 0.65, b ^ 0.65) else part:SetVertexColor(r, g, b) end
	end
	local n = DB().icons and #spells or 0
	for i = 1, math.max(n, #icons) do
		local icon = Icon(i)
		icon:SetShown(i <= n)
		if i <= n then
			icon.picture:SetTexture(spells[i].icon)
			icon.ring:SetVertexColor(r, g, b)
			icon:SetPoint("CENTER", holder, "CENTER", (i - (n + 1) / 2) * (ICON + GAP), ABOVE)
		end
	end
end

-- Moves only while there is something to see.
local function Move(_, elapsed)
	clock = clock + elapsed
	light = up and math.min(1, light + elapsed / COMES) or math.max(0, light - elapsed / GOES)
	if light == 0 and not up then return holder:Hide() end
	holder:SetAlpha(light * DB().strength)
	stage.look.Draw(stage.parts, clock)
end

local function Show(spells, first)
	kind = first
	Paint(spells)
	if not up and DB().sound == "game" then PlaySound(SOUNDKIT.UI_POWER_AURA_GENERIC) end
	up = true
	if not holder:IsShown() then light, clock = 0, 0 end
	holder:Show()
	Move(holder, 0)
end

-- The game's own pictures beside the character: away while ours are there, if so wanted.
local function Game()
	local frame = SpellActivationOverlayFrame
	if not frame then return end
	if DB().on and DB().hideGame then
		P.dimmed = true
		frame:SetAlpha(0)
	elseif P.dimmed then
		P.dimmed = false
		frame:SetAlpha(tonumber(C_CVar.GetCVar("spellActivationOverlayOpacity")) or 1)
	end
end

local function Check()
	if example then return end
	local db = DB()
	if not db.on or UnitIsDeadOrGhost("player") then
		up = false
		return
	end
	P.Look() -- (also when the light is for fights only: what is usual can only be learned before one)
	if db.when == "fight" and not InCombatLockdown() then
		up = false
		return
	end
	local spells, first = P.Spells(MOST)
	if first then Show(spells, first) else up = false end
end

local function Soon()
	if waiting or not DB().on then return end
	waiting = true
	C_Timer.After(PAUSE, function()
		waiting = false
		K.Safe(Check)
	end)
end

-- Not every change comes with an event: in a fight, and while the light is on, there is a look now and then.
local function Beat()
	if beating then return end
	beating = true
	C_Timer.After(BEAT, function()
		beating = false
		if not DB().on or not (InCombatLockdown() or up) then return end
		Soon()
		Beat()
	end)
end

local on = {}
function on.SPELL_ACTIVATION_OVERLAY_SHOW(id)
	if issecretvalue(id) then return end
	P.alerts[id] = true
	Game()
end
function on.SPELL_ACTIVATION_OVERLAY_HIDE(id)
	if issecretvalue(id) then return end
	if id then P.alerts[id] = nil else wipe(P.alerts) end
end
function on.UNIT_SPELLCAST_SUCCEEDED(_, _, id) P.Casted(id) end
function on.PLAYER_ENTERING_WORLD()
	wipe(P.alerts)
	P.Read()
	Game()
end
on.SPELLS_CHANGED = P.Read
function on.PLAYER_REGEN_DISABLED() if example then K:ShowProcExample() end end -- (a real one is what counts now)
function on.PLAYER_LEVEL_UP() P.Forget() end
on.PLAYER_TALENT_UPDATE, on.ACTIVE_TALENT_GROUP_CHANGED, on.TRAIT_CONFIG_UPDATED = on.PLAYER_LEVEL_UP, on.PLAYER_LEVEL_UP, on.PLAYER_LEVEL_UP
for _, event in ipairs({ "SPELL_UPDATE_USABLE", "SPELL_UPDATE_COOLDOWN", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE" }) do on[event] = function() end end

K:RegisterModule("Procs", {
	defaults = { on = true, look = "arcs", color = "kind", icons = true, size = 1, strength = 0.8, when = "always", sound = "none", hideGame = true,
		free = true, instant = true, faster = true, usable = true, alert = true },
	OnEnable = function()
		holder = CreateFrame("Frame", nil, UIParent)
		holder:SetSize(300, 340)
		holder:SetFrameStrata("BACKGROUND")
		holder:Hide()
		holder:SetScript("OnUpdate", Move)
		P.holder, P.icons = holder, icons
		K:RegisterMover(holder, "procs", L["Procs"], { "CENTER", "CENTER", 0, -30 }, function() return DB().size end)
		local watch = CreateFrame("Frame")
		for event in pairs(on) do
			if event == "UNIT_SPELLCAST_SUCCEEDED" then watch:RegisterUnitEvent(event, "player") else watch:RegisterEvent(event) end
		end
		watch:RegisterUnitEvent("UNIT_AURA", "player")
		watch:SetScript("OnEvent", function(_, event, ...)
			if on[event] then K.Safe(on[event], ...) end
			Soon()
			Beat()
		end)
		P.Read()
		Game()
	end,
	OnStyle = function() K:RedrawProcs() end,
})

function K:RedrawProcs()
	if not holder then return end
	K:NudgePosition("procs", 0, 0)
	Game()
	if example then K:ShowProcExample(true) else Soon() end
end

-- As if a proc were ready, for a while. stay: go on if it is there already.
function K:ShowProcExample(stay)
	if example and not stay then
		example, up = nil, false
		return
	end
	local mine = {}
	example = mine
	Show({ { icon = 135990 }, { icon = 136048 } }, "free")
	C_Timer.After(EXAMPLE, function()
		if example ~= mine then return end
		example, up = nil, false
		Soon()
	end)
end
