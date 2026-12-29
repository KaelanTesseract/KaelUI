-- The game's note that the world around you will refresh (another layer), and the small button beside it that folds it away.
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local dressed = {}

local function Bare(frame, ground, color, alpha)
	for _, region in ipairs({ frame:GetRegions() }) do
		if not region:IsForbidden() and region:GetObjectType() == "Texture" and not M.own[region] then region:SetAlpha(0) end
	end
	if frame.glow then frame.glow:SetTexture(nil) end -- (its animation would bring its alpha back)
	if dressed[frame] then return end
	dressed[frame] = true
	M.Add(frame, "BACKGROUND", -7, ground, color, alpha):SetAllPoints(frame)
	return true
end

local sign
local function Sign()
	if sign then sign:SetText(ShardTransferImminentFrame:IsShown() and "–" or "+") end
end

function M.OWN.ShardTransferImminentFrame(frame)
	if Bare(frame, "card", "menu", 0.95) then
		Style.Font(frame.Text, "note")
		frame:HookScript("OnHide", Sign)
	end
	frame.Text:SetTextColor(Style.Color("ink"))
	Sign()
end

function M.OWN.ShardTransferImminentMinimizeButton(button)
	if Bare(button, "card", "menu", 0.95) then
		sign = UI.Text(button, "body")
		sign:SetPoint("CENTER", button, "CENTER", 0, 1)
	end
	Sign()
end

-- The notes about friends (somebody has come or gone) and about the time played.
local function Close(button)
	if not button or not Bare(button, "button", "ink", 0) then return end
	local cross = UI.Text(button, "body")
	cross:SetPoint("CENTER", button, "CENTER", 0, 0)
	cross:SetText("×")
	local function Rest() cross:SetTextColor(Style.Color("muted")) end
	Rest()
	button:HookScript("OnEnter", function() cross:SetTextColor(Style.Color("ink")) end)
	button:HookScript("OnLeave", Rest)
end

local function Note(frame)
	Bare(frame, "card", "menu", 0.95)
	Close(frame.CloseButton)
	if frame.IconTexture then frame.IconTexture:SetAlpha(1) end -- (who it is about: a friend, a message, a group)
	for _, key in ipairs({ "TopLine", "MiddleLine", "BottomLine", "DoubleLine", "Text" }) do
		local text = frame[key]
		if text then
			Style.Font(text, "tipSmall")
			text:SetTextColor(Style.Color((key == "TopLine" or key == "Text") and "ink" or "soft"))
		end
	end
end
M.OWN.BNToastFrame, M.OWN.TimeAlertFrame = Note, Note
