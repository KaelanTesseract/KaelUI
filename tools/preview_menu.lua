-- For tools/preview.lua: a menu of the right mouse button, made like the game's, for the module that dresses it.
return function()
	MenuStyle1Mixin = { Generate = function(menu)
		local ground = menu:CreateTexture(nil, "BACKGROUND")
		ground:SetAtlas("common-dropdown-bg")
	end }
	local menu = CreateFrame("Frame", nil, UIParent)
	menu:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 60, -60)
	menu:Hide()
	local y = 8
	local rows = { { "Kael", 0.2, 0.6, 1 }, { "Target Marker Icon", 1, 1, 1, true }, { "Set Focus", 1, 1, 1, false, true }, { "Self Highlight", 1, 1, 1, true }, {}, { "Loot Options", 1, 0.82, 0 },
		{ "Loot: Group Loot", 0.5, 0.5, 0.5 }, { "Uncommon", 0.12, 1, 0 }, { "Pass on Loot: No", 1, 1, 1, true }, {}, { "Other Options", 1, 0.82, 0 }, { "Edit Mode", 1, 1, 1 }, { "Set Role", 1, 1, 1, true }, { "Leave Party", 1, 1, 1 } }
	for _, own in ipairs(rows) do
		local row = CreateFrame("Button", nil, menu)
		row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -y)
		row:SetSize(170, own[1] and 20 or 13)
		y = y + (own[1] and 20 or 13)
		if own[1] then
			local text = row:CreateFontString()
			text:SetFont("FRIZQT", 12, "")
			text:SetPoint("LEFT", row, "LEFT", 0, 0)
			text:SetText(own[1])
			text:SetTextColor(own[2], own[3], own[4])
			if own[5] then local arrow = row:CreateTexture() arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow") arrow:SetPoint("RIGHT", row, "RIGHT", 0, 0) arrow:SetSize(6, 6) end
			if own[6] then local light = row:CreateTexture(nil, "BACKGROUND") light:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight") light:SetAllPoints(row) end
		else
			local line = row:CreateTexture()
			line:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
			line:SetPoint("LEFT", row, "LEFT", 0, 0)
			line:SetSize(170, 1)
		end
	end
	menu:SetSize(186, y + 15)
	return { Show = function() MenuStyle1Mixin.Generate(menu) menu:Show()
		TESTS_FRAME()
		for _, row in ipairs({ menu:GetChildren() }) do
			for _, t in ipairs({ row:GetRegions() }) do -- (the game's pictures aren't here: a plain piece in their colour)
				if t.kind == "Texture" and type(t.texture) == "string" then
					local c = t.vertexColor or t.color or { 1, 1, 1, 1 }
					t.texture = nil
					t:SetColorTexture(c[1], c[2], c[3], c[4])
				end
			end
		end
	end }
end
