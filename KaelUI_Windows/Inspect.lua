-- Other players: what they wear, laid out like the character, and beside it what that gives them next to one's own.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, HEAD, FOOT = M.PAD, 66, 46
local LINE, OWN = 21, 52 -- (OWN: the column with one's own figures)
local ENCHANTED = { ChestSlot = true, BackSlot = true, WristSlot = true, HandsSlot = true, FeetSlot = true, MainHandSlot = true } -- (everybody can have these enchanted)
local window, sheet, model
local flipped = false -- (the game's own window is wanted)
local stage = {}

local function Name()
	local look = M.DB().inspect
	return M.GEAR_LOOKS[look] and look or "card"
end
local function Unit()
	local unit = InspectFrame and InspectFrame:GetInspectUnit()
	return unit and UnitExists(unit) and unit or nil
end
function M.InspectClass() -- (for the sign at the top)
	local unit = Unit()
	return unit and select(2, UnitClass(unit)) or nil
end

-- ---- what there is to say ---------------------------------------------------------------------------------------------------------------
-- The bonuses of all things worn, by the game's name for them.
local function Sum(worn)
	local all = {}
	for _, own in ipairs(worn) do
		for key, value in pairs(own.link and C_Item.GetItemStats(own.link) or {}) do
			if type(value) == "number" and not key:find("^EMPTY_SOCKET") and _G[key] then all[key] = (all[key] or 0) + value end
		end
	end
	return all
end

local function Rank(unit, rank)
	if not rank or rank <= 0 then return PVP_RANK_0_NAME end
	local side = UnitFactionGroup(unit) == "Alliance" and 1 or 0
	return PVP_RANK_NUMBER_AND_TITLE:format(rank, GetText("PVP_RANK_" .. Enum.PvPRanks.Rank_1 + rank - 1 .. "_" .. side, UnitSex(unit)))
end

-- { header, says } or { name, says, mine, color }
local function Facts(unit, worn)
	local list = {}
	local function Add(name, says, mine, color) list[#list + 1] = { name = name, says = says, mine = mine, color = color } end
	local level, _, mine = C_PaperDollInfo.GetInspectItemLevel(unit), GetAverageItemLevel()
	Add(L["Item level"], ("%.1f"):format(level or 0), ("%.1f"):format(mine or 0))
	local class, own = select(2, UnitClass(unit)), select(2, UnitClass("player"))
	Add(L["Gear score"], M.GearScore(worn, not issecretvalue(class) and class or nil) or "...", M.GearScore((M.Worn()), own) or "...")
	local bare = {}
	for _, own in ipairs(worn) do
		if own.link and ENCHANTED[own.slot] and not own.charm then bare[#bare + 1] = own.label end
	end
	list[#list + 1] = { name = L["Not enchanted"], says = #bare > 0 and #bare or L["nothing"], color = #bare > 0 and "warn" or "rep", tip = #bare > 0 and table.concat(bare, "\n") or nil }
	local theirs, ours = Sum(worn), Sum((M.Worn()))
	local keys = {}
	for key in pairs(theirs) do keys[#keys + 1] = key end
	for key in pairs(ours) do if not theirs[key] then keys[#keys + 1] = key end end
	table.sort(keys, function(a, b)
		local x, y = theirs[a] or 0, theirs[b] or 0
		if x ~= y then return x > y end
		return a < b
	end)
	if #keys > 0 then list[#list + 1] = { header = L["From the equipment"], says = L["You"] } end
	for _, key in ipairs(keys) do
		local x, y = math.floor((theirs[key] or 0) * 10 + 0.5) / 10, math.floor((ours[key] or 0) * 10 + 0.5) / 10
		if x ~= 0 or y ~= 0 then Add(_G[key], x, y, x == 0 and "muted" or nil) end
	end
	local _, members, guild = C_PaperDollInfo.GetInspectGuildInfo(unit)
	if guild and guild ~= "" then
		list[#list + 1] = { header = L["Guild"] }
		Add(guild, members and members > 0 and L["%d members"]:format(members) or "")
	end
	local today, _, _, _, ever, _, rank = GetInspectHonorData()
	list[#list + 1] = { header = L["Player versus player"] }
	Add(Rank(unit, rank), "")
	Add(L["Honorable kills"], BreakUpLargeNumbers(ever or 0))
	Add(L["of them today"], today or 0)
	return list
end

-- ---- pieces -----------------------------------------------------------------------------------------------------------------------------
local function Compare(slot) -- (what one wears there oneself)
	local link = GetInventoryItemLink("player", slot.own.id)
	local r, g, b = Style.Color("muted")
	if not link then return GameTooltip:AddLine(L["You wear nothing there"], r, g, b) end
	local r2, g2, b2 = C_Item.GetItemQualityColor(GetInventoryItemQuality("player", slot.own.id) or 1)
	GameTooltip:AddDoubleLine(L["You wear"], ("%s  %s"):format(link:match("%[(.-)%]") or link, C_Item.GetDetailedItemLevelInfo(link) or ""), r, g, b, r2, g2, b2)
end

local function CreateRow()
	local row = CreateFrame("Frame", nil, window.facts.sheet)
	row:SetHeight(LINE)
	row:EnableMouse(true)
	row.name = UI.Text(row, "note", "muted")
	row.name:SetWordWrap(false)
	row.says = UI.Text(row, "note")
	row.mine = UI.Text(row, "note", "muted")
	row.mine:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.name:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.name:SetPoint("RIGHT", row.says, "LEFT", -8, 0)
	row:SetScript("OnEnter", function()
		if not row.fact.tip then return end
		GameTooltip:SetOwner(row, "ANCHOR_LEFT")
		GameTooltip:SetText(row.fact.name)
		GameTooltip:AddLine(row.fact.tip, Style.Color("ink"))
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

local function PutFacts(list, width)
	local rows, y = window.rows, 0
	rows.n = 0
	for _, fact in ipairs(list) do
		local row = rows.Next()
		if fact.header then y = y + 9 end
		row.fact = fact
		row:SetWidth(width)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", window.facts.sheet, "TOPLEFT", 0, -y)
		row.name:SetText(fact.header or fact.name)
		row.name:SetTextColor(Style.Color(fact.header and "ink" or "muted"))
		row.says:ClearAllPoints()
		row.says:SetPoint("RIGHT", row, "RIGHT", fact.mine and -OWN or 0, 0)
		row.says:SetText(fact.says or "")
		row.says:SetTextColor(Style.Color(fact.header and "muted" or fact.color or "ink"))
		row.mine:SetText(fact.mine or "")
		y = y + LINE
	end
	rows.Rest()
	return y
end

-- ---- drawing ----------------------------------------------------------------------------------------------------------------------------
function M.DrawInspect()
	if not window or not window:IsShown() then return end
	local unit = Unit()
	if not unit then return end
	local name = Name()
	local look = M.GEAR_LOOKS[name]
	window.name:SetText(GetUnitName(unit, true))
	local class, file = UnitClass(unit)
	window.DrawTop()
	local color = file and not issecretvalue(file) and RAID_CLASS_COLORS[file]
	if color then window.name:SetTextColor(color.r, color.g, color.b) else window.name:SetTextColor(Style.Color("ink")) end
	local level = UnitLevel(unit)
	window.sub:SetText(L["Level %d %s"]:gsub("%%d", "%%s"):format(not issecretvalue(level) and level < 0 and "??" or level, class or ""))
	local mate = UnitIsUnit(unit, "player") -- (nobody whispers to oneself)
	window.tell:SetShown(not mate)
	window.invite:SetShown(not mate and not UnitInParty(unit) and not UnitInRaid(unit))
	local body = look.body or 1080 / M.DB().scale - HEAD - FOOT
	window.Lay(look.width, HEAD + body + FOOT)

	local worn = M.Worn(unit)
	stage.slots.n = 0
	model:SetShown(look.doll and model.there or false)
	local y = M.PutGear(stage, look, worn)
	stage.slots.Rest()
	local facts = Facts(unit, worn)
	if look.figures then
		window.gear.Place(PAD, HEAD, look.gear, body, y)
		window.facts.Place(look.width - PAD - look.figures, HEAD, look.figures, body, PutFacts(facts, look.figures))
	else
		local room = math.min(y, body - 200)
		window.gear.Place(PAD, HEAD, look.gear, room, y)
		window.facts.Place(PAD, HEAD + room + 12, look.gear, body - room - 12, PutFacts(facts, look.gear))
	end
end

-- ---- open and closed --------------------------------------------------------------------------------------------------------------------
local function Close()
	if InspectFrame and InspectFrame:IsShown() then
		if InCombatLockdown() then window.closed = true else return HideUIPanel(InspectFrame) end
	end
	M.FollowInspect()
end

function M.FollowInspect()
	if not InspectFrame then return end
	local open = InspectFrame:IsShown() and Unit() ~= nil
	if not open then flipped, window.closed = false, false end
	local ours = M.DB().inspect ~= "game" and not flipped
	UI.Unseen(InspectFrame, ours)
	if not (ours and open and not window.closed) then return window:Hide() end
	window:Show()
	model.Dress(Unit())
	M.DrawInspect()
end

local function Create()
	window = M.Window("inspect", Name, function() M.DrawInspect() end, Close)
	M.inspect = window
	window.sub = UI.Text(window, "note", "muted")
	UI.OnStyle(function() -- (beside the seal and below its plate)
		window.sub:SetPoint("TOPLEFT", window, "TOPLEFT", UI.Framed() and PAD + 34 or PAD, UI.Framed() and -44 or -37)
	end)
	window.gear = M.Pane(window, function() end)
	window.facts = M.Pane(window, function() end)
	sheet = window.gear.sheet
	model = M.GearModel(sheet)
	local dress = model.Dress
	function model.Dress(unit) model.there = dress(unit) ~= false end -- (too far away: no figure)
	stage.sheet, stage.model = sheet, model
	stage.slots = M.Pool(function()
		local slot = M.GearSlot(sheet, Unit, Compare)
		slot:SetScript("OnClick", function() if slot.own.link and IsModifiedClick() then HandleModifiedItemClick(slot.own.link) end end)
		return slot
	end)
	window.rows, window.slots, window.model = M.Pool(CreateRow), stage.slots, model
	local function Who() return GetUnitName(Unit(), true) end
	window.game = UI.SmallButton(window, L["The game's window"], function()
		flipped = true
		M.FollowInspect()
	end)
	window.game:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 12)
	window.tell = UI.SmallButton(window, L["Whisper"], function() if Unit() then ChatFrameUtil.SendTell(Who()) end end)
	window.tell:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.invite = UI.SmallButton(window, L["Invite"], function() if Unit() then C_PartyInfo.InviteUnit(Who()) end end)
	window.invite:SetPoint("RIGHT", window.tell, "LEFT", -6, 0)
	window:HookScript("OnHide", function() GameTooltip:Hide() end)
end

function M.StartInspect()
	Create()
	local known, waiting = false, false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not InspectFrame then return end
		known = true
		InspectFrame:HookScript("OnShow", function() K.Safe(M.FollowInspect) end)
		InspectFrame:HookScript("OnHide", function() K.Safe(M.FollowInspect) end)
		if InspectFrame:IsShown() then K.Safe(M.FollowInspect) end
	end
	Know()
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "INSPECT_READY", "INSPECT_HONOR_UPDATE", "UNIT_INVENTORY_CHANGED", "UNIT_MODEL_CHANGED", "UNIT_LEVEL", "GET_ITEM_INFO_RECEIVED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event, who)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" then
			if not window.closed then return end
			window.closed = false
			return K.Safe(Close)
		end
		if not window:IsShown() then return end
		if event == "UNIT_MODEL_CHANGED" and who == Unit() then K.Safe(model.Dress, who) end
		if waiting then return end
		waiting = true
		C_Timer.After(0.1, function() -- (several come at once)
			waiting = false
			K.Safe(M.DrawInspect)
		end)
	end)
end
