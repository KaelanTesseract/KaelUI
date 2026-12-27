-- The interface's profiles and the look: their pages, handing a profile on, and that changes reach what is already drawn.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "addons.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
G.addons({ { "KaelUI", true }, { "KaelUI_Options", false, deps = { "KaelUI" }, group = "KaelUI" } })
G.loadable.KaelUI_Options = function() H.loadModule("KaelUI_Options", {}) end
K:RegisterModule("Test", { defaults = { size = 10, places = { x = 1 } } })
-- (The game's encoding, kept simple: a text that stands for the table.)
local kept, broken = {}, false
C_EncodingUtil = {
	SerializeCBOR = function(value) kept[#kept + 1] = value return "cbor" .. #kept end, CompressString = function(text) return "z" .. text end, EncodeBase64 = function(text) return "b" .. text end,
	DecodeBase64 = function(text) return text:match("^b(.*)") end, DecompressString = function(text) if not text then error("bad") end return text:match("^z(.*)") end,
	DeserializeCBOR = function(text) return kept[tonumber(text:match("(%d+)$"))] end,
}
local reloads = 0
function ReloadUI() reloads = reloads + 1 end
G.start({ version = 1, addons = { chars = { ["Player-1-B"] = { name = "Bea", class = "DRUID" } } }, profileByChar = { ["Player-1-B"] = "Heal" }, profiles = { Heal = { Test = { size = 30 } } } })
W.fireEvent("PLAYER_ENTERING_WORLD", true, false)
SlashCmdList.KAELUI("options")
local O, Style, P = K.Options, K.Style, K.Profiles

O.Show("profiles")
local page = O.tabs.profiles.page
local function row(name) for _, own in ipairs(page.list.rows) do if own:IsShown() and own.item.name == name then return own end end end
check(#G.errors == 0, "the page opens " .. tostring(G.errors[1]))
check(row("Standard") and row("Heal") and row("Heal").users.text == "Bea", "profiles and who uses them")
check(not page.use:IsEnabled() and not page.rename:IsEnabled(), "the one in use needs no use, the standard one no name")
K:GetDB("Test").size = 20
page.copy:Click()
page.field:SetText("Raid")
page.go:Click()
check(KaelUIDB.profiles.Raid and KaelUIDB.profiles.Raid.Test.size == 20 and K:GetProfile() == "Standard", "copied, not yet used")
KaelUIDB.profiles.Raid.Test.size = 25
check(K:GetDB("Test").size == 20, "the copy is one of its own")
page.go:Click()
check(page.say.text ~= "" and #P.List() == 3, "no name: none is made")
page.field:SetText("Raid")
page.go:Click()
check(#P.List() == 3 and KaelUIDB.profiles.Raid.Test.size == 25, "a name twice: nothing is overwritten")
row("Raid"):Click()
page.field:SetText("Now")
page.go:Click()
check(KaelUIDB.profiles.Now.Test.size == 20 and K:GetProfile() == "Standard" and page.say.text == K.L["Done. It has all your current settings."], "a new one keeps what is set now, whichever is picked in the list")
KaelUIDB.profiles.Now.Test.size = 30
check(K:GetDB("Test").size == 20, "and is one of its own")
P.Delete("Now")
row("Raid"):Click()
page.use:Click()
check(reloads == 1 and K:GetProfile() == "Raid", "used after a reload")
K:SetProfile("Raid")
O.Show("profiles")
check(K:GetDB("Test").size == 25, "with its settings")
page.rename:Click()
page.field:SetText("Raid 2")
page.go:Click()
check(K:GetProfile() == "Raid 2" and not KaelUIDB.profiles.Raid, "renamed, and still in use")
page.give:Click()
local text = page.share:GetText()
check(text:find("^KUI1:"), "as a text")
page.take:Click()
check(KaelUIDB.profiles["Raid 2 2"] and KaelUIDB.profiles["Raid 2 2"].Test.size == 25, "taken in under a free name")
for _, bad in ipairs({ "", "hello", "KUI1:", "KUI1:garbage", "KUI1:bzcbor99" }) do check(not P.FromText(bad), "refused: " .. bad) end
kept[90] = { name = "Evil", settings = { Test = { size = function() end } } }
kept[91] = { name = "Flat", settings = { Test = 5 } }
check(not P.FromText("KUI1:bzcbor90") and not P.FromText("KUI1:bzcbor91"), "only tables of plain values")
kept[92] = { name = "|cffff0000X|r", settings = { Test = { size = "big", places = 3 } } }
local odd = P.FromText("KUI1:bzcbor92")
check(odd and not odd:find("|"), "no codes in the name")
K:SetProfile(odd)
check(K:GetDB("Test").size == 10 and K:GetDB("Test").places.x == 1, "wrong kinds of values fall back")
K:SetProfile("Raid 2")
O.Show("profiles")
row("Heal"):Click()
page.delete:Click()
check(KaelUIDB.profiles.Heal, "deleting asks")
page.delete:Click()
check(not KaelUIDB.profiles.Heal and not KaelUIDB.profileByChar["Player-1-B"] and reloads == 1, "deleted; its characters have the standard one")
row("Raid 2"):Click()
page.delete:Click()
page.delete:Click()
check(reloads == 2 and K:GetProfile() == "Standard", "the one in use: loaded anew")
K:CleanDB()
check(not KaelUIDB.profiles["Raid 2"], "and it doesn't come back at logout")
K:SetProfile("Standard")

-- ---- a profile for each kind of talents
local points, staged = { 5, 0, 0 }, false
C_SpecializationInfo = { GetActiveSpecGroup = function() return 1 end, GetCombatConfigIDForSpecGroup = function() return 5 end }
C_Traits = {
	GetConfigInfo = function() return { treeIDs = { 7 } } end,
	GetGroupDisplayInfoByTreeID = function() return { { groupID = 11, displayName = "Elemental" }, { groupID = 12, displayName = "Enhancement" }, { groupID = 13, displayName = "Restoration" } } end,
	GetGroupCurrencyInfo = function(_, ids) local list = {} for i, id in ipairs(ids) do list[i] = { traitNodeGroupID = id, currencyInfos = { { spent = points[id - 10] } } } end return list end,
	ConfigHasStagedChanges = function() return staged end,
}
local function respec(a, b, c) points = { a, b, c } W.fireEvent("TRAIT_CONFIG_UPDATED", 5) G.tick() G.tick() end
P.Add("Healing")
P.Add("Hitting")
respec(0, 0, 9)
check(not K.treeMessage, "nothing is offered as long as none is chosen")
O.Show("profiles")
check(page.trees[3].name.text == "Restoration" and page.trees[3].drop:IsShown() and not page.trees[4].drop:IsShown(), "one line for each kind of talents")
respec(5, 0, 0)
P.SetTree(13, "Healing")
check(not K.treeMessage and P.OfTree(13) == "Healing", "chosen for other talents: nothing to load yet")
staged = true
respec(0, 0, 9)
check(not K.treeMessage, "points only laid out don't count")
staged = false
respec(4, 0, 4)
check(not K.treeMessage, "nor does a tie")
respec(0, 0, 0)
check(not K.treeMessage, "nor no talents at all")
G.combat = true
respec(1, 0, 9)
check(not K.treeMessage, "not in a fight")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
G.tick()
local message = K.treeMessage
check(message and message:IsShown() and K:GetProfile() == "Standard", "after it, it is offered, and nothing is changed yet")
message.later:Click()
respec(1, 0, 10)
check(not message:IsShown(), "later: it doesn't ask again")
respec(9, 0, 1)
respec(1, 0, 10)
check(message:IsShown(), "but it does after the next change")
message.load:Click()
check(reloads == 3 and K:GetProfile() == "Healing", "loaded")
respec(1, 0, 11)
check(not message:IsShown(), "it fits")
respec(9, 0, 0)
check(message:IsShown(), "the others have the character's own again")
W.fireEvent("PLAYER_LOGOUT")
check(K:GetProfile() == "Standard", "without a click it is there at the next login")
respec(9, 0, 0)
P.Use("Hitting")
check(P.OfTree(11) == nil and KaelUIDB.profileByTree[UnitGUID("player")].base == "Hitting", "one picked by hand becomes the character's own")
respec(0, 0, 9)
P.Use("Hitting")
check(P.OfTree(13) == "Hitting", "or that of the talents, where they have one")
P.Rename("Hitting", "Hits")
check(P.OfTree(13) == "Hits" and K:GetProfile() == "Hits", "a new name reaches them")
P.Delete("Hits")
check(P.OfTree(13) == nil and K:GetProfile() == "Standard", "and so does deleting")
respec(0, 0, 9)
check(not message:IsShown() and #G.errors == 0, "then nothing is due " .. tostring(G.errors[1]))
P.Delete("Healing")

-- ---- the look
O.Show("look")
local look = O.tabs.look.page
G.tick()
check(#G.errors == 0, "the look's page opens " .. tostring(G.errors[1]))
local shape, words, bar = K.UI.Shape(UIParent, "ARTWORK", "card"), K.UI.Text(UIParent, "body"), CreateFrame("StatusBar", nil, UIParent)
Style.Fill(bar)
local db = K:GetDB("Style")
local function near(a, b) return math.abs(a - b) < 0.01 end
db.corners, db.face, db.textScale, db.texture = "square", "arial", 1.2, Style.BARS.soft
K:RefreshStyle()
check(shape.texture:find("card_square$") and words.font[1]:find("ARIALN") and near(words.font[2], 17 * 1.2) and bar.barTexture == Style.BARS.soft, "what is drawn follows")
db.face, db.letters = nil, "light"
K:RefreshStyle()
check(words.font[1]:find("Condensed%-Light") and Style.File("number"):find("ExtraLight"), "numbers stay a step finer")
db.colors.highlight = "class"
check(near(select(2, Style.Color("highlight")), select(2, Style.Color("accent"))), "the accent in the class's colour")
db.colors.menu, db.colors.card, db.colors.panel = Style.TONES[2].menu, Style.TONES[2].card, Style.TONES[2].panel
look.Refresh()
check(near(look.swatches.menu.color.color[1], 4 / 255), "the swatches show it")
local asked
ColorPickerFrame = { SetupColorPickerAndShow = function(_, info) asked = info end, GetColorRGB = function() return 1, 0.5, 0 end }
look.swatches.ink:GetScript("OnClick")(look.swatches.ink, "LeftButton")
asked.swatchFunc()
asked.swatchFunc()
check(db.colors.ink == "#FF8000", "a colour of one's own: " .. tostring(db.colors.ink))
asked.cancelFunc()
check(rawget(db.colors, "ink") == nil, "cancelled: as it was")
look.reset:Click()
check(db.corners == "square", "putting all back asks")
look.reset:Click()
G.tick()
check(db.corners == "round" and db.textScale == 1 and rawget(db.colors, "menu") == nil and shape.texture:find("card$"), "and does it")
for _, name in ipairs({ "card_soft", "card_square", "button_soft", "button_square", "bar_soft", "bar_gloss", "tab_look", "tab_profiles" }) do
	local f = io.open(H.root .. "/media/ui/" .. name .. ".tga", "rb")
	check(f ~= nil, "shipped: " .. name)
	if f then f:close() end
end
check(#G.errors == 0, "no errors " .. tostring(G.errors[1]))
G.finish()
