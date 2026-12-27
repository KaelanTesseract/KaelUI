-- The chat fades out like the action bars: never, out of combat, in combat, or always except under the mouse. It comes back while
-- something is typed, and for a while when someone whispers. Only transparency changes.
local _, C = ...
local K = KaelUI
local UI = K.UI

local CHECK = 0.1 -- (seconds between two looks at the mouse)
local LOOSE = { "QuickJoinToastButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton" } -- (buttons that aren't in a window)

local own = { alpha = 1, rest = 0 }
local fighting, since, whisper = false, 0, 0

-- A tab in the row fades with the row; one of a loose window hangs on the screen and has to do it itself.
function C.TabAlpha(tab) return tab:GetParent() == GENERAL_CHAT_DOCK and 1 or own.alpha end

local function Over(frame)
	if not frame or not frame:IsVisible() then return false end
	local over = frame:IsMouseOver()
	return not issecretvalue(over) and over
end

local function Wanted(db)
	if whisper > 0 or not UI.FadesNow(db.fade, fighting) or UI.NeedsAll() or Over(GENERAL_CHAT_DOCK) then return true end
	for frame, parts in C.Windows() do
		if frame.editBox:HasFocus() or Over(frame) or Over(parts.tab) then return true end
	end
	return false
end

local function Apply()
	GENERAL_CHAT_DOCK:SetAlpha(own.alpha)
	for frame, parts in C.Windows() do
		frame:SetAlpha(own.alpha)
		parts.tab:SetAlpha(C.TabAlpha(parts.tab))
	end
	for _, name in ipairs(LOOSE) do if _G[name] then _G[name]:SetAlpha(own.alpha) end end
end
C.ApplyFade = Apply

local function Update(_, elapsed)
	local db = K:GetDB("Chat")
	since, whisper = since + elapsed, whisper - elapsed
	if since >= CHECK then
		since = 0
		own.shown = Wanted(db)
		if own.shown then own.rest = db.delay end
	end
	if UI.FadeStep(own, elapsed, db.alpha) then Apply() end
end

function C.StartFade()
	fighting, own.rest = InCombatLockdown(), K:GetDB("Chat").delay
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			fighting = true
		elseif event == "PLAYER_REGEN_ENABLED" then
			fighting = false
		else
			whisper = K:GetDB("Chat").whisper
		end
	end)
	watch:SetScript("OnUpdate", Update)
	C.watch = watch
end
