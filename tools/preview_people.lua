-- Friends and guild for the preview: people-<profile|tabs|side>-<friends|guild>.
return function(G, K, M, look, page)
	G.pals = { { "Jonas", "Jonas#1", "Tarokk", "SHAMAN", 58, "Winterspring", "on" }, { "Mira", "Mira#2", "Lunelle", "PRIEST", 60, "Eastern Plaguelands", "on", "Heilt im Raid" }, { "Bernd", "Bernd#3", "Grimmo", "WARRIOR", 60, "Orgrimmar", "away" },
		{ "Sana", "Sana#4", "Yavara", "DRUID", 47, "Felwood", "on" }, { "Kaya", "Kaya#5", nil, nil, nil, nil, "off" }, { "Lorenz", "Lorenz#6", nil, nil, nil, nil, "off" } }
	G.asking = { "Oskar" }
	G.mates = { { "Aldric", 2, 60, "Gildenmeister", "Stormspire", 1, "Tank im Raid" }, { "Brisa", 8, 60, "Offizier", "Blackrock Mountain", 1, "macht Portale" }, { "Corvin", 4, 59, "Mitglied", "Winterspring", 1 },
		{ "Delphi", 5, 60, "Offizier", "Orgrimmar", 4, "Heilerleitung", "Teilt die Heiler ein" }, { "Enno", 3, 54, "Mitglied", "Un'Goro Crater", 1, "Lederer" }, { "Farah", 9, 60, "Veteran", "Eastern Plaguelands", 5 },
		{ "Gerrit", 1, 52, "Neuling", "Felwood", 1, "Schmied" }, { "Hilda", 2, 60, "Veteran", "", 3, "", "", 1 }, { "Ivo", 8, 41, "Neuling", "", 3, "", "", 40 } }
	G.guild = "Nachtwache"
	G.news = { { newsType = 2, whoText = "Aldric", whatText = "Onyxia" }, { newsType = 3, whoText = "Farah", whatText = "[Schattenklinge]" } }
	GUILD_NEWS_FORMAT2, GUILD_NEWS_FORMAT3 = "%s hat %s besiegt", "%s hat %s erhalten"
	local db = K:GetDB("Windows")
	db.people = look
	M.GuildSays("Raid am Sonntag um 19 Uhr. Bitte Tränke mitbringen.")
	db.guildOff = true
	FriendsFrame:Show()
	if page == "guild" then M.PeopleTab("guild") end
	local name = page == "guild" and "Delphi" or "Lunelle"
	for _, row in ipairs(M.people.rows) do
		if row.entry and row.entry.name == name then
			if look == "profile" then row:Click("LeftButton") end
			row:GetScript("OnEnter")(row)
			break
		end
	end
	GameTooltip:Hide()
	assert(#G.errors == 0, G.errors[1])
end
