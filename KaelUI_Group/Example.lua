-- Made-up players, to see and place the frames without a group.
local _, GR = ...
local K = KaelUI
local L, Style = K.L, K.Style

local PEOPLE = { { "Brogar", "WARRIOR", 46, 22, "tank threat magic target" }, { "Mira", "PRIEST", 88, 0, "heal healer" }, { "Kael", "DRUID", 100, 0, "" }, { "Tarok", "HUNTER", 71, 0, "poison" },
	{ "Lisbet", "MAGE", 100, 0, "far" }, { "Aldo", "PALADIN", 100, 0, "pending" }, { "Fenja", "ROGUE", 64, 14, "" }, { "Ruk", "SHAMAN", 100, 0, "accepted" }, { "Selma", "WARLOCK", 35, 0, "magic" },
	{ "Odo", "WARRIOR", 82, 0, "tank threat" }, { "Nell", "PRIEST", 100, 0, "" }, { "Varg", "HUNTER", 0, 0, "coming" }, { "Imra", "MAGE", 77, 0, "heal " }, { "Jorn", "WARRIOR", 0, 0, "ghost" },
	{ "Pia", "DRUID", 91, 0, "healer" }, { "Ulf", "ROGUE", 58, 20, "" }, { "Thea", "PALADIN", 100, 0, "far" }, { "Egon", "WARLOCK", 100, 0, "drink" }, { "Wilma", "PRIEST", 84, 0, "poison" }, { "Bo", "SHAMAN", 100, 0, "" } }
local COUNT = { party = 5, raid = 40, partypet = 2, raidpet = 7 }
local PETS = { { "Humar", "HUNTER", 100, 0, "" }, { "Zhaphyr", "WARLOCK", 62, 0, "" }, { "Echo", "HUNTER", 34, 12, "" }, { "Volkarn", "WARLOCK", 100, 0, "" }, { "Bruno", "HUNTER", 0, 0, "" } }
local COLORS = { magic = "mana", poison = "rep" }
local made = {}

local function Icon(cell, picture)
	local icon = cell.front:CreateTexture(nil, "OVERLAY")
	icon:SetSize(GR.ICON, GR.ICON)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetTexture(picture)
	return icon
end

