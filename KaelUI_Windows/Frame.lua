-- What these windows have in common: three grounds (card, side, haze), a title, a cross, and a place of their own.
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

M.PAD, M.HEAD = 16, 74 -- (the title and the words under it)
local PAD = M.PAD
local HAZE = 34 -- (how far the haze reaches beyond the window)

function M.DB() return K:GetDB("Windows") end

-- Card, shade or haze behind a frame: ground.Set("card" | "side" | "haze").
function M.Ground(frame)
	local ground = { card = UI.Shape(frame, "BACKGROUND", "card"), side = frame:CreateTexture(nil, "BACKGROUND"), haze = UI.Shape(frame, "BACKGROUND", "tip_haze") }
	ground.card:SetAllPoints(frame)
	ground.side:SetColorTexture(1, 1, 1, 1)
	ground.side:SetAllPoints(frame)
	ground.haze:SetPoint("TOPLEFT", frame, "TOPLEFT", -HAZE, HAZE)
	ground.haze:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", HAZE, -HAZE)
	UI.OnStyle(function()
		UI.Paint(ground.card, "menu", 0.96)
		UI.Paint(ground.side, "menu", 0.94)
		UI.Paint(ground.haze, "menu", 0.8)
		if ground.look then ground.Set(ground.look) end
	end)
	function ground.Set(look)
		ground.look = look
		local framed = UI.Framed() -- (a frame around all three then)
		for _, name in ipairs({ "card", "side", "haze" }) do ground[name]:SetShown(name == (framed and "card" or look)) end
	end
	return ground
end

function M.Cross(parent, onClick)
	local cross = CreateFrame("Button", nil, parent)
	cross:SetSize(22, 22)
	local shape = UI.Shape(cross, "ARTWORK", "close")
	shape:SetSize(14, 14)
	shape:SetPoint("CENTER", cross, "CENTER", 0, 0)
	UI.OnStyle(function() UI.Paint(shape, "muted") end)
	cross:SetScript("OnEnter", function() UI.Paint(shape, "ink") end)
	cross:SetScript("OnLeave", function() UI.Paint(shape, "muted") end)
	cross:SetScript("OnClick", onClick)
	return cross
end

-- The colour of a thing's name: by quality, the ordinary ones like other text.
function M.NameColor(text, quality)
	if not quality or quality == 1 then return text:SetTextColor(Style.Color("ink")) end
	if quality == 0 then return text:SetTextColor(Style.Color("muted")) end
	local r, g, b = C_Item.GetItemQualityColor(quality)
	text:SetTextColor(r, g, b)
end

-- What stands on the seal of a window (UI.Dress): one of our pictures, or the sign of somebody's class.
local SIGNS = { calendar = "map_calendar", crafts = "menu_profession", groups = "menu_group", legacy = "menu_legacy", macros = "tab_general", market = "map_gold", plan = "menu_profession",
	mog = "menu_collections", mounts = "map_mount", people = "map_friends", ready = "tab_group", spells = "menu_spellbook", talk = "tab_chat", trainer = "map_book", vault = "bag_bank",
	vendor = "menu_store" }
local WHOSE = { character = function() return (select(2, UnitClass("player"))) end, inspect = function() return M.InspectClass() end }

