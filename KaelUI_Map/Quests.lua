-- The quest list: the game's own (its clicks, quest items, menus and dungeon goals), with our writing over its lines: the
-- count on the right, a fine line for the progress under it, the quest's level beside its name. The game's texts stay
-- underneath, hidden, and keep the lines' places.
local _, M = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local FULL = 240 -- (the width of the game's quest texts)
local HEAD = 47 -- (above its first quest: its heading, 32, and 15 free)
local GAP = 6
local FACTOR = FULL / M.WIDTH -- our units in the list's
local NEAR = 60 -- (this close to the map the list belongs under it; further away someone moved it)
local BOTTOM = 150 -- (kept free above the bags; more with KaelUI_Meter's window)

local titles, lines, heads, signs = {}, {}, {}, {}
local haze, arrow = {}, nil

-- "5/8 Den Watcher slain" and "Den Watcher slain: 5/8" -> name, have, need
function M.Count(text)
	local have, need, name = text:match("^(%d+)%s*/%s*(%d+)%s+(.+)$")
	if not have then name, have, need = text:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)$") end
	if have and tonumber(need) > 0 then return name, tonumber(have), tonumber(need) end
	return text
end

-- "[56] Threat of the Winterfall", maybe in a colour of its own -> name, level, colour
function M.Title(text)
	local color = text:match("|c%x%x(%x%x%x%x%x%x)")
	local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local level, name = plain:match("^%[(%d+%+?)%]%s*(.+)$")
	return name or plain, level, color
end

local function Text(parent)
	local text = parent:CreateFontString(nil, "ARTWORK")
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	return text
end

local function DressTitle(block)
	local own = titles[block]
	local head = block.HeaderText
	if not own then
		own = { name = Text(block), level = Text(block) }
		titles[block] = own
		head:Hide()
		own.level:SetPoint("TOPRIGHT", head, "TOPRIGHT", 0, 0)
		own.name:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
		own.name:SetPoint("RIGHT", own.level, "LEFT", -8, 0)
		own.name:SetWordWrap(false)
		block.HeaderButton:HookScript("OnEnter", function() own.name:SetTextColor(Style.Color("cast")) end)
		block.HeaderButton:HookScript("OnLeave", function() own.name:SetTextColor(Style.Color("ink")) end)
	end
	Style.ApplyFont(own.name, "questTitle", FACTOR)
	Style.ApplyFont(own.level, "quest", FACTOR)
	local name, level, color = M.Title(head:GetText() or "")
	own.name:SetText(name)
	own.name:SetTextColor(Style.Color(block.HeaderButton:IsMouseOver() and "cast" or "ink"))
	own.level:SetText(level or "")
	if color then
		own.level:SetTextColor(tonumber(color:sub(1, 2), 16) / 255, tonumber(color:sub(3, 4), 16) / 255, tonumber(color:sub(5, 6), 16) / 255)
	else
		own.level:SetTextColor(Style.Color("muted"))
	end
end

-- The sign beside a quest: a ring, with a dot in it while the way there is shown, a tick once it can be handed in. Quests that
-- come again are blue. The game's button stays (its click, its tooltip); its pictures go.
local function DressSign(block)
	local button = block.poiButton
	if not button then return end
	local sign = signs[button]
	if not sign then
		sign = button:CreateTexture(nil, "ARTWORK")
		sign:SetSize(18, 18)
		sign:SetPoint("CENTER", button, "CENTER", 2, -3)
		signs[button] = sign
		UI.Discard(button.Glow, button.HighlightTexture, button.NormalTexture, button.PushedTexture)
		button.Display:Hide() -- (not only clear: the game fades a new quest in, and that brings clear pieces back)
		button:HookScript("OnEnter", function() UI.Paint(sign, "ink") end)
		button:HookScript("OnLeave", function() UI.Paint(sign, sign.color, sign.strength) end)
	end
	for _, key in ipairs({ "UnderlayAtlas", "UnderlayBannerAtlas", "UnderlayBannerAtlasHighlight" }) do
		if button[key] then UI.Discard(button[key]) end
	end
	local again = block.poiQuestID and C_QuestInfoSystem.GetQuestClassification(block.poiQuestID) == Enum.QuestClassification.Recurring
	local on = block.poiIsSuperTracked
	sign.color = block.poiIsComplete and "rep" or again and "mana" or on and "ink" or "muted"
	sign.strength = (on or block.poiIsComplete) and 1 or 0.85
	sign:SetTexture(MEDIA .. (block.poiIsComplete and "quest_done" or on and "quest_on" or "quest_open"))
	UI.Paint(sign, sign.color, sign.strength)
end

local function DressLine(line, key)
	local own = lines[line]
	if not own then
		own = { name = Text(line), count = Text(line), bar = Style.Bar(line, "hair") }
		lines[line] = own
		line.Text:Hide()
		UI.Discard(line.Icon, line.CheckGlow)
		own.count:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, 0)
		own.name:SetPoint("TOPLEFT", line, "TOPLEFT", 0, 0)
		own.name:SetPoint("RIGHT", own.count, "LEFT", -8, 0)
		own.bar:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -1.5)
		own.bar:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT", 0, -1.5)
		own.bar:SetMinMaxValues(0, 1)
	end
	if line.Dash then line.Dash:Hide() end -- (each time: the game shows it with every new text)
	Style.ApplyFont(own.name, "quest", FACTOR)
	Style.ApplyFont(own.count, "quest", FACTOR)
	own.name:SetWordWrap(line:GetHeight() > 1.6 * Style.Size("quest") * FACTOR) -- (only where the game made room for it)
	local name, have, need = M.Count(line.Text:GetText() or "")
	local complete = line.Text.colorStyle == OBJECTIVE_TRACKER_COLOR.Complete
	local done = need and have >= need or complete
	own.name:SetText(name)
	own.count:SetText(need and have .. "/" .. need or "")
	local color, alpha = "ink", 0.8
	if key == "QuestComplete" or key == "ClickComplete" then color, alpha = "rep", 1
	elseif key == "Failed" then color, alpha = "bad", 1
	elseif done then color, alpha = "muted", 0.7 end
	local r, g, b = Style.Color(color)
	own.name:SetTextColor(r, g, b, alpha)
	own.count:SetTextColor(r, g, b, done and alpha or 1)
	own.bar:SetShown(need ~= nil and not done)
	if need then own.bar:SetValue(math.min(have / need, 1)) end
	own.bar:SetStatusBarColor(Style.Color("ink"))
