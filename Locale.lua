-- Texts: K.L["English text"] gives the chosen language's, or the English itself.
local K = KaelUI
K.locales = {}
-- What can be chosen, each by its own name; those our letters cannot write are named in the language in use.
K.LANGUAGES = { { "English", "enUS" }, { "Deutsch", "deDE" }, { "Français", "frFR" }, { "Español (España)", "esES" }, { "Español (Latinoamérica)", "esMX" },
	{ "Português (Brasil)", "ptBR" }, { "Italiano", "itIT" }, { "Russian", "ruRU" }, { "Korean", "koKR" }, { "Chinese (simplified)", "zhCN" }, { "Chinese (traditional)", "zhTW" } }

local active
K.L = setmetatable({}, { __index = function(_, text)
	return active and active[text] or text
end })
local L = K.L

-- { name, language } of all of them, the game's own (false) first.
function K:Languages()
	local foreign = { L["Russian"], L["Korean"], L["Chinese (simplified)"], L["Chinese (traditional)"] }
	local list = { { L["The game's"], false } }
	for i, own in ipairs(K.LANGUAGES) do list[#list + 1] = { foreign[i - #K.LANGUAGES + #foreign] or own[1], own[2] } end
	return list
end

-- language: "deDE", "enUS" ..., or nil for the game's own.
function K:Language() return KaelUIDB and KaelUIDB.language or GetLocale() end

function K:SetLanguage(language)
	if KaelUIDB then KaelUIDB.language = language end
	K:ApplyLanguage()
end

function K:ApplyLanguage() active = K.locales[K:Language()] end

-- The words of all the other languages need no room any more: another one comes with the next /reload.
function K:DropLanguages() K.locales = { [K:Language()] = active } end

-- Small letters, those with accents and the Russian ones too (the game's own lower() only knows a to z): for searching.
function K.Lower(text)
	text = text:lower():gsub("\195([\128-\158])", function(c) return c ~= "\151" and "\195" .. string.char(c:byte() + 32) or nil end)
	return (text:gsub("\208([\129\144-\175])", function(c)
		local n = c:byte()
		if n == 129 then return "\209\145" end
		return n < 160 and "\208" .. string.char(n + 32) or "\209" .. string.char(n - 32)
	end))
end
