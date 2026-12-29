-- The core: modules, waiting for combat to end, and the slash command. KaelUI is the one global table every
-- module and plugin builds on.
local ADDON_NAME = ...

KaelUI = {}
local K = KaelUI

local modules, order = {}, {} -- name -> { defaults, OnEnable, OnStyle, options }; and the names in order
local started = false

-- Runs fn; an error goes to the game's error handler (so BugSack shows it) and stops nobody else.
local function Safe(fn, ...)
	if fn then return xpcall(fn, geterrorhandler(), ...) end
end
K.Safe = Safe

function K:Print(text)
	print("|cff4c8dffKaelUI|r: " .. text)
end

-- ---- combat ---------------------------------------------------------------------------------------------------
-- Protected frames can't be moved, sized, shown or hidden in combat.
local waiting = {}

function K:AfterCombat(fn)
	if InCombatLockdown() then
		for _, other in ipairs(waiting) do if other == fn then return end end -- (once is enough)
		waiting[#waiting + 1] = fn
	else
		Safe(fn)
	end
end

local function CombatEnded()
	local list = waiting
	waiting = {}
	for _, fn in ipairs(list) do Safe(fn) end
end

-- ---- modules --------------------------------------------------------------------------------------------------
local function Enable(name)
	Safe(modules[name].OnEnable, K:GetDB(name))
end

-- spec: defaults (table), OnEnable(db) once after login, OnStyle(db) whenever looks or profile change,
-- options (for the settings window). A plugin loaded later starts at once.
function K:RegisterModule(name, spec)
	if modules[name] then error("KaelUI: module '" .. name .. "' is registered twice", 2) end
	modules[name] = spec
	order[#order + 1] = name
	if started then Enable(name) end
end

function K:GetModule(name)
	return modules[name]
end

local styleWaiting = false
function K:RefreshStyle()
	if styleWaiting then return end
	styleWaiting = true
	K:AfterCombat(function()
		styleWaiting = false
		for _, name in ipairs(order) do Safe(modules[name].OnStyle, K:GetDB(name)) end
	end)
end

-- ---- /kui -----------------------------------------------------------------------------------------------------
local commands, commandOrder = {}, {}

function K:RegisterCommand(word, help, fn)
	if not commands[word] then commandOrder[#commandOrder + 1] = word end
	commands[word] = { help = help, run = fn }
end

-- { word, help } of each, for the help window
function K.Commands()
	local list = {}
	for i, word in ipairs(commandOrder) do list[i] = { word = word, help = commands[word].help } end
	return list
end
function K.RunCommand(word) Safe(commands[word].run, "") end

K:RegisterCommand("help", "Help: first steps, where to find what, all commands", function() K:Help() end)

SLASH_KAELUI1 = "/kui"
SlashCmdList.KAELUI = function(message)
	local word, rest = strtrim(message or ""):match("^(%S*)%s*(.-)$")
	local command = commands[word:lower()]
	if command then
		Safe(command.run, rest)
		return
	end
	K:Print(K.L["Commands:"])
	for _, name in ipairs(commandOrder) do
		print("  /kui " .. name .. " - " .. K.L[commands[name].help])
	end
end

-- ---- start ----------------------------------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, name)
	if event == "PLAYER_REGEN_ENABLED" then
		CombatEnded()
	elseif event == "ADDON_LOADED" then
		if name == ADDON_NAME then K:LoadDB() end
	elseif event == "PLAYER_LOGIN" then
		if started then return end
		started = true
		for _, module in ipairs(order) do Enable(module) end
	elseif event == "PLAYER_LOGOUT" then
		K:CleanDB()
	end
end)
