-- The trainer for the preview.
return function(G)
	function UnitName() return "Sian'tsu" end
	function UnitLevel() return 40 end
	function GetProfessions() return 1, nil end
	G.money = 124550
	G.lessonFilter.used = true
	G.lessons = { { "Kettenheilung", "available", 20000, 40, "Wiederherstellung", "Rang 1" }, { "Blitzschlag", "available", 18000, 38, "Elementarkampf", "Rang 7" }, { "Totem der Manaquelle", "available", 14500, 36, "Wiederherstellung", "Rang 2" },
		{ "Kräuterkunde", "available", 1000, 5, "Berufe", nil, true }, { "Reinigen", "unavailable", 26000, 44, "Wiederherstellung", "Rang 2", abilities = { { "Reinigen Rang 1", true } } },
		{ "Flammenschock", "unavailable", 31000, 52, "Elementarkampf", "Rang 5", abilities = { { "Flammenschock Rang 4", false } } }, { "Kettenblitzschlag", "unavailable", 29000, 48, "Elementarkampf", "Rang 3" }, { "Geisterwolf", "used", 2200, 20, "Verstärkung" }, { "Erdschock", "used", 100, 4, "Elementarkampf", "Rang 1" } }
	G.openTrainer()
end
