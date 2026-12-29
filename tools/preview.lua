-- Writes what the options menu draws, as the mocks see it, for tools/preview.py: luajit tools/preview.lua <out> <page>
local out, tab = arg[1], arg[2]
local G = dofile("tests/lib/world.lua")
dofile("tests/lib/addons.lua")(G)
local H, W = G.H, G.W
G.locale = os.getenv("KAELUI_LOCALE") or "deDE"
local K = G.load()
local on = { { "Questie", true }, { "Questie-Icons", true, group = "Questie" }, { "DBM-Core", true, title = "<DBM Core> Main Core" },
	{ "DBM-VPVEM", false, title = "<DBM Media> Voicepack VEM" }, { "DBM-Dungeons", true, title = "<DBM Mod> Dungeons (Forever)" },
	{ "DBM-Raids-Forever", true, title = "<DBM Mod> Raids (Forever)" }, { "DBM-Raids-Vanilla", false, title = "<DBM Mod> Raids (Vanilla)" },
	{ "AtlasLootForever", true, title = " AtlasLoot Forever [Core]" }, { "KaelUI", true }, { "KaelUI_Options", true, title = "KaelUI - Options", group = "KaelUI" },
	{ "KaelUI_UnitFrames", true, title = "KaelUI - Unit Frames", group = "KaelUI" }, { "TomTom", true }, { "Tool", true, deps = { "LibGone" } } }
