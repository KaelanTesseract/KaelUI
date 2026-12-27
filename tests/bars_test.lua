-- The action bars: their looks, the layout for Edit Mode, fading out.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bars.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local B = {}
H.loadModule("KaelUI_Bars", B)
G.start(nil)
function K:QuestListPlace() return -9, -150, 33 end

-- Looks.
local one = MainActionBar.actionButtons[1]
check(not one.NormalTexture:IsVisible() and not one.SlotArt:IsVisible() and not one.SlotBackground:IsVisible(), "no frame and no ground: an empty slot is see-through")
check(one.IconMask.texture:find("slot_mask") and one.cooldown.swipe:find("slot_mask"), "rounded icons and cooldowns")
check(one.HotKey.font[1]:find("Barlow") and one.cooldown.countdown == "KaelUIBarsTime" and _G.KaelUIBarsTime.font[1]:find("Barlow"), "keys and times in our font")
check(one.CheckedTexture.texture:find("slot_ring") and one.PushedTexture.texture:find("slot_ring"), "thin edges for pressed and active")
check(one.Name.alpha == 0, "no macro names")
check(StanceBar.actionButtons[1].HotKey.font, "the small bars too")
check(not CharacterMicroButton.art[1]:IsVisible() and not MicroMenu.BorderArt:IsVisible() and not BagsBar.BorderArt:IsVisible() and G.line.alpha == 0, "menu and bags without the game's art")
local function has(parent, shape)
	for _, f in ipairs(W.frames) do if f.kind == "Texture" and f.parent == parent and tostring(f.texture):find(shape) then return true end end
end
check(has(CharacterMicroButton, "menu_character") and has(MainMenuBarBackpackButton, "menu_bag"), "but with our symbols")
check(CharacterMicroButton:GetNormalTexture() and CharacterMicroButton:GetDisabledTexture(), "the pictures are only unseen: the game still works with them")
one.PushedTexture.texture = "blizzard"
W.fireEvent("EDIT_MODE_LAYOUTS_UPDATED")
G.tick()
check(one.PushedTexture.texture:find("slot_ring"), "painted again when the layout changes")

check(not MainActionBar.EndCaps.LeftEndCap.Texture:IsVisible() and not MainActionBar.EndCaps.RightEndCap.Texture:IsVisible(), "no lions")
check(G.cvars.cooldownViewerEnabled == "0", "the game's second row of cooldowns is off")
G.cvars.cooldownViewerEnabled = "1"
K:HideCooldownManagerOnce()
check(G.cvars.cooldownViewerEnabled == "1", "only once: switched on again it stays")

-- The totem bar.
local place, totem = MultiCastSlotButton1, MultiCastActionButton1
check(not place.background:IsVisible() and not place.overlayTex:IsVisible() and not totem.overlayTex:IsVisible() and not totem.NormalTexture:IsVisible(), "totems without the game's frames")
local function edged(parent, color)
	local r, g, b = K.Style.Color(color)
	for _, f in ipairs(W.frames) do
		local c = f.kind == "Texture" and f.parent == parent and tostring(f.texture):find("slot_ring") and f.vertexColor
		if c and c[1] == r and c[2] == g and c[3] == b then return true end
	end
end
check(edged(place, "earth") and edged(totem, "earth") and edged(MultiCastActionButton6, "fire") and not edged(totem, "fire"), "an edge in the element's colour, on every page")
MultiCastFlyoutFrame_ToggleFlyout()
local none, spell = unpack(MultiCastFlyoutFrame.buttons)
check(not MultiCastFlyoutFrame.top:IsVisible() and none.icon.alpha == 0 and spell.icon.alpha == 1, "the list in our looks, a cross for no totem")
local shield = B.totemShield
check(MultiCastFlyoutFrame:GetFrameStrata() == "FULLSCREEN" and MultiCastFlyoutFrame.mouse and shield:IsVisible() and shield.mouse and shield:GetFrameStrata() == "HIGH", "the list lies in front, and clicks beside it do nothing")
MultiCastFlyoutFrame_ToggleFlyout(8071)
check(none.icon.alpha == 1, "which goes when the button shows a spell")
MultiCastFlyoutFrame:Hide()

