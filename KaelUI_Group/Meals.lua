local _, GR = ...

-- Eating and drinking: told by the buffs, which have the same few names for every food. Nobody can in a fight, and where buffs are
-- secret nothing is said.
local FOODS, DRINKS, BOTH = { 433, 1248377, 25690 }, { 430, 1249906 }, { 167152 }
local function Has(unit, spells)
	for _, id in ipairs(spells) do
		local name = C_Spell.GetSpellName(id)
		if name and C_UnitAuras.GetAuraDataBySpellName(unit, name, "HELPFUL") then return true end
	end
	return false
end
function GR.Meal(unit)
	if InCombatLockdown() or C_Secrets.ShouldAurasBeSecret() then return end
	if Has(unit, BOTH) then return "both" end
	local eats, drinks = Has(unit, FOODS), Has(unit, DRINKS)
	return eats and drinks and "both" or eats and "eat" or drinks and "drink" or nil
end
