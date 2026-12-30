-- Our own buffs in three looks, the tooltips in three looks, and their page in the settings.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
for _, name in ipairs({ "bags", "supplies", "remind", "tips" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local B = {}
H.loadModule("KaelUI_Buffs", B)
local M = {}
H.loadModule("KaelUI_Tooltips", M)
G.start(nil)
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local Style = K.Style

-- Buffs
local row = B.sets.row
check(row and not B.sets.list and row.buff:IsVisible() and row.buff.unit == "player" and row.buff.on, "the row, and only what is chosen is made")
check(row.buff.groups[1].filter == "HELPFUL" and row.debuff.groups[1].filter == "HARMFUL" and #row.buff.groups == 3, "buffs with the weapons' enchantments, debuffs")
local buff, debuff = row.buff.groups[1].buttons[1], row.debuff.groups[1].buttons[1]
check(buff.cancel == "RightButtonUp" and not debuff.cancel, "a right-click takes a buff away")
check(buff.icon and buff.time and buff.bar and buff.count and debuff.width > buff.width, "icon, time, line, count; debuffs are bigger")
check(debuff.bar.barColor[1] == (Style.Color("bad")), "a debuff's line is red")
check(not BuffFrame:IsVisible() and not DebuffFrame:IsVisible(), "the game's own row is away")
check(row.debuff.point[2] == row.buff, "debuffs stand under the buffs")
local db = K:GetDB("Buffs")
db.look = "list"
K:RedrawBuffs()
local list = B.sets.list
check(list.buff:IsVisible() and not row.buff:IsShown() and not row.buff.on, "the list instead of the row")
check(list.buff.groups[1].buttons[1].spell and list.buff.point[2] == list.debuff, "with names, debuffs first")
db.look = "quiet"
K:RedrawBuffs()
local quiet = B.sets.quiet
for _ = 1, 30 do W.update(0.1) end
check(math.abs(quiet.buff.alpha - 0.4) < 0.01 and (quiet.debuff.alpha or 1) == 1, "quiet: buffs pale, debuffs not")
check(not quiet.buff.groups[1].buttons[1].time and quiet.debuff.groups[1].buttons[1].time, "no times under the small ones")
local over = quiet.buff.parent
over.IsMouseOver = function() return true end
for _ = 1, 10 do W.update(0.1) end
check(quiet.buff.alpha == 1, "the mouse wakes them")
db.look = "gone"
K:RedrawBuffs()
check(row.buff:IsShown() and not quiet.buff:IsShown(), "an unknown look is the row")

-- Tooltips
local tips = K:GetDB("Tooltips")
local function parts(tip)
	local shown, line = {}, nil
	for _, f in ipairs(W.frames) do
		if f.kind == "Texture" and f.parent == tip then
			if f.height == 2 then line = f elseif f:IsShown() then shown[#shown + 1] = f end
		end
	end
	return shown, line
end
tips.look = "line"
K:RedrawTooltips()
local shown, line = parts(GameTooltip)
check(GameTooltip.NineSlice.alpha == 0 and #shown == 1 and shown[1].texture:find("tip_flat") and line:IsShown(), "our background with the line")
G.units.target = { reaction = 2, name = "Wolf", level = 5, health = 1, max = 1 }
G.calls_tip[2](GameTooltip, { guid = "wolf" })
check(line.vertexColor[1] == (Style.Color("bad")), "red for what attacks on sight")
G.calls_tip[0](GameTooltip, { hyperlink = "blue" })
check(line.vertexColor[3] == 0.9, "rarity for things")
G.calls_tip[0](GameTooltip, { id = 5 })
G.calls_tip[2](CreateFrame("Frame"), { guid = "wolf" })
check(line.vertexColor[3] == 0.9, "unknown things and other tooltips change nothing")
-- In order: symbol and name, worth as tiles, bonuses, the rest, the small print.
local T = Enum.TooltipDataLineType
local white, green, red = { r = 1, g = 1, b = 1 }, { r = 0, g = 1, b = 0 }, { r = 1, g = 0.12, b = 0.12 }
C_Item.GetItemIconByID = function(item) return item and 135 end
local function hammer(more)
	local data = { type = 0, hyperlink = "blue", lines = {
		{ type = T.ItemName, leftText = "Hammer of the Grand Crusader", leftColor = { r = 0, g = 0.44, b = 0.87 } },
		{ type = T.ItemBinding, leftText = "Soulbound", leftColor = white },
		{ type = T.EquipSlot, leftText = "Two-Hand", rightText = "Mace", leftColor = white, rightColor = white },
		{ type = 0, leftText = "86 - 130 Damage", rightText = "Speed 2.70", leftColor = white, rightColor = white },
		{ type = 0, leftText = "(40.0 damage per second)", leftColor = white },
		{ type = 0, leftText = "+10 Stamina", leftColor = white }, { type = 0, leftText = "+26 Intellect", leftColor = white }, { type = 0, leftText = "+17 Spirit", leftColor = white },
		{ type = T.ItemEnchantmentPermanent, leftText = "Enchanted: Healing Spells +100, Damage Spells +34", leftColor = green },
		{ type = 0, leftText = "Durability 100 / 100", leftColor = white },
		{ type = T.UsageRequirement, leftText = "Requires Level 58", leftColor = red },
		{ type = 0, leftText = "Equip: Increases healing done by up to 135 and damage done by up to 45 for all magical spells and effects.", leftColor = green, wrapText = true },
		{ type = 0, leftText = "A line nobody here knows", leftColor = white },
		{ type = T.SellPrice, leftText = "", price = 71978 },
	} }
	for _, line in ipairs(more or {}) do data.lines[#data.lines + 1] = line end
	return data
end
local function said(list) local all = {} for _, l in ipairs(list) do all[#all + 1] = l[1] .. (l[2] and "=" .. l[2] or "") end return table.concat(all, "|") end
local function tilesOf(tip) local all = {} for _, row in ipairs(M.extras[tip].rows) do if row:IsShown() then for _, t in ipairs(row.tiles) do if t:IsShown() then all[#all + 1] = t.number.text .. " " .. t.word.text end end end end return table.concat(all, ",") end
local text = said(G.fill(GameTooltip, hammer()))
check(text:find("^Hammer of the Grand Crusader|Two%-Hand Mace| "), "name and kind first")
check(tilesOf(GameTooltip) == "10 Stamina,26 Intellect,17 Spirit", "the worth as tiles: " .. tilesOf(GameTooltip))
check(text:find("Healing=+135|Spell damage=+45|Healing +100, Spell damage +34", 1, true), "bonuses, then the enchantment")
local at = 0
for _, part in ipairs({ "Spell damage=", "A line nobody here knows", "86 - 130 Damage=Speed 2.70", "Soulbound", "Durability 100 / 100", "Requires Level 58", "Vendor, for 1=" }) do
	local now = text:find(part, 1, true)
	check(now and now > at, "in order: " .. part)
	at = now or at
end
for i, l in ipairs(GameTooltip.written) do if l[1] == "Requires Level 58" then check(l.color[1] == (Style.Color("bad")), "what is not met stays red") end end
check(M.extras[GameTooltip].icon:IsShown() and GameTooltip.written[1].offset == 42, "room for the symbol")
check(GameTooltip.least and GameTooltip.least > 150, "wide enough for three tiles")
local under = GameTooltipTextLeft2
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
check(under.given == GameTooltipText and not M.extras[GameTooltip].icon:IsShown() and tilesOf(GameTooltip) == "" and GameTooltip.least == 0, "emptied: the game's fonts and width are back")
check(said(G.fill(GameTooltip, { type = 0, hyperlink = "blue", lines = { { type = 0, leftText = "Recipe" }, { type = T.NestedBlock, leftText = "x" } } })) == "Recipe|x", "what the game adds pictures to stays the game's")
-- A line that was a gap or small print in one tooltip is as big as the others in the next.
G.fill(GameTooltip, hammer())
local short = hammer()
for _ = 1, 4 do table.remove(short.lines, 6) end
G.fill(GameTooltip, short)
for i, l in ipairs(GameTooltip.written) do
	if l[1] == "Healing" or l[1] == "Spell damage" or l[1]:find("^Healing %+") then check(math.abs(_G["GameTooltipTextLeft" .. i].font[2] - GameTooltipText.size) < 0.1 and math.abs(_G["GameTooltipTextRight" .. i].font[2] - GameTooltipText.size) < 0.1, "as big as the others: " .. l[1]) end
end
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
local all = true
for i = 2, 20 do local f = _G["GameTooltipTextLeft" .. i] if f and f.font and f.font[2] ~= GameTooltipText.size then all = false end end
check(all, "emptied: every line has the game's size again")
G.stack = 2
text = said(G.fill(GameTooltip, hammer()))
check(text:find("Vendor, for 1=" .. K.UI.Coins(35989), 1, true) and text:find("Vendor, for all 2=" .. K.UI.Coins(71978), 1, true), "a stack: for one and for all")
G.stack = nil
tips.order = "game"
check(#G.fill(GameTooltip, hammer()) == 14, "as in the game, if wanted")
tips.order = "tiles"
text = said(G.fill(GameTooltip, hammer({ { type = 0, leftText = "If you replace this item" }, { type = 0, leftText = "+5 Stamina" } })))
check(text:find("If you replace this item|+5 Stamina", 1, true), "a comparison keeps its order")
G.fill(GameTooltip, { type = 1, lines = { { type = 13, leftText = "Healing Wave", rightText = "Rank 10" }, { type = 0, leftText = "620 Mana", rightText = "40 yd range" }, { type = 0, leftText = "2.5 sec cast" }, { type = 34, leftText = "Heals a friendly target.", wrapText = true } } })
check(tilesOf(GameTooltip) == "620 Mana,40 yd Range,2.5 s Cast" and said(GameTooltip.written):find("Heals a friendly target.", 1, true), "a spell: " .. tilesOf(GameTooltip))
local wolf = { type = 2, guid = "Creature-0-1", lines = { { type = 2, leftText = "Wolf", leftColor = red }, { type = 47, leftText = "Level 56 Humanoid" }, { type = 8, leftText = " - 1/8 Wolf slain" } } }
text = said(G.fill(GameTooltip, wolf))
check(tilesOf(GameTooltip) == "56 Level,1 / 8 Quest" and text:find("1/8 Wolf slain", 1, true), "a creature of a quest")
wolf.guid = "Player-1"
check(said(G.fill(GameTooltip, wolf)) == "Wolf|Level 56 Humanoid| - 1/8 Wolf slain", "players as the game shows them")
check(GameTooltipText.file:find("Light"), "fine letters")
tips.weight = "medium"
K:RedrawTooltips()
check(GameTooltipText.file:find("Medium"), "stronger, if wanted")
tips.weight, tips.look = nil, nil
K:RedrawTooltips()
-- What it takes to skin it
do
	UNIT_SKINNABLE_LEATHER = "Skinnable"
	local before = { GetProfessions, GetProfessionInfo, UnitLevel, UnitCreatureFamily, UnitIsPlayer, UnitPlayerControlled }
	local rank, level, family, owned = 180, 41, nil, false
	GetProfessions = function() if rank then return 4 end end
	GetProfessionInfo = function() return "Skinning", 1, rank, 300, 1, 0, 393, 10 end
	UnitLevel = function() return level end
	UnitCreatureFamily = function() return "x", family end
	UnitIsPlayer = function() return false end
	UnitPlayerControlled = function() return owned end
	local function Tip(id, ...)
		local got
		M.AddSkin({ AddLine = function(_, text, r) got = { text, r } end }, "target", { guid = "Creature-0-5-1-2-" .. id .. "-0000A", lines = { ... } })
		return got and got[1] or nil, got and got[2]
	end
	check(M.SkinSkill(1) == 1 and M.SkinSkill(10) == 1 and M.SkinSkill(15) == 50 and M.SkinSkill(20) == 100 and M.SkinSkill(41) == 205 and M.SkinSkill(-1) == 315, "the skill by the level")
	local words, red = Tip(118)
	check(words == "Skinning 205 (you have 190)" and red == K.Style.Color("bad"), "too little: red, with one's own beside " .. tostring(words))
	level = 30
	words, red = Tip(118)
	check(words == "Skinning 150" and red == K.Style.Color("rep"), "enough: green")
	check(Tip(999999) == nil, "nothing on what can't be skinned")
	family = 1
	check(Tip(999999) == "Skinning 150", "or by its family")
	owned = true
	check(Tip(118) == nil, "not on somebody's pet")
	family, owned = 3, false
	check(Tip(999998) == nil, "spiders have no hide")
	check(Tip(999998, { leftText = "Skinnable" }) == "Skinning 150" and Tip(999998) == "Skinning 150", "what the game says of a corpse is remembered")
	level = H.secret(30)
	check(Tip(118) == nil, "a secret level is left alone")
	level, rank = 30, nil
	check(Tip(118) == nil, "not without the profession")
	tips.skinning = "always"
	check(Tip(118) == "Skinning 150", "unless wanted")
	tips.skinning, rank = "no", 180
	check(Tip(118) == nil, "or not at all")
	tips.skinning = nil
	GetProfessions, GetProfessionInfo, UnitLevel, UnitCreatureFamily, UnitIsPlayer, UnitPlayerControlled = unpack(before, 1, 6)
end
-- The bonuses of things in few words.
for line, want in pairs({
	["Equip: Increases healing done by up to 135 and damage done by up to 45 for all magical spells and effects."] = "Healing +135, Spell damage +45",
	["Equip: Increases damage and healing done by magical spells and effects by up to 23."] = "Damage and healing +23",
	["Equip: Increases damage done by Shadow spells and effects by up to 26."] = "Shadow damage +26",
	["Equip: Improves your chance to hit by 1.0%."] = "Hit chance +1%",
	["Equip: Improves your chance to get a critical strike with spells by 1.5%."] = "Spell critical strike +1.5%",
	["Equip: Increases your chance to Dodge an attack by 1.0%."] = "Dodge +1%",
	["Equip: Restores 8 mana per 5 sec."] = "Mana +8 per 5 sec",
	["Equip: Increased Defense +3."] = "Defense +3",
	["Equip: +40 Attack Power."] = "Attack Power +40",
	["Equip: Increases Spirit by 1,010."] = "Spirit +1010",
	["|cff00ff00Equip: Your spells pierce 6 Magical Resistance.|r"] = "|cff00ff00Spell penetration +6|r",
	["(3) Set: Reduces the cooldown of your Blink spell by 1.5 sec."] = "(3) Set: Blink: cooldown -1.5 sec",
	["Set: Increases healing done by spells and effects by up to 33."] = "Set: Healing +33",
	["Enchanted: Healing Spells +100, Damage Spells +34"] = "Enchanted: Healing +100, Spell damage +34",
}) do check(K.ShortLine(line) == want, line .. " -> " .. tostring(K.ShortLine(line))) end
for _, line in ipairs({ "+10 Stamina", "Durability 100 / 100", "Use: Restores 200 health.", "Equip: Your spellcasts have a 5% chance to energize you for 200 mana.", "",
	"Equip: Increases your pet's stamina by 30 and all spell resistances by 40.", "Equip: Increases movement speed by 40% for 15 seconds.", "Equip: Reduces the duration of effects on you by -10%.",
	"Anlegen: Stellt alle 5 Sek. 8 Punkt(e) Mana wieder her." }) do check(K.ShortLine(line) == nil, "stays: " .. line) end
local texts = { "Equip: Restores 8 mana per 5 sec.", "Equip: Restores 8 mana per 5 sec.", H.secret("x"), "+10 Stamina" }
for i, text in ipairs(texts) do
	local line = GameTooltip:CreateFontString()
	line:SetText(text)
	_G["GameTooltipTextLeft" .. i] = line
end
function GameTooltip:GetName() return "GameTooltip" end
function GameTooltip:NumLines() return 5 end -- (one more than there are)
tips.short = false
G.calls_tip[0](GameTooltip, { hyperlink = "blue" })
check(GameTooltipTextLeft2.text == texts[2], "as in the game, if wanted")
tips.short = true
G.calls_tip[0](GameTooltip, { hyperlink = "blue" })
check(GameTooltipTextLeft2.text == "Mana +8 per 5 sec" and GameTooltipTextLeft1.text == texts[1] and GameTooltipTextLeft3.text == texts[3] and GameTooltipTextLeft4.text == "+10 Stamina" and #G.errors == 0,
	"short in the tooltip, the name and what is kept secret untouched: " .. tostring(G.errors[1]))
for i = 1, 4 do _G["GameTooltipTextLeft" .. i] = nil end
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
check(line.vertexColor[1] == (Style.Color("muted")), "grey again for the next one")
GameTooltip.StatusBar.scripts.OnValueChanged(GameTooltip.StatusBar)
check(GameTooltip.StatusBar.barColor[1] == (Style.Color("rep")), "the health line keeps our green")
GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
check(GameTooltip.anchor == "ANCHOR_NONE", "in the game's place")
tips.place = "mouse"
GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
check(GameTooltip.anchor == "ANCHOR_CURSOR_RIGHT" and GameTooltip.owner == UIParent, "at the mouse")
local size = GameTooltipText.size
tips.look, tips.size = "haze", 1.3
K:RedrawTooltips()
shown, line = parts(GameTooltip)
check(#shown == 1 and shown[1].texture:find("tip_haze") and not line:IsShown() and G.effectTip.asset:find("tip_haze"), "the haze, for effects too")
check(math.abs(GameTooltipText.size / size - 1.3) < 0.01, "bigger text")

-- The page
local O = {}
H.loadModule("KaelUI_Options", O)
O.window:Show()
O.Show("auras")
local page = O.tabs.auras.page
check(page and page.drops, "the page")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
-- Who has a thing
RAID_CLASS_COLORS = RAID_CLASS_COLORS or {}
local has = { { name = "Kael", mine = true, bags = 5, bank = 0, worn = 0, all = 5 } }
function K:WhoHas(id) local all = 0 for _, own in ipairs(has) do all = all + own.all end return id == 77 and has or {}, all end
local data = hammer()
data.id = 77
check(#M.Owners({}, data) == 0, "only in the bags at hand: no line")
has[2] = { name = "Bea", class = "DRUID", bags = 0, bank = 20, worn = 1, all = 21 }
local lines = M.Owners({}, data)
check(#lines == 3 and lines[2].text == "Bea" and lines[2].right == "Bank 20, Worn 1" and lines[3].right == "26", "who, where, and altogether")
local plan = M.ArrangeItem({}, data)
check(plan[#plan].right == "26", "at the end of the tooltip")
check(#M.Owners({ isShopping = true }, data) == 0, "not in the ones to compare with")
for i = 3, 12 do has[i] = { name = "N" .. i, bags = 1, bank = 0, worn = 0, all = 1 } end
check(#M.Owners({}, data) == 10, "not endless")
K:GetDB("Tooltips").owners = false
check(#M.Owners({}, data) == 0, "and it can be hidden")
G.finish()