end

local function DressModule(module)
	for _, blocks in pairs(module.usedBlocks) do
		for _, block in pairs(blocks) do
			if block.HeaderText and block.HeaderButton and block.usedLines then -- (not the "quest complete" boxes)
				DressTitle(block)
				DressSign(block)
				for key, line in pairs(block.usedLines) do DressLine(line, key) end
			end
		end
	end
	-- The heading "Quests" shows only when it is folded: it is the way to open it again.
	local folded = module.isCollapsed and true or false
	module.Header:SetAlpha(folded and 1 or 0)
	module.Header.MinimizeButton:EnableMouse(folded)
	haze[module]:SetShown(not folded)
end

local function Fonts()
	Style.ApplyFont(ObjectiveTrackerLineFont, "quest", FACTOR)
	Style.ApplyFont(ObjectiveTrackerHeaderFont, "questTitle", FACTOR)
end

local function PointArrow()
	if ObjectiveTrackerFrame.isCollapsed then arrow:SetTexCoord(0, 1, 0, 1) else arrow:SetTexCoord(0, 1, 1, 0) end
end

local function Top() return M.MARGIN + M.WIDTH + M.ROW + GAP - HEAD / FACTOR end

-- (The list belongs to Edit Mode, whose own ways of placing it write into its tables: the plain ones, as for the eye.)
local function Plain(frame, method, ...) M.holder[method](frame, ...) end

