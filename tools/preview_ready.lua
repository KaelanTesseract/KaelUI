-- The ready check for the preview: ready-card, -haze, -short, -raid
return function(G, K, M, look)
	G.crewed()
	RAID_CLASS_COLORS.PRIEST = RAID_CLASS_COLORS.PRIEST or { r = 1, g = 1, b = 1 }
	RAID_CLASS_COLORS.WARRIOR = RAID_CLASS_COLORS.WARRIOR or { r = 0.78, g = 0.61, b = 0.43 }
	local raid = look ~= "card"
	READY_CHECK, READY_CHECK_MESSAGE, READY, NOT_READY = "Bereitschaftsabfrage", "%s fragt, ob alle bereit sind.", "Bereit", "Nicht bereit"
	G.inRaid = raid
	for i, name in ipairs({ "Kaelan", "Bruma", "Celest", "Dorgan", "Elwyn", "Faelar", "Grimm", "Hilda", "Ilvara", "Jorek", "Kordan", "Lunaria", "Mirek", "Nerissa", "Oswin", "Pyra", "Quill", "Ragnar", "Selene", "Thoric", "Ulf", "Vesna", "Wulf", "Xara", "Yorick" }) do
		if raid or i <= 5 then G.crew[i] = { name = name, class = ({ "SHAMAN", "WARRIOR", "PRIEST" })[i % 3 + 1], state = (i == 4 or i == 17) and "notready" or i % 4 == 1 and "waiting" or "ready" } end
	end
	K:GetDB("Windows").ready = ({ haze = "haze", short = "short" })[look] or "card"
	K:GetDB("Windows").readyX, K:GetDB("Windows").readyY = 60, -150
	M.ready.name:SetText(READY_CHECK)
	M.ready.yes.Word(READY)
	M.ready.no.Word(NOT_READY)
	ShowReadyCheck("Bruma", 30)
	assert(#G.errors == 0, G.errors[1])
end