for _, n in ipairs({ "Auctionator", "Aurora (DaylightUI Plugin)", "AuroraGuide", "BuffRadar", "BugGrabber", "BugSack", "EasyFind", "ItemTree", "Leatrix Maps", "LFG - How It Should Be", "OneForAll", "QuestieAutomaticArrow", "RareScanner", "SpecKeeper", "WeakAuras", "Zygor" }) do on[#on + 1] = { n, false } end
G.addons(on)
G.ms = { Questie = 0.41, ["DBM-Core"] = 0.18, AtlasLootForever = 0.06, KaelUI = 0.02, KaelUI_UnitFrames = 0.01, TomTom = 0.02 }
G.loadable.KaelUI_Options = function() H.loadModule("KaelUI_Options", {}) end
if not tab:find("^hud") then K:RegisterModule("UnitFrames", { defaults = { scale = 0.72, questsReady = true, questsAll = false } }) end
K:RegisterModule("Bars", { defaults = { fade = { left = "ooc", right = "ooc", middle = "never", menu = "never" }, alpha = 0, delay = 4 } })
if tab == "meter" then K:RegisterModule("Meter", { defaults = { view = "side", ground = "haze", show = "always", rows = 5 } }) end
function K:ArrangeBars() end
if tab == "plates" then K:RegisterModule("Nameplates", { defaults = { size = 1, line = 2, length = 1, color = "attitude", effects = true, friendColor = "own", friendOwn = "7FCCFF", castbar = true } }) end
K:RegisterModule("Chat", { defaults = { scale = 1, fade = "ooc", alpha = 0, delay = 8, whisper = 10 } })
RAID_CLASS_COLORS.SHAMAN = { r = 0, g = 0.44, b = 0.87 }
local look = tab:match("^meter%-(%a+)$")
if tab == "bags" then K:RegisterModule("Bags", { defaults = { look = "shelf", view = "groups", columns = 10, size = 36, scale = 0.85, together = true, bank = true, fresh = 15, binds = true, keys = false } }) end
if tab == "fishing" then K:RegisterModule("Fishing", { defaults = { key = "SPACE", auto = true, lure = "click", sound = true, loot = true, quiet = 0, size = 1, spots = true, share = false } }) function K:FishOthers() return 3, 27 end function GetBindingText() return "Leertaste" end end
if tab == "supplies" then K:RegisterModule("Supplies", { defaults = { kinds = {}, across = 12, size = 1, fade = "never", alpha = 0, delay = 4 } }) end
local pickups = tab:match("^feed%-(%a+)$") -- (feed-plain, feed-cards, feed-haze: the loot list)
local tome = tab == "book" or tab == "rare" or tab == "tomes" or tab == "layer" -- (the card of a library book nearby; the overview; the change of the layer)
local lands, tiny = tab:match("^zone%-(%a+)(%-?)$") -- (zone-haze ...; zone-haze-: a place)
local slain, final = tab:match("^boss%-(%a+)(%-?)$") -- (boss-band ...; boss-band-: the last one)
local radar, inside = tab:match("^radar%-(%a+)(%-?)$") -- (radar-glass, radar-sonar, ...; radar-glass-: in a dungeon)
local rest = tab:match("^away%-(%a+)$") -- (away-fire, away-cover, ...: over the whole screen)
local air = tab:match("^flight%-(%a+)$") or rest -- (flight-line, flight-map, ...: over the whole screen)
if tab == "qol" or tab == "restock" or tab == "helpers" or tab == "feed" or tab == "flight" or tab == "away" or tab == "zone" or tab == "boss" or tab == "radar" or tab == "way" or tab == "books" or tab == "rares" or tab == "rare" or tab == "welcome" or tome or radar or pickups or air or lands or slain then
	for _, name in ipairs({ "bags", "loot", "talk", "helpers" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	if tab == "radar" or radar then
		G.class = "SHAMAN"
		function UnitClass() return "Schamane", "SHAMAN" end
		function UnitPosition() return 0, 0, 0, 1 end
		function GetPlayerFacing() return 0 end
		function GetTotemDuration() end
		C_Spell = C_Spell or {}
		C_Spell.GetSpellTexture = function(id) return ({ [3599] = 135825, [8071] = 136098, [5675] = 136053, [8512] = 136114 })[id] end
		C_Spell.GetSpellDescription = function(id) return (id == 3599 and "an enemy within 20" or "party members within 30") .. " yards" end
	end
	H.loadModule("KaelUI_QoL", G)
end
if tab == "windows" then K:RegisterModule("Windows", { defaults = { vendor = "card", loot = "side", rolls = "haze", talk = "card", character = "card", space = true, edge = "left", scale = 0.9 } }) end
if tab == "mail" then K:RegisterModule("Mail", { defaults = { on = true, look = "split", scale = 0.9 } }) end
if tab == "group" or tab == "crew" then K:RegisterModule("Group", { defaults = { healers = "raid", healersWho = "role", healersMe = true, healersSize = 1, partyPets = "both", raidPets = "both", on = true, party = "tiles", raid = "tiles", partyWay = "auto", raidColumns = 8, partyMana = "all", raidMana = "healer", partyFill = "up", raidFill = "side", partySize = 0.85, raidSize = 0.85, solo = false, heals = true, harm = "mine" } }) end
if tab == "clicks" then
	dofile("tests/lib/units.lua")(G)
	dofile("tests/lib/group.lua")(G)
	dofile("tests/lib/clicks.lua")(G)
	H.loadModule("KaelUI_Group", {})
end
if tab == "procs" then
	K:RegisterModule("Procs", { defaults = { on = true, look = "arcs", color = "kind", icons = true, size = 1, strength = 0.8, when = "always", sound = "none", hideGame = true, free = true, instant = true, faster = true, usable = true, alert = true } })
end
if tab == "remind" then
	G.class = "SHAMAN"
	C_Spell = { GetSpellName = function() end }
	K:RegisterModule("Remind", { defaults = { on = true, look = "icons", names = true, size = 1, when = "always", warn = 2, shield = "talents", elixirs = "each", rivals = {}, foodWhere = "instance", flaskWhere = "raid", elixirWhere = "dungeon", oilWhere = "always", others = true, othersKinds = { fortitude = true, spirit = true, shadow = false } } })
	function K:BuffsForOthers() return { { key = "fortitude", name = "Power Word: Fortitude" }, { key = "spirit", name = "Divine Spirit" }, { key = "shadow", name = "Shadow Protection" } } end
end
if tab == "auras" then
	K:RegisterModule("Buffs", { defaults = { look = "row", size = 1 } })
	K:RegisterModule("Tooltips", { defaults = { look = "line", size = 1, place = "mouse" } })
end
local buffs, tips = tab:match("^buffs%-(%a+)%-(%a+)$") -- (buffs-row-card, buffs-list-line, buffs-quiet-haze)
local world, bags = tab == "nameplates", tab:match("^bags%-(%a+)$") -- (bags-shelf, bags-side, bags-all, bags-bank)
local mail = tab:match("^mail%-(%a+)$") -- (mail-split, mail-side, mail-compact, mail-letter, mail-send, mail-book)
local win = tab:match("^win%-(%a+)$") -- (win-card, win-side, win-haze: vendor, loot and rolls)
local talk, scene = tab:match("^talk%-(%a+)%-(%a+)$") -- (talk-card-quest, talk-side-reward, talk-haze-gossip)
local char, page = tab:match("^char%-(%a+)%-(%a+)$") -- (char-card-gear, char-side-gear, char-haze-standing)
local hud = tab:match("^hud%-(%a+)$") -- (hud-rest, hud-fight, hud-none)
local group, crowd = tab:match("^group%-(%a+)%-(%a+)$") -- (group-tiles-party, group-bars-raid, ...)
local skin = tab == "skin-window" or tab == "skin-menu" or tab == "trade" -- (one of the game's own windows, dressed)
local chart, side = tab:match("^world%-(%a+)%-(%a+)$") -- (world-list-quests, world-cover-read, world-book-read)
local folk, side2 = tab:match("^people%-(%a+)%-(%a+)$") -- (people-profile-guild, people-tabs-friends, people-side-friends)
local market = tab:match("^market%-(%a+)$") -- (market-buy, market-goods, market-sell, market-mine)
local teach = tab == "trainer"
local seen = tab:match("^inspect%-(%a+)$")
local crew = tab:match("^party%-(%a+)$")
local deeds = tab:match("^legacy%-(%a+)$") -- (legacy-card, -haze, -rewards, -tree)
local robe = tab:match("^mog%-(%a+)$") -- (mog-card, -haze, -sets, -times, -name)
local almanac = tab:match("^calendar%-(%a+)$") -- (calendar-card, -haze, -event, -sheet)
local short = tab:match("^macros%-(%a+)$") -- (macros-card, -haze, -icons)
local nag = tab:match("^remind%-(%a+)$") -- (remind-icons, -words, -card, -choose)
local ask = tab:match("^ready%-(%a+)$")
local stable = tab:match("^stable%-(%a+)$")
local finder = tab:match("^finder%-(%a+)$")
local vault = tab:match("^vault%-(%a+)$")
local craft = tab:match("^craft%-(%a+)$") -- (craft-list, craft-profit, craft-enchant)
local spell, half = tab:match("^spell%-(%a+)%-(%a+)$") -- (spell-card-spells, spell-side-talents, spell-tiles-spells)
local food = tab == "food" -- (the bar of consumables with its choice, and the timetable of zeppelins)
local jib = os.getenv("KAELUI_SIGNS") -- (class signs of the addon Jiberish Fabled Icons, in this style)
if jib then
	JiberishIcons = { { GetIdentityIcon = function(_, class)
		local n = ({ WARRIOR = 0, MAGE = 1, ROGUE = 2, DRUID = 3, EVOKER = 4, HUNTER = 5, SHAMAN = 6, PRIEST = 7, WARLOCK = 8, PALADIN = 9 })[class] or 6
		local x, y = n % 5 / 8, math.floor(n / 5) / 8
		return { texCoords = { x, y, x, y + 0.125, x + 0.125, y, x + 0.125, y + 0.125 } }, "jib:" .. jib
	end, mergedStylePacks = { class = { styles = { [jib] = { name = "Fabled Class" } } } } } }
	K.Style.DEFAULTS.classSigns = jib
end
local root, M = (tab == "helpers" or tab == "angler" or tome or lands or radar or slain or pickups or air or robe or deeds or almanac or short or nag or crew or ask or stable or finder or vault or seen or food or teach or market or craft or folk or chart or spell or skin or tab == "map" or look or world or bags or buffs or mail or win or talk or char or group or hud) and UIParent, {}
if nag then
	for _, name in ipairs({ "units", "bags", "supplies", "remind" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Buffs", M)
elseif food then
	dofile("tests/lib/bags.lua")(G)
	dofile("tests/lib/supplies.lua")(G)
	H.loadModule("KaelUI_Supplies", M)
	dofile("tools/preview_food.lua")(G, K, M)
elseif world then
	dofile("tests/lib/units.lua")(G)
	dofile("tests/lib/plates.lua")(G)
	H.loadModule("KaelUI_Nameplates", M)
elseif bags then
	dofile("tests/lib/bags.lua")(G)
	H.loadModule("KaelUI_Bags", M)
	local n = 0
	for id, count in pairs({ [6948] = 1, [1] = 8, [2] = 3, [3] = 1, [4] = 1, [5] = 5, [6] = 7, [7] = 11 }) do
		for i = 1, count do
			n = n + 1
			G.put(n > 16 and (n > 24 and 3 or 1) or 0, n > 24 and n - 24 or n > 16 and n - 16 or n, id, { count = i })
		end
	end
	G.bags[3].size, G.sets[7] = 20, true
	G.put(-1, 1, 8)
	for slot = 1, 9 do G.put(6, slot, ({ 1, 1, 5, 5, 4, 3, 7, 6, 2 })[slot], { count = slot * 7 }) end
	G.put(7, 1, 3)
	G.put(-2, 2, 2)
elseif buffs then
	for _, name in ipairs({ "units", "bags", "supplies", "remind", "tips" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Buffs", M)
	H.loadModule("KaelUI_Tooltips", {})
elseif mail then
	dofile("tests/lib/bags.lua")(G)
	dofile("tests/lib/mail.lua")(G)
	H.loadModule("KaelUI_Mail", M)
	local function sold(name, money, days) G.letter({ sender = "Auktionshaus", subject = "Auktion erfolgreich: " .. name, auction = true, money = money, days = days, bill = { "seller", name, "Tarok", money + 2100, 0, 100, 2200, 0, 0, 0, 1 } }) end
	sold("Schweres Leder", 42000, 29.6)
	G.letter({ sender = "Kael Stonei", subject = "Kräuter für dich", player = true, items = { [1] = 5, [2] = 5, [5] = 1 }, text = "Hallo!\nHier sind die Kräuter von gestern.\nBis später!", days = 27.2 })
	G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Robe des Waldläufers", auction = true, items = { [1] = 4 }, read = true, days = 25 })
	G.letter({ sender = "Tarok", subject = "Heiltränke", player = true, cod = 8000, items = { [1] = 1, [2] = 1 }, days = 2.5 })
	sold("Wolfspelz", 125000, 21)
	G.letter({ sender = "Mira Sonnenwind", subject = "Danke für die Hilfe", player = true, text = "Danke!", read = true, days = 0.7 })
elseif skin or tab == "skins" then
	G.skinned = dofile("tools/preview_skin.lua")()
	if tab == "skin-menu" then G.skinned = dofile("tools/preview_menu.lua")() TESTS_FRAME = W.update end
	C_AddOns.IsAddOnLoaded = C_AddOns.IsAddOnLoaded or function() return false end
	if tab == "trade" then
		dofile("tests/lib/trade.lua")(G)
		G.trade.mine[1], G.trade.mine[2] = { "Copper Ore", 134, 20, 1 }, { "Heavy Silk Bandage", 136, 5, 1 }
		G.trade.theirs[1], G.trade.theirs[2] = { "Sword of the Night Sky", 135, 1, 3 }, { "Robe of the Archmage", 137, 1, 4 }
		G.skinned = { Show = function()
			G.openTrade()
			TradeFrame_SetAcceptState(0, 1)
			for _, b in ipairs({ TradePlayerItem1ItemButton, TradePlayerItem2ItemButton, TradeRecipientItem1ItemButton, TradeRecipientItem2ItemButton }) do b.icon:SetColorTexture(0.3, 0.35, 0.5, 1) end
			for _, f in ipairs(W.frames) do -- (the game's pictures aren't here: a colour for each still seen)
				if f.kind == "Texture" and type(f.texture) == "string" and not f.texture:find("KaelUI") then
					if f.alpha == 0 or f.parent.alpha == 0 then f:Hide() else f:SetColorTexture(0.8, 0.65, 0.2, 1) end
					f.texture = nil
				end
			end
		end }
	end
	H.loadModule("KaelUI_Skins", M)
elseif robe then
	for _, name in ipairs({ "bags", "loot", "talk", "character", "mog" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif deeds then
	for _, name in ipairs({ "bags", "loot", "talk", "character", "legacy" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif almanac then
	for _, name in ipairs({ "bags", "loot", "talk", "character", "calendar" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif short then
	for _, name in ipairs({ "bags", "loot", "talk", "character", "macros" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif chart or folk or craft or market or teach or seen or vault or finder or stable or ask or crew then
	for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif spell then
	for _, name in ipairs({ "bags", "loot", "talk", "character", "spells" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif char then
	for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile("tests/lib/" .. name .. ".lua")(G) end
	H.loadModule("KaelUI_Windows", M)
elseif talk then
	dofile("tests/lib/bags.lua")(G)
	dofile("tests/lib/loot.lua")(G)
	dofile("tests/lib/talk.lua")(G)
	dofile("tests/lib/character.lua")(G)
	for id, name in pairs({ [4] = "Wolfshandschuhe", [7] = "Winterrobe", [1] = "Starker Heiltrank" }) do G.things[id][1] = name end
	H.loadModule("KaelUI_Windows", M)
elseif win then
	dofile("tests/lib/bags.lua")(G)
	dofile("tests/lib/loot.lua")(G)
	dofile("tests/lib/talk.lua")(G)
	dofile("tests/lib/character.lua")(G)
	for id, name in pairs({ [1] = "Starker Heiltrank", [5] = "Runenfaden", [4] = "Stab der Mitte", [7] = "Robe des Hüters", [3] = "Leere Phiole", [6] = "Schwere Handschuhe des Wächters", [2] = "Eisenbarren" }) do G.things[id][1] = name end
	H.loadModule("KaelUI_Windows", M)
	G.wares = { { 1, 4500, 1, 3 }, { 5, 47500, 5 }, { 4, 128000, 1, 1 }, { 2, 1800 }, { 1, 6000 }, { 7, 42000, 1 }, { 3, 20 }, { 6, 31000, 1, nil, false }, { 5, 0, 1, cost = { { 77, 3 } } }, { 3, 90000000 }, { 7, 10, 1, 0 } }
	G.junk = 1
	G.put(0, 1, 2, { count = 9 })
elseif hud then
	dofile("tests/lib/units.lua")(G)
	H.loadModule("KaelUI_UnitFrames", M)
	G.units.player = { health = 4195, max = 4195, power = 4600, mana = 4600, powerMax = 4600, name = "Kael", surname = "Stone", player = true, level = hud == "rest" and 42 or 60 }
	G.class, RAID_CLASS_COLORS.PRIEST = "SHAMAN", RAID_CLASS_COLORS.SHAMAN
	function UnitPowerPercent() return 100 end
	G.resting, G.combat = hud ~= "fight", false
elseif group then
	C_Spell = C_Spell or {}
	C_Spell.GetSpellTexture = C_Spell.GetSpellTexture or function(id) return id end
	for _, name in ipairs({ "IsAltKeyDown", "IsControlKeyDown", "IsShiftKeyDown" }) do _G[name] = _G[name] or function() return false end end
	dofile("tests/lib/units.lua")(G)
	dofile("tests/lib/group.lua")(G)
	H.loadModule("KaelUI_Group", M)
elseif root then -- (the map and the quest list, on the screen itself)
	dofile("tests/lib/" .. (look and "meter" or "map") .. ".lua")(G)
	G.H.loadModule(look and "KaelUI_Meter" or "KaelUI_Map", M)
end
G.start({ version = 1, addons = { profiles = { ["Shamy Heal"] = { Questie = true, Auctionator = true }, ["Feral Tank"] = {}, KaelUI = {} }, assign = { ["Player-1-A"] = "Shamy Heal" },
	chars = { ["Player-1-B"] = { name = "Kael Stonei", class = "DRUID" }, ["Player-1-A"] = { name = "Kael Stone", class = "SHAMAN" }, ["Player-1-C"] = { name = "Kael Fiuff", class = "PRIEST" } } } })
if tab == "clicks" then
	K:SetClick("1", "spell:5187")
	K:SetClick("shift-1", "spell:774")
	K:SetClick("ctrl-1", "spell:8946")
	K:SetClick("alt-1", "spell:2782")
	K:SetClick("ctrl-shift-1", "macro:Dispel")
	for rank = 1, 6 do table.insert(G.book[2][2], { "Lesser Healing Wave", 8000 + rank, "Rank " .. rank, low = rank < 6 }) end
	K:SetClick("ctrl-1", "rank:8003")
	K:SetClick("2", "spell:5187")
	K:SetClick("3", "spell:774")
	K:GetDB("Group").card = "always"
	local only = os.getenv("CLICK_CARD") -- (names, icons or held: the card itself instead of the settings)
	if only == "icons" then K:GetDB("Group").cardLook = "icons" end
	G.held.shift = only == "held"
	K:RedrawClickCard()
	for _, f in ipairs(W.frames) do if f.events and f.events.UPDATE_MACROS and f.events.MODIFIER_STATE_CHANGED then for _, x in ipairs(W.frames) do if x.kind == "Texture" and x.parent == f and tonumber(x.texture) then x.texture = nil x:SetColorTexture(0.3, 0.5, 0.35, 1) end end end end
	K:GetDB("Group").ranks = true
end
if food then
	G.fillFood()
elseif skin then
	G.skinned:Show()
	assert(#G.errors == 0, G.errors[1])
elseif look then
	assert(#G.errors == 0, G.errors[1])
	K:GetDB("Meter").view = look
	K:RedrawMeter()
elseif bags then
	local db = K:GetDB("Bags")
	M.ForgetNew()
	G.fresh["0.1"], G.fresh["0.3"] = true, true
	M.NoteNew()
	db.look, db.view, db.keys = bags == "side" and "side" or "shelf", bags == "all" and "all" or "groups", bags ~= "all"
	M.slotsOpen = true
	if bags == "bank" then
		M.bank.slotsOpen = true
		G.visitBank()
	elseif bags == "chars" or bags == "find" then
		dofile("tools/preview_stock.lua")(G, K, M, bags)
	elseif bags == "side" then -- (the bank from afar)
		G.visitBank()
		G.leaveBank()
		G.now = G.now + 7200
		ToggleAllBags()
		M.ToggleBank()
	elseif bags == "dust" then -- (the list for disenchanting)
		G.disenchants = true
		for id, thing in pairs({ [31] = { "Silver-thread Gloves", 2, 4 }, [32] = { "Greater Adept's Robe", 2, 4 }, [33] = { "Glimmering Buckler of the Owl", 2, 4 }, [34] = { "Runed Ring", 3, 4 }, [35] = { "Blade of the Fallen Sky", 4, 2 } }) do
			G.things[id] = { thing[1], thing[2], thing[3], "", 1 }
			G.put(0, id - 24, id)
		end
		C_Item.GetItemQualityColor = function(q) return unpack(({ [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 } })[q] or { 1, 1, 1 }) end
		db.keys, M.slotsOpen = false, false
		ToggleAllBags()
		assert(#G.errors == 0, G.errors[1])
		K:GetShared("Disenchant")["Item-32"] = false
		wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
		M.dust.Toggle()
		for i, row in ipairs(M.dust.rows) do row.icon:SetColorTexture(i * 37 % 10 / 14 + 0.1, i * 53 % 10 / 14 + 0.1, 0.4, 1) row.icon.texture = nil end
	else
		ToggleAllBags()
	end
	assert(#G.errors == 0, G.errors[1])
	for _, f in ipairs(W.frames) do -- (the game's pictures aren't here: a colour for each)
		if f.where or f.parent == M.bank and f.icon and type(f.icon.texture) == "number" then f.icon:SetColorTexture((f:GetID() * 37 % 10) / 14 + 0.1, (f:GetID() * 53 % 10) / 14 + 0.1, 0.35, 1) f.icon.texture = nil end
	end
	for _, pocket in ipairs(M.bank.strip and M.bank.strip.pockets or {}) do pocket.icon:SetColorTexture(0.45, 0.32, 0.2, 1) pocket.icon.texture = nil end
	for _, pocket in ipairs(M.pockets) do pocket.icon:SetColorTexture(0.45, 0.32, 0.2, 1) pocket.icon.texture = nil end
elseif world then
	local function Put(unit, x, y, data)
		G.plate(unit, data):SetPoint("CENTER", UIParent, "TOPLEFT", x / 1080 * 768, -y / 1080 * 768)
	end
	Put("nameplate1", 960, 420, { health = 72, max = 100, name = "Donnerkopf-Himmelswandler", level = 60, reaction = 2, threat = 3 })
	Put("nameplate2", 800, 330, { health = 88, max = 100, name = "Hyäne", level = 55, reaction = 2, threat = 0 })
	Put("nameplate3", 1130, 350, { health = 41, max = 100, name = "Bärin", level = 57, rank = "elite", reaction = 2, threat = 1 })
	Put("nameplate4", 1120, 520, { health = 100, max = 100, name = "Wolf", level = 56, reaction = 2, threat = 3, mark = 8 })
	Put("nameplate5", 800, 520, { health = 100, max = 100, name = "Tessik", level = 60, reaction = 5, friend = true })
	Put("nameplate6", 790, 440, { health = 100, max = 100, name = "Reh", level = 5, reaction = 4 })
	G.casts.target = { name = "Blitzschlag", id = 1, locked = false }
	G.target(G.units.nameplate1)
	local row = M.extras.effects -- (the game places the icons)
	row:SetSize(56, 41)
	for i, button in ipairs(row.groups[1].buttons) do
		button:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * 30, 0)
		button.time:SetText(i == 1 and "12" or "9")
		button.icon:SetColorTexture(0.75, 0.35 * i, 0.1, 1)
	end
	assert(#G.errors == 0, G.errors[1])
elseif buffs then
	K:GetDB("Buffs").look, K:GetDB("Tooltips").look = buffs, tips
	K:RedrawBuffs()
	K:RedrawTooltips()
	local NAMES = { buff = { { "Macht der Wildnis", "28 m", 0.9 }, { "Arkane Intelligenz", "6 m", 0.4 } }, debuff = { { "Gift", "8 s", 0.5 }, { "Verlangsamt", "4 s", 0.2 } } }
	for _, kind in ipairs({ "buff", "debuff" }) do -- (the game places and fills the icons)
		local row, height = M.sets[buffs][kind], 0
		for g, group in ipairs(row.groups) do
			for i, b in ipairs(group.buttons) do
				b:SetShown(g == 1)
				if g == 1 then
					local layout, info = group.options.layout, NAMES[kind][i]
					local wide = layout.elementWidth > 100
					b:ClearAllPoints()
					b:SetPoint("TOPRIGHT", row, "TOPRIGHT", wide and 0 or -(i - 1) * (layout.elementWidth + layout.elementSpacing), wide and -(i - 1) * (layout.elementHeight + layout.lineSpacing) or 0)
					height = wide and i * (layout.elementHeight + layout.lineSpacing) - layout.lineSpacing or layout.elementHeight
					b.icon:SetColorTexture(0.75, 0.35 * i, 0.1, 1)
					if b.spell then b.spell:SetText(info[1]) end
					if b.time then b.time:SetText(info[2]) end
					b.bar:SetMinMaxValues(0, 1)
					b.bar:SetValue(info[3])
				end
			end
		end
		row:SetSize(1, height)
	end
	dofile("tools/preview_tips.lua")(G, K)
	GameTooltip.StatusBar:SetMinMaxValues(0, 1)
	GameTooltip.StatusBar:SetValue(0.72)
	assert(#G.errors == 0, G.errors[1])
elseif robe then
	dofile("tools/preview_mog.lua")(G, K, M, robe)
elseif deeds then
	dofile("tools/preview_legacy.lua")(G, K, M, deeds)
elseif almanac then
	dofile("tools/preview_calendar.lua")(G, K, M, almanac)
elseif short then
	dofile("tools/preview_macros.lua")(G, K, M, short)
elseif nag then
	dofile("tools/preview_remind.lua")(G, K, M, nag)
elseif crew then
	dofile("tools/preview_party.lua")(G, K, M, crew)
elseif ask then
	dofile("tools/preview_ready.lua")(G, K, M, ask)
elseif stable then
	dofile("tools/preview_mounts.lua")(G, K, M, stable)
elseif finder then
	dofile("tools/preview_groups.lua")(G, K, M, finder)
elseif vault then
	dofile("tools/preview_vault.lua")(G, K, M, vault)
elseif seen then
	dofile("tools/preview_inspect.lua")(G, K, M, seen)
elseif teach then
	dofile("tools/preview_trainer.lua")(G, K, M)
elseif market then
	dofile("tools/preview_market.lua")(G, K, M, market)
elseif craft then
	dofile("tools/preview_crafts.lua")(G, K, M, craft)
elseif folk then
	dofile("tools/preview_people.lua")(G, K, M, folk, side2)
elseif chart then
	dofile("tools/preview_worldmap.lua")(G, K, M, chart, side)
elseif spell then
	dofile("tools/preview_spells.lua")(G, K, M, spell, half)
	assert(#G.errors == 0, G.errors[1])
elseif char then
	function UnitName() return "Kael", "Stone" end
	function UnitClass() return "Schamane", "SHAMAN" end
	C_Item.GetItemQualityColor = function(q) return unpack(({ [2] = { 0.12, 0.9, 0.1 }, [3] = { 0.2, 0.5, 1 }, [4] = { 0.64, 0.21, 0.93 } })[q] or { 1, 1, 1 }) end
	for id, own in pairs({ [1] = { "Wolfshelm", 2, 58, 80, 100 }, [2] = { "Kette der Ahnen", 3, 62 }, [3] = { "Schulterstücke der Erde", 3, 61, 90, 100 }, [15] = { "Winterumhang", 2, 56 }, [5] = { "Kettenhemd des Sturms", 3, 63, 70, 100 },
		[9] = { "Armschienen der Flut", 3, 59, 50, 100 }, [10] = { "Wolfshandschuhe", 2, 55, 18, 100 }, [6] = { "Gürtel des Jägers", 2, 57, 90, 100 }, [7] = { "Beinschützer", 2, 57, 88, 120 }, [8] = { "Stiefel der Tide", 3, 60, 60, 80 },
		[11] = { "Siegelring", 3, 59 }, [12] = { "Ring der Quelle", 2, 54 }, [13] = { "Totemherz", 4, 66 }, [16] = { "Stab der Mitte", 3, 63, 100, 100 }, [4] = { "Leinenhemd", 1, 1 } }) do G.gear[id] = own end
	local names = { HEALTH = "Leben", POWER = "Mana", MOVE = "Tempo", INT = "Intelligenz", SPI = "Willenskraft", STA = "Ausdauer", STR = "Stärke", AGI = "Beweglichkeit", HEAL = "Heilung", CRIT = "Kritisch", SPELL = "Zaubermacht", ARMOR = "Rüstung", DODGE = "Ausweichen", DEF = "Verteidigung" }
	local values = { HEALTH = "4.615", POWER = "4.600", MOVE = "100%", INT = 248, SPI = 131, STA = 190, STR = 62, AGI = 58, HEAL = 612, CRIT = "14%", SPELL = 208, ARMOR = "2.870", DODGE = "6%", DEF = 300 }
	for key in pairs(names) do PAPERDOLL_STATINFO[key] = { updateFunc = function(row) row.Label:SetText(names[key] .. ":") row.Value:SetText(values[key]) return 1 end } end
	local function group(name, ...) local list = {} for _, key in ipairs({ ... }) do list[#list + 1] = { stat = key } end return { categoryName = name, stats = list } end
	PAPERDOLL_STATCATEGORIES = { group("Allgemein", "HEALTH", "POWER", "MOVE"), group("Attribute", "STR", "AGI", "STA", "INT", "SPI"), group("Werte", "CRIT", "SPELL", "HEAL"), group("Abwehr", "DEF", "DODGE", "ARMOR") }
	function GetText(key) return ({ ["4"] = "Neutral", ["5"] = "Freundlich", ["6"] = "Wohlwollend", ["8"] = "Ehrfürchtig", ["2"] = "Feindselig" })[key:match("%d")] end
	local function faction(name, r, low, high, now, war) return { name = name, factionID = 1, reaction = r, currentReactionThreshold = low, nextReactionThreshold = high, currentStanding = now, atWarWith = war, isWatched = name == "Donnerfels" } end
	G.factions = { { name = "Horde", isHeader = true }, faction("Orgrimmar", 6, 9000, 21000, 14200), faction("Donnerfels", 5, 3000, 9000, 7400), faction("Dunkelspeertrolle", 8, 42000, 42000, 42999), { name = "Dampfdruckkartell", isHeader = true }, faction("Beutebucht", 4, 0, 3000, 1200), faction("Blutsegelbukaniere", 2, -6000, -3000, -4000, true) }
	G.skills = { { name = "Berufe", isHeader = true, skillID = 11, parentSkillLineID = 0 }, { name = "Alchemie", rank = 215, maxRank = 300, modifier = 0, parentSkillLineID = 0, skillLineCategoryID = 11 }, { name = "Kräuterkunde", rank = 260, maxRank = 300, modifier = 5, parentSkillLineID = 0, skillLineCategoryID = 11 } }
	G.tokens = { { name = "Schlachtzüge", isHeader = true, isHeaderExpanded = true }, { name = "Zeichen der Tapferkeit", iconFileID = 7, quantity = 40, maxQuantity = 100 }, { name = "Mondsplitter", iconFileID = 8, quantity = 1250, maxQuantity = 0 },
		{ name = "Spieler gegen Spieler", isHeader = true, isHeaderExpanded = true }, { name = "Ehre", iconFileID = 13, quantity = 860, maxQuantity = 2000 }, { name = "Marken der Schlacht", iconFileID = 24, quantity = 0, maxQuantity = 0 } }
	local db = K:GetDB("Windows")
	db.character = char
	K:RedrawWindows()
	G.character(({ gear = "PaperDollFrame", standing = "ReputationFrame", skills = "SkillsFrame", currencies = "TokenFrame", statistics = "StatisticsFrame", sets = "PaperDollFrame", symbols = "PaperDollFrame", titles = "PaperDollFrame", rank = "PVPRankFrame" })[page])
	for id, says in pairs({ [15] = "+3 Alle Werte", [5] = "+100 Gesundheit", [2] = "Healing Spells +11, Damage Spells +4", [9] = "Healing Spells +24", [10] = "Haste +1%", [8] = "Schwaches Tempo", [16] = "Healing Spells +100, Damage Spells +33" }) do
		if G.gear[id] then G.gear[id].charm, G.gear[id].says = 1, "Enchanted: " .. says end
	end
	M.DrawCharacter()
	if page == "titles" then
		G.titles = { { "Gefreiter", true, true }, { "Späher", true, true }, { "der Entdecker", true, true } }
		G.title = 2
		M.character.tabs[6]:Click()
	elseif page == "rank" then
		G.rank = { renownLevel = 3, renownReputationEarned = 1240, renownLevelThreshold = 3000, currentWeekProgressiveMaxLevel = 6, maxLevel = 14 }
		PVP_RANK_NUMBER_AND_TITLE = "Rang %d: %s"
		function GetText() return "Grunzer" end
		M.DrawCharacter()
	elseif page == "sets" or page == "symbols" then
		G.items = { [201] = { "Wolfshelm", 2 }, [202] = { "Brustplatte der Tiefe", 4 }, [203] = { "Siegelring", 3 }, [204] = { "Stab der Mitte", 3 }, [205] = { "Umhang der Glut", 3 },
			[206] = { "Kette der Ahnen", 3 }, [207] = { "Gürtel des Jägers", 2 }, [208] = { "Feuerfeste Handschuhe", 3 }, [209] = { "Totemherz", 4 } }
		G.sets = { [1] = { "Heilung", false, 9, 5, 1, icon = 21, ignored = { [4] = true, [19] = true }, parts = { [1] = { 201, 100001 }, [5] = { 202, -1 }, [15] = { 205, 10003 }, [10] = { 208, 203 },
			[2] = { 206, 100002 }, [11] = { 203, 100011 }, [16] = { 204, 100016 }, [13] = { 209, 100013 }, [6] = { 207, 100006 } } },
			[2] = { "Verstärker", true, icon = 22 }, [3] = { "Feuerschutz", false, 14, 5, 2, icon = 23 } }
		M.character.wear:Click()
		M.ChooseSet(1)
		if page == "symbols" then function GetLooseMacroItemIcons() end M.character.sets.kinds.things:Click() end
	end
	assert(#G.errors == 0, G.errors[1])
	for _, f in ipairs(W.frames) do
		if f.kind == "Texture" and type(f.texture) == "number" then
			local a = f.texture > 900 and 0.12 or 1
			f:SetColorTexture((f.texture * 37 % 10) / 14 + 0.1, (f.texture * 53 % 10) / 14 + 0.1, 0.35, a) f.texture = nil f.vertexColor = nil
		end
	end
elseif talk then
	local glyphs = getmetatable(M.talk.name).__index
	function glyphs:GetStringHeight()
		if (self.text or "") == "" then return 0 end
		local lines, letters = 0, (self.width or 400) / (self.font[2] * 0.375)
		local broken = {}
		for part in (self.text .. "\n"):gmatch("(.-)\n") do
			local now = ""
			for word in part:gmatch("%S+") do
				if #now + #word > letters and now ~= "" then broken[#broken + 1] = now now = "" end
				now = now == "" and word or now .. " " .. word
			end
			broken[#broken + 1] = now
		end
		self.text = table.concat(broken, "\n")
		return #broken * self.font[2] * 1.2
	end
	function UnitName() return "Jägerin Alda" end
	local db = K:GetDB("Windows")
	db.talk = talk
	K:RedrawWindows()
	G.says = { text = "Seid gegrüßt, Reisender. Was führt Euch in den Winterwald?", active = { { title = "Wolfspelze", questID = 1, isComplete = true }, { title = "Ein kalter Pfad", questID = 2 } }, available = { { title = "Winterwölfe", questID = 3 } },
		options = { { name = "Zeigt mir Eure Waren.", icon = 5, orderIndex = 1 }, { name = "Macht diesen Gasthof zu meinem Zuhause.", icon = 6, orderIndex = 2 } } }
	G.q = { title = "Winterwölfe", text = "Die Wölfe werden dreister, seit der Winter kam. Zwei meiner Leute sind nicht von der Jagd zurück.\n\nGeh in den Wald und sorge dafür, dass unsere Wege wieder sicher sind.", goal = "Erlege 8 Winterwölfe und bringe Jägerin Alda 4 dichte Pelze.",
		choices = { 4, 7 }, gifts = { 1 }, money = 12000, xp = 4350 }
	if scene == "gossip" then G.gossip() else G.quest(scene == "reward" and "Reward" or "Detail") end
	if scene == "reward" then M.Choose(1) end
	assert(#G.errors == 0, G.errors[1])
	for _, f in ipairs(W.frames) do
		if f.kind == "Texture" and type(f.texture) == "number" then f:SetColorTexture((f.texture * 37 % 10) / 14 + 0.1, (f.texture * 53 % 10) / 14 + 0.1, 0.35, 1) f.texture = nil f.vertexColor = nil end
	end
elseif win then
	local db = K:GetDB("Windows")
	db.vendor, db.loot, db.rolls = win, win, win
	db.vendorX, db.vendorY = win == "haze" and 60 or 40, -40
	function UnitName() return "Rokhstrom" end
	K:RedrawWindows()
	MerchantFrame:Show()
	M.vendor.rows[2]:Click("LeftButton")
	M.vendor.bar.much:Click()
	function GetCursorPosition() return 760, 600 end
	G.loot({ { 4 }, { 5, 4 }, { 1, 2 }, { 2 }, { money = "12 Silber, 40 Kupfer" } })
	if win == "haze" then LootSlot(4) end
	G.roll(11, 4, true, true)
	G.roll(12, 7, false, true)
	G.drop = { itemHyperlink = "Stab der Mitte", rollInfos = { { state = 0 }, { state = 3 }, { state = 2 }, { state = 4 } } }
	W.fireEvent("LOOT_HISTORY_UPDATE_DROP", 5, 1)
	M.rolls:GetScript("OnUpdate")(M.rolls, 1)
	assert(#G.errors == 0, G.errors[1])
	for _, f in ipairs(W.frames) do
		if f.kind == "Texture" and type(f.texture) == "number" then f:SetColorTexture((f.texture * 37 % 10) / 14 + 0.1, (f.texture * 53 % 10) / 14 + 0.1, 0.35, 1) f.texture = nil f.vertexColor = nil end
	end
elseif mail then
	local db = K:GetDB("Mail")
	db.look = (mail == "letter" or mail == "send") and "compact" or mail
	local glyphs = getmetatable(M.window.sum).__index
	function glyphs:GetStringHeight() local _, n = (self.text or ""):gsub("\n", "") return (self.text or "") ~= "" and (n + 1) * self.font[2] * 1.2 or 0 end
	MailFrame:Show()
	if mail == "send" then
		M.window.tabs.send:Click()
		G.sendItems = { [1] = 1, [2] = 5 }
		M.send.to:SetText("Kael Stonei")
		M.send.gold:SetText("3")
		M.Draw()
		G.known = { { "Kaldra Sturm", 3 }, { "Kaya", 4 }, { "Karim Eisen", 3 } }
		M.send.to.text = "ka"
		M.send.to.scripts.OnTextChanged(M.send.to, true)
	elseif mail == "book" then
		db.look = "split"
		local n = 0
		for _, l in ipairs({ { "sold", "Schweres Leder (20)", 42000 }, { "post", "Kael Stonei", -60 }, { "bought", "Heiltrank (5)", -12500 }, { "sent", "Kael Stonei", -50000, true }, { "paid", "Tarok", -8000 }, { "got", "Mira Sonnenwind", 10000 }, { "sold", "Robe des Waldläufers", 1250000 }, { "sold", "Wolfspelz (12)", 9600 }, { "bought", "Kolben", -90000 }, { "sold", "Leder (20)", 31000 }, { "sold", "Leder (20)", 31000 } }) do
			n = n + 1
			K:GetShared("Mail").book[n] = { t = G.now - 90000 + n * 7300, who = UnitGUID("player"), k = l[1], n = l[2], m = l[3], own = l[4] }
		end
		M.window.tabs.book:Click()
	elseif mail ~= "compact" then
		M.Open(M.Read(mail == "split" and 1 or 2))
	end
	assert(#G.errors == 0, G.errors[1])
	for _, f in ipairs(W.frames) do -- (the game's pictures aren't here: a colour for each)
		if f.kind == "Texture" and type(f.texture) == "number" then f:SetColorTexture((f.texture * 37 % 10) / 14 + 0.1, (f.texture * 53 % 10) / 14 + 0.1, 0.35, 1) f.texture = nil end
	end
elseif hud then
	G.tick()
	G.combat = hud == "fight"
	W.fireEvent("PLAYER_UPDATE_RESTING")
	if hud == "water" then
		G.timers.BREATH, G.timers.EXHAUSTION = 54000, 12000
		W.fireEvent("MIRROR_TIMER_START", "BREATH", 54000, 60000, -1, 0, "Atem", 0)
		W.fireEvent("MIRROR_TIMER_START", "EXHAUSTION", 12000, 60000, -1, 0, "Erschöpfung", 0)
	end
	G.tick()
	assert(#G.errors == 0, G.errors[1])
elseif group then
	for class, c in pairs({ WARRIOR = { 0.78, 0.61, 0.43 }, HUNTER = { 0.67, 0.83, 0.45 }, MAGE = { 0.25, 0.78, 0.92 }, PALADIN = { 0.96, 0.55, 0.73 }, ROGUE = { 1, 0.96, 0.41 }, WARLOCK = { 0.53, 0.53, 0.93 } }) do
		RAID_CLASS_COLORS[class] = { r = c[1], g = c[2], b = c[3] }
	end
	K:GetDB("Group")[crowd] = group
	K:GetDB("Group").healers, K:GetDB("Group")[crowd .. "Pets"] = "both", "both"
	if arg[3] then K:GetDB("Group").partyWay, K:GetDB("Group").raidColumns = arg[3], tonumber(arg[4]) end
	K:ShowGroupExample(crowd)
	for _, f in ipairs(W.frames) do -- (the game's pictures aren't here: a colour for each)
		if f.kind == "Texture" and tostring(f.texture):find("Icons") then f:SetColorTexture(0.25, f.texture:find("Poison") and 0.3 or 0.55, 0.3, 1) f.texture = nil end
	end
	assert(#G.errors == 0, G.errors[1])
elseif root then
	local _, y = K:QuestListPlace()
	ObjectiveTrackerFrame:ClearAllPoints()
	local s = ObjectiveTrackerFrame.scale
	ObjectiveTrackerFrame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", K.Style.Scale(-M.MARGIN) / s, y / s)
	MinimapCluster:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
	for i = 1, 9 do G.addonButton("LibDBIcon10_" .. i) end
	M.CollectButtons()
	M.symbol:Click()
end
C_CVar = { GetCVarBool = function() return false end }
if tab == "map" then QueueStatusButton:Show() for _, name in ipairs({ "PickMount", "PickPet", "PickToy", "PickBook", "PickLayer", "PickFish" }) do K[name] = function() end end K:RedrawMountButton() if os.getenv("UNFOLD") then M.window:Hide() M.symbol.IsMouseOver = function() return true end M.symbol.scripts.OnEnter(M.symbol) W.update(0.4) end if os.getenv("FOLDED") then M.window:Hide() end end
if tab == "clicks" and os.getenv("CLICK_CARD") then
	for _, f in ipairs(W.frames) do if f.events and f.events.UPDATE_MACROS and f.events.MODIFIER_STATE_CHANGED then root = f end end
end
local function Figures() -- (models cannot be drawn here: a picture stands for the character)
	local create = CreateFrame
	function CreateFrame(kind, ...)
		local frame = create(kind, ...)
		if kind == "ModelScene" then
			local figure = frame:CreateTexture(nil, "ARTWORK")
			figure:SetTexture("figure")
			figure:SetAllPoints(frame)
		end
		return frame
	end
end
if tab == "welcome" then
	Figures()
	C_AddOns.IsAddOnLoaded = function(name) return name == "Bagnon" end
	C_AddOns.GetAddOnEnableState = function() return 2 end
	HEALTH, SPELL_STAT1_NAME, SPELL_STAT3_NAME, SPELL_STAT4_NAME = "Gesundheit", "Stärke", "Ausdauer", "Intelligenz"
	function UnitLevel() return 60 end
	function UnitStat(_, i) return ({ 62, 71, 214, 338 })[i] end
	function UnitHealthMax() return 4615 end
	function UnitPowerMax() return 4600 end
	function GetInventoryItemTexture(_, i) return 1000 + i end
	function GetInventoryItemQuality(_, i) return i % 3 + 2 end
	C_Item.GetItemQualityColor = function(q) local c = ({ 0, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 } })[q] return c[1], c[2], c[3], "ffffffff" end
	KaelUIDB.welcome = true
	K:Welcome()
	root = K.Options.welcome
	root.pages[tonumber(os.getenv("WELCOME") or 1)].chip:Click()
	for _ = 1, 60 do
		G.now = (G.now or 0) + 0.05
		W.update(0.05)
	end
end
if tab:match("^help-") then -- (help-start, help-where, help-commands, help-news, help-report, help-update)
	getmetatable(UIParent:CreateFontString()).__index.GetStringHeight = function(own) -- (about: how the words will wrap)
		local _, letters = (own.text or ""):gsub("[^\128-\191]", "")
		return letters == 0 and 0 or math.ceil(letters / ((own.width or 700) / (own.font[2] * 0.4))) * own.font[2] * 1.2
	end
	local page = tab:match("%-(%a+)$") or "start"
	K:GetShared("news").seen = nil
	K:Help(page == "update" and "news" or page, page == "update")
	root = UIParent
end
if not root then K:OpenOptions(tab) end
local O = tab ~= "welcome" and not tab:match("^help-") and K.Options or nil
if O then -- (the pages of the modules not loaded here: empty, for the chips)
	local names = { bars = "Action bars", plates = "Nameplates", meter = "Damage and threat", procs = "Procs", group = "Party and raid", crew = "Healers and pets", clicks = "Healing by click", remind = "Missing buffs", auras = "My buffs",
		supplies = "Consumables", restock = "Supplies to restock", windows = "Windows", bags = "Bags", mail = "Mail", skins = "The game's windows", chat = "Chat", tips = "Tooltips", qol = "Quality of Life", flight = "Flight", feed = "Loot list", zone = "Zone names", boss = "Bosses", radar = "Totem radar", way = "Quest arrow", books = "Library books", rares = "Rares" }
	for _, group in ipairs(O.GROUPS) do
		for _, own in ipairs(group) do
			if not O.tabs[own[1]] then O.AddTab(own[1], K.L[names[own[1]]], function(page) page.Refresh = function() end end) end
		end
	end
	for i = #O.strip, 1, -1 do O.strip[i] = nil end
	O.Show(tab)
	if os.getenv("KAEL_FIND") then
		O.search:SetText(os.getenv("KAEL_FIND"))
		local changed = O.search:GetScript("OnTextChanged")
		if changed and not O.found:IsShown() then changed(O.search) end
	end
end
local page = O and O.tabs[tab].page
if tab == "addons" then for _, r in ipairs(page.list.rows) do if r.item and r.item.group and r.item.group.title == "DBM" then r:Click() break end end end
if tab == "profiles" then
	C_SpecializationInfo = { GetActiveSpecGroup = function() return 1 end, GetCombatConfigIDForSpecGroup = function() return 5 end }
	C_Traits = { GetConfigInfo = function() return { treeIDs = { 7 } } end, ConfigHasStagedChanges = function() return false end,
		GetGroupDisplayInfoByTreeID = function() return { { groupID = 11, displayName = "Elementarkampf" }, { groupID = 12, displayName = "Verstärkung" }, { groupID = 13, displayName = "Wiederherstellung" } } end,
		GetGroupCurrencyInfo = function() return { { traitNodeGroupID = 13, currencyInfos = { { spent = 31 } } } } end }
	K.Profiles.Add("Heilen")
	K.Profiles.SetTree(13, "Heilen")
	page.Refresh()
end
if tab == "characters" then page.profiles.rows[1]:Click() end

if tab == "qol" then K:GetDB("QoL").sell, K:GetDB("QoL").quests, K:GetDB("QoL").flights = true, true, true page.Refresh() end
if tab == "restock" then
	local list = K:RestockList()
	for i, own in ipairs({ { 5, 20 }, { 1, 100 }, { 3, 5 } }) do list[i] = { id = own[1], count = own[2] } end
	page.Refresh()
end
if rest then
	MovieFrame:Hide()
	K:GetDB("Away").look = rest
	G.now, G.spot, G.area = 100, "Darrowmere Lake", "Western Plaguelands"
	Figures()
	W.fireEvent("ENCOUNTER_END", 5, "General Drakkisath", 1, 5, 1)
	W.fireEvent("CHAT_MSG_SYSTEM", "You are now Honored with Argent Dawn.")
	W.fireEvent("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format("|Hitem:1|h[Hammer of the Grand Crusader]|h"))
	K:ShowAway()
	for _ = 1, 60 do
		G.now = G.now + 0.05
		W.update(0.05)
	end
	root = G.awayStage
elseif air then
	K:GetDB("QoL").view = air
	G.facing = 1
	G.now = 100
	K:ShowFlight()
	local when = tonumber(arg[3]) or 9
	for _ = 1, when * 20 do
		G.now = G.now + 0.05
		W.update(0.05)
	end
	root = G.stage
end
if pickups then
	K:GetDB("Feed").look, K:GetDB("Feed").others = pickups, "all"
	K:RedrawFeed()
	K:ShowFeedExample()
end
if slain then
	strlenutf8 = strlenutf8 or function(s) return #s:gsub("[\128-\191]", "") end
	K:GetDB("Boss").look = slain
	K:RedrawBoss()
	local create = CreateFrame
	function CreateFrame(kind, ...) -- (models cannot be drawn here: a faint box stands for the boss)
		local frame = create(kind, ...)
		if kind == "ModelScene" then
			local box = frame:CreateTexture(nil, "BACKGROUND")
			box:SetColorTexture(1, 0.45, 0.2, 0.25)
			box:SetAllPoints(frame)
		end
		return frame
	end
	K:ShowBossExample(final == "-")
	W.update(tonumber(arg[3]) or 2)
end
if radar then
	K:GetDB("Radar").look = radar
	if inside == "-" then
		function UnitPosition() end
		function GetTotemDuration() return {} end
		function GetTotemInfo(slot) return true, "", GetTime() - slot * 22, 120, 1, 1, ({ 3599, 8071, 5675, 8512 })[slot] end
		for slot = 1, 4 do W.fireEvent("PLAYER_TOTEM_UPDATE", slot) end
		G.radarReach.Look = function(totems) for slot, totem in pairs(totems) do totem.near = slot ~= 3 if slot == 4 then totem.near = nil end end end -- (one too far, one not certain)
		G.radarReach.Walk = function() end
	else
		K:ShowRadarExample()
	end
	W.update(tonumber(arg[3]) or 5)
end
if tab == "book" then K:ShowBookExample() end
if tab == "rare" then K:ShowRareExample() end
if tab == "layer" then
	function GetCursorPosition() return 400, 700 end
	C_GuildInfo = C_GuildInfo or {}
	C_GuildInfo.GuildRoster = function() end
	local mates = { "Berta Kahl", "Carl Moor", "Zoe Winter" }
	function GetRealZoneText() return "Winterspring" end
	function GetNumGuildMembers() return #mates end
	function GetGuildRosterInfo(i) return mates[i], "", 1, 60, "", "Winterspring", "", "", true, 0, "", 0, 0, false, false, 0, "g" .. i end
	getmetatable(UIParent:CreateFontString()).__index.GetStringHeight = function(own) return math.max(1, math.ceil(#(own.text or "") / 46)) * 18 end
	K:PickLayer()
end
if tab == "angler" then dofile("tools/preview_fishing.lua")(G, K) end
if tab == "tomes" then
	C_Item.GetItemIconByID = function() return "Interface\\AddOns\\KaelUI\\media\\ui\\map_book" end
	C_Map.GetMapInfo = function(id) return { mapType = 3, name = "Westfall", parentMapID = 0 } end
	C_QuestLog.IsQuestFlaggedCompleted = function(id) return id % 3 == 0 end
	function GetCursorPosition() return 400, 700 end
	K:PickBook()
end
if lands then
	K:GetDB("Zone").look = lands
	K:RedrawZone()
	K:ShowZoneExample(tiny == "-")
	W.update(tonumber(arg[3]) or 1.5)
end
if tab == "helpers" then
	local db = K:GetDB("QoL")
	db.flights, db.wear = true, true
	function GetInventoryItemDurability(slot) if slot == 1 then return 18, 100 end end
	K:GetShared("Flights")["Alpha > Beta"] = 154
	TakeTaxiNode(2)
	G.taxi = true
	G.tick()
	G.now = G.now + 60
	G.tick()
	W.fireEvent("UPDATE_INVENTORY_DURABILITY")
end

for _, f in ipairs(W.frames) do -- (what the game hides from addons, the picture shows)
	f.text = H.reveal(f.text)
	for i, value in ipairs(f.args or {}) do f.args[i] = H.reveal(value) end
end
if tab == "clicks" and arg[3] then O.tabs.clicks.page.drops[tonumber(arg[3])]:Click() end -- (a list open)
local rects = {}
local function scaleOf(f) -- (screen pixels, of 1080, in one of the frame's units)
	local s = 1080 / 768
	while f do s = s * (f.scale or 1); if f.ignoreParentScale then break end; f = f.parent end
	return s
end
local rect
local function filled(f) -- (a status bar: how far it is filled)
	local l, t, r, b = rect(f)
	local part = (H.reveal(f.value) - (f.low or 0)) / ((H.reveal(f.high) or 1) - (f.low or 0))
	if f.orientation == "VERTICAL" then return l, b - (b - t) * part, r, b end
	return l, t, l + (r - l) * part, b
end
function rect(f)
	if f.fillOf then return filled(f.fillOf) end
	if root and not f.point and f.kind == "FontString" then return 0, 0, 0, 0 end
	if f == UIParent then return 0, 0, 1920, 1080 end
	if rects[f] then return unpack(rects[f]) end
	if not f.point then return rect(f.parent) end
	if f.point[1] == "ALL" then return rect(f.point[2]) end
	local z = scaleOf(f)
	local w, h = f.width and f.width * z, f.height and f.height * z
	if f.kind == "FontString" then
		w = w and w > 0 and w or nil
		h = h or f.font and f.font[2] * 1.2 * z or 0
	end
	local l, t, r, b, cx, cy
	for _, p in ipairs(f.points) do
		local name, to, toName, x, y = unpack(p)
		local L, T, R, B = rect(to)
		local ax = toName:find("LEFT") and L or toName:find("RIGHT") and R or (L + R) / 2
		local ay = toName:find("TOP") and T or toName:find("BOTTOM") and B or (T + B) / 2
		ax, ay = ax + x * z, ay - y * z
		if name:find("LEFT") then l = ax elseif name:find("RIGHT") then r = ax else cx = ax end
		if name:find("TOP") then t = ay elseif name:find("BOTTOM") then b = ay else cy = ay end
	end
	if not w and not (l and r) then w = not f.GetStringWidth and 0 or f:GetStringWidth() * z * (f.font and f.font[2] / 17 or 1) * 0.9 end
	if l and r then w = r - l end
	if t and b then h = b - t end
	h = h or 0
	l = l or r and r - w or cx - w / 2
	t = t or b and b - h or cy - h / 2
	rects[f] = { l, t, l + w, t + h }
	return l, t, l + w, t + h
end
local file = io.open(out, "w")
local function color(c, f)
	local pale = 1
	while f do pale = pale * (H.reveal(f.alpha) or 1); f = f.parent end
	if c then c = { H.reveal(c[1]), H.reveal(c[2]), H.reveal(c[3]), H.reveal(c[4]) } end
	return c and ("%.3f,%.3f,%.3f,%.3f"):format(c[1], c[2], c[3], (c[4] or 1) * ((group or air or tab == "map") and pale or 1)) or ""
end
local depth = function(f) if (slain or radar) and f and f.parent and f.parent.frameLevel then return 100 + f.parent.frameLevel end local n = 0; while f do n = n + 1 + (char and f.parent and f.strata == "DIALOG" and 50 or 0); f = f.parent end return n end -- (a panel over the character)
local all = {}
for i, f in ipairs(W.frames) do
	local up = f
	while up and up ~= (root or O.window) and not (tab == "profiles" and up == K.treeMessage) do up = up.parent end
	if up and f:IsVisible() and not (f.kind == "FontString" and not f.font or root and f.parent == M.holder and f.kind == "Texture") and (f.alpha or 1) > 0 and (f.kind == "Texture" and f.texture ~= "blizzard" and not f.fillOf or f.kind == "StatusBar" and (H.reveal(f.value) or 0) > 0 or f.kind == "FontString" and (f.text or f.format)) then all[#all + 1] = { f, depth(f) * 2 + (f.kind == "FontString" and 1 or hud and f.kind == "Texture" and f.parent.kind == "StatusBar" and f.point and f.point[1] == "ALL" and -3 or 0), i } end
end
table.sort(all, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
if os.getenv("KAELUI_DESIGN") then -- (its pictures lie on several layers of one frame)
	local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
	for _, e in ipairs(all) do e[2] = (e[1].kind == "Texture" or e[1].kind == "FontString") and (depth(e[1].parent) * 100 + (LAYERS[e[1].layer or "OVERLAY"] or 3) * 10 + (e[1].kind == "FontString" and 5 or e[1].sub or 0)) or e[2] * 100 end
	table.sort(all, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
end
if air then -- (lines, turned pictures and shades too, in the order of their layers)
	all = {}
	local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
	for i, f in ipairs(W.frames) do
		local up, deep = f, 0
		while up and up ~= root do up, deep = up.parent, deep + 1 end
		if up and f:IsVisible() and (f.kind == "Texture" and f.texture or f.kind == "Line" or f.kind == "FontString" and f.text) then
			all[#all + 1] = { f, deep * 10 + (LAYERS[f.layer or "OVERLAY"] or 3), i }
		end
	end
	table.sort(all, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
end
for _, e in ipairs(all) do
	local f = e[1]
	if f.kind == "Line" then
		local z = scaleOf(f)
		local L, T = rect(f.from[2])
		file:write(table.concat({ "line", L + f.from[3] * z, T - f.from[4] * z, L + f.to[3] * z, T - f.to[4] * z, f.thickness * z, color(f.vertexColor, f), "" }, "\t"), "\n")
	elseif (air or os.getenv("KAELUI_DESIGN")) and f.kind == "Texture" and f.gradient then
		local l, t, r, b = rect(f)
		local c, d, way = unpack(f.gradient)
		file:write(table.concat({ "shade", l, t, r, b, way, color({ c.r, c.g, c.b, c.a }, f), color({ d.r, d.g, d.b, d.a }, f) }, "\t"), "\n")
	elseif air and f.kind == "Texture" and type(f.texture) == "number" then
		local l, t, r, b = rect(f)
		file:write(table.concat({ "tile", l, t, r, b, f.texture - 7000, color({ 0.36, 0.44, 0.38, 1 }, f), table.concat({ rect(f.masks[1]) }, ",") }, "\t"), "\n")
	else
	local l, t, r, b = rect(f)
	if f.kind == "StatusBar" then
		l, t, r, b = filled(f)
		if (r - l) * (b - t) > 0.5 then file:write(table.concat({ "tex", l, t, r, b, "", color(f.barColor, f), "" }, "\t"), "\n") end
	elseif f.kind == "Texture" then
		local shape = type(f.texture) == "string" and f.texture:match("([%w_]+)$") or ""
		local g = f.gradient and "grad" or shape
		if type(f.texture) == "string" and f.texture:find("^jib") then g = f.texture .. ":" .. table.concat({ f.texCoord[1], f.texCoord[2], f.texCoord[7], f.texCoord[8] }, ":") end
		file:write(table.concat({ "tex", l, t, r, b, g, color(f.vertexColor or f.color, f),
			f.masks and tostring(f.masks[1].texture):find("radar_disc") and "round" .. table.concat({ rect(f.masks[1]) }, ",") or f.rotation or "" }, "\t"), "\n")
	else
		file:write(table.concat({ "txt", l, t, r, b, math.floor(f.font[2] * (root and scaleOf(f) or 1) + 0.5) .. (tostring(f.font[1]):find("ExtraLight") and "x" or f.font[1] == STANDARD_TEXT_FONT and "f" or tostring(f.font[1]):find("Light") and "l" or tostring(f.font[1]):find("Regular") and "r" or "") .. (f.justifyH == "LEFT" and "" or "C") .. (f.point[1]:find("RIGHT") and #f.points == 1 and "R" or "") .. ((f.width or 0) > 0 and f.wordWrap ~= false and "W" or ""), color(f.textColor, air and f), (tostring(f.text or f.format:format(unpack(f.args))):gsub("\n", " \v "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t ?", "")) }, "\t"), "\n")
	end
end
end
file:close()
