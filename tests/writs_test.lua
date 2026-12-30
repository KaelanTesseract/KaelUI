-- The addon Craftman's Helper beside ours: a small stand-in with the same doors, for its page in the auction house, prices, arrow and looks.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end

-- ---- the stand-in -------------------------------------------------------------------------------------------------------------------------------
local calls = {}
local function call(what) calls[#calls + 1] = what end
local function count(what) local n = 0 for _, own in ipairs(calls) do if own == what then n = n + 1 end end return n end
local ace = { Release = function(_, own) own.frame:Hide() end }
function LibStub(name) return name == "AceGUI-3.0" and ace or nil end
local function plain(parent, path)
	local texture = parent:CreateTexture(nil, "BORDER")
	texture:SetTexture(path)
	return texture
end
local function word(parent, r, g, b)
	local text = parent:CreateFontString()
	text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	text:SetTextColor(r or 1, g or 0.82, b or 0)
	return text
end
local font = { SetFont = function() end }
local function button()
	local own = { type = "Button", frame = CreateFrame("Button", nil, UIParent) }
	own.art = plain(own.frame, "Interface\\Buttons\\UI-Panel-Button-Up")
	own.frame.fontString = word(own.frame)
	own.frame:SetNormalFontObject(font)
	own.frame:SetHighlightFontObject(font)
	own.frame:SetDisabledFontObject(font)
	return own
end
local press, label = button(), { type = "Label", frame = CreateFrame("Frame", nil, UIParent) }
label.label = word(label.frame)
local root = { type = "SimpleGroup", frame = CreateFrame("Frame", nil, UIParent), children = { press, label } }
local pick = { type = "Dropdown", frame = CreateFrame("Frame", nil, UIParent) }
pick.dropdown, pick.text, pick.label = CreateFrame("Frame", nil, pick.frame), word(pick.frame, 1, 1, 1), word(pick.frame)
pick.text:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
pick.text:SetJustifyH("RIGHT")
local small = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 10, "" end }
pick.text.fontObject = small
root.children[3] = pick
local tick = { type = "CheckBox", frame = CreateFrame("Frame", nil, UIParent) }
tick.checkbg, tick.check, tick.text, tick.desc = plain(tick.frame), plain(tick.frame), word(tick.frame, 1, 1, 1), word(tick.frame, 1, 1, 1)
root.children[4] = tick
root.content = CreateFrame("Frame", nil, root.frame)
local grid = CreateFrame("Frame", nil, root.frame)
grid.header, grid.rows = CreateFrame("Frame", nil, grid), { CreateFrame("Button", nil, grid) }
grid.header.cells, grid.rows[1].cells = {}, {}
local ruled, dots = grid.header:CreateTexture(nil, "BORDER"), grid.rows[1]:CreateTexture(nil, "BORDER")

local own = { UI = {}, AHScan = {}, AuctionTab = {}, Nav = {}, Route = {}, RouteTracker = {} }
CraftmansHelper = own
function own.UI:Toggle() call("toggle") end
function own.UI:Redraw() call("redraw") end
function own.UI:UpdateStatusText() end
function own.RouteTracker:Refresh() end
local prices, asking = {}, false
function own.AHScan.Price(item) if prices[item] then return prices[item][1], prices[item][2] end end
function own.AHScan.HasData() return next(prices) ~= nil end
function own.AHScan:Start() asking = true call("start") end
function own.AHScan:IsRunning() return asking end
local tab = own.AuctionTab
function tab:Use(holder) self.holder, self.root = holder, root call("use") end
function tab:Build() call("build " .. math.floor(self.holder:GetWidth())) end
function tab:Showing() return self.holder ~= nil and self.holder:IsVisible() end
function tab:Open() self:Use(self.tabHolder) end
function tab:ShowInBuyScreen(item) call("their item " .. item) end
function tab:SearchText(text) call("their text " .. text) return true end
function tab:OnProgress() end
function own.Nav:Add(_, point) return { point = point } end
function own.Nav:Arrow() end

