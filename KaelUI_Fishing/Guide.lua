-- The fishing guide: on the left the waters with the skill they ask for, on the right what bites there and how often, above both the own skill and
-- where it goes on.
local _, F = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDE, HIGH, PAD, HEAD = 760, 560, 16, 130
local LEFT, ROW, BITE = 300, 30, 46
local FEW = 30 -- (fewer catches than this: said so)
local COLOR = { none = "bad", some = "warn", all = "rep" }
local window
local rows, bites = {}, {}
local picked, suited, dear = nil, false, false -- (dear: what brings the most first)

BINDING_NAME_KAELUI_FISH = L["Start or stop fishing"]
BINDING_NAME_KAELUI_FISHGUIDE = L["Fishing guide"]

-- Where the next rank is learned: { from which skill on, up to which most, map, x, y }
local STEPS = {
	{ most = 75, from = 50, text = function() return L["Journeyman: from any fishing trainer, from skill 50 on."] end },
	{ most = 150, from = 125, text = function() return L["Expert: a book from Old Man Heming in Booty Bay, from skill 125 on."] end, map = 1434, x = 0.274, y = 0.770, who = "Old Man Heming" },
	{ most = 225, from = 225, text = function() return L["Artisan: a quest from Nat Pagle in Dustwallow Marsh, from skill 225 and level 35 on."] end, map = 1445, x = 0.586, y = 0.600, who = "Nat Pagle" },
}
local function NextStep(skill)
	for _, step in ipairs(STEPS) do if skill.most <= step.most then return step end end
end

local function Muted(text)
	local r, g, b = Style.Color("muted")
	GameTooltip:AddLine(text, r, g, b, true)
end

-- ---- the waters -----------------------------------------------------------------------------------------------------------------
local function PaintRow(row)
	UI.Paint(row.back, "ink", row.zone.map == picked and 0.14 or row.hover and 0.08 or 0)
	row.need:SetTextColor(Style.Color(row.fits and COLOR[row.fits] or "muted"))
	row.name:SetTextColor(Style.Color(row.fits == "none" and "muted" or "ink"))
end

