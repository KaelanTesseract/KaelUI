-- Quality of Life: the page's switches, and the settings that used to be the bags'.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
IsInInstance = IsInInstance or function() return true, "party" end
H.loadModule("KaelUI_QoL", {})
G.put(0, 1, 2, { count = 3 })
G.junk = 1
G.start({ version = 1, profiles = { Standard = { Bags = { sell = true } } } })
check(#G.errors == 0, "it starts without the bags: " .. tostring(G.errors[1]))
local db = K:GetDB("QoL")
check(db.sell and not db.repair and rawget(K:GetDB("Bags"), "sell") == nil, "the bags' old setting moved here")
W.fireEvent("MERCHANT_SHOW")
check(G.calls[#G.calls] == "sell" and G.printed[#G.printed]:find("36"), "junk sold, and for how much")
local O = {}
H.loadModule("KaelUI_Options", O)
local page
for _, f in ipairs(W.frames) do if f.switches then page = f end end
check(not page, "the page is built when first shown")
O.window:Show()
O.Show("qol")
for _, f in ipairs(W.frames) do if f.switches then page = f end end
check(page and page.switches.sell.state == "on" and page.switches.repair.state == "off", "the switches show the settings")
page.switches.sell:Click()
check(not db.sell and page.switches.sell.state == "off", "a click switches off")
local calls = #G.calls
W.fireEvent("MERCHANT_SHOW")
check(#G.calls == calls, "then nothing is sold")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
G.finish()
