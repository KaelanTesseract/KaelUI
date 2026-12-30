-- The windows of the addon Craftman's Helper in our looks: its main window, its lists in the auction house, the route and the tutorial.
-- Only looks: what they say, their clicks and their places stay the addon's own.
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local function On() return M.DB().writs end

local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }
local ROUTE = { "title", "lines", "writs", "writLabel" }

-- The next stops, beside the map: a card, and the stop one is on its way to in our colour.
local cards = {}
local function Card(frame)
	for _, key in ipairs(NINE) do if frame[key] then frame[key]:SetAlpha(0) end end
	if cards[frame] then return end
	cards[frame] = true
	M.Add(frame, "BACKGROUND", -8, "card", "menu", 0.95):SetAllPoints(frame)
	for _, child in ipairs({ frame:GetChildren() }) do
		local ours = child == frame.title
		for _, key in ipairs({ "lines", "writs" }) do for _, one in ipairs(frame[key] or {}) do ours = ours or one == child end end
		if not ours and child:IsObjectType("Button") then -- (the cross)
			for _, region in ipairs({ child:GetRegions() }) do if region:GetObjectType() == "Texture" then region:SetAlpha(0) end end
			M.Piece.close(child)
		end
	end
	for _, button in ipairs(frame.writs or {}) do if button.icon then button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end end
end

local function Route(frame)
	if type(frame) ~= "table" then return end
	for _, key in ipairs(ROUTE) do if not frame[key] then return end end -- (another version of it: left alone)
	Card(frame)
	Style.ApplyFont(frame.title.text, "tip", 1, "light")
	frame.title.text:SetTextColor(Style.Color("ink"))
	Style.ApplyFont(frame.writLabel, "tipSmall", 1, "light")
	frame.writLabel:SetTextColor(Style.Color("muted"))
	for _, line in ipairs(frame.lines) do
		local item = line.item
		if item then
			local now = item.kind == "stop" and item.stop == CraftmansHelper.Route:GetCurrent()
			Style.ApplyFont(line.text, "tipSmall", 1, "light")
			line.text:SetTextColor(Style.Color(now and "highlight" or item.kind == "stop" and "ink" or "soft"))
		end
	end
end

local taken = false
function M.TakeWrits()
	local own = CraftmansHelper
	if taken or not On() or type(own) ~= "table" or type(own.UI) ~= "table" then return end
	taken = true
	-- After each of its own drawings, for that is when its blocks are new.
	local function After(part, name, fn)
		if type(own[part]) == "table" and type(own[part][name]) == "function" then
			hooksecurefunc(own[part], name, function() if On() then K.Safe(fn) end end)
		end
	end
	local function Window() if own.UI.frame then M.DressBlock(own.UI.frame) end end
	local function Lists() if own.AuctionTab.root then M.DressBlock(own.AuctionTab.root) end end
	local function Steps() if own.RouteTracker.frame then Route(own.RouteTracker.frame) end end
	After("UI", "UpdateStatusText", Window) -- (the last thing it does whenever a page was drawn)
	After("UI", "ShowExport", function() if own.UI.exportFrame then M.DressBlock(own.UI.exportFrame) end end)
	After("AuctionTab", "Build", Lists)
	After("RouteTracker", "Refresh", Steps)
	After("Tutorial", "Go", function() if CraftmansHelperTutorialCard then M.Dress(CraftmansHelperTutorialCard) end end)
	UI.OnStyle(function()
		if not On() then return end
		K.Safe(Window)
		if type(own.AuctionTab) == "table" then K.Safe(Lists) end
		if type(own.RouteTracker) == "table" then K.Safe(Steps) end
	end)
end
