-- Procs: the light around the character, what brings it, and an example.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Procs") then return end

O.AddTab("procs", L["Procs"], function(page)
	local function DB() return K:GetDB("Procs") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices, after)
		rows.Add(label, choices, DB, key, after or function() K:RedrawProcs() end)
	end
	local function YesNo(yes, no) return { { text = L[yes], value = true }, { text = L[no], value = false } } end
	rows.Head(L["The light"])
	Row(L["Light on procs"], "on", YesNo("On", "Off"))
	Row(L["Look"], "look", { { text = L["Arcs"], value = "arcs" }, { text = L["Glow"], value = "halo" }, { text = L["Magic circle"], value = "floor" }, { text = L["Dial"], value = "runes" },
		{ text = L["Waves"], value = "waves" }, { text = L["Circling lights"], value = "orbit" }, { text = L["Sparks"], value = "sparks" }, { text = L["Flames"], value = "flames" } },
		function() K:ShowProcExample(true) K:RedrawProcs() end)
	Row(L["Colour"], "color", { { text = L["By the kind"], value = "kind" }, { text = L["My class"], value = "class" }, { text = L["Accent"], value = "highlight" } })
	Row(L["Size"], "size", { { text = L["Small"], value = 0.75 }, { text = L["Medium"], value = 1 }, { text = L["Large"], value = 1.3 }, { text = L["Very large"], value = 1.6 } })
	Row(L["Strength"], "strength", { { text = L["Faint"], value = 0.4 }, { text = L["Medium"], value = 0.6 }, { text = L["Strong"], value = 0.8 }, { text = L["Full"], value = 1 } })
	Row(L["Spells above it"], "icons", YesNo("Show", "Leave out"))
	rows.Head(L["When it comes"])
	Row(L["Show"], "when", { { text = L["Always"], value = "always" }, { text = L["In a fight"], value = "fight" } })
	Row(L["Sound"], "sound", { { text = L["None"], value = "none" }, { text = L["The game's"], value = "game" } })
	Row(L["The game's pictures"], "hideGame", YesNo("Hide", "Show"))
	rows.Head(L["Which procs"])
	Row(L["Free or cheaper"], "free", YesNo("On", "Off"))
	Row(L["Instant for once"], "instant", YesNo("On", "Off"))
	Row(L["Faster than usual"], "faster", YesNo("On", "Off"))
	Row(L["Usable just now"], "usable", YesNo("On", "Off"))
	Row(L["The game's alerts"], "alert", YesNo("On", "Off"))
	page.drops = rows.drops
	page.example = UI.Button(page, L["Example: proc"], function() K:ShowProcExample() end, true)
	page.example:SetWidth(O.INNER)
	page.example:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	function page.Refresh() rows.Refresh() end
end)
