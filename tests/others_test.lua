-- The reminder for others: one button for each kind, it names the next one in range, a click gives it to them.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "units", "bags", "supplies", "remind" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local S = H.secret
local NAMES = { [1243] = "Power Word: Fortitude", [21562] = "Prayer of Fortitude", [14752] = "Divine Spirit", [27681] = "Prayer of Spirit", [976] = "Shadow Protection",
	[27683] = "Prayer of Shadow Protection", [974] = "Earth Shield", [19740] = "Blessing of Might", [19742] = "Blessing of Wisdom" }
local before = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) return NAMES[id] or before(id) end
local people, asked = {}, 0 -- unit -> { name, surname, class, role, effects = { [name] = who }, far, away, dead }
local function on(name, old) _G[name] = function(unit, ...) if people[unit] then return old(people[unit], ...) end return ({ UnitIsUnit = false, UnitExists = false })[name] end end
local UnitName_, UnitClass_, UnitDead_ = UnitName, UnitClass, UnitIsDeadOrGhost
on("UnitExists", function() return true end)
on("UnitIsConnected", function() return true end)
on("UnitIsVisible", function(p) return p.away ~= true end)
on("UnitGroupRolesAssigned", function(p) return p.role or "NONE" end)
function UnitIsUnit(a, b) return a == b or people[a] ~= nil and people[a].me == true end
function UnitName(unit) local p = people[unit] if p then return p.name, p.surname end return UnitName_(unit) end
function UnitClass(unit) local p = people[unit] if p then return "Class", p.class end return UnitClass_(unit) end
function UnitIsDeadOrGhost(unit) local p = people[unit] if p then return p.dead == true end return UnitDead_(unit) end
function IsInRaid() return G.raid == true end
function GetNumGroupMembers() local n = 0 for _ in pairs(people) do n = n + 1 end return n end
C_Secrets = { ShouldAurasBeSecret = function() return G.combat == true or G.hush == true end }
GameTooltip.SetSpellByID = function() end
C_Spell.IsSpellInRange = function(spell, unit) assert(type(spell) == "string" and unit) local far = people[unit].far if far == "secret" then return S(true) end return not far end
C_UnitAuras.GetAuraDataBySpellName = function(unit, name, filter)
	asked = asked + 1
	assert(type(name) == "string" and (filter == "HELPFUL" or filter == "HELPFUL|PLAYER") and not C_Secrets.ShouldAurasBeSecret(), "asked wrongly")
	local by = ((people[unit] or G.mine or {}).effects or {})[name]
	return by and (filter == "HELPFUL" or by == "me") and { name = name } or nil
end

