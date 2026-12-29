-- The first start: asked once, answers at work at once, and what needs a reload done together at the end.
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

G.start(nil, true)
check(KaelUIDB.welcome, "new saved data")
G.enterCombat()
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
check(not K.Options, "not in a fight")
G.leaveCombat()
local window = K.Options and K.Options.welcome
check(window and window:IsShown(), "asked after it")
local pages, wish = window.pages, window.wish
G.enterCombat()
check(not window:IsShown(), "a fight: out of the way")
G.leaveCombat()
check(window:IsShown(), "and back after it")
W.update(2)
check(window.alpha == 1 and window.samples.window:IsShown() and not window.samples.screen:IsShown(), "faded in, with a window as it will look")
check(#pages == 5 and pages[1].frame:IsShown() and not pages[2].frame:IsShown() and not window.back:IsShown(), "the first page")
check(#pages[1].tiles == 10, "every design has a picture")
pages[1].tiles[8]:Click()
check(K:GetDB("Style").design == "neon", "a design, at once")
pages[1].tiles[1]:Click()
check(K:GetDB("Style").design == "simple", "and back")
window.next:Click()
pages[2].scale[3]:Click()
pages[2].letters[3]:Click()
pages[2].language[3]:Click()
check(K:GetDB("UnitFrames").scale == 0.85 and K:GetDB("Style").textScale == 1.1 and KaelUIDB.language == "deDE", "sizes and language")
check(K.L["Next"] == "Next", "the language only after the reload")
window.back:Click()
check(pages[1].frame:IsShown(), "back")
pages[4].chip:Click()
check(pages[4].notes[3].text:find("Bagnon") and pages[4].notes[1].text == "", "who does the same")
pages[4].switches[3]:Click()
check(not wish.parts.KaelUI_Bags and pages[4].notes[3].text == "", "switched off: nothing to say")
check(G.enabled.KaelUI_Bags, "nothing happens before the end")
window.next:Click()
check(pages[5].frame:IsShown() and window.next.label.text == "Finish + reload", "the last page")
G.combat = true
window.next:Click()
check(reloads == 0 and window:IsShown(), "no end in a fight")
G.combat = false
window.next:Click()
check(arranged == 1 and reloads == 0 and pages[3].frame:IsShown() and pages[3].full.text ~= "" and not wish.bars and KaelUIDB.welcome, "no room in Edit Mode: said, nothing lost")
pages[3].bars:Click()
room = true
pages[5].chip:Click()
window.next:Click()
check(reloads == 1 and docked == 2 and arranged == 2 and not KaelUIDB.welcome and not window:IsShown(), "done, once")
check(not G.enabled.KaelUI_Bags and G.enabled.KaelUI_Bars, "the parts as wished")

SlashCmdList.KAELUI("welcome")
check(window:IsShown() and not wish.bars and not wish.chat and not wish.parts.KaelUI_Bags, "asked again: moves nothing unasked")
pages[5].chip:Click()
window.next:Click()
check(arranged == 2 and docked == 2 and reloads == 2, "only loaded anew")
SlashCmdList.KAELUI("welcome")
window.skip:Click()
check(not window:IsShown() and G.said("/kui welcome"), "skipped")

G.start({ version = 1 })
check(not KaelUIDB.welcome, "who has settings already isn't asked")
SlashCmdList.KAELUI("welcome")
window:GetScript("OnKeyDown")(window, "W")
check(window:IsShown(), "other keys go on to the game")
window:GetScript("OnKeyDown")(window, "ESCAPE")
check(not window:IsShown(), "escape ends it")
check(#G.errors == 0, tostring(G.errors[1]))
G.finish()
