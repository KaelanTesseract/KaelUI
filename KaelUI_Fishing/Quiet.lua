-- The quiet screen: while fishing the interface fades, except for the bar, both maps' small one, the chat, the loot and what the game asks.
local _, F = ...
local K = KaelUI

local SECONDS = 0.35
local GAME = { "Minimap", "ChatFrame1", "ChatFrame2", "ChatFrame3", "ChatFrame4", "ChatFrame5", "ChatFrame6", "ChatFrame7", "GENERAL_CHAT_DOCK", "ChatFrame1EditBox", "GameTooltip", "StaticPopup1",
	"StaticPopup2", "UIErrorsFrame", "LootFrame" }
local OURS = { "feed", "loot", "rolls", "fishing", "fishguide" } -- (keys of K:RegisterMover)
local runner = CreateFrame("Frame")
local kept = {}
local alpha, goal = 1, 1

-- The part right on the screen that holds a frame.
local function Top(frame)
	while frame do
		local parent = frame:GetParent()
		if parent == UIParent then return frame end
		frame = parent
	end
end

local function Keep(frame)
	local top = Top(frame)
	if not top or kept[top] or top:IsIgnoringParentAlpha() then return end
	kept[top] = true
	top:SetIgnoreParentAlpha(true)
end

local function KeepAll()
	for _, name in ipairs(GAME) do Keep(_G[name]) end
	for _, key in ipairs(OURS) do Keep(K:MoverFrame(key)) end
end

local function Put(much)
	alpha = much
	UIParent:SetAlpha(much)
	if much < 1 then return end
	for frame in pairs(kept) do frame:SetIgnoreParentAlpha(false) end
	wipe(kept)
end

runner:Hide()
runner:SetScript("OnUpdate", function(_, elapsed)
	local move = elapsed / SECONDS
	Put(alpha < goal and math.min(goal, alpha + move) or math.max(goal, alpha - move))
	if alpha == goal then runner:Hide() end
end)

-- now: at once, for a fight.
function F.Quiet(on, now)
	local want = on and F.DB().quiet or 1
	if want == goal and not (now and alpha ~= goal) then return end
	if want < 1 then KeepAll() end
	goal = want
	if now then
		runner:Hide()
		Put(goal)
	else
		runner:Show()
	end
end
