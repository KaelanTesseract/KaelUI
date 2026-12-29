-- The panel that unfolds beside the professions: what is still missing to the highest skill.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDE, PAD, TILE, GAP = 350, 16, 28, 8
local INNER = WIDE - 2 * PAD
local SLOTS = { [1] = "Head", [8] = "Feet", [10] = "Hands", [15] = "Back", [16] = "Weapon" }
local panel, button
local line -- the profession looked at; follows the window's until another is picked
local seen -- the window's one at that time
local rows, heads, chips = {}, {}, {}

local function Name(gear)
	if gear.spell then return C_Spell.GetSpellName(gear.spell) or "…" end
	local name = C_Item.GetItemNameByID(gear.worn)
	if not name then C_Item.RequestLoadItemDataByID(gear.worn) end
	return name or "…"
end

local function Head(i, text, y)
	local head = heads[i]
	if not head then
		head = UI.Text(panel, "note", "muted")
		heads[i] = head
	end
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, y)
	head:SetText(text)
	head:Show()
	return y - 20
end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Frame", nil, panel)
	row:SetWidth(INNER)
	row.tile = UI.Tile(row, TILE, function(tile)
		if tile.spell then GameTooltip:SetSpellByID(tile.spell) elseif tile.item then GameTooltip:SetItemByID(tile.item) end
	end, function() end)
	row.tile:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
	row.plus = UI.Text(row, "body")
	row.plus:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -1)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", TILE + 10, -1)
	row.name:SetWidth(INNER - TILE - 10 - 62)
	row.name:SetJustifyH("LEFT")
	row.words = UI.Text(row, "note", "muted")
	row.words:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
	row.words:SetWidth(INNER - TILE - 10)
	row.words:SetJustifyH("LEFT")
	rows[i] = row
	return row
end

local function Place(row, y)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, y)
	local high = math.max(TILE + 4, row.name:GetStringHeight() + row.words:GetStringHeight() + 6)
	row:SetHeight(high)
	row:Show()
	return y - high - GAP
end

local function DrawGear(i, entry, y, done)
	local row, gear = Row(i), entry.gear
	row.tile.spell, row.tile.item = gear.spell, gear.worn
	row.tile.Set(C_Item.GetItemIconByID(gear.picture or gear.worn))
	row.tile:Show()
	row.name:SetText(Name(gear))
	row.plus:SetText(entry.has > 0 and not done and L["%d of %d"]:format(entry.has, gear.plus) or "+" .. gear.plus)
	row.plus:SetTextColor(Style.Color(done and "rep" or "warn"))
	local slot = gear.slot and L[SLOTS[gear.slot]]
	local words
	if done then words = slot
	elseif entry.bag then words = gear.brief and L["In your bags."] or L["In your bags: put it on."]
	else words = (slot and slot .. ": " or "") .. gear.from() .. (gear.unsure and " " .. L["Not certain:"] .. " " .. gear.unsure() or "") end
	row.words:SetText(words)
	return Place(row, y)
end

local function DrawStep(i, own, most, y)
	local row, step = Row(i), most.step
	row.tile.spell, row.tile.item = nil, nil
	row.tile.Set(own.icon)
	row.plus:SetText("")
	if step then
		row.name:SetText(step.ready and L["Learn %s now"]:format(step.name) or L["%s from skill %d on"]:format(step.name, step.skill))
		row.words:SetText(step.from .. (step.level and " " .. L["From level %d on."]:format(step.level) or ""))
	else
		row.name:SetText(L["%d more points to %d"]:format(most.cap - own.rank, most.cap))
		row.words:SetText(L["You have learned every rank."])
	end
	return Place(row, y)
end

local function DrawChips(list, y)
	local x, n = PAD - 6, 0
	for _, own in ipairs(list) do
		n = n + 1
		local chip = chips[n]
		if not chip then
			chip = UI.Chip(panel, "", function(self) line = self.line; M.DrawMost() end)
			chips[n] = chip
		end
		chip.line = own.line
		chip.Set(own.name, own.line == line)
		if x > PAD and x + chip:GetWidth() > WIDE - PAD + 6 then x, y = PAD - 6, y - 26 end
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
		chip:Show()
		x = x + chip:GetWidth() + 2
	end
	for i = n + 1, #chips do chips[i]:Hide() end
	return y - 34
end

-- Beside the window: on the right, or on the left where the screen ends.
local function Dock(window)
	panel:ClearAllPoints()
	local right = window:GetRight()
	local room = right and UIParent:GetRight() * UIParent:GetEffectiveScale() / window:GetEffectiveScale() - right
	if room and room < WIDE + 6 then panel:SetPoint("TOPRIGHT", window, "TOPLEFT", -6, 0)
	else panel:SetPoint("TOPLEFT", window, "TOPRIGHT", 6, 0) end
end

