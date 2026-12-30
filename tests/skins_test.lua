-- The game's other windows in our colours: what is hidden, what turns grey, what stays.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
local H, W, check = G.H, G.W, G.check
hooksecurefunc = function(object, method, after)
	local before = assert(object[method])
	object[method] = function(...) before(...) after(...) end
end
G.calls = {}
local fonts = 0
function CreateFont() fonts = fonts + 1 return { SetFont = function(f, file, size) f.file, f.size = file, size end, SetTextColor = function(f, ...) f.color = { ... } end } end
function ReloadUI() G.calls[#G.calls + 1] = "reload" end

C_AddOns = C_AddOns or {}
C_AddOns.IsAddOnLoaded = function(name) return name == "OneForAll" end
local function Tex(frame, art, layer)
	local t = frame:CreateTexture(nil, layer or "ARTWORK")
	if art:find("\\") then t:SetTexture(art) else t:SetAtlas(art) end
	return t
end
local function Text(frame, r, g, b) local t = frame:CreateFontString() t:SetTextColor(r, g, b) return t end
local function Nine(parent, key)
	local nine = CreateFrame("Frame", nil, parent)
	for _, piece in ipairs({ "TopLeftCorner", "TopEdge", "Center" }) do nine[piece] = Tex(nine, "UI-Frame-Metal-" .. piece) end
	parent[key or "NineSlice"] = nine
	return nine
end
local function Ours(frame) -- the pictures we added
	local n = 0
	for _, t in ipairs({ frame:GetRegions() }) do if type(t.texture) == "string" and t.texture:find("KaelUI") then n = n + 1 end end
	return n
end

-- The note that the world will refresh.
ShardTransferImminentFrame = CreateFrame("Button", nil, UIParent)
ShardTransferImminentFrame:Hide()
ShardTransferImminentFrame.edge = Tex(ShardTransferImminentFrame, "UI-Toast-Border")
ShardTransferImminentFrame.glow = Tex(ShardTransferImminentFrame, "Interface\\FriendsFrame\\UI-Toast-Flair", "OVERLAY")
ShardTransferImminentFrame.Text = Text(ShardTransferImminentFrame, 0.5, 0.8, 1)
ShardTransferImminentMinimizeButton = CreateFrame("Button", nil, UIParent)
ShardTransferImminentMinimizeButton:Hide()
local small = Tex(ShardTransferImminentMinimizeButton, "RedButton-Expand")

-- The note about a friend.
BNToastFrame = CreateFrame("Button", nil, UIParent)
BNToastFrame:Hide()
BNToastFrame.edge = Tex(BNToastFrame, "UI-Toast-Border")
BNToastFrame.IconTexture = Tex(BNToastFrame, "Interface\\FriendsFrame\\UI-Toast-ToastIcons")
BNToastFrame.TopLine, BNToastFrame.BottomLine = Text(BNToastFrame, 0.5, 0.8, 1), Text(BNToastFrame, 0.5, 0.5, 0.5)
BNToastFrame.CloseButton = CreateFrame("Button", nil, BNToastFrame)
local crossed = Tex(BNToastFrame.CloseButton, "UI-Toast-CloseButton-Up")

-- One of the game's windows, with a piece of each kind.
local trade = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
trade:Hide()
local nine = Nine(trade)
local rock = Tex(trade, "Interface\\FrameGeneral\\UI-Background-Rock", "BACKGROUND")
local question = Tex(trade, "UI-DiamondDialogBox-Border", "BACKGROUND")
local brown = Tex(trade, "somebody-elses-ground", "BACKGROUND")
local icon = Tex(trade, "Interface\\Icons\\INV_Sword_04", "BACKGROUND")
local nameless, plain = trade:CreateTexture(nil, "BACKGROUND"), trade:CreateTexture(nil, "BACKGROUND")
nameless:SetTexture(374155) -- (rock, told by its number only)
nameless:SetHorizTile(true)
nameless:SetVertTile(true)
plain:SetTexture(134400)
local arrow = Tex(trade, "bag-arrow")
local face = CreateFrame("Frame", nil, trade)
trade.PortraitContainer = face
local dark, gold, green = Text(trade, 0.1, 0.05, 0), Text(trade, 1, 0.82, 0), Text(trade, 0.12, 1, 0)
local hidden = Text(trade, H.secret(1), H.secret(0), H.secret(0))
local inset = CreateFrame("Frame", nil, trade)
Nine(inset)
local button = CreateFrame("Button", nil, trade)
local red = Tex(button, "Interface\\Buttons\\UI-Panel-Button-Up", "BACKGROUND")
Tex(button, "Interface\\Buttons\\UI-Panel-Button-Up", "BACKGROUND")
button.fontString = Text(button, 1, 0.82, 0)
local tab = CreateFrame("Button", nil, trade)
tab.LeftActive = Tex(tab, "uiframe-activetab-left", "BACKGROUND")
tab.LeftActive:Hide()
tab.fontString = Text(tab, 1, 0.82, 0)
local list = CreateFrame("Frame", nil, trade)
list.ScrollTarget = CreateFrame("Frame", nil, list)
function list:Update() end
local map = CreateFrame("Frame", nil, trade)
trade.ScrollContainer = map
local pin = Tex(map, "UI-Frame-Pin", "BACKGROUND")
local forbidden = CreateFrame("Frame", nil, trade)
forbidden.forbidden = true
local page = CreateFrame("Frame", nil, trade)
page:Hide()
local later = Tex(page, "QuestBG-Parchment", "BACKGROUND")
local died = CreateFrame("Frame", "StaticPopup1", UIParent) -- (its buttons' pictures tell no name)
died:Hide()
died.ButtonContainer = CreateFrame("Frame", nil, died)
local release = CreateFrame("Button", nil, died.ButtonContainer)
died.ButtonContainer.Button1 = release
release.pictures = {}
for _, state in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
	local picture = release:CreateTexture(nil, "ARTWORK")
	picture:SetTexture(130763)
	release.pictures[#release.pictures + 1] = picture
	release["Get" .. state .. "Texture"] = function() return picture end
end
release.fontString = Text(release, 1, 0.82, 0)
local bank = CreateFrame("Frame", "MacroFrame", UIParent)
bank:Hide()
local bankRock = Tex(bank, "Interface\\FrameGeneral\\UI-Background-Rock", "BACKGROUND")

G.load()
local K = KaelUI
local M = {}
MenuStyle1Mixin = { Generate = function(menu)
	menu.ground = Tex(menu, "common-dropdown-bg")
	menu.ground:SetAlpha(0.925)
end }
LFGInvitePopup = CreateFrame("Frame", "LFGInvitePopup", UIParent)
LFGInvitePopup:Hide()
LFGInvitePopup.accept = CreateFrame("Button", nil, LFGInvitePopup)
Tex(LFGInvitePopup.accept, "Interface\\Buttons\\UI-Panel-Button-Up", "BACKGROUND")
LFGInvitePopup.accept.fontString = Text(LFGInvitePopup.accept, 1, 0.82, 0)
H.loadModule("KaelUI_Skins", M)
G.start({ version = 1, profiles = { Standard = { Skins = { macros = false } } } })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
check(rock.alpha ~= 0, "nothing while a window is closed")
trade:Show()
check(#G.errors == 0, "a window opens: " .. tostring(G.errors[1]))
check(question.alpha == 0, "the metal edge of the game's questions goes")
check(rock.alpha == 0 and nine.TopEdge.alpha == 0 and Ours(trade) == 1, "the game's ground and edge give way to ours")
check(brown.desaturated and brown.vertexColor[1] < 0.5 and brown.alpha ~= 0, "an unknown ground turns grey")
check(icon.alpha ~= 0 and not icon.desaturated, "pictures of things stay")
check(nameless.alpha == 0 and plain.alpha ~= 0 and not plain.desaturated, "a tiled ground without a name goes, a picture without one stays")
check(arrow.desaturated and arrow.alpha ~= 0, "golden arrows take our colour")
check(face.alpha == 0, "no round picture in the corner")
local ink = K.Style.Color("ink")
check(dark.textColor[1] == ink and gold.textColor[1] == ink and green.textColor[1] == 0.12, "dark and golden words turn light, colours that mean something stay")
check(#G.errors == 0 and H.isSecret(hidden.textColor[1]), "a hidden colour is left alone")
check(Ours(inset) == 1, "a patch behind an inner part")
check(red.alpha == 0 and Ours(button) == 2 and button.normalFont and button.fontString.textColor[2] == 0.82, "a button: ground, light, words by font")
check(Ours(tab) == 3, "a tab")
check(pin.alpha ~= 0, "the map itself is left alone")
check(later.alpha ~= 0, "an unseen page has its turn later")
local pieces = #W.frames
page:Show()
tab.LeftActive:Show()
W.fireEvent("GLOBAL_MOUSE_UP")
G.tick()
check(later.alpha == 0, "...after the click that shows it")
check(#W.frames == pieces, "nothing is made twice")
-- What changes without a click: a font the game gives, and a part that shows by itself.
local function Game(r, g, b, size) return { SetFont = function() end, GetFont = function() return "Fonts\\FRIZQT__.TTF", size or 10, "" end, GetTextColor = function() return r, g, b, 1 end, GetJustifyH = function() return "LEFT" end } end
local function Given(text, font) -- (as in the game: the object brings its letters and its colour)
	text:SetFontObject(font)
end
Given(green, Game(1, 0.1, 0.1, 15))
local file, size = green:GetFont()
check(file == K.Style.File("text") and size == 15, "a font the game gives later turns into ours at once, in its size")
check(green.textColor[1] == 1 and green.textColor[2] == 0.1, "and its colour still means something")
local popped = CreateFrame("Frame", nil, trade)
popped:Hide()
local said = Text(popped, 1, 1, 1)
W.fireEvent("GLOBAL_MOUSE_UP")
G.tick()
check(said:GetFont() ~= K.Style.File("text"), "a hidden part waits")
popped:Show()
G.tick()
check(said:GetFont() == K.Style.File("text"), "and is dressed when it shows, without a click")
local line = CreateFrame("Button", nil, trade)
line.fontString = Text(line, 0.2, 0.9, 0.3)
line:SetNormalFontObject(Game(1, 0.82, 0))
line:SetHighlightFontObject(Game(1, 1, 1))
W.fireEvent("GLOBAL_MOUSE_UP")
G.tick()
local rest, over = line:GetNormalFontObject(), line:GetHighlightFontObject()
check(rest:GetFont() == K.Style.File("text") and over:GetFont() == K.Style.File("text"), "a line that changes under the mouse has our letters in both")
check(line.fontString.textColor[2] == 0.9, "and keeps a colour of its own")
check(rest.members.roman.JustifyH == nil or rest.members.roman.JustifyH[1] == "LEFT", "and its side")
line:SetNormalFontObject(Game(0.5, 0.5, 0.5))
check(line:GetNormalFontObject():GetFont() == K.Style.File("text") and line:GetNormalFontObject() ~= rest, "another font of the game's too, in its colour")
-- The game gives a tab its own letters again whenever it is chosen, and a button may get others too.
local function GameFont(r, g, b) return { SetFont = function() end, GetFont = function() return "Fonts\\FRIZQT__.TTF", 10, "" end, GetTextColor = function() return r, g, b, 1 end } end
local chosen, plain = tab:GetDisabledFontObject(), button:GetNormalFontObject()
tab:SetDisabledFontObject(GameFont(1, 1, 1))
button:SetNormalFontObject(GameFont(1, 0.82, 0))
check(chosen ~= nil and tab:GetDisabledFontObject() == chosen, "a chosen tab keeps our letters")
check(button:GetNormalFontObject() == plain, "a button too")
local grey = GameFont(0.5, 0.5, 0.5)
tab:SetDisabledFontObject(grey)
check(tab:GetDisabledFontObject() == tab:GetNormalFontObject() and tab:GetDisabledFontObject() ~= grey, "one that can't be clicked is still grey, in our letters")
tab:SetDisabledFontObject(GameFont(1, 1, 1))
check(tab:GetDisabledFontObject() == chosen, "and light again when chosen")
local row = CreateFrame("Frame", nil, list.ScrollTarget)
local parchment = Tex(row, "UI-Achievement-Parchment-Horizontal", "BACKGROUND")
list:Update()
G.tick()
check(parchment.alpha == 0, "a list's new rows are dressed")
K:RefreshStyle()
check(#G.errors == 0, "new colours: " .. tostring(G.errors[1]))
trade:Hide()
check(next(M.open) == nil, "nothing is watched while no window is open")

-- Switched off; and a window that loads later.
bank:Show()
check(bankRock.alpha ~= 0, "a window that is switched off stays the game's")
local shop = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
local shopRock = Tex(shop, "auctionhouse-background-index", "BACKGROUND")
W.fireEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
check(shopRock.alpha == 0, "one that loads when needed")

-- Another addon's window, made late: OneForAll's timetable of zeppelins.
G.tick()
local dock = CreateFrame("Frame", "OneForAllDockTimer", UIParent)
local ground = Tex(dock, "Interface\\AddOns\\OneForAll\\ground", "BACKGROUND")
local rim = CreateFrame("Frame", nil, dock)
local shut = CreateFrame("Button", nil, dock)
local icon = Tex(shut, "Interface\\AddOns\\OneForAll\\icon_close", "ARTWORK")
dock.title, dock.lines = dock:CreateFontString(), {}
local function tell(...)
	for i, l in ipairs({ ... }) do
		local line = dock.lines[i] or dock:CreateFontString()
		dock.lines[i] = line
		line:SetText(l[1]) line:SetTextColor(l[2], l[3], l[4]) line:Show()
	end
	dock:SetHeight(100)
end
local gromgol, away, city, soon, about = { "To Grom'gol", 1, 1, 1 }, { "arrives in 3:53", 0.75, 0.75, 0.75 }, { "To Undercity", 1, 1, 1 }, { "leaves in 0:02", 0.45, 1, 0.45 }, { "Estimated times", 0.6, 0.6, 0.6 }
tell(gromgol, away, city, soon, about)
G.tick()
check(#G.errors == 0 and not ground:IsShown() and not icon:IsShown() and not rim:IsShown() and shut:IsShown(), "zeppelins: without the addon's art " .. tostring(G.errors[1]))
local lines = dock.lines
check(lines[2].points[1][1] == "TOPRIGHT" and lines[2].points[1][5] == lines[1].points[1][5] and lines[4].points[1][5] == lines[3].points[1][5] and lines[3].points[1][5] < lines[1].points[1][5], "the time beside its place")
check(lines[4].textColor[1] == (K.Style.Color("rep")) and lines[5].textColor[1] == (K.Style.Color("muted")), "green for what leaves, quiet for the small print")
local tall = dock.height
dock:SetHeight(100)
check(dock.height == tall and lines[4].textColor[1] == (K.Style.Color("rep")) and lines[4].points[1][1] == "TOPRIGHT", "sized again without new words: nothing moves")
tell(gromgol, soon, city, away, about)
check(dock.height == tall and lines[2].textColor[1] == (K.Style.Color("rep")) and lines[4].textColor[1] == (K.Style.Color("soft")), "and so each second")

-- The page.
local O = {}
H.loadModule("KaelUI_Options", O)
O.window:Show()
O.Show("skins")
local settings
for _, f in ipairs(W.frames) do if f.switches then settings = f end end
check(settings and settings.switches.macros.state == "off" and settings.switches.trade.state == "on" and not settings.hint:IsShown(), "a switch for each")
settings.switches.macros:Click()
check(K:GetDB("Skins").macros and settings.hint:IsShown(), "switched on, with a word about loading anew")
G.enterCombat()
check((W.blockedMessages or 0) == 0, "nothing is refused")
do -- the invitation to a group, with its roles
	LFGInvitePopup:Show()
	check(Ours(LFGInvitePopup) == 1 and Ours(LFGInvitePopup.accept) > 0, "the invitation: our ground and buttons")
	LFGInvitePopup:Hide()
end
do -- a menu of the right mouse button
	local menu = CreateFrame("Frame", nil, UIParent)
	menu:Hide()
	menu.Generate = MenuStyle1Mixin.Generate
	menu:Generate()
	check(menu.ground.texture:find("card") and Ours(menu) == 1, "a menu: our ground, on the game's own picture")
	local line = CreateFrame("Button", nil, menu)
	local head, entry, name, off = Text(line, 1, 0.82, 0), Text(line, 1, 1, 1), Text(line, 0, 1, 0), Text(line, 0.5, 0.5, 0.5)
	local arrow, mark = Tex(line, "Interface\\ChatFrame\\ChatFrameExpandArrow"), Tex(line, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
	entry.SetFont = function() error("not allowed on a menu's words") end
	Text(line, H.secret(1), H.secret(1), H.secret(1))
	menu:Show()
	W.update()
	local function like(text, key) return math.abs(text.textColor[1] - (K.Style.Color(key))) < 0.01 end
	check(like(head, "muted") and like(entry, "ink") and entry.font[1]:find("Barlow"), "headings quiet, entries light, in our letters")
	check(name.textColor[1] == 0 and name.textColor[2] == 1 and off.textColor[1] == 0.5, "a quality's colour stays, what can't be chosen stays grey")
	check(arrow.desaturated and not mark.desaturated, "the arrow loses its gold, the raid marks stay as they are")
	check(Ours(menu) == 1 and Ours(line) == 0, "nothing is added to it")
	menu:Hide()
	local walked = false
	menu.GetRegions = function() walked = true end
	for _ = 1, 5 do W.update(0.1) end
	check(not walked, "closed: left alone")
end
settings.reload:Click()
check(G.calls[#G.calls] == "reload", "loads anew")
for _, window in ipairs(M.LIST) do check(K.L[window[2]] ~= nil, "a name for " .. window[1]) end
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
died:Show()
for i, picture in ipairs(release.pictures) do check(picture.alpha == 0, "the button of a question: the game's picture " .. i .. " is gone") end
check(Ours(release) == 2 and #G.errors == 0, "and ours is there " .. tostring(G.errors[1]))
died:Hide()
died:Show()
check(Ours(release) == 2, "once only")
BNToastFrame:Show()
check(BNToastFrame.edge.alpha == 0 and BNToastFrame.IconTexture.alpha == 1 and crossed.alpha == 0, "the note about a friend: our ground, their sign, our cross")
BNToastFrame:Hide()
BNToastFrame:Show()
local note, fold = ShardTransferImminentFrame, ShardTransferImminentMinimizeButton
note:Show()
fold:Show()
check(note.edge.alpha == 0 and small.alpha == 0 and Ours(note) >= 1 and Ours(fold) >= 1, "the note of the refreshing world is ours")
local before, signs = Ours(note), {}
for _, t in ipairs({ fold:GetRegions() }) do if t.GetText and t:GetText() then signs[#signs + 1] = t end end
check(#signs == 1 and signs[1]:GetText() == "–", "its button folds it away")
note:Hide()
check(signs[1]:GetText() == "+", "and out again")
note:Show()
check(Ours(note) == before and #G.errors == 0, "dressed once " .. tostring(G.errors[1]))
G.finish()
