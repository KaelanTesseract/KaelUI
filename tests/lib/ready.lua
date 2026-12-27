-- The game's ready check for the tests. G.crew = { { name, class, state }, ... }: the raid (G.inRaid) or oneself and the party; G.ask(from, seconds, mine)
return function(G)
	local W = G.W
	G.crew = {}
	local function one(unit)
		local n = tonumber(unit:match("^raid(%d+)$")) or unit == "player" and 1 or tonumber(unit:match("^party(%d+)$") or -1) + 1
		return G.crew[n]
	end
	CLASS_SORT_ORDER = { "WARRIOR", "PRIEST" }
	READY_CHECK, READY_CHECK_MESSAGE, READY, NOT_READY = "Ready Check", "%s has initiated a ready check.", "Ready", "Not Ready"
	ReadyCheckFrame = W.CreateFrame("Frame", "ReadyCheckFrame", UIParent)
	ReadyCheckListenerFrame = W.CreateFrame("Frame", "ReadyCheckListenerFrame", ReadyCheckFrame)
	ReadyCheckFrame:Hide()
	for i, key in ipairs({ "Yes", "No" }) do
		local button = W.CreateFrame("Button", "ReadyCheckFrame" .. key .. "Button", ReadyCheckListenerFrame)
		_G["ReadyCheckFrame" .. key .. "Button"] = button
		button:SetSize(119, 24)
		button:SetPoint("BOTTOM", ReadyCheckListenerFrame, "BOTTOM", i, 16)
		button:SetScript("OnClick", function() G.calls[#G.calls + 1] = "ready " .. key ReadyCheckFrame:Hide() end)
	end
	function ShowReadyCheck(from, left, mine)
		ReadyCheckFrame:Show()
		ReadyCheckListenerFrame:SetShown(not mine)
	end
	function G.crewed() -- (only for the suite that is about it: others have units of their own)
		function IsInRaid() return G.inRaid or false end
		function GetNumGroupMembers() return #G.crew end
		function UnitExists(unit) return one(unit) ~= nil end
		function UnitName(unit) return one(unit) and one(unit).name end
		function UnitClass(unit) return "Class", one(unit) and one(unit).class end
		function GetReadyCheckStatus(unit) return one(unit).state end
	end
end
