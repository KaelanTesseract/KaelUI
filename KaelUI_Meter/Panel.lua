-- The window in the lower right corner: the game's menu and bags are its lowest line, damage and threat stand above. It hangs
-- on the bags, so it goes where they go. Three looks: "tabs" (one list, chosen by a click), "side" (damage beside threat) and
-- "full" (full bars, of the threat only the own).
local _, M = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local PAD, HEAD, SPLIT, OWN = 10, 26, 26, 38
local WIDTH = { tabs = 300, side = 392, full = 300 }
local STRIP = 34 -- (the menu's line)
local KINDS = { { "damage", "Damage" }, { "healing", "Healing" }, { "threat", "Threat" } }

K.METER_PAD = PAD -- (/kui bars moves the menu in by this)

local panel

-- What the window takes with every row filled: the quest list ends above it.
function K:MeterHeight()
	local db = self:GetDB("Meter")
	return 13 + 2 * PAD + STRIP + 8 + HEAD + db.rows * 25 + (db.view == "full" and OWN or 0)
end

local function Label(parent, onClick)
	local label = CreateFrame("Button", nil, parent)
	label:SetHeight(HEAD)
	label.text = Style.Font(label:CreateFontString(nil, "OVERLAY"), "meter")
	label.text:SetPoint("LEFT", label, "LEFT", 0, 2)
	label:SetScript("OnClick", onClick)
	function label.Set(text, on)
		label.text:SetText(text)
		label:SetWidth(label.text:GetStringWidth() + 2)
		label.on = on
		label.text:SetTextColor(Style.Color((on or label.hover) and "ink" or "muted"))
	end
	label:SetScript("OnEnter", function()
		label.hover = true
		label.text:SetTextColor(Style.Color("ink"))
		if label.Explain then label.Explain() end
	end)
	label:SetScript("OnLeave", function()
		label.hover = false
		label.text:SetTextColor(Style.Color(label.on and "ink" or "muted"))
		GameTooltip:Hide()
	end)
	return label
end

local function Time(button, mouse)
	local db = K:GetDB("Meter")
	if mouse == "RightButton" then M.StartOver() else db.overall = not db.overall end
	M.Draw()
	button.Explain()
end

-- Menu and bags in our units: how far they reach to the left, and how high.
local function MenuSize()
	local bag, menu = MainMenuBarBackpackButton, MicroMenuContainer
	local right, left, unit = bag:GetRight(), menu:GetLeft(), panel:GetEffectiveScale()
	if not (right and left) then return 0 end
	local width = (right * bag:GetEffectiveScale() - left * menu:GetEffectiveScale()) / unit
	return width > 0 and width < 500 and width or 0 -- (moved elsewhere: not our line)
end

local function Shown()
	local show = K:GetDB("Meter").show
	return show == "always" or show == "group" and IsInGroup() or show == "combat" and M.fighting or false
end

-- A list with its place in the window: x from the left, y from the top.
local function Put(list, x, y, width)
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
	list:SetWidth(width)
	list:Show()
end

local function Heads(kind, view)
	local x = PAD
	for i, own in ipairs(KINDS) do
		local label = panel.heads[i]
		local on = view == "tabs" or own[1] ~= "threat"
		label:SetShown(on)
		if on then
			label.Set(L[own[2]], own[1] == kind)
			label:ClearAllPoints()
			label:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -panel.top)
			x = x + label:GetWidth() + 14
		end
	end
end

function M.Draw()
	local db = K:GetDB("Meter")
	local view, shown = WIDTH[db.view] and db.view or "side", Shown()
	local kind = view ~= "tabs" and db.kind == "threat" and "damage" or db.kind
	local width = math.max(WIDTH[view], MenuSize() + 2 * PAD)
	local inner, height = width - 2 * PAD, 0
	panel.meter:SetShown(shown)
	panel.line:SetShown(shown)
	panel.haze:SetShown(db.ground == "haze")
	panel.card:SetShown(db.ground == "card")
	panel.top = view == "full" and PAD + OWN - 6 or PAD - 4
	if shown then
		local full, y = view == "full", panel.top + HEAD
		local left = view == "side" and math.floor((inner - SPLIT) * 0.57) or inner
		local threat, own
		if kind == "threat" or view ~= "tabs" then threat, own = M.Threat() end
		Heads(kind, view)
		panel.time:SetShown(kind ~= "threat")
		panel.time.Set(db.overall and L["All fights"] or M.Duration() or "0:00")
		panel.time:ClearAllPoints()
		panel.time:SetPoint("TOPRIGHT", panel, "TOPLEFT", PAD + left, -panel.top)
		panel.fight:SetShown(kind ~= "threat")
		if kind ~= "threat" then
			Put(panel.fight, PAD, y, left)
			height = panel.fight.Draw(M.Fight(kind), db.rows, full)
		end
		local list = view ~= "full" and threat
		panel.threat:SetShown(list and true or false)
		if list then
			local x = view == "side" and PAD + left + SPLIT or PAD
			Put(panel.threat, x, y, width - PAD - x)
			height = math.max(height, panel.threat.Draw(list, db.rows, false))
		end
		panel.beside:SetShown(view == "side")
		panel.beside:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + left + SPLIT, -panel.top)
		panel.own:SetShown(full)
		if full then
			local bar, color = panel.own.bar, own and own.color or "highlight"
			bar:SetStatusBarColor(Style.Color(color))
			if own then
				bar:SetValue(own.value)
				panel.own.value:SetFormattedText("%.0f %%", own.value)
			else
				bar:SetValue(0)
				panel.own.value:SetText("-")
			end
			panel.own.value:SetTextColor(Style.Color(own and own.color or own and "ink" or "muted"))
		end
		height = height + y + 8
	end
	panel:SetSize(width, height + STRIP + 2 * PAD - (shown and PAD or 0))
