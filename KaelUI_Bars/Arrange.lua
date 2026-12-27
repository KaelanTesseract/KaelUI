-- /kui bars: two bars in the middle, one on each side in two rows, menu and bags in the lower right corner.
-- It writes a layout named KaelUI for the game's Edit Mode (a copy of the one in use) and reloads, so Blizzard's own
-- code places its bars: nothing of ours touches them in a fight. The old layout stays and can be picked again there.
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local NAME = "KaelUI"
local ICON, SMALL, SIDE = 36, 26, 28 -- (1/1080 of the screen's height)
local GAP, MARGIN, BESIDE = 4, 13, 27
local FULL, FULL_SMALL = 45, 30 -- (the game's button sizes)
local MENU_SCALE, BAG_SCALE = 80, 75

local function Clamp(value, low, high) return math.max(low, math.min(high, value)) end

-- The game stores a size as steps of 10 % above 50 %.
local function Percent(size, full) return Clamp(math.floor(Style.Scale(size) / full * 10 + 0.5) * 10, 50, 200) end

local function Set(system, values)
	for _, entry in ipairs(system.settings) do
		if values[entry.setting] then entry.value = values[entry.setting] end
	end
end

local function Place(system, point, relative, x, y)
	system.anchorInfo = { point = point, relativeTo = "UIParent", relativePoint = relative, offsetX = x, offsetY = y }
	system.anchorInfo2 = nil
	system.isInDefaultPosition = false
end

local function PlaceAll(layout)
	local S, M, B = Enum.EditModeActionBarSetting, Enum.EditModeMicroMenuSetting, Enum.EditModeBagsSetting
	local I = Enum.EditModeActionBarSystemIndices
	local main, side, small = Percent(ICON, FULL), Percent(SIDE, FULL), Percent(SMALL, FULL_SMALL)
	local pad = Clamp(math.floor(Style.Scale(GAP) + 0.5), 2, 10)
	local margin, beside = Style.Scale(MARGIN), Style.Scale(BESIDE)
	local inset = K.METER_PAD and Style.Scale(K.METER_PAD) or 0 -- (KaelUI_Meter's window around menu and bags)
	local button = FULL * main / 100
	local half = (12 * button + 11 * pad) / 2
	local function Look(size, rows)
		return { [S.Orientation] = Enum.ActionBarOrientation.Horizontal, [S.NumRows] = rows, [S.NumIcons] = 12,
			[S.IconSize] = (size - 50) / 10, [S.IconPadding] = pad, [S.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
			[S.HideBarArt] = 1, [S.HideBarScrolling] = 1, [S.AlwaysShowButtons] = 0 }
	end
	local above = margin + 2 * (button + pad) + pad
	local bars = {
		[I.MainBar] = { Look(main, 1), "BOTTOM", "BOTTOM", 0, margin },
		[I.Bar2] = { Look(main, 1), "BOTTOM", "BOTTOM", 0, margin + button + pad },
		[I.Bar3] = { Look(side, 2), "BOTTOMRIGHT", "BOTTOM", -half - beside, margin },
		[I.RightBar1] = { Look(side, 2), "BOTTOMLEFT", "BOTTOM", half + beside, margin },
		[I.StanceBar] = { Look(small, 1), "BOTTOMLEFT", "BOTTOM", -half, above },
		[I.PetActionBar] = { Look(small, 1), "BOTTOMRIGHT", "BOTTOM", half, above },
		[I.PossessActionBar] = { Look(small, 1), "BOTTOM", "BOTTOM", 0, above },
	}
	for _, system in ipairs(layout.systems) do
		if system.system == Enum.EditModeSystem.ActionBar then
			local bar = bars[system.systemIndex]
			if bar then
				if system.systemIndex >= I.StanceBar then bar[1][S.NumIcons] = nil end -- (they have fewer)
				Set(system, bar[1])
				Place(system, bar[2], bar[3], bar[4], bar[5])
			end
		elseif system.system == Enum.EditModeSystem.TotemActionBar then
			Place(system, "BOTTOM", "BOTTOM", 0, above)
		elseif system.system == Enum.EditModeSystem.ObjectiveTracker and K.QuestListPlace then -- (KaelUI_Map is on)
			local x, y, height = K:QuestListPlace()
			Set(system, { [Enum.EditModeObjectiveTrackerSetting.Height] = height })
			Place(system, "TOPRIGHT", "TOPRIGHT", x, y)
		elseif system.system == Enum.EditModeSystem.Bags then
			Set(system, { [B.Orientation] = Enum.BagsOrientation.Vertical, [B.Direction] = Enum.BagsDirection.Up, [B.Size] = (BAG_SCALE - 75) / 5 })
			Place(system, "BOTTOMRIGHT", "BOTTOMRIGHT", -margin - inset, margin + inset)
		elseif system.system == Enum.EditModeSystem.MicroMenu then
			Set(system, { [M.Orientation] = Enum.MicroMenuOrientation.Horizontal, [M.Size] = (MENU_SCALE - 70) / 5 })
			Place(system, "BOTTOMRIGHT", "BOTTOMRIGHT", -margin - inset - FULL * BAG_SCALE / 100 - pad, margin + inset)
		end
	end
end

-- What else belongs to the arrangement and is saved by the game for each character.
local function Finish(index)
	C_EditMode.SetActiveLayout(index)
	local shown = { GetActionBarToggles() } -- (bars 2 to 8)
	for i = 1, 7 do shown[i] = i <= 3 or shown[i] or false end
	SetActionBarToggles(unpack(shown, 1, 7))
	C_CVar.SetCVar("countdownForCooldowns", "1")
	C_CVar.SetCVar("displayFreeBagSlots", "1")
	ReloadUI()
end

-- -> true, if it could be done (then the interface is loading anew)
function K:ArrangeBars()
	if InCombatLockdown() then return K:Print(L["Not in combat."]) end
	local info = C_EditMode.GetLayouts()
	local layouts = EditModePresetLayoutManager:GetCopyOfPresetLayouts() -- (the game numbers its own ones first)
	local saved = info.layouts
	for _, layout in ipairs(saved) do layouts[#layouts + 1] = layout end
	local index, last, count = nil, #layouts - #saved, 0
	for i, layout in ipairs(layouts) do
		if layout.layoutType == Enum.EditModeLayoutType.Account then
			last, count = i, count + 1
			if layout.layoutName == NAME then index = i end
		end
	end
	local new = not index
	if new then
		if count >= Constants.EditModeConsts.EditModeMaxLayoutsPerType then
			return K:Print(L["Edit Mode has no room for another layout. Delete one there first."])
		end
		index = last + 1
		local copy = CopyTable(layouts[info.activeLayout])
		copy.layoutName, copy.layoutType, copy.layoutIndex = NAME, Enum.EditModeLayoutType.Account, nil
		table.insert(layouts, index, copy)
	end
	PlaceAll(layouts[index])
	info.layouts = layouts
	C_EditMode.SaveLayouts(info)
	if new then C_EditMode.OnLayoutAdded(index, true, false) end
	Finish(index)
	return true
end

-- The layout belongs to the account, but which one is used the game keeps for each character: no profile of ours brings it along.
-- The same goes for chat windows made into tabs (KaelUI_Chat). So another character is asked once it plays with something else.
local message, later
local function Other() -- the number of our layout, if there is one, and whether this character uses another
	local info = C_EditMode.GetLayouts()
	local before = #EditModePresetLayoutManager:GetCopyOfPresetLayouts()
	for i, layout in ipairs(info.layouts) do
		if layout.layoutName == NAME and layout.layoutType == Enum.EditModeLayoutType.Account then
			return before + i, info.activeLayout ~= before + i
		end
	end
end
local function Differs()
	local index, bars = Other()
	return index and (bars or K.ChatIsLoose and K:ChatIsLoose()) or false
end

local function Build()
	message = UI.Panel(UIParent, 460, 132, "DIALOG", "menu")
	message:SetPoint("TOP", UIParent, "TOP", 0, -440) -- (under those about addons and talents)
	message.title, message.text = UI.Text(message, "title"), UI.Text(message, "note", "muted")
	message.title:SetPoint("TOPLEFT", message, "TOPLEFT", 18, -16)
	message.title:SetText(L["This character's bars or chat are arranged differently"])
	message.text:SetPoint("TOPLEFT", message, "TOPLEFT", 18, -46)
	message.text:SetText(L["Take over the arrangement of your other characters?"])
	message.no = UI.Button(message, L["Not here"], function()
		K:GetShared("BarsOwn")[UnitGUID("player")] = true
		message:Hide()
	end)
	message.no:SetWidth(130)
	message.no:SetPoint("BOTTOMLEFT", message, "BOTTOMLEFT", 18, 16)
	message.take = UI.Button(message, L["Take over + reload"], function()
		if InCombatLockdown() then return K:Print(L["Not in combat."]) end
		if not Differs() then return message:Hide() end
		local index, bars = Other()
		if K.DockChat then K:DockChat() end
		if not bars then return ReloadUI() end
		C_CVar.SetCVar("cooldownViewerEnabled", "0")
		Finish(index)
	end, true)
	message.take:SetWidth(284)
	message.take:SetPoint("BOTTOMRIGHT", message, "BOTTOMRIGHT", -18, 16)
	K.barsMessage = message
end

function K:CheckBars()
	if later then return end
	later = true
	C_Timer.After(3, function() -- (the game's layouts come a moment after the login)
		later = false
		K:AfterCombat(function()
			if KaelUIDB.welcome or K:GetShared("BarsOwn")[UnitGUID("player")] or not Differs() then
				if message then message:Hide() end
				return
			end
			if not message then Build() end
			message:Show()
		end)
	end)
end

-- The game's cooldown manager shows important spells a second time, under our displays. Off once for each character; whoever
-- switches it on again (our menu or the game's options) keeps it.
function K:HideCooldownManagerOnce()
	local done, guid = K:GetDB("Bars").managerOff, UnitGUID("player")
	if done[guid] then return end
	done[guid] = true
	C_CVar.SetCVar("cooldownViewerEnabled", "0")
end

K:RegisterCommand("bars", "Arrange the action bars", function() K:ArrangeBars() end)
