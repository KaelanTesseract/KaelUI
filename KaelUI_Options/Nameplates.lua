-- Nameplates: size, what colours the line, and what the target's shows.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Nameplates") then return end

O.AddTab("plates", L["Nameplates"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices)
		choose.Add(label, choices, function() return K:GetDB("Nameplates") end, key, function()
			K:RedrawNameplates()
			page.Refresh()
		end)
	end
	local shown = { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }
	Row(L["Size of the plates"], "size", { { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 },
		{ text = "130 %", value = 1.3 }, { text = "150 %", value = 1.5 } })
	local heights = {}
	for _, n in ipairs({ 1, 2, 3, 4, 6, 8 }) do heights[#heights + 1] = { text = L["%d pixels"]:format(n), value = n } end
	Row(L["Thickness of the line"], "line", heights)
	Row(L["Length of the line"], "length", { { text = "60 %", value = 0.6 }, { text = "80 %", value = 0.8 }, { text = "100 %", value = 1 },
		{ text = "120 %", value = 1.2 }, { text = "150 %", value = 1.5 } })
	Row(L["Colour of the line"], "color", { { text = L["Friend or enemy"], value = "attitude" }, { text = L["Threat"], value = "threat" } })
	Row(L["Names of friendly players"], "friendColor", { { text = L["Class colour"], value = "class" }, { text = L["Green"], value = "green" },
		{ text = L["White"], value = "white" }, { text = L["Own colour"], value = "own" } })
	Row(L["My effects (dots)"], "effects", { { text = L["On all enemies"], value = true }, { text = L["Only on the target"], value = "target" },
		{ text = L["Hide"], value = false } })
	Row(L["Cast bar at the target"], "castbar", shown)
	page.drops = choose.drops

	page.pick = UI.Button(page, L["Choose the colour of the names"], function()
		local db = K:GetDB("Nameplates")
		local before = db.friendOwn
		local function Set(color)
			db.friendOwn = color
			K:RedrawNameplates()
			page.Refresh()
		end
		local r, g, b = before:match("(%x%x)(%x%x)(%x%x)")
		ColorPickerFrame:SetupColorPickerAndShow({ r = tonumber(r, 16) / 255, g = tonumber(g, 16) / 255, b = tonumber(b, 16) / 255, hasOpacity = false,
			swatchFunc = function()
				local x, y, z = ColorPickerFrame:GetColorRGB()
				Set(("%02X%02X%02X"):format(math.floor(x * 255 + 0.5), math.floor(y * 255 + 0.5), math.floor(z * 255 + 0.5)))
			end,
			cancelFunc = function() Set(before) end })
	end)
	page.pick:SetWidth(O.INNER)
	page.pick:SetPoint("TOPLEFT", page, "TOPLEFT", 0, choose.y - 4)

	local note = UI.Text(page, "note", "muted")
	note:SetWidth(O.INNER - 8)
	function page.Refresh()
		choose.Refresh()
		local own = K:GetDB("Nameplates").friendColor == "own"
		page.pick:SetShown(own)
		note:ClearAllPoints()
		note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - (own and 56 or 8))
		note:SetText(K:GetDB("Nameplates").color == "threat"
			and L["Red attacks you, orange soon will, light fights someone else. For tanks it is the other way round."]
			or L["Red attacks on sight, yellow is neutral, green is friendly."])
	end
end)