-- Fading.
local update = B.watch.scripts.OnUpdate
local function wait(seconds) for _ = 1, math.ceil(seconds / 0.05) do update(B.watch, 0.05) end end
local left, right = MultiBarBottomRight, MultiBarRight
wait(3)
check(left.alpha ~= 0, "the side bars stay for a moment")
wait(3)
check(left.alpha == 0 and right.alpha == 0 and MainActionBar.alpha ~= 0 and BagsBar.alpha ~= 0, "then they fade out, middle and menu stay")
check(CharacterBag0Slot.alpha == 0 and MainMenuBarBackpackButton.alpha ~= 0, "the bag slots hide behind the backpack")
check(CharacterBag0Slot.mouse == false, "and don't catch the mouse there")
G.mouse = "MultiBarRight"
wait(0.5)
check(right.alpha == 1 and left.alpha == 0, "the mouse brings back its bar only")
G.mouse = "BagsBar"
wait(0.5)
check(CharacterBag0Slot.alpha == 0, "above the backpack nothing happens")
G.mouse = "MainMenuBarBackpackButton"
wait(0.5)
check(CharacterBag0Slot.alpha == 1, "on it the bag slots come")
G.mouse = "BagsBar"
wait(2)
check(CharacterBag0Slot.alpha == 1 and CharacterBag0Slot.mouse, "and stay while the mouse is on them")
G.mouse = nil
wait(6)
check(right.alpha == 0, "gone again afterwards")
G.enterCombat()
wait(0.5)
check(left.alpha == 1 and right.alpha == 1 and not W.blockedMessages, "both there in a fight, nothing blocked")
G.leaveCombat()
wait(6)
W.fireEvent("ACTIONBAR_SHOWGRID")
wait(0.5)
check(left.alpha == 1, "there while a spell is dragged")
W.fireEvent("ACTIONBAR_HIDEGRID")
local db = K:GetDB("Bars")
db.alpha, db.delay = 0.3, 0
G.mouse = "MultiBarBottomRight"
wait(0.5)
G.mouse = nil
wait(1)
check(math.abs(left.alpha - 0.3) < 0.001, "as faint and as soon as chosen")
db.fade.left, db.fade.middle = "never", "combat"
wait(1)
check(left.alpha == 1, "never means never")
G.enterCombat()
wait(1)
check(math.abs(MainActionBar.alpha - 0.3) < 0.001 and math.abs(StanceBar.alpha - 0.3) < 0.001, "faded in a fight, if wanted")

