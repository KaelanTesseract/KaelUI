-- Blizzard's chat in our looks: a soft haze instead of boxes, our font, plain tabs, a dot for new whispers.
-- Only textures, fonts and colours are touched, never Blizzard's own values, and nothing about what is written.
local _, C = ...
local K = KaelUI
local Style = K.Style
local UI = K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local CORNER = 130 -- (a window this near to two edges of the screen sits in the corner)
local REACH_X, REACH_Y = 1.32, 1.35 -- (how far the corner's haze goes beyond the window)
local SOFT = 120 -- (the haze's fading edge; see tools/make_shapes.py)
local BUTTON, ICON = 22, 16

local FRAME_ART = { "Background", "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture", "LeftTexture",
	"RightTexture", "BottomTexture", "TopTexture", "ButtonFrameBackground", "ButtonFrameTopLeftTexture", "ButtonFrameBottomLeftTexture",
	"ButtonFrameTopRightTexture", "ButtonFrameBottomRightTexture", "ButtonFrameLeftTexture", "ButtonFrameRightTexture",
	"ButtonFrameBottomTexture", "ButtonFrameTopTexture", "EditBoxLeft", "EditBoxRight", "EditBoxMid", "EditBoxFocusLeft",
	"EditBoxFocusRight", "EditBoxFocusMid" }
local TAB_ART = { "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight", "HighlightLeft", "HighlightMiddle", "HighlightRight" }
local EDIT_TEXTS = { "header", "headerSuffix", "languageHeader", "NewcomerHint", "prompt" }

local dressed = {}

function C.IsDressed(frame) return dressed[frame] ~= nil end
function C.Windows() return pairs(dressed) end -- (window, its parts)

local function Font(text)
	Style.ApplyFont(text, "chat", K:GetDB("Chat").scale * Style.Scale())
end

local function PaintTab(tab, selected)
	if not tab.Text then return end
	Font(tab.Text)
	tab.Text:SetTextColor(Style.Color(selected and "ink" or "muted"))
	if tab.conversationIcon then tab.conversationIcon:SetAlpha(0) end
	C.PaintChip(tab, selected)
end

-- In a corner of the screen the haze comes out of the corner and thins out; elsewhere it is a soft patch behind the window.
local function LayHaze(frame)
	local own = dressed[frame]
	local left, right, bottom, top = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
	if not left then return end
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	local x = left <= CORNER and "LEFT" or width - right <= CORNER and "RIGHT"
	local y = bottom <= CORNER and "BOTTOM" or height - top <= CORNER and "TOP"
	own.patch:SetShown(not (x and y))
	own.corner:SetShown(x and y and true or false)
	if not (x and y) then return end
	own.corner:ClearAllPoints()
	own.corner:SetPoint(y .. x, UIParent, y .. x, 0, 0)
	own.corner:SetSize((x == "LEFT" and right or width - left) * REACH_X, (y == "BOTTOM" and top or height - bottom) * REACH_Y)
	own.corner:SetTexCoord(x == "LEFT" and 0 or 1, x == "LEFT" and 1 or 0, y == "BOTTOM" and 0 or 1, y == "BOTTOM" and 1 or 0)
end

local function Paint(frame)
	local own, box = dressed[frame], frame.editBox
	Font(frame)
	Font(box)
	for _, key in ipairs(EDIT_TEXTS) do if box[key] then Font(box[key]) end end
	UI.Paint(own.patch, "menu", 0.85)
	UI.Paint(own.corner, "menu", 0.92)
	UI.Paint(own.track, "ink", 0.15)
	UI.Paint(own.thumb, "ink", 0.9)
	UI.Paint(own.down, "ink")
	UI.Paint(own.flash, "highlight")
	LayHaze(frame)
	UI.Paint(own.line, "ink", 0.2)
	own.line:SetHeight(Style.Pixel(box, 1))
	PaintTab(own.tab, frame:IsShown())
	own.tab.glow:SetVertexColor(Style.Color("highlight"))
end

-- A thin line with a thin handle, no arrows; the wheel, the handle and the way back down stay the game's.
local function DressScrollBar(frame, own)
	local bar = frame.ScrollBar
	local rail, handle = bar.Track, bar.Track.Thumb
	UI.Discard(rail.Begin, rail.Middle, rail.End)
	UI.Discard(handle.Begin, handle.Middle, handle.End)
	UI.Discard(bar.Back.Texture)
	UI.Discard(bar.Forward.Texture)
	bar.Back:EnableMouse(false)
	bar.Forward:EnableMouse(false)
	for key, parent in pairs({ track = rail, thumb = handle }) do
		local line = parent:CreateTexture(nil, key == "track" and "BACKGROUND" or "ARTWORK")
		line:SetTexture(Style.DEFAULTS.texture)
		line:SetPoint("TOP", parent, "TOP", 0, 0)
		line:SetPoint("BOTTOM", parent, "BOTTOM", 0, 0)
		line:SetWidth(3)
		own[key] = line
	end
	local button = frame.ScrollToBottomButton
	UI.HideButtonArt(button)
	own.down = button:CreateTexture(nil, "ARTWORK")
	own.down:SetTexture(MEDIA .. "chat_down")
	own.down:SetSize(14, 14)
	own.down:SetPoint("CENTER", button, "CENTER", 0, 0)
	own.flash = button.Flash -- (it blinks while there are newer lines below)
	own.flash:SetTexture(MEDIA .. "chat_down")
	own.flash:ClearAllPoints()
	own.flash:SetPoint("CENTER", button, "CENTER", 0, 0)
	own.flash:SetSize(14, 14)
end

-- ---- what was typed last: the arrow up brings it back ----------------------------------------------------------------------------
-- (The game keeps such lines too, but its own arrows don't answer here.)
local KEPT = 32
local said = {} -- newest last: { line = with its channel ("/p hello"), text = without, kind, target }

local function Where(box) -- which channel the input stands on
	local kind, target = box:GetAttribute("chatType"), box:GetAttribute("tellTarget")
	if issecretvalue(kind) or issecretvalue(target) then return end
	if kind == "CHANNEL" then target = box:GetAttribute("channelTarget") elseif kind ~= "WHISPER" and kind ~= "BN_WHISPER" then target = nil end
	return kind, target
end

local function Keep(box, line)
	if issecretvalue(line) or type(line) ~= "string" or line == "" then return end
	local own = { line = line }
	local text = box:GetText()
	if not issecretvalue(text) and text ~= "" and text ~= line then own.text, own.kind, own.target = text, Where(box) end
	for i = #said, 1, -1 do if said[i].line == line then table.remove(said, i) end end
	said[#said + 1] = own
	if #said > KEPT then table.remove(said, 1) end
end

local function Recall(box)
	local at, draft, last -- at: how many lines back; draft: what stood there before
	hooksecurefunc(box, "AddHistoryLine", function(_, line)
		at = nil
		K.Safe(Keep, box, line)
	end)
	local function Arrow(_, key)
		if key ~= "UP" and key ~= "DOWN" or last == GetTime() then return end
		last = GetTime() -- (a press is told twice, in the same moment)
		local names = _G.AutoCompleteBox
		if names and names:IsShown() then return end -- (the arrows choose a name there)
		local to = (at or 0) + (key == "UP" and 1 or -1)
		if to < 0 or to > #said then return end
		if not at then draft = box:GetText() end
		at = to > 0 and to or nil
		local own = said[#said + 1 - to]
		local text = not own and draft or own and own.line
		if own and own.text then -- (on the same channel already: only the words)
			local kind, target = Where(box)
			if kind and kind == own.kind and target == own.target then text = own.text end
		end
		box:SetText(text)
		box:SetCursorPosition(#box:GetText())
	end
	box:SetAltArrowKeyMode(false) -- (else the arrows belong to the character)
	box:HookScript("OnArrowPressed", function(...) K.Safe(Arrow, ...) end)
	box:HookScript("OnKeyDown", function(...) K.Safe(Arrow, ...) end)
	box:HookScript("OnHide", function() at = nil end)
end

local function Dress(frame)
	if dressed[frame] then return end
	local name = frame:GetName()
	local tab = _G[name .. "Tab"]
	for _, art in ipairs(FRAME_ART) do
		if _G[name .. art] then _G[name .. art]:SetTexture(nil) end
	end
	for _, art in ipairs(TAB_ART) do
		if tab[art] then tab[art]:SetTexture(nil) end
	end
	local haze = CreateFrame("Frame", nil, frame) -- (below everything: on the window itself it covered the tabs)
	haze:SetFrameStrata("BACKGROUND")
	haze:SetAllPoints(frame)
	local patch = haze:CreateTexture(nil, "BACKGROUND")
	patch:SetTexture(MEDIA .. "haze")
	patch:SetTextureSliceMargins(SOFT, SOFT, SOFT, SOFT)
	patch:SetPoint("TOPLEFT", frame, "TOPLEFT", -80, 110)
	patch:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 130, -80)
	local corner = haze:CreateTexture(nil, "BACKGROUND")
	corner:SetTexture(MEDIA .. "haze_corner")
	corner:Hide()
	local line = frame.editBox:CreateTexture(nil, "BACKGROUND")
	line:SetPoint("TOPLEFT", frame.editBox, "TOPLEFT", 5, -2)
	line:SetPoint("TOPRIGHT", frame.editBox, "TOPRIGHT", -5, -2)
	Recall(frame.editBox)
	C.WatchLinks(frame)
	-- The game fades the tabs nearly out; they stay readable, the colour says which one is open.
	hooksecurefunc(tab, "SetAlpha", function(_, alpha)
		local ours = C.TabAlpha(tab)
		if alpha ~= ours then tab:SetAlpha(ours) end
	end)
	tab:SetAlpha(1)
	tab.glow:SetTexture(MEDIA .. "dot")
	tab.glow:ClearAllPoints()
	tab.glow:SetPoint("LEFT", tab.Text, "RIGHT", 2, 4)
	tab.glow:SetSize(7, 7)
	local own = { patch = patch, corner = corner, line = line, tab = tab }
	DressScrollBar(frame, own)
	dressed[frame] = own
	haze:SetScript("OnShow", function() LayHaze(frame) end)
	haze:SetScript("OnSizeChanged", function() LayHaze(frame) end)
end

local function PaintAll()
	for frame in pairs(dressed) do Paint(frame) end
	C.LayRow()
	C.ApplyFade()
end

local function DressAll()
	for _, name in ipairs(CHAT_FRAMES) do
		if _G[name] then Dress(_G[name]) end
	end
	PaintAll()
end

-- One of the game's buttons, drawn as an icon of ours at the end of the tabs. Its own pictures move to a hidden frame, so
-- whatever the game does to them stays unseen; clicks and tooltips are still the game's.
local function Icon(button, shape, place)
	if not button then return end
	UI.HideButtonArt(button)
	UI.Discard(button.Icon)
	button:SetParent(GENERAL_CHAT_DOCK)
	button:SetSize(BUTTON, BUTTON)
	button:ClearAllPoints()
	button:SetPoint("BOTTOMRIGHT", GENERAL_CHAT_DOCK, "BOTTOMRIGHT", -place * BUTTON, 0)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(MEDIA .. shape)
	icon:SetSize(ICON, ICON)
	icon:SetPoint("CENTER", button, "CENTER", 0, 0)
	UI.Paint(icon, "muted")
	button:HookScript("OnEnter", function() UI.Paint(icon, "ink") end)
	button:HookScript("OnLeave", function() UI.Paint(icon, "muted") end)
end

local function VoiceButtons() -- (deafen and mute, in a voice channel only: they hung below the speaker, over the messages)
	local deafen, mute = _G.ChatFrameToggleVoiceDeafenButton, _G.ChatFrameToggleVoiceMuteButton
	if not deafen or not mute then return end
	deafen:ClearAllPoints()
	deafen:SetPoint("BOTTOMRIGHT", GENERAL_CHAT_DOCK, "TOPRIGHT", 0, 2)
	mute:ClearAllPoints()
	mute:SetPoint("RIGHT", deafen, "LEFT", -2, 0)
end

K:RegisterModule("Chat", {
	defaults = { scale = 1, fade = "never", alpha = 0, delay = 8, whisper = 10 },
	OnEnable = function()
		K:WhispersInTabs()
		DressAll()
		Icon(_G.ChatFrameChannelButton, "chat_voice", 0)
		Icon(_G.ChatFrameMenuButton, "chat_menu", 1)
		VoiceButtons()
		C.StartFade()
		if _G.CombatLogQuickButtonFrame_CustomTexture then _G.CombatLogQuickButtonFrame_CustomTexture:SetTexture(nil) end
		hooksecurefunc("FCFTab_UpdateColors", PaintTab)
		hooksecurefunc("FCFDock_UpdateTabs", C.LayRow)
		if _G.FCF_SetChatWindowFontSize then hooksecurefunc("FCF_SetChatWindowFontSize", PaintAll) end -- (chosen in the chat's menu)
		hooksecurefunc("FCF_OpenTemporaryWindow", DressAll) -- (a tab for a whisper: new, or used again with the game's size)
		if _G.EventRegistry then EventRegistry:RegisterCallback("EditMode.Exit", PaintAll, dressed) end -- (the chat may have moved)
		-- The game puts its own text size back when it reads the windows' settings.
		local events = CreateFrame("Frame")
		events:RegisterEvent("UPDATE_CHAT_WINDOWS")
		events:RegisterEvent("PLAYER_ENTERING_WORLD")
		events:SetScript("OnEvent", function() C_Timer.After(0, PaintAll) end)
	end,
	OnStyle = PaintAll,
})