local function Row(i)
	local row = CreateFrame("Button", nil, window.list)
	row:SetSize(LEFT - 8, ROW)
	row:SetPoint("TOPLEFT", window.list, "TOPLEFT", 0, -(i - 1) * ROW)
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.name, row.need = UI.Text(row, "body"), UI.Text(row, "note", "muted")
	row.need:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.name:SetPoint("RIGHT", row.need, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:SetScript("OnEnter", function()
		row.hover = true
		PaintRow(row)
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(F.ZoneName(row.zone.map))
		Muted(L["From skill %d on you can fish here, from %d on nothing gets away."]:format(row.zone.least, row.zone.sure))
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		row.hover = false
		PaintRow(row)
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", function()
		picked = row.zone.map
		window.bites.To(0)
		K.Safe(F.DrawGuide)
	end)
	return row
end

local function DrawWaters(skill)
	local best, here, n = skill and F.Best(skill.all), F.Here(), 0
	local list = {}
	for _, zone in ipairs(F.order) do if not suited or not best or best[zone.map] then list[#list + 1] = zone end end
	local worth, rough = {}, {}
	if dear then
		for _, zone in ipairs(list) do
			local copper, all = F.WaterWorth(zone.map)
			worth[zone], rough[zone] = copper, all < FEW
		end
	end
	table.sort(list, function(a, b)
		if dear and rough[a] ~= rough[b] then return rough[b] end -- (what rests on few catches comes last)
		if dear and worth[a] ~= worth[b] then return worth[a] > worth[b] end
		if a.least ~= b.least then return a.least < b.least end
		return F.ZoneName(a.map) < F.ZoneName(b.map)
	end)
	for i, zone in ipairs(list) do
		local row = rows[i] or Row(i)
		rows[i], row.zone, row.fits, n = row, zone, skill and F.Fits(zone, skill.all), i
		row.name:SetText(zone.map == here and L["%s (you are here)"]:format(F.ZoneName(zone.map)) or F.ZoneName(zone.map))
		if not dear then row.need:SetText(("%d – %d"):format(zone.least, zone.sure))
		elseif worth[zone] < 1 then row.need:SetText("–")
		else row.need:SetText((rough[zone] and "~ " or "") .. UI.Coins(math.floor(worth[zone]))) end
		row:Show()
		PaintRow(row)
	end
	for i = n + 1, #rows do rows[i]:Hide() end
	window.list:SetHeight(math.max(1, n * ROW))
end

-- How long ago a price was seen.
function F.Ago(when)
	local hours = math.floor(math.max(0, time() - when) / 3600)
	if hours < 1 then return L["just now"] end
	if hours < 24 then return L[hours == 1 and "%d hour ago" or "%d hours ago"]:format(hours) end
	local days = math.floor(hours / 24)
	return L[days == 1 and "%d day ago" or "%d days ago"]:format(days)
end

-- ---- what bites -----------------------------------------------------------------------------------------------------------------
local RIGHT = WIDE - LEFT - 3 * PAD
local function Bite(i)
	local row = CreateFrame("Frame", nil, window.fish)
	row:SetSize(RIGHT, BITE)
	row:SetPoint("TOPLEFT", window.fish, "TOPLEFT", 0, -(i - 1) * BITE)
	row:EnableMouse(true)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(28, 28)
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.name, row.share, row.own = UI.Text(row, "body"), UI.Text(row, "body"), UI.Text(row, "note", "muted")
	row.share:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -5)
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 42, -5)
	row.price = UI.Text(row, "note", "muted")
	row.price:SetPoint("TOPRIGHT", row, "TOPRIGHT", -62, -6)
	row.name:SetPoint("RIGHT", row.price, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.track, row.bar = row:CreateTexture(nil, "BORDER"), row:CreateTexture(nil, "ARTWORK")
	for _, bar in ipairs({ row.track, row.bar }) do
		bar:SetColorTexture(1, 1, 1, 1)
		bar:SetHeight(4)
		bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 42, 9)
	end
	row.track:SetWidth(RIGHT - 160)
	row.own:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 4)
	row:SetScript("OnEnter", function()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(row.id)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

local function DrawBites()
	local list, all, own, theirs = {}, 0, 0, 0
	if picked then list, all, own, theirs = F.Catches(picked) end
	local oldest
	for i, one in ipairs(list) do
		local row = bites[i] or Bite(i)
		local price, when = F.WorthOf(one.id)
		if when then oldest = math.min(oldest or when, when) end
		row.price:SetText(price and (when and UI.Coins(price) or L["Vendor"] .. " " .. UI.Coins(price)) or "")
		bites[i], row.id = row, one.id
		row.icon:SetTexture(C_Item.GetItemIconByID(one.id))
		row.name:SetText(F.ItemName(one.id))
		row.share:SetText(one.share < 0.01 and "< 1 %" or ("%d %%"):format(one.share * 100 + 0.5))
		row.own:SetText(one.own > 0 and L["yours: %d"]:format(one.own) or "")
		row.bar:SetWidth(math.max(2, (RIGHT - 160) * math.min(1, one.share)))
		UI.Paint(row.track, "ink", 0.08)
		UI.Paint(row.bar, "rep", 0.9)
		row:Show()
	end
	for i = #list + 1, #bites do bites[i]:Hide() end
	window.fish:SetHeight(math.max(1, #list * BITE))
	window.place:SetText(picked and F.ZoneName(picked) or L["Choose a water on the left."])
	local words = ""
	if picked and all == 0 then
		words = L["Nobody has told what bites here yet. Fish here and this list fills by itself."]
	elseif picked then
		words = L["From %d catches, %d of them yours."]:format(all, own)
		if theirs > 0 then words = words .. " " .. L["From guild and group: %d."]:format(theirs) end
		if all < FEW then words = words .. " " .. L["So few that the shares are rough."] end
	end
	window.based:SetText(words)
	local worth = #list > 0 and F.WaterWorth(picked) or 0
	window.worth:SetText(worth >= 1 and L["%s a catch"]:format(UI.Coins(math.floor(worth))) or "")
	window.priced:SetText(#list == 0 and "" or oldest and L["Oldest auction price: %s"]:format(F.Ago(oldest))
		or L["No auction prices yet: do a full scan at the auction house once."])
end

-- ---- the head -------------------------------------------------------------------------------------------------------------------
local function DrawHead(skill)
	local step = skill and NextStep(skill)
	window.skill:SetText(skill and L["Your skill: %d of %d, with pole, lure and food %d"]:format(skill.rank, skill.most, skill.all) or L["You haven't learned fishing yet. Any fishing trainer teaches it."])
	window.done:SetWidth(math.max(1, (WIDE - 2 * PAD) * (skill and skill.most > 0 and math.min(1, skill.rank / skill.most) or 0)))
	window.step:SetText(step and step.text() or "")
	window.step:SetTextColor(Style.Color(step and skill.rank >= step.from and "warn" or "muted"))
	window.way.step = step
	window.way:SetShown(step ~= nil and step.map ~= nil and K.LeadTo ~= nil)
	window.all.Set(L["All"], not suited)
	window.suit.Set(L["Right for you"], suited)
	window.dear.Set(L["Best paid"], dear)
end

function F.DrawGuide()
	if not window or not window:IsShown() then return end
	local skill = F.Skill()
	DrawHead(skill)
	DrawWaters(skill)
	DrawBites()
end

local function Create()
	window = UI.Panel(UIParent, WIDE, HIGH, "HIGH", "menu")
	F.guide, window.rows, window.fishRows = window, rows, bites
	window:SetClampedToScreen(true)
	local grip = CreateFrame("Frame", nil, window)
	grip:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
	grip:SetPoint("TOPRIGHT", window, "TOPRIGHT", -40, 0)
	grip:SetHeight(42)
	window.title = UI.Text(grip, "title")
	window.title:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -14)
	window.title:SetText(L["Fishing guide"])
	window.close = CreateFrame("Button", nil, window)
	window.close:SetSize(22, 22)
	window.close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -12)
	local cross = UI.Shape(window.close, "ARTWORK", "close")
	cross:SetSize(14, 14)
	cross:SetPoint("CENTER", window.close, "CENTER", 0, 0)
	window.close:SetScript("OnEnter", function() UI.Paint(cross, "ink") end)
	window.close:SetScript("OnLeave", function() UI.Paint(cross, "muted") end)
	window.close:SetScript("OnClick", function() window:Hide() end)

	window.skill, window.step = UI.Text(window, "note"), UI.Text(window, "note", "muted")
	window.skill:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -46)
	window.track, window.done = window:CreateTexture(nil, "ARTWORK"), window:CreateTexture(nil, "OVERLAY")
	for _, bar in ipairs({ window.track, window.done }) do
		bar:SetColorTexture(1, 1, 1, 1)
		bar:SetHeight(3)
		bar:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -66)
	end
	window.track:SetWidth(WIDE - 2 * PAD)
	window.step:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -78)
	window.way = UI.SmallButton(window, L["Show me the way"], function()
		local step = window.way.step
		K:LeadTo("fishstep" .. step.most, step.who, step.map, step.x, step.y)
	end)
	window.way:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -72)

	window.all = UI.Chip(window, L["All"], function() suited = false; F.DrawGuide() end)
	window.suit = UI.Chip(window, L["Right for you"], function() suited = true; window.waters.To(0); F.DrawGuide() end)
	window.all:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -HEAD + 24)
	window.suit:SetPoint("LEFT", window.all, "RIGHT", 6, 0)
	window.dear = UI.Chip(window, L["Best paid"], function() dear = not dear; window.waters.To(0); F.DrawGuide() end)
	window.dear:SetPoint("LEFT", window.suit, "RIGHT", 6, 0)
	window.waters, window.bites = UI.Scroller(window), UI.Scroller(window)
	window.waters:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -HEAD - 8)
	window.waters:SetSize(LEFT, HIGH - HEAD - 8 - PAD)
	window.list = CreateFrame("Frame", nil, window.waters)
	window.list:SetSize(LEFT, 1)
	window.waters:SetScrollChild(window.list)

	window.place, window.based, window.source = UI.Text(window, "name"), UI.Text(window, "note", "muted"), UI.Text(window, "note", "muted")
	window.place:SetPoint("TOPLEFT", window, "TOPLEFT", 2 * PAD + LEFT, -HEAD + 22)
	window.worth, window.priced = UI.Text(window, "body"), UI.Text(window, "note", "muted")
	window.worth:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD - 6, -HEAD + 20)
	window.priced:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 2 * PAD + LEFT, PAD + 12)
	window.based:SetPoint("TOPLEFT", window.place, "BOTTOMLEFT", 0, -4)
	window.based:SetWidth(RIGHT)
	window.based:SetJustifyH("LEFT")
	window.bites:SetPoint("TOPLEFT", window, "TOPLEFT", 2 * PAD + LEFT, -HEAD - 44)
	window.bites:SetSize(RIGHT, HIGH - HEAD - 44 - PAD - 38)
	window.fish = CreateFrame("Frame", nil, window.bites)
	window.fish:SetSize(RIGHT, 1)
	window.bites:SetScrollChild(window.fish)
	window.source:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 2 * PAD + LEFT, PAD - 4)
	window.source:SetText(L["Catches of others: Efficient Games, CC BY 4.0"])

	UI.OnStyle(function()
		UI.Paint(cross, "muted")
		UI.Paint(window.track, "ink", 0.1)
		UI.Paint(window.done, "rep", 0.9)
	end)
	K:RegisterMover(window, "fishguide", L["Fishing guide"], { "CENTER", "CENTER", 0, 145 })
	K:MoveBy(grip, "fishguide")
	window:SetScript("OnShow", function() window:RegisterEvent("PLAYER_REGEN_DISABLED") end)
	window:SetScript("OnHide", function() window:UnregisterAllEvents() end)
	window:SetScript("OnEvent", function() window:Hide() end)
	-- Escape closes it, every other key goes on to the game. (It is never open in a fight, where this would be refused.)
	window:EnableKeyboard(true)
	window:SetPropagateKeyboardInput(true)
	window:SetScript("OnKeyDown", function(_, key)
		if InCombatLockdown() then return end
		window:SetPropagateKeyboardInput(key ~= "ESCAPE")
		if key == "ESCAPE" then window:Hide() end
	end)
end

function K:ToggleFishGuide()
	if not F.ready then return end
	if window and window:IsShown() then return window:Hide() end
	if InCombatLockdown() then return UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.3, 0.3) end
	if not window then Create() end
	local here = F.Here()
	picked = here or picked
	window:SetPropagateKeyboardInput(true)
	window:Show()
	F.DrawGuide()
end

-- The names of things come one by one: drawn once for many of them.
local waiting = false
local function Soon()
	if waiting or not window or not window:IsShown() then return end
	waiting = true
	C_Timer.After(0.2, function() waiting = false; F.DrawGuide() end)
end
F.NamesCame, F.Changed = Soon, Soon