-- The layout.
SlashCmdList.KAELUI("bars")
check(#G.calls == 0 and G.said("Not in combat"), "arranging is not for a fight")
G.leaveCombat()
SlashCmdList.KAELUI("bars")
check(table.concat(G.calls, ", ") == "save, added 4, active 4" and G.reloads == 1, "a new layout after the account's others, active, then a reload")
local new = G.saved.layouts[4]
check(#G.saved.layouts == 5 and new.layoutName == "KaelUI" and new.layoutType == 1 and G.saved.layouts[3].layoutName == "Test" and G.saved.layouts[5].layoutName == "Mine", "the others stay")
check(G.saved.layouts[3].systems[1].anchorInfo.relativeTo == "MicroMenuContainer", "and are not changed")
local function system(kind, index) for _, s in ipairs(new.systems) do if s.system == kind and s.systemIndex == index then return s end end end
local function setting(s, id) for _, entry in ipairs(s.settings) do if entry.setting == id then return entry.value end end end
local m, second, l, r = system(0, 1), system(0, 2), system(0, 3), system(0, 4)
check(m.anchorInfo.point == "BOTTOM" and m.anchorInfo.relativeTo == "UIParent" and second.anchorInfo.offsetY > m.anchorInfo.offsetY and not m.isInDefaultPosition, "two bars in the middle, one above the other")
check(l.anchorInfo.offsetX == -r.anchorInfo.offsetX and l.anchorInfo.offsetX < 0 and setting(l, 1) == 2 and setting(r, 1) == 2 and setting(m, 1) == 1, "one on each side in two rows")
check(setting(m, 2) == 12 and setting(m, 6) == 1 and setting(m, 9) == 0, "twelve buttons, no dragons, empty ones hidden")
check(setting(system(0, 11), 2) == 7 and system(0, 11).anchorInfo.offsetY > second.anchorInfo.offsetY, "the stances above them")
check(system(12).anchorInfo.offsetX == -9 and system(12).anchorInfo.offsetY == -150 and system(12).settings[1].value == 33, "the quest list below the map, if KaelUI_Map is on")
check(system(25).anchorInfo.point == "BOTTOM" and system(25).anchorInfo.offsetY > second.anchorInfo.offsetY, "the totems too")
check(system(0, 5).isInDefaultPosition and system(1).isInDefaultPosition, "everything else where it was")
check(G.toggles[1] and G.toggles[2] and G.toggles[3] and G.toggles[4] == false and G.toggles[5] and #G.toggles == 7, "bars 2 to 4 switched on, the others as they were")
G.layouts = { layouts = { G.saved.layouts[3], G.saved.layouts[4], G.saved.layouts[5] }, activeLayout = 3 }
G.calls = {}
SlashCmdList.KAELUI("bars")
check(table.concat(G.calls, ", ") == "save, active 4" and #G.saved.layouts == 5, "the next time the same layout is used")
-- Another character of the account: our layout is there, but not in use.
G.layouts.layouts = { G.saved.layouts[3], G.saved.layouts[4], G.saved.layouts[5] }
local function login() B.watch.scripts.OnEvent(B.watch, "PLAYER_ENTERING_WORLD") G.tick() G.tick() end
G.layouts.activeLayout = 4
login()
check(not K.barsMessage, "with our layout in use nothing is asked")
G.layouts.activeLayout = 3
login()
check(K.barsMessage and K.barsMessage:IsShown(), "with another one it asks")
G.calls, G.toggles, G.cvars.cooldownViewerEnabled = {}, nil, "1"
local loads = G.reloads
K.barsMessage.take:Click()
check(table.concat(G.calls, ", ") == "active 4" and G.toggles[1] and G.toggles[3] and G.cvars.cooldownViewerEnabled == "0" and G.reloads == loads + 1, "one click: the layout as it is, its bars, no second row of cooldowns, a reload")
G.layouts.activeLayout = 4
login()
check(not K.barsMessage:IsShown(), "then it is quiet")
local loose, docked = true, 0
function K:ChatIsLoose() return loose end
function K:DockChat() docked, loose = docked + 1, false end
login()
check(K.barsMessage:IsShown(), "it asks for loose chat windows too")
G.calls, loads = {}, G.reloads
K.barsMessage.take:Click()
check(docked == 1 and #G.calls == 0 and G.reloads == loads + 1, "they become tabs; the bars, already right, are left alone")
login()
check(not K.barsMessage:IsShown(), "quiet again")
G.layouts.activeLayout = 3
login()
K.barsMessage.no:Click()
login()
check(not K.barsMessage:IsShown(), "whoever wants it differently here isn't asked again")
G.layouts.layouts = { G.layout("1", 1), G.layout("2", 1), G.layout("3", 1), G.layout("4", 1), G.layout("5", 1) }
G.calls = {}
SlashCmdList.KAELUI("bars")
check(#G.calls == 0 and G.said("no room"), "no room for another: said, nothing changed")
G.finish()
