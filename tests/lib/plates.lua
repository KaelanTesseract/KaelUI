-- The game's nameplates, as far as KaelUI_Nameplates touches them. G.plate(unit, data) brings one, G.gone(unit) takes it away.
-- (After lib/units.lua.)
return function(G)
	local H, W = G.H, G.W
	local pool, bases = {}, {}
	G.bases = bases
	function hooksecurefunc(owner, name, after)
		local before = owner[name]
		rawset(owner, name, function(...) before(...) after(...) end)
	end
	AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up = "Right", "Up"
	C_NamePlate = {
		GetNamePlateForUnit = function(unit)
			if bases[unit] then return bases[unit] end
			for name, base in pairs(bases) do if G.units[name] == G.units[unit] then return base end end
		end,
		GetNamePlates = function() local list = {} for _, base in pairs(bases) do list[#list + 1] = base end return list end,
	}
	local function data(unit) return G.units[unit] or {} end
	function UnitCanAttack(_, unit) return data(unit).friend ~= true end
	function UnitNameplateShowsWidgetsOnly(unit) return data(unit).widget == true end
	function UnitThreatSituation(_, unit) local t = data(unit).threat if G.boss then return H.secret(t) end return t end
	G.role = "DAMAGER"
	function UnitGroupRolesAssigned() return G.role end
	function IsInGroup() return G.group == true end
	function G.plate(unit, units, quiet)
		G.units[unit] = units
		local base = W.CreateFrame("Frame", nil, UIParent)
		base:SetSize(190, 40)
		base.unitToken = unit
		local blizzard = table.remove(pool)
		if not blizzard then
			blizzard = W.CreateFrame("Button")
			blizzard.HealthBarsContainer = W.CreateFrame("Frame", nil, blizzard)
			blizzard.HealthBarsContainer.healthBar = W.CreateFrame("StatusBar", nil, blizzard.HealthBarsContainer)
			blizzard.HealthBarsContainer.healthBar:SetPoint("CENTER", blizzard, "CENTER", 0, 0)
			blizzard.HealthBarsContainer.healthBar:SetSize(166, 13)
			blizzard.SoftTargetFrame = W.CreateFrame("Frame", nil, blizzard)
		end
		blizzard:SetParent(base)
		blizzard:SetPoint("CENTER", base, "CENTER", 0, 0)
		blizzard:SetSize(190, 40)
		base.UnitFrame = blizzard
		bases[unit] = base
		if not quiet then W.fireEvent("NAME_PLATE_UNIT_ADDED", unit) end
		return base
	end
	function G.gone(unit)
		pool[#pool + 1] = bases[unit].UnitFrame
		W.fireEvent("NAME_PLATE_UNIT_REMOVED", unit)
		bases[unit], G.units[unit] = nil, nil
	end
end
