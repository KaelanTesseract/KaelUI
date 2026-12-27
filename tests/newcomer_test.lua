-- A further character of an account that has KaelUI already: asked by itself, once, with a profile of its own.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local FOLDERS = { "Bars", "Chat", "Bags", "Nameplates", "Group", "Map", "Meter", "Tooltips", "Mail", "Windows" }
local list = { { "KaelUI", true }, { "KaelUI_Options", false, deps = { "KaelUI" }, group = "KaelUI" } }
for _, name in ipairs(FOLDERS) do list[#list + 1] = { "KaelUI_" .. name, true, deps = { "KaelUI" }, group = "KaelUI" } end
G.addons(list)
G.loadable.KaelUI_Options = function() H.loadModule("KaelUI_Options", {}) end
UnitName = UnitName or function() return "Kael" end
UnitLevel = UnitLevel or function() return 60 end
K:RegisterModule("UnitFrames", { defaults = { scale = 0.72 } })
function GetInventoryItemTexture(_, slot) return slot ~= 9 and 100 + slot or nil end
function GetInventoryItemQuality(_, slot) return slot ~= 9 and 3 or nil end
function UnitStat() return H.secret(50) end
function UnitHealthMax() return H.secret(4615) end
C_Item = C_Item or {}
C_Item.GetItemQualityColor = C_Item.GetItemQualityColor or function() return 0, 0.4, 0.9, "ff0070dd" end
HEALTH, SPELL_STAT1_NAME, SPELL_STAT3_NAME, SPELL_STAT4_NAME = "Health", "Strength", "Stamina", "Intellect"
local reloads, docked, arranged, room = 0, 0, 0, false
function ReloadUI() reloads = reloads + 1 end
function K:DockChat() docked = docked + 1 end
function K:ArrangeBars() arranged = arranged + 1 if room then ReloadUI() return true end end
local loaded = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(name) return name == "Bagnon" or name ~= "ElvUI" and loaded and loaded(name) or false end

local function Known() return { version = 1, addons = { chars = { ["Player-1-B"] = { name = "Other" } } }, profiles = { Standard = { Style = { design = "neon" } } } } end
G.start(Known(), true)
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
local window = K.Options and K.Options.welcome
check(window and window:IsShown() and window.wish.bars and not KaelUIDB.welcome, "asked by itself")
local mine = K:GetProfile()
check(mine ~= "Standard" and K:GetDB("Style").design == "neon", "with a profile of its own, begun with what was set: " .. mine)
K:GetDB("Style").design = "gold"
check(KaelUIDB.profiles.Standard.Style.design == "neon", "the others keep theirs")
check(KaelUIDB.unasked["Player-1-A"], "without an answer it is asked again next time")
window.skip:Click()
check(K:GetProfile() == "Standard" and not KaelUIDB.profiles[mine] and not KaelUIDB.unasked["Player-1-A"] and not window:IsShown(), "skipped: as before, and not asked again")
check(K:GetDB("Style").design == "neon", "with the look of the others")
check(#G.errors == 0, tostring(G.errors[1]))
G.finish()
