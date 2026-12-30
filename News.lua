-- What each version brought, for the players: shown once after an update (KaelUI_Options/Help.lua), and there to read again.
-- The newest first. Every release needs an entry: tests/help_test.lua compares it with CHANGELOG.md.
-- An entry: { name, text, tab = a page of the settings, or run = a command }, in English; the window translates it.
local K = KaelUI

K.NEWS = {
	{ version = "0.1.4",
		{ "Ankh", "A small picture shows how long until Reincarnation is ready again and how many ankhs you have left. For shamans.", tab = "radar" },
		{ "Resurrections in the raid", "The raid tiles now show at once when somebody is being resurrected, and when the resurrection only waits for a yes.", tab = "group" },
		{ "The auction house reads all prices", "Every time you open the auction house a full scan starts by itself, so the prices are fresh. You can turn it off.", tab = "windows" },
		{ "Craftman's Helper", "With this addon installed, its writs get a page in the auction house, its windows our looks, and it uses our prices.", tab = "windows" },
		{ "Who won the roll", "After you choose, the card stays until the roll is over. Then it shows for a few seconds who got the thing and with what number. A right click closes it sooner.", tab = "windows" },
	},
	{ version = "0.1.3",
		{ "The cheapest way to level a profession", "Open your professions and click \"Cheapest way to level\", or type /kui plan. From the prices you saw last it works out which recipes to make, what to buy and where to learn them. You choose whether what you make is disenchanted, goes to the vendor or to the auction house." },
		{ "Favorites at the auction house", "Right click a thing in the auction house and it is on your list, under \"Favorites\". There you see what it costs now, click it and buy it. The list is the same for all your characters.", tab = "windows" },
		{ "Buy it or make it", "Choose a favorite that can be made, a potion for one, and you see what its materials cost. If they are cheaper than the finished thing, click them and buy them instead." },
		{ "More debuffs in the group", "Party and raid also show harmful effects you can't remove, with their stacks. What you can remove also draws a colored ring.", tab = "group" },
		{ "Skinning in the tooltip", "Point at a beast and the tooltip shows the skinning skill it takes: green if you have it, red if not.", tab = "tips" },
	},
	{ version = "0.1.2",
		{ "Rares", "When a rare comes in sight you hear a sound, see it in 3D and the arrow leads you there. The page lists all rares with a known place: click one and the arrow leads you to where it can stand.", tab = "rares" },
		{ "Fishing spots on the map", "The world map shows many fishing spots from the start, not only those you found yourself. A click sends the arrow.", tab = "fishing" },
		{ "Eleven languages", "KaelUI follows the game's language. You can choose another one under General; it is used after /reload.", tab = "general" },
		{ "Group: ghosts and summons", "The tiles show who has released the spirit, and who is being summoned, has accepted or declined. They also show who is eating or drinking.", tab = "group" },
		{ "Mana of the healers", "A small window shows how much mana each healer has left, and who is drinking. You switch it on under \"Healers and pets\".", tab = "crew" },
		{ "Pets in the group", "Party and raid can show the pets of hunters and warlocks as tiles of their own.", tab = "crew" },
		{ "Help window", "Explains the first steps, where to find things and every command, with a search. Type /kui help, or use the button in the settings under General.", run = "help" },
		{ "What's new after an update", "This window comes up once after each update and explains the new features. You can switch that off at the bottom." },
		{ "Names of friendly players", "Choose their colour over the heads: by class, green, white or one of your own.", tab = "plates" },
		{ "Fixed: the boss in 3D after a dungeon fight", "In dungeons only the text came; now you see the boss too.", tab = "boss" },
		{ "Fixed: the arrow to your mark on the map", "It gave an error every second instead of leading you there." },
	},
	{ version = "0.1.1",
		{ "Professions: to the highest skill", "Open your professions and click \"To the highest skill\" at the top right. The panel shows which gear, enchantments and food you are missing, where they come from and who teaches your next rank." },
		{ "Your effects on every enemy", "The nameplates show your own effects (dots) on all enemies, not only on your target.", tab = "plates" },
		{ "Quests in the experience bar", "The bar can show what your finished quests bring, and all quests in your log. Both are off at first.", tab = "general" },
		{ "Prices in the fishing guide", "Each catch shows its auction price, and \"Best paid\" puts the best waters first. Do a full scan at the auction house for it.", tab = "fishing" },
	},
}

-- Is version a newer than b? ("0.1.10" is newer than "0.1.9")
local function Newer(a, b)
	local x, y = a:gmatch("%d+"), b:gmatch("%d+")
	for _ = 1, 3 do
		local m, n = tonumber(x() or 0), tonumber(y() or 0)
		if m ~= n then return m > n end
	end
	return false
end

-- The versions this player hasn't been told about; whoever has nothing noted comes from the first one, which didn't note it yet.
function K.UnseenNews()
	local seen, list = K:GetShared("news").seen or "0.1.0", {}
	for _, own in ipairs(K.NEWS) do if Newer(own.version, seen) then list[#list + 1] = own end end
	return list
end

function K.SeeNews() K:GetShared("news").seen = K.NEWS[1].version end

-- At login: once where the help is, and what is new.
function K.TellNews()
	local news = K:GetShared("news")
	if not news.hint then
		news.hint = true
		K:Print(K.L["Help and all commands: /kui help"])
	end
	if #K.UnseenNews() == 0 then return end
	if news.off then return K.SeeNews() end
	K:AfterCombat(function() K:Help("news", true) end)
end
