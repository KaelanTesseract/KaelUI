-- Units for the unit frame suites: G.units[unit] = { health, max, name, ... }. What the game hides is a secret here.
return function(G)
	local H = G.H
	local S = H.secret
	G.casts, G.watched, G.durations = {}, {}, {}
	local u = G.unit
	function UnitExists(unit) return G.units[unit] ~= nil end
	function UnitHealth(unit) return S(u(unit, "health")) end
	function UnitHealthMax(unit) return S(u(unit, "max")) end
	function UnitHealthPercent(unit, predicted, curve)
		assert(predicted ~= false, "the late health: the bars show the predicted one")
		local part = u(unit, "health") / u(unit, "max")
		if curve.type ~= Enum.LuaCurveType.Step then return S(part * curve.points[2][2]) end
		local color
		for _, p in ipairs(curve.points) do if part >= p[1] then color = p[2] end end
		return { GetRGB = function() return S(color.r), S(color.g), S(color.b) end }
	end
	function UnitPower(unit, kind) return S(kind == 0 and u(unit, "mana") or u(unit, "power") or 0) end
	G.totems, G.combo = {}, 0
	function GetTotemDuration(slot) return G.totems[slot] end
	function GetTotemInfo(slot) if G.totems[slot] then return S(true), S("Totem"), S(0), S(60), S(100 + slot), 1, S(5) end end
	function GetComboPoints() return S(G.combo) end
	G.xp, G.xpMax, G.maxLevel = 620, 1000, 60
	function UnitXP() return G.xp end
	function UnitXPMax() return G.xpMax end
	function GetXPExhaustion() return G.rested end
	function GetMaxPlayerLevel() return G.maxLevel end
	function IsXPUserDisabled() return false end
	C_Reputation = { GetWatchedFactionData = function() return G.faction end, GetFactionDataByID = function() end }
	FACTION_STANDING_LABEL5, FACTION_STANDING_LABEL8 = "Friendly", "Exalted"
	StatusTrackingBarManager = G.W.CreateFrame("Frame", "StatusTrackingBarManager", UIParent)
	C_PetInfo = { GetPetHappiness = function() if G.mood then return G.mood, 100, 0 end end }
	function UnitPowerMax(unit) return u(unit, "powerMax") or 0 end
	function UnitPowerPercent() return S(50) end
	function UnitPowerType(unit) return 0, u(unit, "powerType") or "MANA" end
	function UnitName(unit) return u(unit, "name"), u(unit, "surname") end
	function UnitIsPlayer(unit) return u(unit, "player") == true end
	function UnitReaction(unit) return u(unit, "reaction") end
	function UnitIsTapDenied(unit) return u(unit, "tapped") == true end
	function UnitLevel(unit) return u(unit, "level") or 1 end
	UnitEffectiveLevel = UnitLevel
	UnitCanAttack = UnitCanAttack or function(_, unit) return (u(unit, "reaction") or 5) < 5 end
	C_QuestLog = C_QuestLog or {}
	C_QuestLog.GetTrivialRange = C_QuestLog.GetTrivialRange or function() return 9 end
	local function shade(...) local c = { ... } return { GetRGB = function() return c[1], c[2], c[3] end } end
	TRIVIAL_DIFFICULTY_COLOR, EASY_DIFFICULTY_COLOR, FAIR_DIFFICULTY_COLOR = shade(0.5, 0.5, 0.5), shade(0.25, 0.75, 0.25), shade(1, 0.82, 0)
	DIFFICULT_DIFFICULTY_COLOR, IMPOSSIBLE_DIFFICULTY_COLOR = shade(1, 0.5, 0.25), shade(1, 0.1, 0.1)
	function UnitClassification(unit) return u(unit, "rank") or "normal" end
	function UnitIsDeadOrGhost(unit) return u(unit, "dead") == true end
	function UnitIsConnected(unit) return u(unit, "offline") ~= true end
	function UnitIsGroupLeader(unit) return u(unit, "leader") or false end
	function UnitAffectingCombat() return G.combat end
	function IsResting() return G.resting == true end
	function GetRaidTargetIndex(unit) local m = u(unit, "mark"); if m then return S(m) end end
	function RegisterUnitWatch(f) G.watched[f] = true end
	function UnregisterUnitWatch(f) G.watched[f] = nil end
	-- G.casts[unit] = { name, channel = bool, locked = bool, id = n }
	function UnitCastingInfo(unit)
		local c = G.casts[unit]
		if c and not c.channel then return S(c.name), nil, S(1), nil, nil, nil, nil, S(c.locked), nil, c.id end
	end
	function UnitChannelInfo(unit)
		local c = G.casts[unit]
		if c and c.channel then return S(c.name), nil, S(1), nil, nil, nil, S(c.locked), nil, nil, nil, c.id end
	end
	function UnitCastingDuration(unit) return { of = G.casts[unit].name } end
	UnitChannelDuration = UnitCastingDuration
	C_StringUtil = { CreateNumericRuleFormatter = function() return { AddBreakpoint = function() end } end }
	C_DurationUtil = { CreateDurationTextBinding = function()
		return { SetFormatter = function() end, SetFontString = function() end,
			SetDuration = function(b, d) b.duration = d end, SetEnabled = function(b, v) b.enabled = v end }
	end }
	AuraContainerItemEnchantmentSlot = { MainHand = 0, OffHand = 1, Ranged = 2 }
	BuffFrame, DebuffFrame = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
	AnchorUtil = { FlowDirection = { Left = "Left", Down = "Down" } }
	PlayerFrame, TargetFrame, PetFrame, PlayerCastingBarFrame = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent),
		CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
	-- Blizzard's aura container: it makes its icons up front.
	local create = CreateFrame
	G.containers = {}
	function CreateFrame(kind, name, parent, template)
		if kind ~= "AuraContainer" then return create(kind, name, parent, template) end
		assert(template == "CustomAuraContainerTemplate")
		local c = create("Frame", name, parent)
		c.groups, c.refreshed = {}, 0
		function c:AddAuraGroup(key, filter, options)
			local group = { key = key, filter = filter, options = options, buttons = {} }
			for i = 1, 2 do
				local b = create("Button", nil, self)
				function b:SetIcon(t) self.icon = t end
				function b:SetDurationText(t, options) assert(t.font, "a text needs its font first"); self.time, self.timeFormat = t, options and options.textFormatter end
				function b:SetApplicationCount(t) assert(t.font); self.count = t end
				function b:SetSpellName(t) assert(t.font); self.spell = t end
				function b:SetDurationBar(bar, o) assert(bar.kind == "StatusBar" and bar.barTexture and o.direction); self.bar = bar end
				function b:AddDispelTypeTexture(t, o) assert(t.kind == "Texture" and t.parent == self and o.style and o.customDispelColorMap.Magic.GetRGBA); self.rings = (self.rings or 0) + 1 end
				function b:SetCancelAuraButtons(buttons) self.cancel = buttons end
				options.initializeFrame(b)
				group.buttons[i] = b
			end
			self.groups[#self.groups + 1] = group
		end
		function c:AddItemEnchantment(slot, options)
			assert(type(slot) == "number")
			self:AddAuraGroup("enchant" .. slot, "enchant", options)
		end
		function c:SetItemEnchantmentLayout(o) self.enchantLayout = o end
		function c:SetUnit(unit) self.unit = unit end
		function c:SetEnabled(v) self.on = v end
		function c:UpdateAllAuras() self.refreshed = self.refreshed + 1 end
		function c:SetAuraGroupCandidateFilters(key, filters)
			for _, group in ipairs(self.groups) do if group.key == key then group.options.candidateFilters = filters end end
		end
		function c:SetFlowLayoutAnchorPoint(p) self.anchor = p end
		function c:SetFlowLayoutGrowthDirection(h) self.growth = h end
		function c:SetFlowLayoutMaximumLineSize(w) self.line = w end
		G.containers[#G.containers + 1] = c
		return c
	end
	G.units.player = { health = 100, max = 100, power = 40, powerMax = 80, name = "Kael", player = true, class = "PRIEST", level = 22 }
	function G.target(t)
		G.units.target = t
		G.W.fireEvent("PLAYER_TARGET_CHANGED")
		G.tick()
	end
	-- breath and the like
	G.timers = {} -- name -> what is left, in thousandths
	function GetMirrorTimerProgress(name) return G.timers[name] or 0 end
	function GetMirrorTimerInfo(i) if G.under and i == 1 then return "BREATH", 60000, 60000, -1, 0, "Breath", 0 end return "UNKNOWN", 0, 0, 0, 0, "", 0 end
	MirrorTimerContainer = CreateFrame("Frame", nil, UIParent)
	MirrorTimerContainer:RegisterEvent("MIRROR_TIMER_START")
end