-- Exactly under the map, measured by the quests: the list's frame is wider than they are.
local function Align()
	local frame, quests = ObjectiveTrackerFrame, QuestObjectiveTracker
	local _, relative = frame:GetPoint(1)
	local right, edge, high = quests:GetRight(), M.holder:GetRight(), frame:GetTop()
	if relative ~= UIParent or not (right and edge and high) then return end -- (not placed by /kui bars)
	local scale, unit = frame:GetEffectiveScale(), Style.Scale() * UIParent:GetEffectiveScale()
	local dx = (edge * M.holder:GetEffectiveScale() - right * scale) / unit
	local dy = 1080 - Top() - high * scale / unit
	if math.abs(dx) > NEAR or math.abs(dy) > NEAR or math.abs(dx) + math.abs(dy) < 0.2 then return end
	local x = (frame:GetRight() * scale / unit + dx) * unit / scale - UIParent:GetRight() * UIParent:GetEffectiveScale() / scale
	Plain(frame, "ClearAllPoints")
	Plain(frame, "SetPoint", "TOPRIGHT", UIParent, "TOPRIGHT", x, -Style.Scale(Top()) / frame:GetScale())
end

-- The list gets the map's width. (Its frame holds quest items, so never in a fight.)
local function Fit()
	local frame, scale = ObjectiveTrackerFrame, Style.Scale(M.WIDTH) / FULL
	local old = frame:GetScale()
	if math.abs(old - scale) < 0.001 then return Align() end
	local point, relative, relativePoint, x, y = frame:GetPoint(1)
	Plain(frame, "SetScale", scale)
	if point then Plain(frame, "SetPoint", point, relative, relativePoint, x * old / scale, y * old / scale) end
	Align()
end

-- For Edit Mode's layout (/kui bars): right and top edge on the screen, and the height setting's value.
function K:QuestListPlace()
	local top = Top()
	local height = math.max(400, math.min(1000, math.floor((1080 - top - (K.MeterHeight and K:MeterHeight() + 12 or BOTTOM)) * FACTOR / 10) * 10))
	return -Style.Scale(M.MARGIN), -Style.Scale(top), (height - 400) / 10
end

local modules = { "QuestObjectiveTracker", "CampaignQuestObjectiveTracker" }

function M.PaintQuests()
	Fonts()
	K:AfterCombat(Fit)
	for _, name in ipairs(modules) do
		if haze[_G[name]] then
			UI.Paint(haze[_G[name]], "menu", 0.62)
			DressModule(_G[name])
		end
	end
	for text in pairs(heads) do text:SetTextColor(Style.Color("ink")) end
	UI.Paint(arrow, "muted")
	PointArrow()
end

function M.CreateQuests()
	local frame = ObjectiveTrackerFrame
	UI.Discard(frame.Header.Background)
	frame.Header.Text:SetAlpha(0)
	local fold = frame.Header.MinimizeButton
	UI.HideButtonArt(fold)
	fold:SetFrameLevel(M.top:GetFrameLevel() + 2)
	fold:HookScript("OnEnter", function(self)
		UI.Paint(arrow, "ink")
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:SetText(frame.isCollapsed and L["Show quests"] or L["Hide quests"])
		GameTooltip:Show()
	end)
	fold:HookScript("OnLeave", function()
		UI.Paint(arrow, "muted")
		GameTooltip:Hide()
	end)
	fold:ClearAllPoints()
	fold:SetPoint("RIGHT", M.row, "RIGHT", 3, 0)
	arrow = fold:CreateTexture(nil, "ARTWORK")
	arrow:SetTexture(MEDIA .. "arrow")
	arrow:SetSize(14, 14)
	arrow:SetPoint("CENTER", fold, "CENTER", 0, 0)

	for _, module in ipairs(frame.modules) do -- (achievements, dungeon goals and the rest keep their headings)
		if module.Header then
			UI.Discard(module.Header.Background)
			heads[module.Header.Text] = true
		end
	end
	for _, name in ipairs(modules) do
		local module = _G[name]
		if module then
			local shade = module:CreateTexture(nil, "BACKGROUND")
			shade:SetTexture(MEDIA .. "haze_side")
			shade:SetPoint("TOPLEFT", module, "TOPLEFT", -40, -14)
			shade:SetPoint("BOTTOMRIGHT", module, "BOTTOMRIGHT", M.MARGIN * FACTOR, -24)
			haze[module] = shade
			hooksecurefunc(module, "Update", DressModule)
		end
	end
	hooksecurefunc(ObjectiveTrackerManager, "SetTextSize", Fonts)
	hooksecurefunc(frame, "SetCollapsed", PointArrow)
	M.PaintQuests()
end
