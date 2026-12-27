local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "people", "inspect" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.gear = { [5] = { "Hemd", 3, 63, 10, 100 }, [16] = { "Stab", 4, 66, 100, 100 } }
G.start({ version = 1 })
local window, L = M.inspect, K.L
local function slot(id) for _, own in ipairs(window.slots) do if own:IsShown() and own.own.id == id then return own end end end
local function row(name) for _, own in ipairs(window.rows) do if own:IsShown() and own.name:GetText() == name then return own end end end
local function last() return tostring(G.calls[#G.calls]) end
local function settle() for _ = 1, 3 do G.tick() end end

G.other = { name = "Sian", class = "Schamane", file = "SHAMAN", level = 60, guild = "Nachtwache", members = 84, average = 61.4, honor = { 3, 1200, 0 },
	gear = { [5] = { "Brustplatte", 4, 71, charm = 1, says = "+4 All Stats" }, [15] = { "Umhang", 2, 60 }, [16] = { "Kolben", 4, 70 } } }
function GameTooltip:AddDoubleLine(a, b) G.mine = a .. " " .. b end
G.stats = { Brustplatte = { ITEM_MOD_STAMINA_SHORT = 20, ITEM_MOD_INTELLECT_SHORT = 12.4, EMPTY_SOCKET_RED = 1, UNKNOWN_THING = 5 }, Kolben = { ITEM_MOD_STAMINA_SHORT = 5 }, Hemd = { ITEM_MOD_STAMINA_SHORT = 7, ITEM_MOD_STRENGTH_SHORT = 3 } }
check(not window:IsShown(), "closed")
G.openInspect()
check(window:IsShown() and InspectFrame.alpha == 0, "ours, the game's unseen: " .. tostring(G.errors[1]))
check(window.name:GetText() == "Sian" and window.sub:GetText():find("60") and window.sub:GetText():find("Schamane"), "who it is")
check(slot(5).own.name == "Brustplatte" and slot(16).own.name == "Kolben" and slot(5).own.part == nil, "their things, not one's own, and no durability")
check(slot(5).level:GetText() == 71 and slot(5).own.charm == "+4 All Stats" and not slot(15).own.charm, "levels and enchantments")
check(row(L["Item level"]).says:GetText() == "61.4" and row(L["Item level"]).mine:GetText() == "59.5", "item level beside one's own")
check(row(L["Gear score"]).says:GetText() > 0 and row(L["Gear score"]).mine:GetText() > 0, "the gear score too")
check(row("Stamina").says:GetText() == 25 and row("Stamina").mine:GetText() == 7, "bonuses added up")
check(row("Strength").says:GetText() == 0 and row("Strength").mine:GetText() == 3 and row("Intellect").says:GetText() == 12.4, "also those only one of both has")
check(row(L["Not enchanted"]).says:GetText() == 2, "what lacks an enchantment")
check(row("Nachtwache") and row(L["Honorable kills"]), "guild and kills")
slot(16):GetScript("OnEnter")(slot(16))
check(G.mine == L["You wear"] .. " Stab  66", "a tooltip with one's own thing: " .. tostring(G.mine))
window.tell:Click()
check(last():find("tell") and last():find("Sian"), "whispering")
window.invite:Click()
check(last():find("invite") and last():find("Sian"), "inviting")
G.other.mate, G.other.level = true, -1
W.fireEvent("GROUP_ROSTER_UPDATE")
settle()
check(not window.invite:IsShown() and window.sub:GetText():find("??", 1, true), "not those in the group; a skull's level is unknown")
G.other.gear[1] = { "Helm", 3, 65 }
W.fireEvent("INSPECT_READY", "x")
settle()
check(slot(1).own.name == "Helm", "what comes later is drawn")
for _, look in ipairs({ "side", "haze", "card" }) do
	K:GetDB("Windows").inspect = look
	K:RedrawWindows()
	check(window:IsShown() and slot(16) and #G.errors == 0, look .. ": " .. tostring(G.errors[1]))
end
window.game:Click()
check(not window:IsShown() and InspectFrame.alpha == 1, "the game's own")
G.openInspect()
check(window:IsShown(), "next time ours again")
G.combat = true
window.cross:Click()
check(not window:IsShown() and InspectFrame:IsShown(), "in a fight only ours closes")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check(not InspectFrame:IsShown(), "the game's follows")
K:GetDB("Windows").inspect = "game"
G.openInspect()
check(not window:IsShown() and InspectFrame.alpha == 1 and #G.errors == 0, "switched off: " .. tostring(G.errors[1]))
G.finish()
