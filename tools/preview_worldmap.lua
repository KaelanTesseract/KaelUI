-- The map and quest log for the preview: world-<list|cover|book>-<quests|read>.
return function(G, K, M, look, page)
	local function add(title, id, level, hard, goal, ready, watched) G.log[#G.log + 1] = { title, id, level, hard, goal and { { text = goal } } or {}, ready, watched, 1434 } end
	G.log = { { "Ashenvale", header = true } }
	add("The Ancient Statuette", 1, 24, 1, "Ancient Statuette: 0/1", false, true)
	add("Ruuzel", 2, 25, 1, "Ring of Zoram: 0/1", false, true)
	add("Forsaken Diseases", 3, 27, 2, nil, true)
	G.log[#G.log + 1] = { "Thousand Needles", header = true }
	add("Free at Last", 4, 29, 2, "Escort Lakota Windsong", false, true)
	add("Hypercapacitor Gizmo", 5, 30, 2, "Hypercapacitor Gizmo: 0/1")
	G.log[#G.log + 1] = { "Stranglethorn Vale", header = true }
	add("Hunting in Stranglethorn", 6, 32, 3, "Tiger: 7/10", false, true)
	add("Bloodscalp Ears", 7, 34, 3, "Bloodscalp Ear: 11/15")
	add("The Vile Reef", 8, 37, 4, "Tablet Shard: 0/1")
	for _, q in ipairs(G.log) do
		q.goal, q.story = "Hunt ten young tigers near the camp, then come back to the hunters.", "The hunters at the camp are looking for help. The jungle is full of beasts, and only those who know them will bring something home."
	end
	local picture = WorldMapFrame.ScrollContainer
	for i, own in ipairs({ { 0, 0, 697, 465, 0.16, 0.22, 0.26 }, { 90, 40, 420, 380, 0.3, 0.33, 0.22 }, { 200, 120, 200, 150, 0.4, 0.37, 0.28 } }) do
		local land = picture:CreateTexture(nil, "ARTWORK", nil, i)
		land:SetColorTexture(own[5], own[6], own[7], 1)
		land:SetPoint("TOPLEFT", picture, "TOPLEFT", own[1], -own[2])
		land:SetSize(own[3], own[4])
	end
	picture:SetPoint("TOPLEFT", WorldMapFrame, "TOPLEFT", 2, -67)
	local glyphs = getmetatable(UIParent:CreateFontString()).__index
	function glyphs:GetStringHeight() -- (about: how the words will wrap)
		local text, size = self.text or "", self.font and self.font[2] or 15
		return text == "" and 0 or math.ceil(#text * size * 0.37 / math.max(1, self.width or 1000)) * size * 1.2
	end
	K:GetDB("Windows").map = look
	G.openMap()
	if page == "menu" then
		WorldMapFrame.id = 1414
		M.DrawMap()
		for i = 1, 22 do M.map.crumbs[3].list[i] = { id = i, name = ({ "Ashenvale", "Azshara", "The Barrens", "Thousand Needles", "Un'Goro Crater" })[i % 5 + 1] } end
		M.map.crumbs[3]:Click()
	end
	if page == "quests" then
		G.lands[0.2], G.mouse, WorldMapFrame.id = 1434, { 0.2, 0.5 }, 1415
		local child = picture.Child
		child:SetPoint("TOPLEFT", picture, "TOPLEFT", 0, 0)
		child:SetSize(697, 465)
		G.nodes[1415], G.nodes[1414] = { { 1, "Grom'gol", 1, 0.5, 0.3 }, { 2, "Bay", 0, 0.55, 0.6 }, { 3, "Kargath", 1, 0.7, 0.4 }, { 4, "Stonard", 1, 0.8, 0.7 } }, { { 1, "", 1, 0, 0, 0 }, { 3, "", 1, 0, 0, 1 } }
		G.W.fireEvent("TAXIMAP_OPENED")
		M.flights.scripts.OnUpdate(M.flights, 1)
		M.DrawMap()
		M.map.scripts.OnUpdate(M.map, 0.1)
	end
	if page == "read" then M.ReadQuestOf(6) end
end
