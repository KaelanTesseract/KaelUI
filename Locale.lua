-- Texts: K.L["English text"] gives the chosen language's, or the English itself.
local K = KaelUI
K.locales = {}

local active
K.L = setmetatable({}, { __index = function(_, text)
	return active and active[text] or text
end })

-- language: "deDE", "enUS", or nil for the game's own.
function K:SetLanguage(language)
	if KaelUIDB then KaelUIDB.language = language end
	K:ApplyLanguage()
end

function K:ApplyLanguage()
	active = K.locales[KaelUIDB and KaelUIDB.language or GetLocale()]
end
