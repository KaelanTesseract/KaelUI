-- Somebody's profession in the chat, like [Enchanting]: the game shows its recipes only when the click is wholly its own, and in a
-- chat window an addon has touched it may not be. So while the mouse is on such a link, an unseen one lies exactly over it, on a frame
-- the game made for links in texts: the click goes to that one.
local _, C = ...
local K = KaelUI

local twin

local function Create()
	twin = CreateFrame("Frame", nil, UIParent, "InlineHyperlinkFrameTemplate")
	twin:Hide()
	twin:EnableMouse(false) -- (its link still takes the click; everything else goes to the chat)
	twin:SetAlpha(0)
	twin.line = twin:CreateFontString(nil, "OVERLAY")
	twin.line:SetPoint("LEFT", twin, "LEFT", 0, 0)
	twin.line:SetWordWrap(false)
	twin:SetScript("OnHyperlinkEnter", nil) -- (its tooltip would ask for the recipes just by pointing at it)
	twin:SetScript("OnHyperlinkLeave", nil)
	twin:SetScript("OnUpdate", function() if not twin:IsMouseOver() then twin:Hide() end end)
end

local function Entered(frame, link, text, region, left, bottom, width, height)
	if issecretvalue(link) or issecretvalue(text) or type(link) ~= "string" or not link:find("^trade:") or not region then return end
	if issecretvalue(left) or not left or not width then return end
	if not twin then Create() end
	twin:SetParent(frame)
	twin:SetFrameStrata(frame:GetFrameStrata())
	twin:SetFrameLevel(frame:GetFrameLevel() + 20)
	twin:ClearAllPoints()
	twin:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", left, bottom)
	twin:SetSize(width, height)
	K.Style.LettersBack(twin.line, K.Style.Letters(region)) -- (as wide as the one below)
	twin.line:SetText(text)
	twin:Show()
end

function C.WatchLinks(frame)
	frame:HookScript("OnHyperlinkEnter", function(...) K.Safe(Entered, ...) end)
end
