-- The eye of the group finder: a small symbol in the map's upper edge, beside the mail. Clicks, menu and what it tells
-- under the mouse stay the game's.
local _, M = ...
local K = KaelUI
local UI = K.UI

local SIZE, SYMBOL = 22, 17
local shape, light, ground
local calls = false -- (somebody wants to join, or the like)

function M.PaintQueue()
	if not shape then return end
	UI.Paint(shape, calls and "rep" or "ink", calls and 1 or 0.85)
	UI.Paint(light, "highlight")
	UI.Paint(ground, "menu", 0.96)
end

-- Edit Mode puts functions of its own over the eye's: the plain ones of another frame leave its records alone.
local function Place()
	local eye, plain, top = QueueStatusButton, M.holder, M.top
	local mail = MinimapCluster.IndicatorFrame.MailFrame:IsShown()
	if eye:GetParent() ~= top then plain.SetParent(eye, top) end
	plain.SetScale(eye, 1)
	plain.SetFrameLevel(eye, top:GetFrameLevel() + 2)
	plain.ClearAllPoints(eye)
	plain.SetPoint(eye, "TOPLEFT", Minimap, "TOPLEFT", mail and 34 or 6, -6)
	plain.SetSize(eye, SIZE, SIZE)
end

function M.CreateQueue()
	local eye = QueueStatusButton
	if not eye then return end
	eye.Eye:SetAlpha(0)
	UI.Discard(eye.Highlight)
	for _, layer in ipairs({ "ARTWORK", "HIGHLIGHT" }) do
		local symbol = eye:CreateTexture(nil, layer)
		symbol:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\map_eye")
		symbol:SetSize(SYMBOL, SYMBOL)
		symbol:SetPoint("CENTER", eye, "CENTER", 0, 0)
		if layer == "ARTWORK" then shape = symbol else light = symbol end
	end
	QueueStatusFrame.NineSlice:SetAlpha(0)
	ground = UI.Shape(QueueStatusFrame, "BACKGROUND", "card")
	ground:SetAllPoints(QueueStatusFrame)
	M.eye = shape

	hooksecurefunc(eye, "SetPoint", Place)
	hooksecurefunc(eye, "SetScale", Place)
	hooksecurefunc(eye, "UpdateGlow", function()
		calls = false
		for _, on in pairs(eye.glowLocks) do calls = calls or on and true end
		M.PaintQueue()
	end)
	local mail = MinimapCluster.IndicatorFrame.MailFrame
	mail:HookScript("OnShow", Place)
	mail:HookScript("OnHide", Place)
	Place()
	M.PaintQueue()
end
