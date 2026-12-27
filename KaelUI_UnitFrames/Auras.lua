-- The target's effects. Addons may not read them in combat, so Blizzard's own container finds, sorts and fills the
-- icons; KaelUI only says which effects, how big, and what an icon looks like.
local _, UF = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local GAP = 4
local TIME_HEIGHT = 16 -- under the icon
local rows = {}
UF.auraRows = rows

-- groups: { { filter, max, mine } }, shown in this order from the right.
function UF.CreateAuraRow(unit, parent, y, groups)
	local row = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
	row:SetFlowLayoutAnchorPoint("TOPRIGHT")
	row:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, AnchorUtil.FlowDirection.Down)
	row:SetFlowLayoutMaximumLineSize(parent:GetWidth())
	for index, group in ipairs(groups) do
		local size = Style.Size(group.mine and "auraIconMine" or "auraIcon")
		row:AddAuraGroup("group" .. index, group.filter, {
			maxFrameCount = group.max,
			initializeFrame = UI.AuraIcon(size, group.mine and "auraMine" or "aura"),
			layout = { elementSpacing = GAP, lineSpacing = GAP, groupSpacing = GAP, elementWidth = size, elementHeight = size + TIME_HEIGHT },
		})
	end
	row:SetUnit(unit)
	rows[#rows + 1] = row
	return row
end

function UF.CreateTargetAuras(frame)
	UF.CreateAuraRow("target", frame, -122, {
		{ filter = "HARMFUL|PLAYER", max = 8, mine = true },
		{ filter = "HARMFUL|!PLAYER", max = 8 },
	})
	UF.CreateAuraRow("target", frame, -230, { { filter = "HELPFUL", max = 16 } })
	UF.StyleTargetAuras()
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_TARGET_CHANGED")
	events:SetScript("OnEvent", function()
		for _, row in ipairs(rows) do row:UpdateAllAuras() end
	end)
end

function UF.StyleTargetAuras()
	for _, row in ipairs(rows) do
		row:SetEnabled(UF.DB("target").auras)
		row:SetShown(UF.DB("target").auras)
	end
end