local K = G.load()
local B = {}
for _, file in ipairs({ "Needs", "Others", "Choose", "Fight", "Remind" }) do assert(loadfile("KaelUI_Buffs/" .. file .. ".lua"))("KaelUI_Buffs", B) end
G.class = "PRIEST"
G.start()
G.tick()
local db = K:GetDB("Remind")
local FORT = "Power Word: Fortitude"
local function learn(name, ...) G.class = name G.known = { ... } B.ReadBook() end
local function others() B.Look() local list = {} for _, b in ipairs(B.buttons) do if b:IsShown() and b.need.unit then list[#list + 1] = b end end return list end
local function buff(b) people[b.attrs.unit].effects = { [b.attrs.spell] = "me" } end
G.effects = { { FORT }, { "Inner Fire" }, { "Divine Spirit" } }
learn("PRIEST", 1243, 588)
people = { party1 = { name = "Brogar", surname = "Stone", class = "WARRIOR", role = "TANK" }, party2 = { name = "Mira", class = "MAGE" }, party3 = { name = "Tarok", class = "HUNTER", far = true },
	party4 = { name = "Lis", class = "ROGUE", dead = true } }
check(#others() == 0, "no group: nobody else")
G.group = true
local list = others()
local b = list[1]
check(#G.errors == 0 and #list == 1, "one button for one kind: " .. tostring(G.errors[1]))
check(b.attrs.type == "spell" and b.attrs.spell == FORT and b.attrs.unit == "party1", "a click casts it on the first")
check(b.name.text == "Brogar Stone" and b.state.text == "×2", "with the full name, and how many there are: " .. tostring(b.state.text))
buff(b)
b = others()[1]
check(b.attrs.unit == "party2" and b.state.text == "", "then the next one")
people.party2.effects = { ["Prayer of Fortitude"] = "other" }
check(#others() == 0, "somebody's prayer counts; nobody too far, nobody dead")
people.party3.far = "secret"
check(#others() == 0, "a secret range: nobody")
people.party3.far = nil
check(others()[1].attrs.unit == "party3", "one came near")

-- A click that did not reach somebody (behind a wall) doesn't hold up the rest.
people.party1.effects = nil
b = others()[1]
check(b.attrs.unit == "party1", "the first again")
b:GetScript("PostClick")(b, "LeftButton", true)
check(others()[1].attrs.unit == "party1", "the press alone casts nothing: nobody was tried")
b:GetScript("OnEnter")(b)
G.pressed = true
people.party1.effects = { [FORT] = "me" }
check(others()[1].attrs.unit == "party1", "the button is held down: nobody slips under it")
people.party1.effects = nil
G.pressed = false
local tips = 0
local tip = b.Tip
b.Tip = function() tips = tips + 1 return tip() end
b:GetScript("PostClick")(b, "LeftButton", false)
check(others()[1].attrs.unit == "party3", "tried: the next one first")
check(tips == 1, "the words beside the mouse follow: " .. tips)
people.party3.effects = { [FORT] = "me" }
check(others()[1].attrs.unit == "party1", "nobody else left: once more")

local n = asked
G.hush = true
check(#others() == 0 and asked == n, "secret: nothing asked, nothing shown")
G.hush = false
db.others = false
check(#others() == 0, "switched off")
db.others = true
db.othersKinds.fortitude = false
check(#others() == 0, "one kind switched off")
db.othersKinds.fortitude = nil

learn("PRIEST", 1243, 588, 14752, 976)
people.party1.effects, people.party2.effects, people.party3.effects = { [FORT] = "me" }, { [FORT] = "me" }, { [FORT] = "me" }
list = others()
check(#list == 1 and list[1].attrs.spell == "Divine Spirit" and list[1].attrs.unit == "party2", "spirit: not for a warrior; shadow is off by itself")
check(#K:BuffsForOthers() == 3 and K:BuffsForOthers()[3].on == false, "the settings know them")
db.look = "card"
check(others()[1].name.text == "Mira: Divine Spirit", "with the spell where there is room")
db.look = "icons"

-- One earth shield, for a tank.
learn("SHAMAN", 974)
G.effects = { { "Earth Shield" } }
G.mine = {}
list = others()
check(#list == 1 and list[1].attrs.unit == "party1", "earth shield for the tank")
people.party2.effects = { ["Earth Shield"] = "me" }
check(#others() == 0, "somebody has ours already")
people.party2.effects = { ["Earth Shield"] = "other" }
G.mine = { effects = { ["Earth Shield"] = "me" } }
check(#others() == 0, "or we have it ourselves")

-- A paladin's own blessing, the one cast last.
learn("PALADIN", 19740, 19742)
G.effects = {}
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 19742)
people = { party1 = { name = "Brogar", class = "WARRIOR", effects = { ["Blessing of Might"] = "other" } } }
b = others()[1]
check(b and b.attrs.spell == "Blessing of Wisdom" and b.attrs.unit == "party1", "our own blessing, the one cast last")

-- A raid: oneself is one of them.
learn("PRIEST", 1243)
G.raid = true
people = { raid1 = { name = "Kael", class = "PRIEST", me = true }, raid2 = { name = "R2", class = "MAGE" } }
W.fireEvent("GROUP_ROSTER_UPDATE")
check(others()[1].attrs.unit == "raid2", "in a raid, without oneself")
people.raid2.effects = { [FORT] = "me" }
W.fireEvent("UNIT_AURA", "raid2")
G.tick()
local left = 0
for _, one in ipairs(B.buttons) do if one:IsShown() and one.need.unit then left = left + 1 end end
check(left == 0, "somebody's effects changed: looked at again")
K:ShowRemindExample()
check(B.buttons[4]:IsShown() and B.buttons[4].attrs.type == nil and B.buttons[4].name.text == "Brogar", "the example shows one for others, and does nothing")
K:ShowRemindExample()
G.combat = true
W.combat = true
W.fireEvent("UNIT_AURA", "raid2")
B.Look()
check((W.blockedMessages or 0) == 0 and #G.errors == 0, "nothing is touched in a fight: " .. tostring(G.errors[1]))
G.finish()
