-- Parties and raids. G.join(list, raid): { { name, class, group, ... }, ... }; the first is the player. After lib/units.lua.
-- The header works as Blizzard's SecureGroupHeaders.lua: it makes, sizes, orders and shows the buttons, in combat too.
return function(G)
	local H, W = G.H, G.W
	local S = H.secret
	local create, headers, drivers = CreateFrame, {}, {}
	G.headers, G.drivers, G.mode = headers, drivers, "solo"
	Enum.CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 3 }
	local region = getmetatable(create("Frame"):CreateTexture()).__index
	while rawget(region, "SetPoint") == nil do region = getmetatable(region).__index end
	function region:SetAlphaFromBoolean(b, yes, no) assert(type(H.reveal(b)) == "boolean") self.alpha = S(H.reveal(b) and yes or no) end
	local color = CreateColor
	function CreateColor(r, g, b, a) local c = color(r, g, b, a) c.GetRGBA = function() return r, g, b, a or 1 end return c end
	C_CurveUtil.EvaluateColorValueFromBoolean = function(b, yes, no) return S(H.reveal(H.reveal(b) and yes or no)) end
	local percent = UnitHealthPercent
	function UnitHealthPercent(unit, predicted, curve)
		assert(predicted ~= false, "the late health: the bars show the predicted one")
		if curve.type ~= Enum.LuaCurveType.Step then return percent(unit, predicted, curve) end
		local part, found = G.units[unit].health / G.units[unit].max
		for _, p in ipairs(curve.points) do if part >= p[1] then found = p[2] end end
		return { GetRGBA = function() return S(found.r), S(found.g), S(found.b), S(found.a or 1) end }
	end
	function UnitPowerPercent(unit, kind, unmodified, curve)
		assert(kind == 0 and curve)
		local part, found = (G.units[unit].mana or 200) / 200
		if curve.type ~= Enum.LuaCurveType.Step then return S(part * 100) end
		for _, p in ipairs(curve.points) do if part >= p[1] then found = p[2] end end
		return { GetRGBA = function() return S(found.r), S(found.g), S(found.b), S(found.a or 1) end }
	end
	function CreateUnitHealPredictionCalculator() return { GetIncomingHeals = function(c) return S(c.coming), S(0), S(0), S(false) end } end
	function UnitGetDetailedHealPrediction(unit, healer, c) assert(healer == "player") c.coming = G.units[unit].coming or 0 end
	function UnitInRange(unit) local u = G.units[unit] return S(u.far ~= true), S(u.unchecked ~= true) end
	function UnitIsUnit(a, b) if b == "target" then return S(G.targeted == a) end return G.units[a] == G.units[b] end
	function UnitPowerMax(unit, kind) assert(kind == 0) local u = G.units[unit] local most = (u.class == "WARRIOR" or u.class == "ROGUE") and 0 or 200 return G.hiddenMana and S(most) or most end
	function UnitPower(unit, kind) assert(kind == 0) return S(G.units[unit].mana or 200) end
	function UnitThreatSituation(unit) return G.units[unit].threat end
	function UnitGroupRolesAssigned(unit) local r = G.units[unit].role or "NONE" if G.hiddenRoles then return S(r) end return r end
	function GetPartyAssignment(what, unit) assert(what == "MAINTANK") return G.units[unit].main == true end
	function UnitHasIncomingResurrection(unit) local u = G.units[unit] return u ~= nil and u.raised == true end
	function UnitIsGhost(unit) local u = G.units[unit] return u ~= nil and u.ghost == true end
	Enum.SummonStatus = { None = 0, Pending = 1, Accepted = 2, Declined = 3 }
	C_IncomingSummon = { HasIncomingSummon = function(unit) return (G.units[unit].summon or 0) > 0 end, IncomingSummonStatus = function(unit) return G.units[unit].summon or 0 end }
	C_Secrets = C_Secrets or { ShouldAurasBeSecret = function() return G.hidden == true end }
	C_UnitAuras = C_UnitAuras or {}
	C_UnitAuras.GetAuraDataBySpellName = function(unit, name, filter)
		assert(filter == "HELPFUL" and not InCombatLockdown() and not G.hidden)
		return G.units[unit] and G.units[unit].buffs and G.units[unit].buffs[name] and { name = name } or nil
	end
	function IsInRaid() return G.mode == "raid" end
	function IsInGroup() return G.mode ~= nil and G.mode ~= "solo" end
	function GetNumGroupMembers() return G.mode ~= "solo" and #(G.members or {}) or 0 end
	G.now = 100
	function GetTime() return G.now end
	function GetReadyCheckStatus(unit) return G.units[unit].ready end
	function UnitClass(unit) local c = unit == "player" and G.class or G.units[unit] and G.units[unit].class if c then return "Class", c end end
	Enum.NumericRuleFormatRounding = { Nearest = 0, Up = 1, Down = 2 }
	C_StringUtil = C_StringUtil or {}
	function C_StringUtil.CreateNumericRuleFormatter() return { SetBreakpoints = function(f, list) for _, one in ipairs(list) do assert(one.threshold and one.format) end f.rules = list end } end
	PartyFrame, CompactRaidFrameContainer = create("Frame", nil, UIParent), create("Frame", nil, UIParent)

	local function secure(fn, ...)
		local was = W.inSecure
		W.inSecure = true
		fn(...)
		W.inSecure = was
	end
	local function visible(f) while f do if not f:IsShown() then return false end f = f.parent end return true end
	local function wanted(h)
		local list, a = {}, h.attrs
		if h.pets then -- (as the game's: a master's class is in the filter, and the pet is there)
			local filter = "," .. a.groupFilter .. ","
			if G.mode == "solo" and not a.showSolo or G.mode == "raid" and not a.showRaid or G.mode == "party" and not a.showParty then return list end
			for i, m in ipairs(G.members) do
				if m.pet and filter:find("," .. m.class .. ",", 1, true) then list[#list + 1] = G.mode == "raid" and "raidpet" .. i or i == 1 and "pet" or "partypet" .. i - 1 end
			end
			return list
		end
		if G.mode == "raid" and a.showRaid then
			for i, m in ipairs(G.members) do if tostring(m.group) == a.groupFilter then list[#list + 1] = "raid" .. i end end
		elseif G.mode ~= "solo" and a.showParty then
			for i in ipairs(G.members) do list[i] = i == 1 and "player" or "party" .. i - 1 end
		elseif a.showSolo then
			list[1] = "player"
		end
		return list
	end
	local function update(h)
		if h.attrs._ignore or not visible(h) then return end
		secure(function()
			local list = wanted(h)
			for i = 1, math.max(1, #list) do
				if not h.attrs["child" .. i] then
					local b = create("Button", nil, h, h.attrs.template)
					b.protected = true
					b:Hide()
					setfenv(assert(loadstring("local self = ... " .. h.attrs.initialConfigFunction)), {})(b)
					assert(b.width and b.height)
					h.attrs._ignore = "x"
					h:SetAttribute("child" .. i, b)
					h.attrs._ignore = nil
				end
			end
			local point = h.attrs.point or "TOP"
			local n = 1
			while h.attrs["child" .. n] do
				local b, unit = h.attrs["child" .. n], list[n]
				if unit then
					local before = h.attrs["child" .. n - 1]
					assert(n == 1 or not b.points or #b.points == 0 or b.point[1] == point, "old points left on a button")
					if n == 1 then b:SetPoint(point, h, point, 0, 0)
					elseif point == "LEFT" then b:SetPoint("LEFT", before, "RIGHT", h.attrs.xOffset or 0, 0)
					else b:SetPoint("TOP", before, "BOTTOM", 0, h.attrs.yOffset or 0) end
				end
				b:SetAttribute("unit", unit)
				b:SetShown(unit ~= nil)
				if not unit then b:ClearAllPoints() end
				n = n + 1
			end
		end)
	end
	function CreateFrame(kind, name, parent, template)
		local f = create(kind, name, parent, template)
		local box = f
		if kind == "AuraContainer" then
			box.enabled = {}
			function box:SetAuraGroupEnabled(key, v) assert(type(v) == "boolean") self.enabled[key] = v end
			local set = box.SetUnit
			function box:SetUnit(unit) assert(type(unit) == "string") set(self, unit) end
			for _, group in ipairs(box.groups) do assert(#group.buttons > 0) end
		end
		if template == "SecureGroupHeaderTemplate" or template == "SecureGroupPetHeaderTemplate" then
			f.pets = template == "SecureGroupPetHeaderTemplate"
			f.protected = true
			f:Hide()
			f.scripts.OnShow = update
			local plain = f.SetAttribute
			function f:SetAttribute(k, v)
				plain(self, k, v)
				if self.attrs[k] ~= v then return end
				if self.scripts.OnAttributeChanged then self.scripts.OnAttributeChanged(self, k, v) end
				if k ~= "_ignore" then update(self) end
			end
			headers[#headers + 1] = f
		end
		return f
	end
	local bare = create
	function create(kind, name, parent, template)
		local f = bare(kind, name, parent, template)
		if template == "SecureActionButtonTemplate" and not name then
			local plain = f.SetAttribute
			function f:SetAttribute(k, v) plain(self, k, v) if self.scripts.OnAttributeChanged then self.scripts.OnAttributeChanged(self, k, v) end end
		end
		return f
	end
	local function drive(f)
		local text = drivers[f]
		if not text then return end
		local show = false
		for part in text:gmatch("[^;]+") do
			local cond, what = part:match("^%[(.-)%](.*)$")
			if not cond or cond == "group:raid" and G.mode == "raid" or cond == "group:party" and G.mode ~= "solo" then show = (what or part) == "show" break end
		end
		secure(function()
			local was = f:IsShown()
			f:SetShown(show)
			if show and not was then for _, h in ipairs(headers) do if h.parent == f then update(h) end end end
		end)
	end
	function RegisterStateDriver(f, what, text) assert(what == "visibility" and not InCombatLockdown()) drivers[f] = text drive(f) end
	function UnregisterStateDriver(f) drivers[f] = nil end
	function G.join(list, raid)
		for unit in pairs(G.units) do if unit:find("^party") or unit:find("^raid") then G.units[unit] = nil end end
		G.members, G.mode = list, #list == 0 and "solo" or raid and "raid" or "party"
		for i, m in ipairs(list) do
			m.health, m.max, m.name = m.health or 100, m.max or 100, m.name or m[1]
			m.class = m.class or m[2]
			m.player = true
			if i == 1 then G.units.player = m end
			G.units[raid and "raidpet" .. i or i == 1 and "pet" or "partypet" .. i - 1] = m.pet
			if m.pet then m.pet.max = m.pet.max or 100 end
			if raid then G.units["raid" .. i] = m elseif i > 1 then G.units["party" .. i - 1] = m end
		end
		for f in pairs(drivers) do drive(f) end
		for _, h in ipairs(headers) do update(h) end
		W.fireEvent("GROUP_ROSTER_UPDATE")
		G.tick()
	end
end
