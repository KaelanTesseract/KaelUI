-- For tools/preview.lua: the bar of consumables with its choice open, and OneForAll's timetable. Filled once everything runs.
return function(G, K, S)
	C_AddOns.IsAddOnLoaded = function(name) return name == "OneForAll" end
	local function Fill()
		C_Item.GetItemIconByID = function(id) return 1001 + id % 7 end
		S.Lay()
		S.Choose()
		local dock = CreateFrame("Frame", "OneForAllDockTimer", UIParent)
		dock:SetPoint("TOP", UIParent, "TOP", 0, -285)
		CreateFrame("Button", nil, dock):SetPoint("TOPRIGHT", dock, "TOPRIGHT", -8, -8)
		local close = dock:GetChildren()
		close:SetSize(24, 20)
		dock.title, dock.lines = dock:CreateFontString(), {}
		dock.title:SetPoint("TOPLEFT", dock, "TOPLEFT", 14, -12)
		dock.title:SetText("Zeppelin")
		for i, l in ipairs({ { "To Grom'gol, Stranglethorn Vale", 1 }, { "arrives in 3:53", 0.75 }, { "To Undercity", 1 }, { "leaves in 0:02" }, { "Estimated times, up to about 10 s off.", 0.6 } }) do
			local line = dock:CreateFontString()
			dock.lines[i] = line
			line:SetText(l[1])
			line:SetTextColor(l[2] or 0.45, l[2] or 1, l[2] or 0.45)
		end
		G.tick()
		dock:SetHeight(100)
		assert(#G.errors == 0, G.errors[1])
	end
	G.H.loadModule("KaelUI_Skins", {})
	G.fillFood = Fill
end
