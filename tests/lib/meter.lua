-- The game's damage meter, threat and the menu's place, as far as KaelUI_Meter touches them.
return function(G)
	local H, W = G.H, G.W
	local function hide(v) if G.combat then return H.secret(v) end return v end
	Enum.DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3 }
	Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
	G.fight = { [0] = { { "Brakka", "WARRIOR", 48200, 612.4 }, { "Kael", "SHAMAN", 41700, 529, true }, { "Lunis", "MAGE", 37900, 481 },
		{ "Torvin", "HUNTER", 29400, 373 }, { "Mirea", "PRIEST", 6100, 77 }, { "Sechs", "ROGUE", 900, 12 } }, [2] = { { "Mirea", "PRIEST", 52000, 660 } } }
	G.asked, G.seconds = {}, 79
	C_DamageMeter = {
		GetCombatSessionFromType = function(session, kind)
			G.asked = { session, kind }
			local out, total = {}, 0
			for i, s in ipairs(G.fight[kind] or {}) do
				total = total + s[3]
				out[i] = { name = hide(s[1]), classFilename = s[2], totalAmount = hide(s[3]), amountPerSecond = hide(s[4]), isLocalPlayer = s[5] or false }
			end
			return { combatSources = out, maxAmount = hide(G.fight[kind][1] and G.fight[kind][1][3] or 0), totalAmount = hide(total) }
		end,
		GetSessionDurationSeconds = function() return G.seconds end,
		ResetAllCombatSessions = function() G.fight = { [0] = {}, [2] = {} } end,
	}
	function AbbreviateNumbers(n)
		local v = H.reveal(n)
		local text = v >= 1000 and ("%.1fK"):format(v / 1000) or ("%d"):format(v)
		return H.isSecret(n) and H.secret(text) or text
	end
	-- Threat
	G.names = { player = { "Kael", "SHAMAN" }, party1 = { "Brakka", "WARRIOR" }, party2 = { "Lunis", "MAGE" }, party3 = { "Torvin", "HUNTER" }, party4 = { "Mirea", "PRIEST" } }
	G.threat = { player = { false, 84 }, party1 = { true, 100 }, party2 = { false, 61 }, party3 = { false, 38 }, party4 = { false, 22 } }
	G.enemy, G.group, G.role = "target", true, "DAMAGER"
	function UnitExists(unit) return G.names[unit] ~= nil or unit == "target" or unit == "targettarget" and G.enemy == unit end
	function UnitCanAttack(_, unit) return unit == G.enemy end
	function UnitName(unit) return G.names[unit][1] end
	function UnitClass(unit) return "Class", unit == "player" and G.class or G.names[unit] and G.names[unit][2] end
	function UnitIsUnit(a, b) return a == b end
	function IsInRaid() return false end
	function IsInGroup() return G.group end
	function GetNumGroupMembers() return 5 end
	function UnitGroupRolesAssigned() return G.role end
	function UnitDetailedThreatSituation(unit, enemy)
		local t = enemy == G.enemy and G.threat[unit]
		if not t then return end
		if G.boss then return H.secret(t[1]), H.secret(1), H.secret(t[2]), H.secret(t[2]), H.secret(1) end
		return t[1], 1, t[2], t[2], 1
	end
	for class, c in pairs({ WARRIOR = { 0.78, 0.61, 0.43 }, SHAMAN = { 0, 0.44, 0.87 }, MAGE = { 0.41, 0.8, 0.94 }, HUNTER = { 0.67, 0.83, 0.45 }, ROGUE = { 1, 0.96, 0.41 } }) do
		RAID_CLASS_COLORS[class] = { r = c[1], g = c[2], b = c[3] }
	end
	-- The menu's place: 232 units wide, its right end 23 from the screen's.
	local unit = 768 / 1080
	W.CreateFrame("Frame", "MicroMenuContainer", UIParent)
	W.CreateFrame("Frame", "BagsBar", UIParent)
	W.CreateFrame("Button", "MainMenuBarBackpackButton", BagsBar)
	MainMenuBarBackpackButton:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -23 * unit, 23 * unit)
	MainMenuBarBackpackButton:SetSize(33 * unit, 33 * unit)
	function MainMenuBarBackpackButton:GetRight() return 1000 * unit end
	function MicroMenuContainer:GetLeft() return (1000 - (G.menu or 232)) * unit end
	G.tip = {}
	GameTooltip = W.CreateFrame("Frame", "GameTooltip", UIParent)
	function GameTooltip:SetOwner() G.tip = {} end
	function GameTooltip:SetText(t) G.tip[1] = t end
	function GameTooltip:AddLine(t) G.tip[#G.tip + 1] = t end
	function GameTooltip:AddDoubleLine(a, b) G.tip[#G.tip + 1] = { a, b } end
end