function M.DrawMost()
	if not panel then return end
	local window = M.crafts
	local open = M.DB().craftMost
	button.SetStrong(open)
	panel:SetShown(open)
	if not open or not window:IsShown() then return end
	local list, own = M.Professions(), nil
	local now = M.OpenProfession()
	if now ~= seen then seen, line = now, now or line end
	for _, one in ipairs(list) do if one.line == line then own = one end end
	own = own or list[1]
	for _, part in ipairs({ rows, heads }) do for _, one in ipairs(part) do one:Hide() end end
	panel.way:Hide()
	Dock(window)
	if not own then return panel:Hide() end
	line = own.line
	local y = DrawChips(list, -42)
	local most = M.MostOf(own)
	panel.sum:SetText(L["%d of %d"]:format(most.now, most.top))
	panel.back:ClearAllPoints()
	panel.back:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, y)
	panel.own:SetWidth(math.max(1, INNER * math.min(1, own.rank / most.top)))
	panel.extra:SetShown(most.plus > 0)
	panel.extra:SetWidth(math.max(1, INNER * math.min(1, most.plus / most.top)))
	y = Head(1, most.all > 0 and L["Learned %d of %d, from your gear %d of %d"]:format(own.rank, most.cap, most.plus, most.all)
		or L["Learned %d of %d"]:format(own.rank, most.cap), y - 10) - 8
	local h, r = 1, 0
	if own.rank < most.cap then
		h, r = h + 1, r + 1
		y = Head(h, L["Skill"], y)
		y = DrawStep(r, own, most, y)
		local step = most.step
		if step and step.x and K.LeadTo then
			panel.way.step = step
			panel.way:ClearAllPoints()
			panel.way:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + TILE + 10, y + 2)
			panel.way:Show()
			y = y - 34
		end
	end
	for _, part in ipairs({ { most.missing, L["Not there yet"] }, { most.got, L["You have"], true }, { most.brief, L["Helps for a while"] } }) do
		if #part[1] > 0 then
			h = h + 1
			y = Head(h, part[2], y - 4)
			for _, entry in ipairs(part[1]) do
				r = r + 1
				y = DrawGear(r, entry, y, part[3])
			end
		end
	end
	if most.all == 0 then
		h = h + 1
		y = Head(h, L["No gear is known that adds to this skill."], y - 4)
	end
	if most.all > 0 and #most.brief == 0 then
		h = h + 1
		y = Head(h, L["No food or drink is known that adds to this skill."], y - 4)
	end
	panel:SetHeight(-y + PAD - 4)
end

function M.CreateMost(window)
	panel = UI.Panel(window, WIDE, 200, "HIGH", "menu")
	M.mostPanel, panel.rows, panel.heads, panel.chips = panel, rows, heads, chips
	panel.title, panel.sum = UI.Text(panel, "name"), UI.Text(panel, "name")
	panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -14)
	panel.title:SetText(L["To the highest skill"])
	panel.sum:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -14)
	panel.back, panel.own, panel.extra = panel:CreateTexture(nil, "ARTWORK"), panel:CreateTexture(nil, "ARTWORK", nil, 1), panel:CreateTexture(nil, "ARTWORK", nil, 1)
	for _, bar in ipairs({ panel.back, panel.own, panel.extra }) do
		bar:SetColorTexture(1, 1, 1, 1)
		bar:SetHeight(3)
	end
	panel.back:SetWidth(INNER)
	panel.own:SetPoint("TOPLEFT", panel.back, "TOPLEFT", 0, 0)
	panel.extra:SetPoint("TOPLEFT", panel.own, "TOPRIGHT", 0, 0)
	UI.OnStyle(function()
		UI.Paint(panel.back, "ink", 0.12)
		UI.Paint(panel.own, "ink", 0.85)
		UI.Paint(panel.extra, "rep", 0.9)
	end)
	panel.way = UI.SmallButton(panel, L["Show me the way"], function()
		local step = panel.way.step
		K:LeadTo("craftstep" .. step.who, step.who, step.map, step.x, step.y)
	end)
	button = UI.Chip(window, L["To the highest skill"], function()
		M.DB().craftMost = not M.DB().craftMost
		M.DrawMost()
	end)
	window.most = button
	button:SetPoint("TOPRIGHT", window.cross, "TOPLEFT", -10, 3)
	button:SetFrameLevel(window.head:GetFrameLevel() + 5)
	local plan = UI.Chip(window, L["Cheapest way to level"], function() M.TogglePlan(M.OpenProfession()) end)
	plan:SetPoint("RIGHT", button, "LEFT", -4, 0)
	plan:SetFrameLevel(window.head:GetFrameLevel() + 5)
	window.planChip = plan
	function button.SetStrong(on) button.Set(L["To the highest skill"], on) end
	local wait = false
	panel:SetScript("OnShow", function()
		for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "SKILL_LINES_CHANGED", "ITEM_DATA_LOAD_RESULT" }) do panel:RegisterEvent(event) end
	end)
	panel:SetScript("OnHide", function() panel:UnregisterAllEvents() end)
	panel:SetScript("OnEvent", function() -- (several come at once)
		if wait then return end
		wait = true
		C_Timer.After(0.2, function() wait = false; K.Safe(M.DrawMost) end)
	end)
	window.head:HookScript("OnDragStop", function() if panel:IsShown() then Dock(window) end end)
end
