-- A boss of a dungeon or raid is defeated: its name over the world for a moment, in five looks, with the fight's length and how many
-- are done. The game's own banner for it stays away meanwhile.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local COMES, GOES, WIDE, HIGH = 0.9, 0.9, 760, 130
local CARD, ROW, SIDE = 320, 24, 170 -- (SIDE: the card's room for the boss itself)
local TALL = 230 -- (how high a boss stands behind the words, at medium size)
local VIEW = 0.5 -- (the camera's angle, from corner to corner)
local EXAMPLE = 11121 -- (a big one of fire, as the game numbers its looks)
local LOOKS = { haze = true, lines = true, cut = true, band = true, card = true }
local holder, stage, now
local letters = {}
local begun = {} -- encounter -> when its fight began
local fallen, last = {}, {} -- fallen: names defeated on this visit; last: the kill told most recently { id, at }
local took -- the fight whose boss the model already shows
local seen = {} -- name -> the creature's number, met in here
Q.boss = { letters = letters }

local function DB() return K:GetDB("Boss") end
local function Look() return LOOKS[DB().look] and DB().look or "band" end

local function Clock(seconds)
	seconds = math.floor(seconds + 0.5)
	return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end
local function Tint(color, words)
	local r, g, b = Style.Color(color)
	return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, words)
end

-- ---- what is known of the fights ---------------------------------------------------------------------------------------------
-- The shortest fight against each boss on the account, and each character's tries since its last victory.
local function Records()
	local shared, guid = K:GetShared("Bosses"), UnitGUID("player")
	shared.best, shared.tries = shared.best or {}, shared.tries or {}
	shared.tries[guid] = shared.tries[guid] or {}
	return shared.best, shared.tries[guid]
end

-- How many bosses there are here and how many are done, as far as the game tells: its group finder's list, else that of the lockout.
-- The one just defeated may not be marked there yet. A boss that is not on the list: nothing, rather than something wrong.
local function Progress(name)
	local dungeon = select(10, GetInstanceInfo())
	local total, Boss = 0, nil
	if dungeon and dungeon > 0 then
		total = GetLFGDungeonNumEncounters(dungeon) or 0
		Boss = function(i) return GetLFGDungeonEncounterInfo(dungeon, i) end
	end
	if total == 0 then
		total = select(3, GetInstanceLockTimeRemaining()) or 0
		Boss = GetInstanceLockTimeRemainingEncounter
	end
	local done, listed = 0, false
	for i = 1, total do
		local own, _, dead = Boss(i)
		if own == name then listed = true end
		if dead or own and fallen[own] then done = done + 1 end
	end
	if listed then return done, total end
end

-- Who it is, for its likeness. In a fight the game may keep that from addons, so whoever is met or chosen before and after it is
-- remembered by name, and each boss once known for good.
local function Meet(unit)
	if not DB().model or not UnitExists(unit) or UnitIsPlayer(unit) then return end
	local name, guid = UnitName(unit), UnitGUID(unit)
	if issecretvalue(name) or issecretvalue(guid) or not name or not guid then return end
	local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	if kind == "Creature" or kind == "Vehicle" then seen[name] = tonumber(id) end
end
local function Likeness(id, name)
	local shared = K:GetShared("Bosses")
	shared.looks = shared.looks or {}
	if not shared.looks[id] then
		for i = 1, 5 do Meet("boss" .. i) end
		Meet("target")
		shared.looks[id] = seen[name]
	end
	if shared.looks[id] then return shared.looks[id] end
	for _, mod in ipairs(DBM and DBM.Mods or {}) do -- (if that addon is there and knows this boss)
		if mod.encounterId == id then return mod.creatureId end
	end
end

-- ---- drawing -------------------------------------------------------------------------------------------------------------------
local function Create()
	stage = CreateFrame("Frame", nil, holder)
	stage:SetAllPoints(holder)
	stage:Hide()
	-- from the back: the grounds, the boss, the words
	local deep, level = CreateFrame("Frame", nil, stage), holder:GetFrameLevel()
	stage:SetFrameLevel(level + 3)
	deep:SetFrameLevel(level + 1)
	stage.body = CreateFrame("ModelScene", nil, holder) -- (not the stage's: it already takes its look during the fight)
	stage.body:SetAlpha(0)
	stage.body:Hide()
	stage:HookScript("OnHide", function() stage.body:Hide() end)
	stage.body:SetFrameLevel(level + 2)
	stage.body:EnableMouse(false)
	stage.body:SetCameraFieldOfView(VIEW)
	stage.body:SetCameraNearClip(0.05)
	stage.body:SetLightVisible(true)
	stage.body:SetLightDirection(-0.8, 0.25, -0.55)
	stage.body:SetLightAmbientColor(0.65, 0.65, 0.65)
	stage.body:SetLightDiffuseColor(0.85, 0.85, 0.85)
	stage.actor = stage.body:CreateActor()
	stage.finder = CreateFrame("PlayerModel", nil, stage) -- (never seen: it only tells which look a creature has)
	stage.finder:SetSize(1, 1)
	stage.finder:SetPoint("TOP", stage, "TOP", 0, 0)
	stage.finder:SetAlpha(0)
	stage.veil = UI.Shape(deep, "BACKGROUND", "soft_edge")
	stage.back = UI.Shape(deep, "BACKGROUND", "card")
	for _, key in ipairs({ "band", "over", "under", "strike" }) do
		stage[key] = (key == "band" and deep or stage):CreateTexture(nil, key == "band" and "BACKGROUND" or key == "strike" and "OVERLAY" or "ARTWORK")
		stage[key]:SetColorTexture(1, 1, 1, 1)
	end
	stage.head, stage.name, stage.note, stage.done = UI.Text(stage, "zoneNote"), UI.Text(stage, "zone"), UI.Text(stage, "zoneNote"), UI.Text(stage, "zoneNote")
	stage.parts = { stage.body, stage.veil, stage.back, stage.band, stage.over, stage.under, stage.strike, stage.head, stage.name, stage.note, stage.done }
	stage.words = { stage.head, stage.name, stage.note, stage.done } -- (what the band shows once it is open)
	stage.pips, stage.rows = {}, {}
	for _, text in ipairs(stage.words) do text:SetWordWrap(false) end
	stage:SetScript("OnUpdate", function(_, elapsed) K.Safe(Q.BossStep, elapsed) end)
	Q.boss.stage = stage
end

local function Middle(text, y)
	text:ClearAllPoints()
	text:SetPoint("CENTER", stage, "TOP", 0, y)
end

local function Line(texture, color, y)
	texture:Show()
	texture:SetVertexColor(Style.Color(color))
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", stage, "TOP", 0, y)
end

local function Pips(done, total, y)
	local wide, gap = math.min(22, 420 / total), 6
	for i = 1, total do
		local pip = stage.pips[i] or stage:CreateTexture(nil, "ARTWORK")
		stage.pips[i] = pip
		pip:SetColorTexture(1, 1, 1, 1)
		UI.Paint(pip, i <= done and "cast" or "ink", i <= done and 1 or 0.22)
		pip:SetSize(wide, 4)
		pip:ClearAllPoints()
		pip:SetPoint("LEFT", stage, "TOP", -(total * (wide + gap) - gap) / 2 + (i - 1) * (wide + gap), y)
		pip:Show()
	end
	now.newest = stage.pips[done]
end

-- The card's lines: { what, value, colour }
local function Rows(list, y)
	for i, own in ipairs(list) do
		local row = stage.rows[i]
		if not row then
			row = { UI.Text(stage, "zoneNote"), UI.Text(stage, "zoneNote") }
			stage.rows[i] = row
		end
		Q.Words(row[1], own[1], "muted", "zoneNote", 0.9)
		Q.Words(row[2], own[2], own[3] or "ink", "zoneNote", 0.9)
		row.y = y - (i - 1) * ROW
	end
	return y - #list * ROW
end

local function PlaceCard(shift)
	local left, right = now.left, now.left + CARD
	stage.back:SetPoint("TOPLEFT", stage, "TOP", left, shift)
	if stage.body:IsShown() then stage.body:SetPoint("TOPRIGHT", stage, "TOP", right + SIDE - 8, shift - 8) end
	stage.name:SetPoint("TOPLEFT", stage, "TOP", left + 18, shift - 13)
	stage.head:SetPoint("TOPLEFT", stage, "TOP", left + 18, shift - 43)
	for i = 1, now.rows do
		local row = stage.rows[i]
		row[1]:SetPoint("TOPLEFT", stage, "TOP", left + 18, shift + row.y)
		row[2]:SetPoint("TOPRIGHT", stage, "TOP", right - 18, shift + row.y)
	end
end

-- The boss itself: behind the words, or beside those of the card. high: how far down the words reach.
local function Body(kill, high)
	local body = stage.body
	local caught = not kill.display and kill.id and kill.id == took
	if not DB().model or not (caught or kill.creature or kill.display) then return end
	now.reach, now.display = high, kill.display
	body:ClearAllPoints()
	if now.look == "card" then
		body:SetSize(SIDE, high)
	else -- (twice as big as the boss, so that wings and flames have room)
		body:SetSize(TALL * 2 * DB().modelSize, TALL * 2 * DB().modelSize)
		body:SetPoint("CENTER", stage, "TOP", 0, 0)
	end
	body:SetAlpha(0)
	body:Show()
	now.asked = caught
	if caught then return end
	took = nil
	stage.actor:ClearModel()
	if kill.creature and not kill.display then
		stage.finder:ClearModel()
		stage.finder:SetCreature(kill.creature)
	end
end

-- Bosses are of every size: the camera goes as far away as this one needs. It is there a moment after it was asked for.
local function Fit()
	local body, actor = stage.body, stage.actor
	if not now.asked then
		local display = now.display or stage.finder:GetDisplayInfo()
		if not display or display == 0 then return end
		now.asked = true
		actor:SetModelByCreatureDisplayID(display)
		return
	end
	if not actor:IsLoaded() then return end
	local x1, y1, z1, x2, y2, z2 = actor:GetActiveBoundingBox()
	if issecretvalue(x1) or issecretvalue(z2) then x1, y1, z1, x2, y2, z2 = -2, -2, 0, 2, 2, 5 end -- (kept from us: as a big creature is)
	if not (x1 and y1 and z1 and x2 and y2 and z2) or z2 - z1 <= 0 then return end
	local card, wide, high = now.look == "card", body:GetWidth(), body:GetHeight()
	local tall, broad = z2 - z1, math.max(x2 - x1, y2 - y1)
	local shape = wide / high
	local sight = card and math.max(tall, broad / shape) * 1.15 or math.max(tall * 2, broad * 1.15)
	local away = sight / 2 * math.sqrt(1 + shape * shape) / math.tan(VIEW / 2)
	actor:SetPosition(0, 0, 0)
	actor:SetYaw(0.35)
	body:SetCameraFarClip(away * 4 + broad * 4)
	body:SetCameraOrientationByYawPitchRoll(math.pi, 0, 0)
	body:SetCameraPosition((x1 + x2) / 2 + away, (y1 + y2) / 2, (z1 + z2) / 2)
	if not card then -- (its feet on the words' lower edge)
		body:ClearAllPoints()
		body:SetPoint("CENTER", stage, "TOP", 0, high * tall / sight / 2 - now.reach + 4)
	end
	now.there = now.t
end

-- For a boss that is not in our list (BossLooks.lua): the game never tells who it is, but a model may take its look from the living one. So that is done during the fight,
-- from the boss's own unit or from whoever aims at it.
local function Told(value) return not issecretvalue(value) and value end
local function IsBoss(unit)
	return Told(UnitExists(unit)) and not Told(UnitIsPlayer(unit)) and Told(UnitCanAttack("player", unit)) and (Told(UnitIsBossMob(unit)) or Told(UnitLevel(unit)) == -1)
end
local function FindBoss()
	for i = 1, 5 do
		if Told(UnitExists("boss" .. i)) then return "boss" .. i end
	end
	if IsBoss("target") then return "target" end
	for i = 1, 40 do
		if IsBoss("nameplate" .. i) then return "nameplate" .. i end
	end
	local group = IsInRaid() and "raid" or "party"
	for i = 1, GetNumGroupMembers() do
		if IsBoss(group .. i .. "target") then return group .. i .. "target" end
	end
end
local function Take(id)
	local unit = FindBoss()
	if not unit then return end
	if not stage then Create() end
	if stage:IsShown() then return end -- (the last one is still being told of)
	stage.actor:ClearModel()
	local fine = stage.actor:SetModelByUnitCreatureDisplayID(unit)
	if not issecretvalue(fine) and not fine then return end
	took = id
	stage.body:SetAlpha(0)
	stage.body:Show() -- (unseen, until it is loaded)
	return true
end
-- Looks for it once a second, for as long as the fight lasts.
local function Hunt(id)
	if not DB().on or not DB().model or not begun[id] or Q.BOSS_LOOKS[id] then return end
	if took ~= id then
		Take(id)
	elseif stage:IsShown() then
		return
	elseif stage.actor:IsLoaded() then
		stage.body:Hide()
		return
	end
	C_Timer.After(1, function() Hunt(id) end)
end

-- kill: { id, creature, name, time, best, record, tries, done, total, raid }; all but the name may be missing.
local function Show(kill)
	if not stage then Create() end
	local db, look = DB(), Look()
	now = { look = look, t = 0, stays = db.stays, rows = 0 }
	for _, part in ipairs(stage.parts) do part:Hide() end
	for _, pip in ipairs(stage.pips) do pip:Hide() end
	for _, row in ipairs(stage.rows) do row[1]:Hide() row[2]:Hide() end
	Q.Spell(letters, stage, "", 1)
	local time = db.time and kill.time and Clock(kill.time) or nil
	local total = db.progress and kill.total or nil
	local count = total and L["%d of %d bosses"]:format(kill.done, total) or nil
	local whole = total and kill.done == total and (kill.raid and L["Raid completed"] or L["Dungeon completed"]) or ""
	local function Joined(...)
		local parts = {}
		for i = 1, select("#", ...) do
			local own = select(i, ...)
			if own then parts[#parts + 1] = own end
		end
		return table.concat(parts, "    ")
	end
	local fight = time and L["Fight %s"]:format(time) or nil
	local scale = math.min(1, 34 / math.max(1, strlenutf8(kill.name))) -- (very long names still fit)
	if look ~= "haze" then
		Q.Words(stage.name, kill.name, look == "cut" and "soft" or "ink", "zone", look == "card" and math.min(0.6, scale) or scale)
	end
	if look ~= "card" then Q.Words(stage.done, whole, "rep", "zoneNote") end
	if look == "haze" then
		now.wide = Q.Spell(letters, stage, kill.name, scale)
		Q.Words(stage.head, L["Defeated"], "cast", "zoneNote")
		Q.Words(stage.note, Joined(fight, count), "soft", "zoneNote")
		Middle(stage.head, -12) Middle(stage.note, -80) Middle(stage.done, stage.note:IsShown() and -103 or -80)
		stage.veil:Show()
		UI.Paint(stage.veil, "night", 0.55)
		stage.veil:ClearAllPoints()
		stage.veil:SetPoint("CENTER", stage, "TOP", 0, -48)
		stage.veil:SetSize(now.wide + 340, 190)
		Body(kill, 118)
	elseif look == "lines" then
		Q.Words(stage.note, Joined(Tint("cast", L["Defeated"]), fight, count), "soft", "zoneNote")
		Middle(stage.name, -36) Middle(stage.note, -86) Middle(stage.done, -109)
		Line(stage.over, "cast", -4) Line(stage.under, "cast", -68)
		now.line = math.max(260, stage.name:GetStringWidth() + 60)
		Body(kill, 68)
	elseif look == "cut" then
		Q.Words(stage.note, Joined(time and L["Defeated in %s"]:format(time) or L["Defeated"], count), "soft", "zoneNote")
		Middle(stage.name, -36) Middle(stage.note, -76) Middle(stage.done, -99)
		now.line = stage.name:GetStringWidth() + 32
		Line(stage.strike, "bad", -37)
		stage.strike:ClearAllPoints()
		stage.strike:SetPoint("LEFT", stage, "TOP", -now.line / 2, -37)
		Body(kill, 90)
	elseif look == "band" then
		Q.Words(stage.note, Joined(Tint("cast", L["Defeated"]), fight, count), "soft", "zoneNote")
		Middle(stage.name, -32) Middle(stage.note, -65)
		local y = -80
		if total then
			Pips(kill.done, total, -86)
			y = -96
		end
		if whole ~= "" then
			Middle(stage.done, y - 11)
			y = y - 24
		end
		now.high = -y + 8
		Body(kill, now.high - 4)
		stage.band:Show()
		UI.Paint(stage.band, "panel", 0.85)
		stage.band:ClearAllPoints()
		stage.band:SetPoint("CENTER", stage, "TOP", 0, -now.high / 2 + 4)
		stage.band:SetWidth(UIParent:GetWidth() / holder:GetScale() * 3) -- (over both sides, wherever it was moved)
	else
		Q.Words(stage.head, whole ~= "" and whole or L["Defeated"], whole ~= "" and "rep" or "cast", "zoneNote", 0.9)
		local list = {}
		if time then
			list[#list + 1] = { L["Fight"], time }
			if kill.best then list[#list + 1] = { L["Best"], Clock(kill.best) .. (kill.record and " " .. L["new"] or ""), kill.record and "rep" } end
		end
		if kill.tries then list[#list + 1] = { L["Tries"], tostring(kill.tries) } end
		if total then list[#list + 1] = { L["Bosses"], ("%d / %d"):format(kill.done, total) } end
		now.rows = #list
		local high = -Rows(list, -72)
		stage.back:Show()
		UI.Paint(stage.back, "menu", 0.96)
		stage.back:ClearAllPoints()
		Body(kill, math.max(120, high - 8))
		local side = stage.body:IsShown()
		now.left = -(CARD + (side and SIDE or 0)) / 2
		stage.back:SetSize(CARD + (side and SIDE or 0), side and math.max(136, high + 8) or high + 8)
		stage.name:ClearAllPoints()
		stage.head:ClearAllPoints()
	end
	stage:Show()
	Q.BossStep(0)
end

function Q.BossStep(elapsed)
	now.t = now.t + elapsed
	local look, left = now.look, COMES + now.stays + GOES - now.t
	if left <= 0 then return stage:Hide() end
	local come, go = Q.Ease(now.t / COMES), Q.Ease(left / GOES)
	local both = math.min(come, go)
	stage:SetAlpha(look == "band" and 1 or both)
	if stage.body:IsShown() then
		if not now.there then Fit() end
		stage.body:SetAlpha(now.there and Q.Ease((now.t - now.there) / 0.4) * (look == "card" and 1 or 0.8) * (look == "band" and both or 1) or 0)
	end
	if look == "haze" then
		Q.Spread(letters, stage, now.wide, 4 + 14 * (1 - come), -46)
	elseif look == "lines" then
		stage.over:SetSize(math.max(1, now.line * come), 1.5)
		stage.under:SetSize(math.max(1, now.line * come), 1.5)
	elseif look == "cut" then
		stage.strike:SetSize(math.max(1, now.line * Q.Ease((now.t - 0.7) / 0.5)), 2.5) -- (first the name, then the stroke)
	elseif look == "band" then
		stage.band:SetHeight(math.max(1, now.high * both))
		local words = math.max(0, both * 2 - 1)
		for _, text in ipairs(stage.words) do text:SetAlpha(words) end
		for _, pip in ipairs(stage.pips) do pip:SetAlpha(pip == now.newest and words * Q.Ease((now.t - 1) / 0.5) or words) end
	else
		PlaceCard(22 * (1 - both))
	end
end

-- ---- the fights ----------------------------------------------------------------------------------------------------------------
local function Inside()
	local _, kind = GetInstanceInfo()
	return kind == "party" or kind == "raid", kind == "raid"
end

local function Began(id, name, difficulty)
	if issecretvalue(id) or not Inside() then return end
	if not issecretvalue(name) then Likeness(id, name) end
	begun[id], took = GetTime(), nil
	local _, tries = Records()
	local key = id .. "-" .. (difficulty or 0)
	tries[key] = (tries[key] or 0) + 1
	Hunt(id)
end

local function Won(id, name, difficulty)
	if issecretvalue(id) or issecretvalue(name) or not name or name == "" then return end
	local inside, raid = Inside()
	if not inside or last.id == id and GetTime() - last.at < 20 then return end -- (two events tell of the same)
	last.id, last.at = id, GetTime()
	fallen[name] = true
	difficulty = difficulty or select(3, GetInstanceInfo())
	local key = id .. "-" .. (difficulty or 0)
	local best, tries = Records()
	local display = Q.BOSS_LOOKS[id]
	if DB().on and DB().model and not display and took ~= id then Take(id) end
	local kill = { id = id, display = display, creature = DB().model and not display and Likeness(id, name) or nil, name = name, raid = raid, tries = tries[key] }
	if begun[id] then
		kill.time = GetTime() - begun[id]
		kill.record = not best[key] or kill.time < best[key]
		if kill.record then best[key] = kill.time end
		kill.best = best[key]
	end
	begun[id], tries[key] = nil, nil
	kill.done, kill.total = Progress(name)
	if DB().on then Show(kill) end
end

Q.On("ENCOUNTER_START", nil, Began)
Q.On("ENCOUNTER_END", nil, function(id, name, difficulty, _, success)
	if success == 1 then return Won(id, name, difficulty) end
	if not issecretvalue(id) then begun[id] = nil end
end)
Q.On("BOSS_KILL", nil, function(id, name) Won(id, name) end)
Q.On("PLAYER_ENTERING_WORLD", nil, function()
	wipe(fallen)
	wipe(begun)
	wipe(seen)
end)
Q.On("PLAYER_TARGET_CHANGED", nil, function() if Inside() then Meet("target") end end)
Q.On("NAME_PLATE_UNIT_ADDED", nil, function(unit) if Inside() then Meet(unit) end end)

-- ---- the module ------------------------------------------------------------------------------------------------------------------
local taken = false
local function GameBanner()
	local on = DB().on
	if on == taken or not BossBanner then return end
	taken = on
	if on then BossBanner:UnregisterEvent("BOSS_KILL") else BossBanner:RegisterEvent("BOSS_KILL") end
end

K:RegisterModule("Boss", {
	defaults = { on = true, look = "band", stays = 4, size = 1, model = true, modelSize = 1, time = true, progress = true },
	OnEnable = function()
		holder = CreateFrame("Frame", nil, UIParent)
		holder:SetFrameStrata("MEDIUM")
		holder:SetSize(WIDE, HIGH)
		Q.boss.holder = holder
		K:RegisterMover(holder, "boss", L["Defeated bosses"], { "TOP", "TOP", 0, -170 }, function() return DB().size end)
		GameBanner()
	end,
	OnStyle = function() K:RedrawBoss() end,
})

function K:RedrawBoss()
	if not holder then return end
	if stage then stage:Hide() end
	K:NudgePosition("boss", 0, 0)
	GameBanner()
end

function K:ShowBossExample(whole)
	if not holder or not DB().on then return end
	Show({ display = EXAMPLE, name = L["Baron of the example"], time = 222, best = 222, record = true, tries = 2, done = whole and 6 or 4, total = 6 })
end