local function Fill(cell, person)
	local health, coming, flags = person[3], person[4], person[5]
	cell.name:SetText(person[1])
	GR.PaintClass(cell, person[2])
	for bar, value in pairs({ [cell.health] = health, [cell.heal] = coming }) do
		bar:SetMinMaxValues(0, 100)
		bar:SetValue(value)
	end
	local wanted, spent = GR.ManaWanted(cell), (#person[1] * 37 + health) % 70
	GR.ShowMana(cell, person[2] ~= "WARRIOR" and person[2] ~= "ROGUE" and (wanted == "all" or wanted == "healer" and flags:find("healer") ~= nil))
	cell.mana:SetMinMaxValues(0, 100)
	cell.mana:SetValue(health == 0 and 0 or 100 - spent)
	local ghost = flags:find("ghost")
	cell.value:SetText(ghost and L["Ghost"] or health == 0 and L["Dead"] or health < 100 and health or "")
	cell.value:SetTextColor(Style.Color(ghost and "air" or health == 0 and "muted" or health < 50 and "bad" or "ink"))
	GR.ShowRez(cell, flags:match("coming") or flags:match("offered"))
	GR.ShowSummon(cell, flags:match("pending") or flags:match("accepted"))
	GR.ShowMeal(cell, flags:match("drink") or flags:match("eat ") and "eat")
	GR.ShowRole(cell, flags:find("tank") and "TANK" or flags:find("healer") and "HEALER" or "")
	cell.threat:SetShown(flags:find("threat") ~= nil)
	cell.body:SetAlpha(flags:find("far") and 0.4 or 1)
	for i, line in ipairs(cell.target) do line:SetAlpha(flags:find("target") and (cell.look ~= "lines" or i == 2) and 1 or 0) end
	local kind = flags:match("magic") or flags:match("poison")
	cell.harm, cell.running = cell.harm or Icon(cell, "Interface\\Icons\\Spell_Nature_NullifyPoison"), cell.running or Icon(cell, "Interface\\Icons\\Spell_Nature_Rejuvenation")
	cell.other = cell.other or Icon(cell, "Interface\\Icons\\Ability_Rogue_Rupture") -- (one that stays)
	cell.other:SetShown(flags:find("tank") ~= nil and K:GetDB("Group").harm == "all")
	cell.ring = cell.ring or GR.Ring(cell.front, 2, "ARTWORK", cell.edge)
	cell.harm:SetShown(kind ~= nil)
	cell.running:SetShown(flags:find("heal ") ~= nil and K:GetDB("Group").heals)
	for _, line in ipairs(cell.ring) do
		line:SetShown(kind ~= nil)
		if kind then line:SetColorTexture(Style.Color(COLORS[kind])) end
	end
	cell.harm:ClearAllPoints()
	cell.running:ClearAllPoints()
	cell.other:ClearAllPoints()
	local size = GR.ICON * (cell.look == "tiles" and 1.27 or 1)
	cell.harm:SetSize(size, size)
	cell.other:SetSize(size, size)
	cell.other:SetPoint("TOPRIGHT", cell.harm, kind and "TOPLEFT" or "TOPRIGHT", kind and -2 or 0, 0)
	if cell.look == "tiles" then
		cell.harm:SetPoint("TOPRIGHT", cell.front, "TOPRIGHT", -3, -3)
		cell.running:SetPoint("BOTTOMRIGHT", cell.front, "BOTTOMRIGHT", -3, 3 + GR.Lift(cell))
	else
		local y = cell.look == "lines" and 3 or 0
		cell.harm:SetPoint("RIGHT", cell.front, "RIGHT", -34, y)
		cell.running:SetPoint("RIGHT", cell.front, "RIGHT", -34, y)
	end
end

local function DrawExample(kind)
	local pets = GR.PETS[kind]
	local holder = GR.holders[kind]
	local box = made[kind]
	if not box then
		box = CreateFrame("Frame", nil, UIParent)
		box.cells = {}
		made[kind] = box
	end
	box:SetScale(holder:GetScale())
	box:ClearAllPoints()
	box:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	box:SetSize(1, 1)
	local look = GR.Look(kind)
	local w, h, gap, row = GR.Spread(kind)
	for i = 1, COUNT[kind] do
		local cell = box.cells[i]
		if not cell then
			cell = GR.NewCell(CreateFrame("Frame", nil, box))
			cell.kind, cell.pet = pets or kind, pets ~= nil
			box.cells[i] = cell
		end
		cell.holder:SetSize(w, h)
		cell.holder:ClearAllPoints()
		local group, place = math.floor((i - 1) / 5), (i - 1) % 5
		if row then
			cell.holder:SetPoint("TOPLEFT", box, "TOPLEFT", (i - 1) * (w + gap), 0)
		else
			local x, y = 0, 0
			if kind == "raid" then x, y = GR.GroupPlace(group + 1) elseif pets then x = group * (w + GR.COLUMN) end
			cell.holder:SetPoint("TOPLEFT", box, "TOPLEFT", x, y - place * (h + gap))
		end
		GR.Dress(cell, look)
		local list = pets and PETS or PEOPLE
		Fill(cell, list[(i - 1) % #list + 1])
	end
	box:Show()
end

-- GR.example: "party", "raid" or nothing to end it.
function GR.DrawExample()
	for _, box in pairs(made) do box:Hide() end
	local kind = GR.example
	if not kind then return end
	DrawExample(kind)
	if GR.PetsOf(kind .. "pet") then DrawExample(kind .. "pet") end
end
