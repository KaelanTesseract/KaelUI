-- Window pieces the core and several modules need: a panel, a button and a text field. The options window has its own on top (KaelUI_Options).
local K = KaelUI
local L = K.L
local Style = K.Style
local UI = {}
K.UI = UI

local redraws = {} -- what takes its colours again when the profile changes

function UI.OnStyle(redraw)
	redraws[#redraws + 1] = redraw
	redraw()
end

function UI.Text(parent, size, color)
	local text = Style.Font(parent:CreateFontString(nil, "OVERLAY"), size)
	text:SetJustifyH("LEFT")
	if color then UI.OnStyle(function() text:SetTextColor(Style.Color(color)) end) end
	return text
end

-- A white shape from media/ui, to be coloured with UI.Paint. "card" and "button" keep their round corners at any size.
local SHAPES = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local CORNERS = { card = 16, button = 10, tip_flat = 5, tip_haze = 40, steel_edge = 16, steel_rim = 26, steel_head = 14, steel_button = 9, steel_lit = 9, steel_well = 6, steel_slot = 8,
	stars_edge = 22, stars_rim = 30, stars_button = 12, stars_lit = 12, stars_well = 12, stars_slot = 9, stars_line = 9,
	ink_rim = 48, ink_edge = 32, glass_rim = 40, glass_rim_tint = 40, glass_edge = 24, glass_edge_tint = 24, glass_button = 5, glass_well = 5,
	deco_rim = 22, deco_edge = 16, deco_button = 6, deco_lit = 6, deco_well = 4,
	comic_rim = 30, comic_rim_tint = 30, comic_edge = 20, comic_edge_tint = 20, comic_button = 8, comic_lit = 8, comic_well = 7,
	neon_rim = 74, neon_rim_tint = 74, neon_edge = 32, neon_edge_tint = 32, neon_button = 9, neon_lit = 18, neon_well = 9,
	pixel_rim = 24, pixel_edge = 18, pixel_head = 12, pixel_head_tint = 12, pixel_dither = 12, pixel_button = 9, pixel_lit = 9, pixel_well = 9,
	plan_rim = 30, plan_edge = 20, plan_button = 4, plan_well = 4 }
local REPEATED = { ink_rim = true, ink_edge = true, glass_rim = true, glass_rim_tint = true, glass_edge = true, glass_edge_tint = true,
	pixel_head = true, pixel_head_tint = true, pixel_dither = true } -- (their edges, not stretched)
function UI.Corner(shape) return CORNERS[shape] end

-- Their corners can be chosen: "card_soft", "card_square" and so on have the same margins.
local cornered = setmetatable({}, { __mode = "k" }) -- texture -> its shape
local function PutCorners(texture, shape)
	local design = UI.Design()
	if design then
		texture:SetTexture(SHAPES .. (shape == "button" and design.patch or UI.IsBig(texture) and design.window or design.card))
		if shape == "card" and cornered[texture] then UI.Rim(texture) end
		return
	end
	if shape == "card" and cornered[texture] then UI.Rim(texture) end
	local corners = K:GetDB("Style").corners
	texture:SetTexture(SHAPES .. shape .. ((corners == "soft" or corners == "square") and "_" .. corners or ""))
end

function UI.Shape(parent, layer, shape)
	local texture = parent:CreateTexture(nil, layer)
	if shape == "card" or shape == "button" then
		cornered[texture] = shape
		PutCorners(texture, shape)
	else
		texture:SetTexture(SHAPES .. shape)
	end
	local corner = CORNERS[shape]
	if corner then
		texture:SetTextureSliceMargins(corner, corner, corner, corner)
		texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
	end
	return texture
end

-- Another shape, with colours of its own, on a picture of ours. (corner: for one that has no margins of its own)
function UI.Reshape(texture, shape, corner)
	corner = corner or CORNERS[shape]
	texture:SetTexture(SHAPES .. shape)
	if not corner then return texture:ClearTextureSlice() end
	texture:SetTextureSliceMargins(corner, corner, corner, corner)
	texture:SetTextureSliceMode(REPEATED[shape] and Enum.UITextureSliceMode.Tiled or Enum.UITextureSliceMode.Stretched)
end
function UI.PutShape(texture) PutCorners(texture, cornered[texture]) end

-- The same shape on a picture that is only lent to us (it is not kept up when the corners change).
function UI.Lend(texture, shape)
	PutCorners(texture, shape)
	local corner = CORNERS[shape]
	texture:SetTexCoord(0, 1, 0, 1)
	texture:SetTextureSliceMargins(corner, corner, corner, corner)
	texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
end

-- Pictures of the game's that ours replace go under a hidden frame: its code may still change them there.
local attic = CreateFrame("Frame")
attic:Hide()
function UI.Discard(...)
	for i = 1, select("#", ...) do
		local texture = select(i, ...)
		if texture then texture:SetParent(attic) end
	end
end

-- A button's own pictures have to stay with it: the game asks the button for them and stops with an error when they are
-- gone. An empty mask hides them, whatever picture or transparency the game gives them later.
function UI.HideButtonArt(button)
	local mask = button:CreateMaskTexture()
	mask:SetTexture(SHAPES .. "blank", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(button)
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
		local texture = button[get](button)
		if texture then texture:AddMaskTexture(mask) end
	end
end

function UI.Paint(texture, color, alpha)
	local design = cornered[texture] and UI.Design()
	local r, g, b = Style.Color(design and design.ground and design.ground[color] or color)
	alpha = alpha or 1
	if cornered[texture] == "card" then UI.RimAlpha(texture, alpha) end
	if color == "menu" and alpha < 0.98 then alpha = alpha * K:GetDB("Style").solid end -- (what lies over other words stays whole)
	texture:SetVertexColor(r, g, b, alpha)
end

-- ---- fading out (bars, chat) ----
local OUT, IN = 0.6, 0.25 -- (seconds)

-- mode: "never", "ooc" out of combat, "combat" in it, "always".
function UI.FadesNow(mode, fighting)
	return mode == "always" or mode == "ooc" and not fighting or mode == "combat" and fighting or false
end

-- (Edit Mode and the key binding mode need everything.)
function UI.NeedsAll()
	return EditModeManagerFrame and EditModeManagerFrame:IsShown() or QuickKeybindFrame and QuickKeybindFrame:IsShown() or false
end

-- own: alpha, shown, rest = seconds left before it fades. True when alpha changed.
function UI.FadeStep(own, elapsed, low)
	if not own.shown and own.rest > 0 then
		own.rest = own.rest - elapsed
		return false
	end
	local goal = own.shown and 1 or low
	if own.alpha == goal then return false end
	if own.alpha < goal then
		own.alpha = math.min(goal, own.alpha + elapsed / IN)
	else
		own.alpha = math.max(goal, own.alpha - elapsed / OUT)
	end
	return true
end

-- A dark card with round corners. Starts hidden.
function UI.Panel(parent, width, height, strata, color)
	local panel = CreateFrame("Frame", nil, parent)
	panel:Hide()
	panel:SetSize(width, height)
	panel:SetFrameStrata(strata)
	panel:EnableMouse(true)
	local back = UI.Shape(panel, "BACKGROUND", "card")
	back:SetAllPoints(panel)
	UI.OnStyle(function()
		if parent == UIParent then panel:SetScale(Style.Scale()) end
		UI.Paint(back, color, 0.97)
	end)
	return panel
end

-- strong: the one that does what the window is for.
function UI.Button(parent, label, onClick, strong)
	local button = CreateFrame("Button", nil, parent)
	button:SetHeight(32)
	local back = UI.Shape(button, "BACKGROUND", "button")
	back:SetAllPoints(button)
	button.label = Style.Font(button:CreateFontString(nil, "OVERLAY"), "body")
	button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.label:SetText(label)
	local plate
	local function Draw()
		local on = button:IsEnabled()
		local design = UI.Design()
		local framed = design ~= nil
		if framed and not plate then
			plate = { dark = button:CreateTexture(nil, "BORDER"), lit = strong and button:CreateTexture(nil, "BORDER") or nil }
			for _, one in pairs(plate) do one:SetAllPoints(button) end
		end
		if plate then
			plate.dark:SetShown(framed and not (strong and on))
			if plate.lit then plate.lit:SetShown(framed and on) end
		end
		if framed then
			UI.Reshape(plate.dark, design.button)
			if plate.lit then
				local out = design.litOut or 0 -- (one that shines reaches further)
				UI.Reshape(plate.lit, design.lit)
				plate.lit:ClearAllPoints()
				plate.lit:SetPoint("TOPLEFT", button, "TOPLEFT", -out, out)
				plate.lit:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", out, -out)
			end
			UI.Paint(back, "ink", 0)
			local r, g, b = Style.Color("accent")
			local light = button.hover and 1 or 0.82
			if design.own then r, g, b = 1, 1, 1 elseif design.deep then r, g, b = UI.Deep(r, g, b) end -- (some have a colour of their own)
			if strong and on then plate.lit:SetVertexColor(r * light, g * light, b * light, 1) else plate.dark:SetVertexColor(light, light, light, on and 1 or 0.5) end
			button.label:SetTextColor(Style.Color(design.text or strong and on and design.litText or on and "ink" or "muted"))
		elseif strong and on then
			UI.Paint(back, "highlight", button.hover and 0.85 or 1)
			button.label:SetTextColor(Style.Color("menu"))
		else
			UI.Paint(back, "ink", button.hover and on and 0.14 or 0.07)
			button.label:SetTextColor(Style.Color(on and "ink" or "muted"))
		end
	end
	UI.OnStyle(Draw)
	button:SetScript("OnEnter", function() button.hover = true; Draw() end)
	button:SetScript("OnLeave", function() button.hover = false; Draw() end)
	button:SetScript("OnClick", onClick)
	function button.SetUsable(on)
		button:SetEnabled(on)
		Draw()
	end
	return button
end

-- ---- money, in colours ---------------------------------------------------------------------------------------------
function UI.Coins(money)
	local function Part(value, letter, color) return ("%d|cff%s%s|r"):format(value, color, letter) end
	local gold, silver, copper = math.floor(money / 10000), math.floor(money / 100) % 100, money % 100
	local parts = {}
	if gold > 0 then parts[#parts + 1] = Part(gold, L["g"], "FFD24A") end
	if silver > 0 then parts[#parts + 1] = Part(silver, L["s"], "C7CCD2") end
	if copper > 0 or money == 0 then parts[#parts + 1] = Part(copper, L["c"], "C98A55") end
	return table.concat(parts, " ")
end

-- What a vendor gives for one of the thing a tooltip is about, how many of it there are, and for all: the game itself only names the last.
function K.VendorPrice(data)
	local item = data.id or data.hyperlink
	if not item or issecretvalue(item) or issecretvalue(data.lines) then return end
	local whole
	for _, line in ipairs(data.lines or {}) do
		if not issecretvalue(line.type) and line.type == Enum.TooltipDataLineType.SellPrice and not issecretvalue(line.price) then whole = line.price end
	end
	local each = select(11, C_Item.GetItemInfo(item))
	if not each or each <= 0 then return nil, 1, whole end -- (not known yet: only the whole)
	return each, whole and math.max(1, math.floor(whole / each + 0.5)) or 1, whole
end

-- ---- text field ----------------------------------------------------------------------------------------------------
function UI.Field(parent, hint, onChange, onEnter)
	local field = CreateFrame("EditBox", nil, parent)
	field:SetAutoFocus(false)
	field:SetHeight(32)
	field:SetTextInsets(10, 10, 0, 0)
	field:SetMaxLetters(40)
	Style.Font(field, "body")
	local back = UI.Shape(field, "BACKGROUND", "button")
	back:SetAllPoints(field)
	local well
	UI.OnStyle(function()
		local design = UI.Design()
		local framed = design ~= nil
		if framed and not well then
			well = field:CreateTexture(nil, "BORDER")
			well:SetAllPoints(field)
		end
		if well then well:SetShown(framed) end
		if framed then UI.Reshape(well, design.well) end
		UI.Paint(back, "ink", framed and 0 or 0.07)
	end)
	field.hint = UI.Text(field, "body", "muted")
	field.hint:SetPoint("LEFT", field, "LEFT", 10, 0)
	field.hint:SetText(hint)
	field:SetScript("OnTextChanged", function()
		field.hint:SetShown(field:GetText() == "")
		if onChange then onChange(field:GetText()) end
	end)
	field:SetScript("OnEscapePressed", function() field:ClearFocus() end)
	field:SetScript("OnEnterPressed", function()
		field:ClearFocus()
		if onEnter then onEnter() end
	end)
	return field
end

K:RegisterModule("Widgets", { OnStyle = function()
	for texture, shape in pairs(cornered) do PutCorners(texture, shape) end
	for _, redraw in ipairs(redraws) do redraw() end
end })

-- ---- the options window: its own folder, loaded when first asked for ----------------------------------------------
local function LoadOptions()
	if InCombatLockdown() then return K:Print(K.L["Not in combat."]) end
	if not K.Options then
		C_AddOns.EnableAddOn("KaelUI_Options", UnitGUID("player")) -- (switched off, it couldn't be switched on again)
		local loaded, reason = C_AddOns.LoadAddOn("KaelUI_Options")
		if not loaded then return K:Print(K.L["The window could not be loaded:"] .. " " .. tostring(reason)) end
	end
	return true
end
function K:OpenOptions(tab)
	if LoadOptions() then K.Options.Toggle(tab) end
end
-- page: which one; update: what is new since the last time (News.lua)
function K:Help(page, update)
	if LoadOptions() then K.Options.ShowHelp(page, update) end
end
function K:Welcome()
	if LoadOptions() then K.Options.ShowWelcome() end
end

K:RegisterCommand("addons", "Switch addons on and off", function() K:OpenOptions("addons") end)
K:RegisterCommand("options", "Settings", function() K:OpenOptions("general") end)
K:RegisterCommand("welcome", "The questions of the first start", function() K:Welcome() end)
