-- Our effects over the plates, and what only the target's has: its cast under it. There is one cast bar, going from plate to plate.
local _, N = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local TIME, GAP, MOST = 15, 4, 6 -- (TIME: the effect's time under its icon)
local SMALL, OVER, OVER_TARGET = 0.75, 22, 30 -- (icons over a plate that isn't the target's are smaller; how far they stand over the line)

local current -- the target's plate
local extras

-- ---- our effects ------------------------------------------------------------------------------------------------
local function CreateEffects(plate)
	local size = Style.Size("auraIconPlate")
	local row = CreateFrame("AuraContainer", nil, plate, "CustomAuraContainerTemplate")
	row:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
	row:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
	row:SetFlowLayoutMaximumLineSize(MOST * (size + GAP))
	row:AddAuraGroup("mine", "HARMFUL|PLAYER", {
		maxFrameCount = MOST,
		initializeFrame = UI.AuraIcon(size, "plate", true),
		layout = { elementSpacing = GAP, lineSpacing = GAP, groupSpacing = GAP, elementWidth = size, elementHeight = size + TIME },
	})
	plate.effects = row
end

-- The setting: true over every enemy, "target" over the target only, false nowhere.
function N.DrawEffects(plate)
	local wanted = K:GetDB("Nameplates").effects
	local on = plate.unit ~= nil and not plate.friend and (wanted == true or wanted == "target" and plate.target) or false
	if not on and not plate.effects then return end
	if not plate.effects then CreateEffects(plate) end
	local row = plate.effects
	if on then
		local scale = plate.target and 1 or SMALL
		row:SetScale(scale)
		row:ClearAllPoints()
		row:SetPoint("BOTTOMLEFT", plate.bar, "TOPLEFT", 0, (plate.target and OVER_TARGET or OVER) / scale)
		row:SetUnit(plate.unit)
	end
	row:SetEnabled(on)
	row:SetShown(on)
end

-- ---- the target's cast --------------------------------------------------------------------------------------------
local function Create()
	extras = CreateFrame("Frame", nil, UIParent)
	extras:SetSize(190, 30)
	extras:Hide()

	local cast = CreateFrame("Frame", nil, extras)
	cast:SetHeight(20)
	cast.bar = Style.Bar(cast, "plateCast")
	cast.bar:SetPoint("TOPLEFT", cast, "TOPLEFT", 0, 0)
	cast.bar:SetPoint("TOPRIGHT", cast, "TOPRIGHT", 0, 0)
	cast.time = Style.Font(cast:CreateFontString(nil, "OVERLAY"), "plate")
	cast.time:SetPoint("TOPRIGHT", cast.bar, "BOTTOMRIGHT", 0, -2)
	cast.name = Style.Font(cast:CreateFontString(nil, "OVERLAY"), "plate")
	cast.name:SetPoint("TOPLEFT", cast.bar, "BOTTOMLEFT", 0, -2)
	cast.name:SetPoint("RIGHT", cast.time, "LEFT", -6, 0)
	cast.name:SetJustifyH("LEFT")
	cast.name:SetWordWrap(false)
	UI.PrepareCast(cast, "target")
	cast:SetScript("OnEvent", N.DrawExtras)
	extras.cast = cast
	N.extras = extras
end

function N.DrawExtras()
	if not current then return end
	local db = K:GetDB("Nameplates")
	local enemy = not current.friend
	if db.castbar and enemy then UI.DrawCast(extras.cast, "target") else UI.ClearCast(extras.cast) end
end

function N.LeaveTarget(plate)
	if plate ~= current then return end
	current = nil
	plate.target = false
	extras:Hide()
	extras:ClearAllPoints()
	extras:SetParent(UIParent)
	UI.ClearCast(extras.cast)
end

local function PlateOfTarget()
	if not UnitExists("target") then return end
	local base = C_NamePlate.GetNamePlateForUnit("target")
	if not base then return end
	for _, plate in pairs(N.plates) do
		if plate.base == base then return plate end
	end
end

-- After another target, and when a plate comes: the target's may only now have come into view.
function N.FindTarget()
	local plate = PlateOfTarget()
	if plate == current then return end
	local old = current
	if old then
		N.LeaveTarget(old)
		N.Draw(old, "All")
	end
	if not plate then return end
	if not extras then Create() end
	current = plate
	plate.target = true
	N.Draw(plate, "All")
	extras:SetParent(plate)
	extras:ClearAllPoints()
	extras:SetPoint("BOTTOMLEFT", plate.bar, "TOPLEFT", 0, -10)
	extras:SetPoint("BOTTOMRIGHT", plate.bar, "TOPRIGHT", 0, -10)
	extras.cast:ClearAllPoints()
	extras.cast:SetPoint("TOPLEFT", plate.bar, "BOTTOMLEFT", 0, -4)
	extras.cast:SetPoint("TOPRIGHT", plate.bar, "BOTTOMRIGHT", 0, -4)
	extras:Show()
	N.DrawExtras()
end
