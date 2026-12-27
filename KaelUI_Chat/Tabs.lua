-- Every person who whispers gets a tab in the main chat window (the game's own feature, switched on here).
-- /kui chat: loose chat windows become tabs too. It writes the game's saved window settings and reloads, so Blizzard's
-- code builds the tabs itself. For each character once.
local K = KaelUI
local L = K.L

local FIRST = 4 -- (1 to 3 are General, the combat log and voice)

function K:WhispersInTabs()
	C_CVar.SetCVar("whisperMode", "popout")
end

-- The chat windows beside the main one, and the place of the last tab.
local function Loose()
	local loose, last = {}, 1
	for id = 1, Constants.ChatFrameConstants.MaxChatWindows do
		local _, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(id)
		if docked then
			last = math.max(last, docked)
		elseif shown and id >= FIRST then
			loose[#loose + 1] = id
		end
	end
	return loose, last
end
function K:ChatIsLoose() return #Loose() > 0 end

-- (To be seen after a reload.)
function K:DockChat()
	local loose, last = Loose()
	for i, id in ipairs(loose) do SetChatWindowDocked(id, last + i) end
end

function K:ArrangeChat()
	if not K:ChatIsLoose() then return K:Print(L["All chat windows are tabs already."]) end
	K:DockChat()
	ReloadUI()
end

K:RegisterCommand("chat", "Put the chat windows into tabs", function() K:ArrangeChat() end)
