-- For the procs: G.spells[id] = { name, icon, cost, cast }, G.usable[id], G.cooling[id]; G.now moves the clock.
return function(G)
	local S = G.H.secret
	Enum.SpellBookSpellBank, Enum.SpellBookItemType = { Player = 0, Pet = 1 }, { None = 0, Spell = 1 }
	G.spells = { { 403, "Lightning Bolt", 11, 30, 2000 }, { 331, "Healing Wave", 12, 50, 3000 }, { 1064, "Chain Heal", 13, 90, 2500 }, { 8042, "Earth Shock", 14, 40, 0 }, { 7384, "Overpower", 15, 5, 0 } }
	G.usable, G.cooling, G.sounds = {}, {}, {}
	local extra = { [16188] = "Nature's Swiftness", [16246] = "Clearcasting" }
	local function spell(id) for _, own in ipairs(G.spells) do if own[1] == id then return own end end end
	C_Spell = C_Spell or {}
	C_Spell.GetSpellName = function(id) local own = spell(id) return own and own[2] or extra[id] end
	C_Spell.GetSpellTexture = function(id) local own = spell(id) return own and own[3] or 900 end
	C_Spell.GetSpellInfo = function(id) local own = spell(id) return { name = own[2], castTime = own[5], iconID = own[3], spellID = id } end
	C_Spell.GetSpellPowerCost = function(id)
		local own = spell(id)
		if own[4] == "none" then return {} end
		return { { type = 1, cost = 999, requiredAuraID = 768, hasRequiredAura = false }, { type = 0, cost = own[4], requiredAuraID = 0, hasRequiredAura = false } }
	end
	C_Spell.IsSpellUsable = function(id) return G.usable[id] == true, G.usable[id] == "poor" end
	C_Spell.GetSpellCooldown = function(id) return { startTime = S(1), duration = S(5), isActive = G.cooling[id] ~= nil, isOnGCD = G.cooling[id] == "all" } end
	C_SpellBook = {
		GetNumSpellBookSkillLines = function() return 1 end,
		GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #G.spells } end,
		GetSpellBookItemInfo = function(slot) local own = G.spells[slot] return { name = own[2], spellID = own[1], iconID = own[3], itemType = 1 } end,
		IsSpellBookItemLowRank = function() return false end,
	}
	C_CVar = C_CVar or {}
	C_CVar.GetCVar = function(name) assert(name == "spellActivationOverlayOpacity") return "0.65" end
	SOUNDKIT = SOUNDKIT or {}
	SOUNDKIT.UI_POWER_AURA_GENERIC = 23287
	function PlaySound(id) G.sounds[#G.sounds + 1] = assert(id) end
	G.now = 100
	function wipe(t) for k in pairs(t) do t[k] = nil end return t end
	UnitIsDeadOrGhost = UnitIsDeadOrGhost or function() return false end
	function GetTime() return G.now end
	SpellActivationOverlayFrame = G.W.CreateFrame("Frame")
end
