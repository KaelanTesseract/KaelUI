-- The spells and talents for the preview: spell-<card|side|tiles>-<spells|talents>.
return function(G, K, M, look, page)
	local function fill(line, names) line[2] = {} for i, name in ipairs(names) do line[2][i] = { name, 300 + i, ("Rang %d"):format(i % 5 + 1), icon = (i * 7 + #names) % 24 + 1 } end end
	fill(G.book[1], { "Angriff", "Geisterwolf", "Wasseratmung", "Astraler Rückruf" })
	fill(G.book[2], { "Blitzschlag", "Kettenblitzschlag", "Erdschock", "Flammenschock", "Frostschock", "Reinigen", "Totem der Verbrennung", "Totem der Feuernova", "Totem der Magmaflut" })
	fill(G.book[3], { "Welle der Heilung", "Geringe Welle der Heilung", "Kettenheilung", "Geist der Ahnen", "Vergiftung heilen", "Krankheit heilen", "Totem des heilenden Flusses", "Totem der Manaquelle" })
	G.pet = nil
	C_Spell.GetSpellTexture = function(id) return 1, id % 24 + 1 end
	G.talents = {}
	local id, at = 0, { { 1, 2 }, { 0, 1, 2 }, { 0, 1, 3 }, { 1, 2 }, { 0, 2 }, { 1 }, { 1 } }
	for tree, points in ipairs({ 0, 11, 38 }) do
		local above
		for y, line in ipairs(at) do
			for _, x in ipairs(line) do
				id = id + 1
				local most = ({ 5, 3, 2, 5, 1 })[(x + y + tree) % 5 + 1]
				local has = math.min(most, points)
				points = points - has
				G.talents[id] = { 10 + tree, x, y - 1, most, has, x == 1 and y % 2 == 0 and above or nil }
				if x == 1 then above = id end
			end
		end
	end
	for i, t in pairs(G.talents) do G.kept[i] = t[5] end
	function M.spells.pane.sheet:CreateLine(_, layer)
		local line = self:CreateTexture(nil, layer)
		function line:SetThickness(v) self:SetWidth(v) end
		function line:SetStartPoint(_, to) self:ClearAllPoints() self:SetPoint("TOP", to, "BOTTOM", 0, 0) self.from = to end
		function line:SetEndPoint(_, to) self:SetHeight(math.max(1, self.from.points[1][5] - to.points[1][5] - 34)) end
		return line
	end
	K:GetDB("Windows").spells = look
	K:RedrawWindows()
	G.open(page == "spells" and "SpellBookFrame" or "TalentsFrame")
	if look == "tiles" then
		M.spells.pane.GetTop, M.spells.pane.GetBottom = function() return 1 end, function() return 0 end
		for _, r in ipairs(M.spells.rows) do r.GetTop, r.GetBottom, r.GetLeft = function() return 0 end, function() return 0 end, function() return 0 end end
		if page == "spells" then M.spells.rows[6].scripts.OnEnter(M.spells.rows[6]) else M.nodes[20].scripts.OnEnter(M.nodes[20]) end
	end
end
