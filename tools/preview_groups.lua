-- The group finder for the preview: finder-card, -haze, -side, -list, -group
return function(G, K, M, look)
	dofile("tests/lib/groups.lua")(G)
	local f = G.finder
	local grouped = look == "group"
	function UnitLevel() return 24 end
	function IsInGroup() return grouped end
	function UnitIsGroupLeader() return grouped end
	function UnitIsGroupAssistant() return false end
	function GetNumGroupMembers() return grouped and 3 or 0 end
	f.kinds = { { 2, "Dungeons" }, { 114, "Raids" }, { 116, "Quests & Zones" }, { 118, "PvP" }, { 120, "Custom", true } }
	f.groups = { [2] = { { 10, "Classic Dungeons", 1 } }, [114] = {}, [116] = {}, [118] = {}, [120] = {} }
	f.places = { [1] = { 2, 10, "Deadmines", 15, 25, 1, 5 }, [2] = { 2, 10, "Wailing Caverns", 17, 24, 2, 5 }, [3] = { 2, 10, "Shadowfang Keep", 22, 30, 3, 5 }, [4] = { 2, 10, "Blackfathom Deeps", 24, 32, 4, 5 }, [5] = { 2, 10, "The Stockade", 24, 32, 5, 5 },
		[6] = { 2, 10, "Gnomeregan", 24, 38, 6, 5 }, [7] = { 114, 0, "Molten Core", 0, 0, 1, 40 }, [8] = { 116, 0, "Duskwood", 0, 0, 1, 5 }, [9] = { 118, 0, "Warsong Gulch", 0, 0, 1, 10 }, [10] = { 120, 0, "Custom", 0, 0, 1, 0 } }
	local function p(name, class, level, role) return { name = name, class = class, level = level, role = role } end
	f.results = { { name = "Tarok", ids = { 3 }, comment = "Brauchen noch Heiler, dann los", age = 120, welcome = true, people = { p("Tarok", "WARRIOR", 26, "TANK"), p("Bo", "MAGE", 24, "DAMAGER"), p("Lin", "ROGUE", 25, "DAMAGER") } },
		{ name = "Mirelle", ids = { 1, 2, 3 }, age = 340, people = { p("Mirelle", "PRIEST", 23, "HEALER"), p("Kael", "HUNTER", 24, "DAMAGER") } },
		{ name = "Oskar", ids = { 5 }, age = 900, gone = true, people = { p("Oskar", "PALADIN", 27, "TANK"), p("Ina", "WARLOCK", 26, "DAMAGER") } },
		{ name = "Sian'tsu", class = "SHAMAN", level = 24, ids = { 3, 4 }, roles = { healer = true, dps = true }, age = 30, comment = "Heilung oder Schaden" },
		{ name = "Zed", class = "ROGUE", level = 22, ids = { 2 }, roles = { dps = true }, age = 80 }, { name = "Hilda", class = "DRUID", level = 25, ids = { 1, 2, 3, 4, 5 }, roles = { tank = true, healer = true, dps = true }, age = 600, comment = "Alles recht" } }
	local db = K:GetDB("Windows")
	db.groups = ({ haze = "haze", side = "side" })[look] or "card"
	G.openFinder()
	if look == "list" or grouped then
		M.groups.pages[2]:Click()
		for _, row in ipairs(M.groups.places) do if row:IsShown() and row.item.place and row.item.place.id == 3 then row:Click() end end
		M.groups.form.styles[2]:Click()
	else
		M.groups.people[2]:Click()
	end
	for _ = 1, 3 do G.tick() end
	assert(#G.errors == 0, G.errors[1])
end