-- key: where its place is kept (db[key .. "X"], db[key .. "Y"]). look(): "card", "side" or "haze".
function M.Window(key, look, onMoved, onClose)
	local window = CreateFrame("Frame", nil, UIParent)
	window:Hide()
	window:SetFrameStrata("HIGH")
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:EnableMouseWheel(true)
	window.ground = M.Ground(window)

	local head = CreateFrame("Frame", nil, window)
	head:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	head:SetHeight(38)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() if look() ~= "side" and not window.fixed then window:StartMoving() end end)
	head:SetScript("OnDragStop", function()
		if look() == "side" or window.fixed then return end
		window:StopMovingOrSizing()
		local db = M.DB()
		local own, whole = window:GetEffectiveScale(), UIParent:GetEffectiveScale()
		local unit = Style.Scale() * whole
		db[key .. "X"] = math.floor((window:GetLeft() * own - UIParent:GetLeft() * whole) / unit + 0.5)
		db[key .. "Y"] = math.floor((window:GetTop() * own - UIParent:GetTop() * whole) / unit + 0.5)
		onMoved()
	end)
	window.head = head
	window.name = UI.Text(head, "title")
	window.DrawTop = UI.Dress(window, window.ground.card, { sign = SIGNS[key], class = WHOSE[key], side = function() return look() == "side" end, place = function(shift)
		window.name:SetPoint("TOPLEFT", head, "TOPLEFT", PAD + shift, -11)
		window.name:SetPoint("RIGHT", head, "RIGHT", -PAD - 20, 0)
	end })
	window.name:SetWordWrap(false)
	window.cross = M.Cross(head, onClose)
	window.cross:SetPoint("TOPRIGHT", head, "TOPRIGHT", -PAD + 6, -10)

	-- Where it stands and how big it is; returns the height it has (all of the screen at the side).
	function window.Lay(width, height)
		local db, name = M.DB(), look()
		local fit = db.scale
		window:SetScale(Style.Scale(fit))
		window:ClearAllPoints()
		if name == "side" then
			local edge = db.edge == "right" and "RIGHT" or "LEFT"
			window:SetPoint("TOP" .. edge, UIParent, "TOP" .. edge, 0, 0)
			height = 1080 / fit
		else
			window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", db[key .. "X"] / fit, db[key .. "Y"] / fit)
		end
		window:SetSize(width, height)
		window.ground.Set(name)
		return height
	end
	return window
end

-- A part of the window that scrolls, with a mark of how far. onMove: when the wheel moves it.
function M.Pane(window, onMove)
	local pane = UI.Scroller(window)
	pane.sheet = CreateFrame("Frame", nil, pane)
	pane:SetScrollChild(pane.sheet)
	local mark = window:CreateTexture(nil, "ARTWORK")
	mark:SetColorTexture(1, 1, 1, 1)
	mark:Hide()
	UI.OnStyle(function() UI.Paint(mark, "ink", 0.25) end)
	local seen, all = 1, 1
	local function Mark()
		mark:SetShown(all > seen + 1)
		mark:SetSize(3, seen * seen / math.max(1, all))
		mark:ClearAllPoints()
		mark:SetPoint("TOPLEFT", pane, "TOPRIGHT", 4, -seen * pane:GetVerticalScroll() / math.max(1, all))
	end
	pane:HookScript("OnShow", Mark)
	pane:HookScript("OnHide", function() mark:Hide() end) -- (it belongs to the window, so it would stay)
	pane.mark = mark
	pane:HookScript("OnMouseWheel", function()
		onMove()
		Mark()
	end)
	function pane.Place(x, head, width, room, height)
		seen, all = room, height
		pane.sheet:SetSize(width, math.max(1, height))
		pane:ClearAllPoints()
		pane:SetPoint("TOPLEFT", window, "TOPLEFT", x, -head)
		pane:SetSize(width, room)
		if pane:GetVerticalScroll() > math.max(0, height - room) then pane:SetVerticalScroll(math.max(0, height - room)) end
		Mark()
	end
	return pane
end

-- A list to pick from, under a word. .Choose(from, { { text, value, on } }, pick)
function M.Picker(window)
	local menu = CreateFrame("Frame", nil, window)
	menu:Hide()
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	menu.chips = {}
	local back = UI.Shape(menu, "BACKGROUND", "card")
	back:SetAllPoints(menu)
	UI.OnStyle(function() UI.Paint(back, "menu", 0.98) end)
	menu:SetScript("OnShow", function() menu:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
	menu:SetScript("OnHide", function() menu:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
	menu:SetScript("OnEvent", function() if not menu:IsMouseOver() and not menu.from:IsMouseOver() then menu:Hide() end end)
	function menu.Choose(from, list, pick)
		if menu:IsShown() and menu.from == from then return menu:Hide() end
		menu.from = from
		local widest = 90
		for i, own in ipairs(list) do
			local chip = menu.chips[i] or UI.Chip(menu, "", function(chip)
				menu:Hide()
				chip.pick()
			end)
			menu.chips[i] = chip
			chip.pick = function() pick(own.value) end
			chip.Set(own.text, own.on)
			widest = math.max(widest, chip:GetWidth())
		end
		for i, chip in ipairs(menu.chips) do
			chip:SetShown(i <= #list)
			chip:SetWidth(widest)
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 25)
		end
		menu:SetSize(widest + 12, 11 + #list * 25)
		menu:ClearAllPoints()
		menu:SetPoint("TOPLEFT", from, "BOTTOMLEFT", 0, -4)
		menu:Show()
	end
	return menu
end
