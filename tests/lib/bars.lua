-- The game's action bars, menu, bags and Edit Mode, as far as KaelUI_Bars touches them.
return function(G)
	local W = G.W
	local function Art(parent)
		local texture = parent:CreateTexture()
		texture.texture = "blizzard"
		return texture
	end
	local function Button(name, parent, small)
		local button = W.CreateFrame("CheckButton", name, parent)
		button.protected = true
		for _, key in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "CheckedTexture", "SlotArt", "SlotBackground", "NewActionTexture",
			"SpellHighlightTexture", "Border", "Flash", "icon" }) do button[key] = Art(button) end
		button.IconMask = button:CreateMaskTexture()
		button.Name, button.HotKey, button.Count = button:CreateFontString(), button:CreateFontString(), button:CreateFontString()
		for _, key in ipairs({ "cooldown", "lossOfControlCooldown", "chargeCooldown" }) do
			local swipe = W.CreateFrame("Frame", nil, button)
			function swipe:SetSwipeTexture(t) self.swipe = t end
			function swipe:SetCountdownFont(name) self.countdown = name end
			button[key] = swipe
		end
		return button
	end
	for name, count in pairs({ MainActionBar = 12, MultiBarBottomLeft = 12, MultiBarBottomRight = 12, MultiBarRight = 12, StanceBar = 10, PetActionBar = 10 }) do
		local bar = W.CreateFrame("Frame", name, UIParent)
		bar.actionButtons = {}
		for i = 1, count do bar.actionButtons[i] = Button(name .. "Button" .. i, bar) end
		function bar:IsMouseOver() return G.mouse == name end
	end
	MainActionBar.EndCaps = W.CreateFrame("Frame", nil, MainActionBar)
	for _, key in ipairs({ "LeftEndCap", "RightEndCap" }) do
		MainActionBar.EndCaps[key] = W.CreateFrame("Frame", nil, MainActionBar.EndCaps)
		MainActionBar.EndCaps[key].Texture = Art(MainActionBar.EndCaps[key])
	end
	local function Plain(name, parent)
		local button = W.CreateFrame("Button", name, parent)
		button.art = { Art(button), Art(button), Art(button), Art(button) }
		for i, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
			button[get] = function() return button.art[i].parent == button and button.art[i] or nil end
		end
		return button
	end
	W.CreateFrame("Frame", "MultiCastActionBarFrame", UIParent)
	function MultiCastActionBarFrame:IsMouseOver() return false end
	for i = 1, 4 do
		local place = Plain("MultiCastSlotButton" .. i, MultiCastActionBarFrame)
		place.background, place.overlayTex = Art(place), Art(place)
		local slot = ({ 2, 1, 3, 4 })[i]
		function place:GetID() return slot end
	end
	for i = 1, 12 do
		local button = Button("MultiCastActionButton" .. i, MultiCastActionBarFrame)
		button.overlayTex = Art(button)
	end
	for _, name in ipairs({ "MultiCastSummonSpellButton", "MultiCastRecallSpellButton" }) do
		_G[name .. "Highlight"] = Art(Button(name, MultiCastActionBarFrame))
	end
	W.CreateFrame("Frame", "MultiCastFlyoutFrame", MultiCastActionBarFrame):Hide()
	MultiCastFlyoutFrame.top, MultiCastFlyoutFrame.middle = Art(MultiCastFlyoutFrame), Art(MultiCastFlyoutFrame)
	Plain("MultiCastFlyoutFrameCloseButton", MultiCastFlyoutFrame)
	Plain("MultiCastFlyoutFrameOpenButton", MultiCastActionBarFrame)
	MultiCastSummonSpellButton.flyoutButton = Plain(nil, MultiCastSummonSpellButton)
	function MultiCastFlyoutFrame_ToggleFlyout(first)
		MultiCastFlyoutFrame:Show()
		MultiCastFlyoutFrame.buttons = MultiCastFlyoutFrame.buttons or {}
		for i = 1, 2 do
			local button = MultiCastFlyoutFrame.buttons[i] or Plain("MultiCastFlyoutButton" .. i, MultiCastFlyoutFrame)
			MultiCastFlyoutFrame.buttons[i] = button
			button.icon, button.spellId = button.icon or Art(button), i == 1 and (first or 0) or 8071
		end
	end
	function hooksecurefunc(name, after)
		local before = _G[name]
		_G[name] = function(...) before(...); after(...) end
	end
	W.CreateFrame("Frame", "MicroMenuContainer", UIParent)
	W.CreateFrame("Frame", "MicroMenu", MicroMenuContainer)
	MicroMenu.BorderArt = Art(MicroMenu)
	for _, name in ipairs({ "Character", "Spellbook", "QuestLog", "MainMenu" }) do Plain(name .. "MicroButton", MicroMenu) end
	W.CreateFrame("Frame", "BagsBar", UIParent)
	BagsBar.BorderArt = Art(BagsBar)
	function BagsBar:IsMouseOver() return G.mouse == "BagsBar" or G.mouse == "MainMenuBarBackpackButton" end
	function MicroMenuContainer:IsMouseOver() return G.mouse == "MicroMenuContainer" end
	local children = {}
	for _, name in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "KeyRingButton" }) do
		local bag = Plain(name, BagsBar)
		bag.icon, bag.SquareMask, bag.Count = Art(bag), bag:CreateMaskTexture(), bag:CreateFontString()
		children[#children + 1] = bag
		function bag:IsMouseOver() return G.mouse == name end
	end
	G.line = W.CreateFrame("Frame", nil, BagsBar)
	children[#children + 1] = G.line
	function BagsBar:GetChildren() return unpack(children) end
	function CreateFont(name)
		local font = G.UIParentText or UIParent:CreateFontString()
		_G[name] = font
		return font
	end

	Enum.EditModeObjectiveTrackerSetting = { Height = 0, Opacity = 1, TextSize = 2 }
	Enum.EditModeSystem = { ActionBar = 0, ObjectiveTracker = 12, MicroMenu = 13, Bags = 14, TotemActionBar = 25 }
	Enum.EditModeActionBarSetting = { Orientation = 0, NumRows = 1, NumIcons = 2, IconSize = 3, IconPadding = 4, VisibleSetting = 5, HideBarArt = 6, HideBarScrolling = 8, AlwaysShowButtons = 9 }
	Enum.EditModeActionBarSystemIndices = { MainBar = 1, Bar2 = 2, Bar3 = 3, RightBar1 = 4, RightBar2 = 5, StanceBar = 11, PetActionBar = 12, PossessActionBar = 13 }
	Enum.EditModeMicroMenuSetting = { Orientation = 0, Order = 1, Size = 2 }
	Enum.EditModeBagsSetting = { Orientation = 0, Direction = 1, Size = 2, BagSlotPadding = 3 }
	Enum.EditModeLayoutType = { Preset = 0, Account = 1, Character = 2 }
	Enum.ActionBarOrientation, Enum.ActionBarVisibleSetting = { Horizontal = 0, Vertical = 1 }, { Always = 0 }
	Enum.BagsOrientation, Enum.BagsDirection, Enum.MicroMenuOrientation = { Horizontal = 0, Vertical = 1 }, { Left = 0, Up = 0 }, { Horizontal = 0, Vertical = 1 }
	Constants = Constants or {}
	Constants.EditModeConsts = { EditModeMaxLayoutsPerType = 5 }
	function CopyTable(t)
		local copy = {}
		for k, v in pairs(t) do copy[k] = type(v) == "table" and CopyTable(v) or v end
		return copy
	end
	function G.layout(name, kind)
		local systems = {}
		local function Add(system, index, settings)
			local list = {}
			for setting, value in pairs(settings) do list[#list + 1] = { setting = setting, value = value } end
			systems[#systems + 1] = { system = system, systemIndex = index, settings = list, isInDefaultPosition = true,
				anchorInfo = { point = "TOP", relativeTo = "MicroMenuContainer", relativePoint = "TOP", offsetX = 1, offsetY = 1 } }
		end
		for _, index in ipairs({ 1, 2, 3, 4, 5, 11, 12, 13 }) do Add(0, index, { [0] = 0, [1] = 1, [2] = 7, [3] = 5, [4] = 2, [6] = 0, [8] = 0, [9] = 1 }) end
		Add(13, nil, { [0] = 0, [1] = 0, [2] = 6 })
		Add(14, nil, { [0] = 0, [1] = 0, [2] = 5 })
		Add(1, nil, { [0] = 3 })
		Add(25, nil, {})
		Add(12, nil, { [0] = 40, [2] = 12 })
		return { layoutName = name, layoutType = kind, systems = systems }
	end
	EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return { G.layout("Modern", 0), G.layout("Classic", 0) } end }
	G.layouts, G.calls, G.cvars, G.reloads = { layouts = { G.layout("Test", 1), G.layout("Mine", 2) }, activeLayout = 3 }, {}, { cooldownViewerEnabled = "1" }, 0
	C_EditMode = {
		GetLayouts = function() return CopyTable(G.layouts) end,
		SaveLayouts = function(info) G.saved = info; G.calls[#G.calls + 1] = "save" end,
		OnLayoutAdded = function(index) G.calls[#G.calls + 1] = "added " .. index end,
		SetActiveLayout = function(index) G.calls[#G.calls + 1] = "active " .. index end,
	}
	function GetActionBarToggles() return true, false, false, false, true, false, false end
	function SetActionBarToggles(...) G.toggles = { ... } end
	C_CVar = { SetCVar = function(name, value) G.cvars[name] = value end, GetCVarBool = function(name) return G.cvars[name] == "1" end }
	function ReloadUI() G.reloads = G.reloads + 1 end
end