end

function M.Paint()
	M.style = (M.style or 0) + 1 -- (the rows dress again)
	panel:SetScale(Style.Scale())
	UI.Paint(panel.haze, "menu", 0.85)
	UI.Paint(panel.card, "menu", 0.88)
	UI.Paint(panel.line, "ink", 0.12)
	panel.line:SetHeight(Style.Pixel(panel, 1))
	panel.own.bar:SetHeight(4)
	M.Draw()
end

local function OwnThreat()
	local own = CreateFrame("Frame", nil, panel.meter)
	own:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -PAD)
	own:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -PAD)
	own:SetHeight(OWN - 12)
	local title = UI.Text(own, "meter")
	title:SetPoint("TOPLEFT", own, "TOPLEFT", 0, 0)
	title:SetText(L["Your threat"])
	own.value = Style.Font(own:CreateFontString(nil, "OVERLAY"), "meter")
	own.value:SetPoint("TOPRIGHT", own, "TOPRIGHT", 0, 0)
	own.bar = Style.Bar(own, "thin")
	own.bar:SetPoint("BOTTOMLEFT", own, "BOTTOMLEFT", 0, 0)
	own.bar:SetPoint("BOTTOMRIGHT", own, "BOTTOMRIGHT", 0, 0)
	own.bar:SetMinMaxValues(0, 100)
	return own
end

function M.Create()
	panel = CreateFrame("Frame", "KaelUI_MeterPanel", UIParent) -- (named: KaelUI_Bars fades it with the menu)
	M.panel = panel
	panel:SetFrameStrata("BACKGROUND") -- (under the menu)
	panel:SetPoint("BOTTOMRIGHT", MainMenuBarBackpackButton, "BOTTOMRIGHT", PAD, -PAD)
	panel.haze = panel:CreateTexture(nil, "BACKGROUND")
	panel.haze:SetTexture(MEDIA .. "haze_side")
	panel.haze:SetPoint("TOPLEFT", panel, "TOPLEFT", -40, 0)
	panel.haze:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
	panel.card = UI.Shape(panel, "BACKGROUND", "card")
	panel.card:SetAllPoints(panel)
	panel.line = panel:CreateTexture(nil, "ARTWORK")
	panel.line:SetTexture("Interface\\Buttons\\WHITE8X8")
	panel.line:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", PAD, STRIP + PAD + 3)
	panel.line:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -PAD, STRIP + PAD + 3)
	panel.meter = CreateFrame("Frame", nil, panel)
	panel.meter:SetAllPoints(panel)
	panel.heads = {}
	for i, own in ipairs(KINDS) do
		panel.heads[i] = Label(panel.meter, function()
			K:GetDB("Meter").kind = own[1]
			M.Draw()
		end)
	end
	panel.beside = UI.Text(panel.meter, "meter")
	panel.beside:SetHeight(HEAD - 4)
	panel.beside:SetText(L["Threat"])
	panel.time = Label(panel.meter, Time)
	panel.time:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	panel.time.Explain = function()
		GameTooltip:SetOwner(panel.time, "ANCHOR_LEFT")
		GameTooltip:SetText(K:GetDB("Meter").overall and L["All fights"] or L["This fight"])
		GameTooltip:AddLine(L["Click: this fight or all of them"], 1, 1, 1)
		GameTooltip:AddLine(L["Right click: start over"], 1, 1, 1)
		GameTooltip:Show()
	end
	panel.fight = M.List(panel.meter, L["No fight yet"])
	panel.threat = M.List(panel.meter, L["Nobody has threat"])
	panel.own = OwnThreat()
	M.Paint()
end
