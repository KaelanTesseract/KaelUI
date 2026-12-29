-- A small game world shared by the suites: combat, chat output, the error handler, and starting the addon.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "")
local H = dofile(lib .. "harness.lua")
local W = dofile(lib .. "widgets.lua")
local G = { H = H, W = W, check = H.check, combat = false, printed = {}, errors = {}, guid = "Player-1-A", locale = "enUS", loadable = {} }

W.install({ inCombat = function() return G.combat end,
	isAddonCaller = function(level) return H.isAddonSource(H.callerSource(level + 1)) end })
function InCombatLockdown() return G.combat end
function print(s) G.printed[#G.printed + 1] = s end
function strtrim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function tinsert(t, v) table.insert(t, v) end
function geterrorhandler() return function(e) G.errors[#G.errors + 1] = tostring(e) end end
function UpdateUIPanelPositions(frame) frame.placed = 16 / frame:GetScale() end -- (the game: a place by its size)
function UnitGUID() return G.guid end
function GetLocale() return G.locale end
C_AddOns = { LoadAddOn = function(name)
	if G.loadable[name] then G.loadable[name]() return true end
	return false, "MISSING"
end }
-- Timers: After runs at the next G.tick(), tickers on every G.tick() until cancelled.
G.timers = {}
-- (No talents yet, as for a new character.)
C_SpecializationInfo = { GetActiveSpecGroup = function() return 1 end, GetCombatConfigIDForSpecGroup = function() end }
C_Timer = {
	After = function(_, fn) G.timers[#G.timers + 1] = { fn = fn, once = true } end,
	NewTicker = function(seconds, fn)
		local t = { fn = fn, seconds = seconds }
		function t:Cancel() self.cancelled = true end
		G.timers[#G.timers + 1] = t
		return t
	end,
}
W.reveal = H.reveal -- (the game itself knows whom a secret event is about)
function G.tick()
	local list = G.timers
	G.timers = {}
	for _, t in ipairs(list) do
		if not t.cancelled then t.fn(t) end
		if not t.once and not t.cancelled then G.timers[#G.timers + 1] = t end
	end
end
-- Colours and curves.
RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, DRUID = { r = 1, g = 0.49, b = 0.04 } }
setmetatable(RAID_CLASS_COLORS, { __index = function(_, key) if H.isSecret(key) then error("a secret value was used as a key", 2) end end })
G.class = "PRIEST"
function UnitClass(unit) if unit == "player" then return "Class", G.class end return G.unit(unit, "class") and "Class", G.unit(unit, "class") end
Enum = { UITextureSliceMode = { Stretched = 0, Tiled = 1 }, LuaCurveType = { Step = 1, Linear = 0 }, StatusBarInterpolation = { Immediate = 0 },
	StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 } }
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGB = function(c) return c.r, c.g, c.b end } end
local function Curve()
	return { points = {}, SetType = function(c, t) c.type = t end, ClearPoints = function(c) c.points = {} end,
		AddPoint = function(c, x, y) c.points[#c.points + 1] = { x, y } end }
end
C_CurveUtil = { CreateColorCurve = Curve, CreateCurve = Curve,
	EvaluateColorValueFromBoolean = function(b, yes, no) return H.secret(H.reveal(b) and yes or no) end }
function GetPhysicalScreenSize() return 1920, 1080 end
function issecretvalue(v) return H.isSecret(v) end
G.units = {}
function G.unit(unit, field) return G.units[unit] and G.units[unit][field] end
SlashCmdList = {}
function UnitIsGhost() return false end
function GetInstanceInfo() return "Moor", "none", 0, "", 0, 0, false, 0 end
UIParent = W.CreateFrame("Frame", "UIParent")
UIParent:SetSize(1365.33, 768)
UIParent.center = { 682.67, 384 }

function G.load()
	H.loadAddon({})
	G.languages = KaelUI.locales
	return KaelUI
end
-- As after a /reload with another language (the addon keeps the words of one only).
function G.language(language)
	KaelUI.locales = G.languages
	KaelUI:SetLanguage(language)
end
-- The saved table arrives after the files have run, then the player logs in. first: with the questions of the first start.
function G.start(saved, first)
	KaelUIDB = saved
	W.fireEvent("ADDON_LOADED", "KaelUI")
	if not first then -- (nobody new, unless the test is about that: the first questions would open)
		if not saved then KaelUIDB.welcome = nil end
		if KaelUIDB and not KaelUIDB.news then KaelUIDB.news = { seen = "999", hint = true } end -- (what is new was told already)
		KaelUIDB.addons.chars = KaelUIDB.addons.chars or {}
		KaelUIDB.addons.chars[G.guid] = KaelUIDB.addons.chars[G.guid] or { name = "Kael" }
	end
	W.fireEvent("PLAYER_LOGIN")
end
function G.enterCombat() W.fireEvent("PLAYER_REGEN_DISABLED"); G.combat = true end
function G.leaveCombat() G.combat = false; W.fireEvent("PLAYER_REGEN_ENABLED") end
function G.said(text) return (G.printed[#G.printed] or ""):find(text, 1, true) ~= nil end
function G.finish()
	H.check(#W.violations == 0, "nothing done that Blizzard's widgets refuse (" .. table.concat(W.violations, ", ") .. ")")
	H.finish()
end
return G
