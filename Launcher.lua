-- KaelUI's own button at the map: opens the settings. With KaelUI_Map it stands first among the addons' buttons there.
local K = KaelUI
local L = K.L

local SIZE, ICON = 31, 20

K:RegisterModule("Launcher", { OnEnable = function()
	local button = CreateFrame("Button", "KaelUIMinimapButton", Minimap)
	button:SetSize(SIZE, SIZE)
	button:SetFrameStrata("MEDIUM")
	button:SetPoint("CENTER", Minimap, "BOTTOMLEFT", 14, 14)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetTexture("Interface\\AddOns\\KaelUI\\media\\icon")
	button.icon:SetSize(ICON, ICON)
	button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
	button:SetScript("OnClick", function() K:OpenOptions("general") end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("KaelUI")
		GameTooltip:AddLine(L["Click: settings"], 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end })