function CreateFont() return { SetFont = function(f, file, size) f.file, f.size = file, size end, SetTextColor = function(f, ...) f.color = { ... } end } end
C_AddOns.IsAddOnLoaded = function() return false end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
local S = {}
H.loadModule("KaelUI_Skins", S)
local named = {}
function K:NameMark(map, x, y, name) named = { map, x, y, name } end
G.start({ version = 1 })
check("it starts without errors", #G.errors == 0, G.errors[1])
local window, L = M.market, K.L
C_Item.RequestLoadItemDataByID = function() end
C_Item.GetItemNameByID = function(id) return G.things[id] and G.things[id][1] end
G.moreFound = true -- (the scan takes a while)
G.market = { [901] = { "Runecloth", 1, true, 100 } }
G.things[901] = { "Runecloth", 1, 7, 0 }
G.found = { { 901, 1000, 60 } }

-- ---- the page -----------------------------------------------------------------------------------------------------------------------------------
G.openMarket()
local chip = window.tabs[5]
check("the auction house has one more page", chip:IsShown())
check("its lists wait until they are wanted", count("use") == 0)
check("the scan of this visit runs", M.Scanned() ~= nil)
tab.tabHolder = CreateFrame("Frame", nil, AuctionHouseFrame)
chip:Click()
check("its lists are drawn into our window", tab.holder:IsVisible() and tab.holder.parent == window and tab.holder ~= tab.tabHolder and #G.errors == 0, G.errors[1])
check("as wide as the window", count("build " .. math.floor(tab.holder:GetWidth())) == 1 and tab.holder:GetWidth() > 1000, tab.holder:GetWidth())
check("ours are out of the way", not window.pane:IsShown() and not window.about:IsShown() and not window.titles[1]:IsShown() and not window.none:IsShown())
M.DrawMarket()
check("drawn again, it isn't built anew", count("use") == 1)
own.AHScan:Start({ 901 })
check("its search breaks our scan off", M.Scanned() == nil)
asking = false
tab:OnProgress("", 1, 1, true)
check("which goes on when it is done", M.Scanned() ~= nil)

check("its search for words lands in ours", tab:SearchText("Runecloth") == true and window.search:GetText() == "Runecloth" and window.pane:IsShown() and window.about:IsShown() and not tab.holder:IsShown())
check("and not in the game's", count("their text Runecloth") == 0)
check("no words, no search", tab:SearchText("") == false)
chip:Click()
tab:ShowInBuyScreen(901)
check("so does a thing", window.search:GetText() == "Runecloth" and window.pane:IsShown() and count("their item 901") == 0)
chip:Click()
tab:ShowInBuyScreen(999)
check("one without a name yet waits", not window.pane:IsShown())
G.things[999] = { "Late", 1, 7, 0 }
G.tick()
check("and is looked for when it has one", window.search:GetText() == "Late" and window.pane:IsShown())
tab:Open()
check("opened from its own window: our page", tab.holder ~= tab.tabHolder and tab.holder:IsVisible())

window.game:Click()
check("in the game's window its own tab gets the lists back", tab.holder == tab.tabHolder and not window:IsShown())
tab:SearchText("x")
check("and searches there", count("their text x") == 1)
AuctionHouseFrame:Hide()
G.openMarket()
K:GetDB("Windows").writs = false
M.DrawMarket()
check("switched off: no page", not chip:IsShown())
K:GetDB("Windows").writs = true

-- ---- prices -------------------------------------------------------------------------------------------------------------------------------------
M.KeepPrice(901, 1000)
local price, age = own.AHScan.Price(901)
check("our price counts where it has none", price == 1000 and age < 0.01, tostring(price))
check("and says that there are some", own.AHScan.HasData() == (M.LastScan() ~= nil))
prices[901] = { 700, 0 }
check("a newer one of its own counts more", own.AHScan.Price(901) == 700)
prices[901] = { 700, 3 }
check("an older one less", own.AHScan.Price(901) == 1000)
K:GetDB("Windows").writs = false
check("switched off, only its own", own.AHScan.Price(901) == 700)
K:GetDB("Windows").writs = true
prices[902] = { 5, 2 }
check("what we never saw stays its own", own.AHScan.Price(902) == 5 and own.AHScan.Price(12345) == nil)

-- ---- the arrow ----------------------------------------------------------------------------------------------------------------------------------
own.Nav:Add("route", { map = 14, x = 50, y = 25, title = "Runecloth" }, false)
check("a stop for later isn't the mark", named[1] == nil)
own.Nav:Arrow({ point = { map = 14, x = 50, y = 25, title = "Runecloth" } })
check("the mark gets the stop's name", named[1] == 14 and named[2] == 0.5 and named[3] == 0.25 and named[4] == "Runecloth")
own.Nav:Arrow(nil)
check("no stop, no error", #G.errors == 0, G.errors[1])
M.OpenWrits()
check("the button at the professions opens its window", count("toggle") == 1)

-- ---- looks --------------------------------------------------------------------------------------------------------------------------------------
check("its blocks lose the game's art", press.art:GetAlpha() == 0)
check("its golden words turn light", label.label:GetTextColor() == (K.Style.Color("ink")))
check("its buttons get our font", press.frame:GetNormalFontObject() ~= font)
local function ours() local n = 0 for _, r in ipairs({ press.frame:GetRegions() }) do if S.own[r] and r:IsShown() then n = n + 1 end end return n end
local some = ours()
check("and our ground", some > 0)
local given = press.frame:GetNormalFontObject()
press.frame:SetNormalFontObject(font)
check("a button keeps our font when the addon gives it another", press.frame:GetNormalFontObject() == given)
check("what a tick box explains has our letters", tick.desc:GetFont() == K.Style.File("text"))
ace:Release(press)
ace:Release(label)
check("laid back, a block is as it was", press.art:GetAlpha() == 1 and ours() == 0 and press.frame:GetNormalFontObject() == font and select(2, label.label:GetTextColor()) == 0.82)
press.frame:SetNormalFontObject(font)
check("and no longer minds its font", press.frame:GetNormalFontObject() == font)
press.frame:Show()
tab:Build()
check("taken again, it is dressed again, with nothing doubled", press.art:GetAlpha() == 0 and ours() == some and press.frame:GetNormalFontObject() ~= font)

local ink = K.Style.Color("ink")
check("a field to choose from can be read", select(2, pick.text:GetFont()) >= 14)
check("the table's lines are grey", ruled.color and ruled.color[1] == ink and dots.vertexColor[1] == ink)
ace:Release(pick)
check("and as it was when laid back", pick.text:GetFontObject() == small and pick.text:GetJustifyH() == "RIGHT")

-- The route beside the map.
local stop = {}
function own.Route:GetCurrent() return stop end
local card = CreateFrame("Frame", nil, UIParent)
card.Center = plain(card, "Interface\\Buttons\\WHITE8x8")
card.title = CreateFrame("Button", nil, card)
card.title.text = word(card.title)
card.lines, card.writs, card.writLabel = {}, {}, word(card)
for i = 1, 2 do
	card.lines[i] = CreateFrame("Button", nil, card)
	card.lines[i].text = word(card.lines[i], 0.5, 0.5, 0.5)
end
card.lines[1].item, card.lines[2].item = { kind = "stop", stop = stop }, { kind = "step" }
own.RouteTracker.frame = card
own.RouteTracker:Refresh()
local function tone(i) return (card.lines[i].text:GetTextColor()) end
check("the route: our card", card.Center:GetAlpha() == 0 and #G.errors == 0, G.errors[1])
check("where one is going stands out", tone(1) == (K.Style.Color("highlight")) and tone(2) == (K.Style.Color("soft")))
check("no errors", #G.errors == 0, G.errors[1])
G.finish()
