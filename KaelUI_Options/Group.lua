-- Party and raid: which look each has, how big, what is shown on it.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Group") then return end

O.AddTab("group", L["Party and raid"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices) choose.Add(label, choices, function() return K:GetDB("Group") end, key, function() K:RedrawGroup() end) end
	local looks = { { text = L["Tiles"], value = "tiles" }, { text = L["Fine line"], value = "lines" }, { text = L["Bars"], value = "bars" } }
	local sizes = {}
	for _, n in ipairs({ 70, 85, 100, 115, 130 }) do sizes[#sizes + 1] = { text = n .. " %", value = n / 100 } end
	Row(L["Party and raid frames"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	choose.Head(L["Party"])
	local fills = { { text = L["From below"], value = "up" }, { text = L["From the left"], value = "side" } }
	Row(L["Look of the party"], "party", looks)
	Row(L["Health fills the tiles"], "partyFill", fills)
	Row(L["Direction of the party"], "partyWay", { { text = L["To suit the look"], value = "auto" }, { text = L["Horizontal"], value = "row" }, { text = L["Vertical"], value = "column" } })
	Row(L["Size of the party"], "partySize", sizes)
	local mana = { { text = L["Of everyone"], value = "all" }, { text = L["Of healers only"], value = "healer" }, { text = L["Hide"], value = "off" } }
	Row(L["Mana in the party"], "partyMana", mana)
	choose.Head(L["Raid"])
	Row(L["Look of the raid"], "raid", looks)
	Row(L["Health fills the tiles"], "raidFill", fills)
	local columns = {}
	for n = 1, 8 do columns[n] = { text = tostring(n), value = n } end
	Row(L["Raid groups per row"], "raidColumns", columns)
	Row(L["Size of the raid"], "raidSize", sizes)
	Row(L["Mana in the raid"], "raidMana", mana)
	choose.Head(L["In both"])
	Row(L["Harmful effects"], "harm", { { text = L["What I can remove"], value = "mine" }, { text = L["All"], value = "all" } })
	Row(L["My running heals"], "heals", { { text = L["Show"], value = true }, { text = L["Hide"], value = false } })
	Row(L["While alone"], "solo", { { text = L["Hide"], value = false }, { text = L["Show me"], value = true } })
	page.drops = choose.drops

	page.examples = {}
	for i, one in ipairs({ { "party", "Example: party" }, { "raid", "Example: raid" } }) do
		local button = UI.Button(page, L[one[2]], function() K:ShowGroupExample(K:GroupExample() ~= one[1] and one[1] or nil) end)
		button:SetWidth((O.INNER - 6) / 2)
		button:SetPoint("TOPLEFT", page, "TOPLEFT", (i - 1) * ((O.INNER - 6) / 2 + 6), choose.y - 8)
		page.examples[i] = button
	end
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 48)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["The example shows made-up players until you click again. Move the frames with /kui move."])
	page.Refresh = choose.Refresh
end)
