-- Installed addons for the manager's suites. G.addons({ { name, on, title =, deps =, group = }, ... }); G.enabled[name].
return function(G)
	local list = {}
	G.enabled, G.savedAddons = {}, 0
	function G.addons(new)
		list, G.enabled = new, {}
		for _, a in ipairs(new) do G.enabled[a[1]] = a[2] end
	end
	local function find(which)
		if type(which) == "number" then return list[which] end
		for _, a in ipairs(list) do if a[1] == which then return a end end
	end
	function C_AddOns.GetNumAddOns() return #list end
	function C_AddOns.GetAddOnInfo(i) local a = find(i); return a[1], a.title or a[1], "", true, a.reason end
	function C_AddOns.GetAddOnDependencies(i) return unpack(find(i).deps or {}) end
	function C_AddOns.GetAddOnMetadata(i, field) local a = find(i); if field == "Group" then return a.group or a[1] end end
	function C_AddOns.GetAddOnEnableState(i) return G.enabled[find(i)[1]] and 2 or 0 end
	function C_AddOns.EnableAddOn(name, who) G.enabled[name] = true; G.lastCharacter = who end
	function C_AddOns.DisableAddOn(name, who) G.enabled[name] = false; G.lastCharacter = who end
	function C_AddOns.SaveAddOns() G.savedAddons = G.savedAddons + 1 end
	function UnitName() return "Kael", "Stone" end
	function ReloadUI() G.reloaded = (G.reloaded or 0) + 1 end
	Enum.AddOnProfilerMetric = { RecentAverageTime = 1 }
	G.profiler, G.ms = true, {}
	C_AddOnProfiler = { IsEnabled = function() return G.profiler end, GetAddOnMetric = function(name) return G.ms[name] or 0 end }
end
