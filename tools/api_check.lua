-- Runs a test suite and checks every call of the game's API against Blizzard's own interface descriptions:
-- missing or wrong arguments, secret values where they're refused, and events that don't exist.
-- luajit tools/api_check.lua <folder with Blizzard_APIDocumentationGenerated's files> <suite>   (from the repo root)
-- The descriptions aren't part of this repo: github.com/Gethe/wow-ui-source, branch forever.
local docs, suite = arg[1], arg[2]
local methods, functions, events, problems, checked = {}, {}, {}, {}, {}

-- ---- read the descriptions ------------------------------------------------------------------------------------
local anything = setmetatable({}, { __index = function(t) return t end })
local env = setmetatable({ APIDocumentation = { AddDocumentationTable = function(_, system)
	for _, fn in ipairs(system.Functions or {}) do
		if system.Type == "ScriptObject" then
			methods[fn.Name] = methods[fn.Name] or {}
			table.insert(methods[fn.Name], fn)
		else
			functions[(system.Namespace and (system.Namespace .. ".") or "") .. fn.Name] = fn
		end
	end
	for _, event in ipairs(system.Events or {}) do events[event.LiteralName] = true end
end } }, { __index = function() return anything end })
local list = io.popen(package.config:sub(1, 1) == "\\" and ('dir /b "' .. docs:gsub("/", "\\") .. '\\*.lua"') or ('ls "' .. docs .. '"'))
for name in list:lines() do
	local chunk = name:match("%.lua$") and loadfile(docs .. "/" .. name)
	if chunk then setfenv(chunk, env) pcall(chunk) end
end
list:close()

-- ---- check one call -------------------------------------------------------------------------------------------
local LUA_TYPES = { bool = "boolean", number = "number", luaIndex = "number", uiUnit = "number", SingleColorValue = "number",
	uiFontHeight = "number", cstring = "string", string = "string", UnitToken = "string", stringView = "string", table = "table" }
local H
local function Wrong(fn, given, count)
	for i, a in ipairs(fn.Arguments or {}) do
		local v = given[i]
		if v == nil then
			if not a.Nilable and a.Default == nil then return ("argument %d (%s) is missing"):format(i, a.Name) end
		elseif H.isSecret(v) then
			if a.NeverSecret or (fn.SecretArguments and fn.SecretArguments ~= "AllowedWhenTainted") then
				return ("argument %d (%s) may not be secret"):format(i, a.Name)
			end
		else
			local want = LUA_TYPES[a.Type]
			if want and type(v) ~= want and not (want == "string" and type(v) == "number") then
				return ("argument %d (%s) should be a %s, is a %s"):format(i, a.Name, want, type(v))
			end
		end
	end
end
local function Check(label, candidates, ...)
	checked[label] = true
	local why
	for _, fn in ipairs(candidates) do
		why = Wrong(fn, { ... })
		if not why then return end
	end
	local at = debug.getinfo(3, "Sl")
	problems[label .. ": " .. why .. "  (" .. at.short_src .. ":" .. at.currentline .. ")"] = true
end

-- Not in the descriptions, but registered in the game without an error.
for _, event in ipairs({ "ADDON_LOADED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "RAID_TARGET_UPDATE", "PLAYER_TOTEM_UPDATE", "UPDATE_CHAT_WINDOWS", "UPDATE_FACTION" }) do events[event] = true end
functions.issecretvalue = nil -- (made for secrets, whatever its description says)

local SKIP = { SetPoint = true, SetAttribute = true, GetPoint = true, SetScript = true } -- (free-form arguments)
local function WrapClasses(W)
	local done = {}
	for _, kind in ipairs({ "Frame", "Button", "StatusBar", "EditBox", "CheckButton" }) do
		local class = getmetatable(W.CreateFrame(kind)).__index
		while type(class) == "table" and not done[class] do
			done[class] = true
			for name, method in pairs(class) do
				if type(method) == "function" and methods[name] and not SKIP[name] then
					class[name] = function(self, ...) Check(name, methods[name], ...) return method(self, ...) end
				end
			end
			class = getmetatable(class) and getmetatable(class).__index
		end
	end
	for _, kind in ipairs({ "Texture", "FontString" }) do
		local class = getmetatable(W.region(kind)).__index
		for _, holder in ipairs({ class }) do
			for name, method in pairs(holder) do
				if type(method) == "function" and methods[name] and not SKIP[name] then
					holder[name] = function(self, ...) Check(name, methods[name], ...) return method(self, ...) end
				end
			end
		end
	end
end
local function WrapFunctions()
	for name, fn in pairs(functions) do
		local space, plain = name:match("^(.-)%.(.+)$")
		local holder = space and rawget(_G, space) or (not space and _G)
		local original = holder and rawget(holder, plain or name)
		if type(original) == "function" then
			rawset(holder, plain or name, function(...) Check(name, { fn }, ...) return original(...) end)
		end
	end
end

-- ---- run the suite --------------------------------------------------------------------------------------------
local load, exit = dofile, os.exit
local function Say(text) io.write(text, "\n") end -- (the test world keeps print)
function dofile(path)
	local result = load(path)
	if path:find("world.lua", 1, true) then
		H = result.H
		WrapClasses(result.W)
		local loadModule = H.loadModule
		H.loadModule = function(...) WrapFunctions() return loadModule(...) end
		_G.API_WORLD = result
	end
	return result
end
os.exit = function(code)
	for _, frame in ipairs(API_WORLD.W.frames) do
		for event in pairs(frame.events or {}) do
			if not events[event] then problems["no such event: " .. event] = true end
		end
	end
	local n, names = 0, {}
	for name in pairs(checked) do n = n + 1; names[n] = name end
	table.sort(names)
	Say(n .. " functions checked: " .. table.concat(names, " "))
	local bad = 0
	for problem in pairs(problems) do bad = bad + 1; Say("PROBLEM " .. problem) end
	Say(bad .. " problems")
	exit(code ~= 0 and code or (bad > 0 and 1 or 0))
end
load("tests/" .. suite .. "_test.lua")
