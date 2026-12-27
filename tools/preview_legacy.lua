-- For tools/preview.lua: legacy-card, -haze, -rewards, -tree
return function(G, K, M, look)
	local T = G.legacy[1187]
	for i = 0, 11 do T[20 + i] = { i % 4, 2 + math.floor(i / 4), 1 + i % 3, 0, i > 3 and 16 + i or i < 2 and 3 + i or nil } end
	T[2][4], T[3][4] = 3, 1
	G.challenges[1].criteria[2] = { "Different totems", 0, true, 1, 1, 0 }
	G.challenges[1].criteria[3] = { "In a group", 0, false, 0, 1, 0 }
	K:GetDB("Windows").legacy = look == "haze" and "haze" or "card"
	G.openLegacy(look == "rewards" and 1 or look == "tree" and 3 or 2)
	local window = M.legacy
	if look == "card" then for _, row in ipairs(window.rows) do if row:IsShown() and row.one.id == 1 then row:Click() break end end end
	local function Fill(icon, i) icon:SetColorTexture(0.25 + i % 5 * 0.1, 0.3 + i % 3 * 0.1, 0.5 - i % 4 * 0.08, 1) icon.texture = nil end
	for _, pool in ipairs({ window.rows, window.prizes, window.nodes }) do for i, one in ipairs(pool) do Fill(one.icon, i) end end
	for _, line in ipairs(window.lines) do -- (drawn as a stroke from one to the one below: the preview knows no lines)
		local from, to = line.from[2].node, line.to[2].node
		line:SetSize(2, 36)
		line:SetPoint("TOP", line.from[2], "BOTTOM", 0, 0)
		line:SetShown(line:IsShown() and from.posX == to.posX and to.posY > from.posY)
	end
	assert(#G.errors == 0, G.errors[1])
end
