-- More about the group: the mana of the healers, and the pets of hunters and warlocks.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Group") then return end

O.AddTab("crew", L["Healers and pets"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices) choose.Add(label, choices, function() return K:GetDB("Group") end, key, function() K:RedrawGroup() end) end
	choose.Head(L["Mana of the healers"])
	Row(L["Window"], "healers", { { text = L["Off"], value = "off" }, { text = L["In the raid"], value = "raid" }, { text = L["In party and raid"], value = "both" } })
	Row(L["Who is in it"], "healersWho", { { text = L["The role healer"], value = "role" }, { text = L["All classes that heal"], value = "class" } })
	Row(L["Myself"], "healersMe", { { text = L["Show"], value = true }, { text = L["Hide"], value = false } })
	local sizes = {}
	for _, n in ipairs({ 70, 85, 100, 115, 130, 150 }) do sizes[#sizes + 1] = { text = n .. " %", value = n / 100 } end
	Row(L["Size"], "healersSize", sizes)
	choose.Head(L["Pets in the group"])
	local pets = { { text = L["Off"], value = "off" }, { text = L["Hunters and warlocks"], value = "both" }, { text = L["Only hunters"], value = "hunter" }, { text = L["Only warlocks"], value = "warlock" } }
	Row(L["In the party"], "partyPets", pets)
	Row(L["In the raid"], "raidPets", pets)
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
	note:SetText(L["Drag the healers' window with the mouse. The pets look like the party or raid and stand below it; move them with /kui move. If nobody has the role healer, all classes that heal are shown."])
	page.Refresh = choose.Refresh
end)
