-- The ankh of a shaman: ready, waiting, kept secret in a fight, and the settings.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local S = H.secret
local known, ankhs, wait, hidden = true, 3, {}, false
local bound, enabled, later = nil, nil, {}
function UnitClass() return "Shaman", "SHAMAN" end
function GetTotemDuration() end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function(id) return id == 20608 and known end
C_Spell.GetSpellTexture = function() return 9 end
C_Spell.GetSpellCooldown = function(id)
	local w = wait[id]
	if hidden then return { startTime = S(1), duration = S(2), isActive = S(w ~= nil), isOnGCD = S(false) } end
	return { startTime = w and w.start or 0, duration = w and w.lasts or 0, isActive = w ~= nil, isOnGCD = w ~= nil and w.gcd or false }
end
C_Spell.GetSpellCooldownDuration = function(id, ignore) assert(ignore == true) return wait[id] and { of = id } or nil end
C_Item.GetItemCount = function(id) assert(id == 17030) return ankhs end
C_StringUtil = { CreateNumericRuleFormatter = function() return { SetBreakpoints = function() end, AddBreakpoint = function() end } end }
Enum.NumericRuleFormatRounding = Enum.NumericRuleFormatRounding or { Up = 1, Nearest = 2 }
C_DurationUtil = { CreateDurationTextBinding = function()
	return { SetFormatter = function() end, SetFontString = function() end, SetDuration = function(_, d) bound = d end, SetEnabled = function(_, v) assert(type(v) == "boolean") enabled = v end }
end }
G.now = 1000
H.loadModule("KaelUI_QoL", {})
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local after = C_Timer.After
C_Timer.After = function(s, fn) if s > 100 then later[#later + 1] = { s, fn } else after(s, fn) end end
local db, tile = K:GetDB("Ankh"), K:MoverFrame("ankh")
local function look() W.fireEvent("SPELL_UPDATE_COOLDOWN") end
look()
check(tile:IsShown() and tile.count.text == 3 and not tile.time:IsShown() and enabled == false, "ready: the picture and three ankhs")
wait[21169] = { start = 990, lasts = 3600 }
look()
check(tile.time:IsShown() and bound.of == 21169 and enabled, "used: the game counts the time down")
check(#later == 1 and later[1][1] == 3590.5, "it looks again when the hour is over")
look()
check(#later == 1, "asked for once only")
hidden = true
look()
check(tile.time:IsShown(), "secret in a fight: what was known stays")
hidden, wait = false, {}
later[1][2]()
check(not tile.time:IsShown() and enabled == false, "ready again")
wait[20608] = { start = 1000, lasts = 1.5, gcd = true }
look()
check(not tile.time:IsShown(), "the short wait after any spell doesn't count")
wait = {}
ankhs = 0
W.fireEvent("BAG_UPDATE_DELAYED")
check(tile.count.text == 0, "no ankh left")
db.show = "waiting"
K:RedrawAnkh()
check(not tile:IsShown(), "only while it isn't ready")
wait[20608] = { start = 1000, lasts = 3600 }
look()
check(tile:IsShown() and tile.time:IsShown(), "now it is waiting")
db.show = "no"
K:RedrawAnkh()
check(not tile:IsShown(), "not at all")
db.show, known = "always", false
K:RedrawAnkh()
check(not tile:IsShown(), "not before one has learned it")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
