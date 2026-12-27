-- The group panel for the preview: party-card, -haze, -lead, -small
return function(G, K, M, look)
	G.crewed()
	for i = 1, 5 do G.crew[i] = { name = "P" .. i, class = "PRIEST" } end
	function UnitGroupRolesAssigned(unit) return ({ player = "HEALER", party1 = "TANK" })[unit] or "DAMAGER" end
	function GetRaidTargetIndex() return G.marked end
	G.lead, G.markable, G.marked = look == "lead", look == "lead" or look == "haze", (look == "lead" or look == "haze") and 7 or nil
	K:GetDB("Windows").party = look == "haze" and "haze" or "card"
	K:RedrawWindows()
	G.grouped(true)
	if look ~= "small" then CompactRaidFrameManager_Expand() end
	for _ = 1, 4 do G.tick() end
	for i, icon in ipairs({ 8, 7, 6, 5, 4, 3, 2, 1 }) do -- (the preview has no pictures of the game's: colours in their place)
		local c = ({ { 1, 1, 0 }, { 1, .5, 0 }, { .7, .3, 1 }, { 0, .8, 0 }, { .7, .8, .9 }, { 0, .5, 1 }, { 1, .2, .2 }, { .95, .95, .95 } })[icon]
		M.party.marks[i].icon:SetColorTexture(c[1], c[2], c[3], 1)
		CompactRaidFrameManager.displayFrame.raidMarkers["raidMarker" .. i].markerTexture:Hide() -- (unseen in the game)
	end
	assert(#G.errors == 0, G.errors[1])
end
