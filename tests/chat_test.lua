-- The chat's looks and tabs.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "chat.lua")(G)
local W, H, check = G.W, G.H, G.check
local K = G.load()
H.loadModule("KaelUI_Chat", {})
local one, tab1 = G.chatFrame(1)
G.place = { 1365.33 - 472, 26, 462, 204 }
local two, tab2 = G.chatFrame(4)
G.place = { 500, 300, 400, 200 }
local three = G.chatFrame(5)
G.place = nil
GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES = { one, two }
G.start(nil)

check(#G.errors == 0, "it dresses without an error (" .. table.concat(G.errors, "; ") .. ")")
check(not ChatFrame1Background.texture and not ChatFrame1ButtonFrameBackground.texture and not ChatFrame1EditBoxMid.texture and not tab1.Middle.texture,
	"Blizzard's boxes are gone")
check(one.font[1]:find("Barlow") and one.editBox.font[1]:find("Barlow") and two.font, "our font in every window and its input")
local size = one.font[2]
local function haze(frame)
	for _, f in ipairs(W.frames) do
		if f.kind == "Texture" and f.shown and tostring(f.texture):find("haze") and f.parent.parent == frame then return f end
	end
end
check(haze(one).texture:find("haze_corner") and haze(one).point[1] == "BOTTOMLEFT" and math.abs(haze(one).width - 472 * 1.32) < 0.01, "in a corner the haze comes out of it")
check(haze(two).point[1] == "BOTTOMRIGHT" and haze(two).texture:find("haze_corner"), "in the other corner too")
check(not haze(three).texture:find("corner"), "elsewhere a soft patch")
check(haze(one).parent.strata == "BACKGROUND", "the haze lies below the tabs")
local bar = one.ScrollBar
check(not bar.Track.Middle:IsVisible() and not bar.Track.Thumb.Middle:IsVisible() and not bar.Back.Texture:IsVisible(), "the scroll bar without the game's pictures")
tab2.glow:Show()
check(tab2.glow.texture:find("dot"), "new whispers are a dot")
FCFTab_UpdateColors(tab1, true)
FCFTab_UpdateColors(tab2, false)
for _, tab in ipairs({ tab1, tab2 }) do
	check(tab:GetNormalFontObject():GetFont() == K.Style.File("chat") and tab:GetNormalFontObject() == tab.Text:GetFontObject(), "a tab has our letters as its own, so it can't fall back to the game's")
end
check(tab1.Text.textColor[1] > 0.9 and tab2.Text.textColor[1] < 0.7, "the open tab is bright, the others quiet")
one.font = { "x", 5 }
W.fireEvent("UPDATE_CHAT_WINDOWS")
G.tick()
check(one.font[2] == size, "our size comes back after the game sets its own")
FCF_SetChatWindowFontSize(nil, ChatFrame1, 18)
check(ChatFrame1.font[1] == K.Style.File("chat"), "another size chosen in the chat's menu doesn't take our letters away")
K:GetDB("Chat").scale = 1.5
K:RefreshStyle()
check(math.abs(one.font[2] - size * 1.5) < 1e-6, "the text size can be changed")
tab1.Text:SetText("General")
tab2.Text:SetText("Loot / Trade")
FCFDock_UpdateTabs()
check(tab1.Text.width == 0 and tab1.width > tab1.Text:GetStringWidth(), "tab names are never cut")
check(tab1.alpha == 1 and tab2.alpha == 1, "and never faded out")
check(tab2.point[4] == tab1.width, "one after the other")

-- Whispers: small buttons over the tabs.
local function closeOf(tab)
	for _, f in ipairs(W.frames) do if f.attrs and f.attrs.macrotext == "/click " .. tab.name .. " MiddleButton" then return f end end
end
local a = G.whisper(11, "Mirella")
check(not ChatFrame11Background.texture and ChatFrame11.font[2] == one.font[2], "a window opened later is dressed too, in our size")
check(a.point[3] == "TOPLEFT" and a.point[5] > 0 and a.width > a.Text:GetStringWidth() and tab2.point[3] == "BOTTOMLEFT", "a whisper is a button above the tabs")
local back
for _, f in ipairs(W.frames) do if f.kind == "Texture" and f.parent == a and tostring(f.texture):find("button") then back = f end end
check(back.vertexColor and back.vertexColor[1] < 0.2, "a new one is dark from the start")
local close = closeOf(a)
check(close.template == "SecureActionButtonTemplate" and close.attrs.type == "macro" and close.shown, "with a cross that closes it the game's way")
check(close.point[4] == 8 + a.width and close.point[2] == UIParent, "the cross at the button's end")
local more = {}
for id = 12, 20 do more[id] = G.whisper(id, "Someone" .. id) end
check(more[20].point[5] > a.point[5] and not GENERAL_CHAT_DOCK.overflowButton.shown, "many whispers wrap into another row, all in sight")
for id = 12, 20 do G.closeWhisper(id) end
check(not closeOf(more[12]).shown and close.shown, "a closed one takes its cross along")
local b = G.whisper(12, "Tessik")
G.combat = true
local before, blocked = b.point[4], W.blockedMessages
G.closeWhisper(11)
check(b.point[4] == before, "in combat the others stay under their crosses")
local c = G.whisper(13, "Orlen")
check(c.point[4] >= before + b.width and W.blockedMessages == blocked and #W.violations == 0, "a new one joins at the end, nothing is blocked")
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check(b.point[4] == 0 and closeOf(c).shown and closeOf(b).point[4] == 8 + b.width, "after the fight they close up")
for _, button in ipairs({ ChatFrameMenuButton, ChatFrameChannelButton }) do
	check(button.parent == GENERAL_CHAT_DOCK and button.point[3] == "BOTTOMRIGHT" and not button.art[1]:IsVisible(), "a button of the game's at the end of the tabs, without its own picture")
end
check(not ChatFrameChannelButton.Icon:IsVisible() and ChatFrameMenuButton.point[4] < ChatFrameChannelButton.point[4], "the bubble before the speaker")
check(G.cvars.whisperMode == "popout", "each person who whispers gets a tab")

-- Fading out
local db, watch = K:GetDB("Chat"), nil
for _, f in ipairs(W.frames) do if f.events and f.events.CHAT_MSG_WHISPER and f.scripts.OnUpdate then watch = f end end
local over
for name, frame in pairs({ one = one, dock = GENERAL_CHAT_DOCK }) do function frame:IsMouseOver() return over == name end end
local function wait(seconds) for _ = 1, seconds * 10 do watch.scripts.OnUpdate(watch, 0.1001) end end
wait(20)
check(one.alpha == nil or one.alpha == 1, "the chat stays unless asked to go")
db.delay = 2
wait(1)
db.fade = "ooc"
wait(1)
check((one.alpha or 1) == 1, "it waits")
wait(3)
check(one.alpha == 0 and GENERAL_CHAT_DOCK.alpha == 0 and tab1.alpha == 1, "then window and row fade, the tabs with their row")
local loose = _G[three:GetName() .. "Tab"]
check(three.alpha == 0 and loose.alpha == 0, "a loose window's tab by itself")
loose:SetAlpha(0.4)
check(loose.alpha == 0, "whatever the game wants")
over = "one"
wait(1)
check(one.alpha == 1 and loose.alpha == 1, "the mouse brings it back")
over = nil
wait(4)
check(one.alpha == 0, "gone again")
W.fireEvent("CHAT_MSG_WHISPER", "secret")
wait(1)
check(one.alpha == 1, "a whisper brings it back")
wait(8)
check(one.alpha == 1, "for ten seconds")
wait(6)
check(one.alpha == 0, "not longer")
db.whisper = 0
W.fireEvent("CHAT_MSG_WHISPER", "secret")
wait(1)
check(one.alpha == 0, "switched off, it stays away")
do -- the arrows bring back what was typed last
	local box, now = one.editBox, 500
	local GetTimeBefore = GetTime
	function GetTime() return now end
	local function press(key) now = now + 1 box.scripts.OnKeyDown(box, key) box.scripts.OnArrowPressed(box, key) return box:GetText() end
	local function say(kind, target, text, line) box.where = { chatType = kind, tellTarget = target } box:SetText(text) box:AddHistoryLine(line or text) box:SetText("") end
	check(box.altArrows == false and press("UP") == "", "nothing typed yet, nothing comes")
	say("SAY", nil, "hello", "/s hello")
	say("SAY", nil, "/reload")
	say("PARTY", nil, "pull", "/p pull")
	say("WHISPER", "Berta Kahl", "hi", "/w Berta Kahl hi")
	box.where = { chatType = "PARTY" }
	box:SetText("half")
	check(press("UP") == "/w Berta Kahl hi", "the last line, with its channel: " .. box:GetText())
	check(press("UP") == "pull" and press("UP") == "/reload" and press("UP") == "/s hello" and press("UP") == "/s hello", "then the older ones; on the same channel only the words")
	check(press("DOWN") == "/reload" and press("DOWN") == "pull" and press("DOWN") == "/w Berta Kahl hi" and press("DOWN") == "half" and press("DOWN") == "half", "and back to what stood there")
	press("UP")
	say("PARTY", nil, "pull", "/p pull")
	check(press("UP") == "pull" and press("UP") == "/p pull" or box:GetText() == "/w Berta Kahl hi", "sent again it is the last, once")
	box.scripts.OnHide(box)
	check(two.editBox.scripts.OnKeyDown ~= nil and #G.errors == 0, "in every window")
	AutoCompleteBox = CreateFrame("Frame")
	AutoCompleteBox:Show()
	box:SetText("x")
	check(press("UP") == "x", "the list of names keeps its arrows")
	AutoCompleteBox:Hide()
	box:AddHistoryLine(H.secret("/w Someone x"))
	box:SetText("")
	check(press("UP") == "/p pull" or box:GetText() == "pull", "hidden names aren't kept")
	box:SetText("")
	box.scripts.OnHide(box)
	GetTime = GetTimeBefore
end
one.editBox:SetFocus()
wait(4)
check(one.alpha == 1, "while something is typed it is there")
one.editBox:ClearFocus()
wait(4)
G.enterCombat()
wait(1)
check(one.alpha == 1, "out of combat only: a fight shows it")
G.leaveCombat()
db.fade = "never"
wait(1)

-- As in the user's own settings: General and the log are tabs, Loot / Trade is loose.
G.windows = { { name = "General", shown = true, docked = 1 }, { name = "Log", docked = 2 }, { name = "Voice", shown = true },
	{ name = "Loot / Trade", shown = true }, { name = "" }, { name = "Second", shown = true } }
SlashCmdList.KAELUI("chat")
check(G.windows[4].docked == 3 and G.windows[6].docked == 4, "loose windows become the tabs at the right")
check(not G.windows[3].docked and not G.windows[5].docked and G.reloads == 1, "voice and closed ones don't; reloads")
SlashCmdList.KAELUI("chat")
check(G.reloads == 1 and G.said("already"), "a second time there is nothing to do")
-- somebody's profession in a line: the game's own link lies unseen over it
local made, twin = CreateFrame, nil
function CreateFrame(kind, name, parent, template)
	local frame = made(kind, name, parent, template)
	if template == "InlineHyperlinkFrameTemplate" then twin = frame end
	return frame
end
local line = one:CreateFontString()
local trade = "|Htrade:Player-1:7413:333|h[Enchanting]|h"
one.scripts.OnHyperlinkEnter(one, "item:5", "|Hitem:5|h[Thing]|h", line, 40, 2, 60, 14)
check(not twin, "other links are left alone")
one.scripts.OnHyperlinkEnter(one, "trade:Player-1:7413:333", trade, line, 40, 2, 60, 14)
check(twin and twin:IsShown() and twin.alpha == 0 and twin.line:GetText() == trade, "a profession's link gets a twin, unseen")
check(twin.width == 60 and twin.height == 14 and twin.point[2] == line and twin.point[4] == 40 and twin.point[5] == 2, "exactly over it")
check(not twin.scripts.OnHyperlinkEnter, "pointing at it asks for nothing")
twin.IsMouseOver = function() return false end
twin.scripts.OnUpdate(twin, 0.1)
check(not twin:IsShown(), "gone with the mouse")
CreateFrame = made
check(#G.errors == 0, "no errors (" .. table.concat(G.errors, "; ") .. ")")
G.finish()
