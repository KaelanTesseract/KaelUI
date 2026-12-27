-- The reminder of missing buffs: how it looks, when it comes, and where things to eat and drink are wanted.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Remind") then return end

O.AddTab("remind", L["Missing buffs"], function(page)
	local choose = O.Rows(page, -44)
	local function Row(label, key, choices)
		choose.Add(label, choices, function() return K:GetDB("Remind") end, key, function() K:RedrawRemind() end)
	end
	local sizes = {}
	for _, n in ipairs({ 85, 100, 115, 130 }) do sizes[#sizes + 1] = { text = n .. " %", value = n / 100 } end
	choose.Head(L["How it reminds"])
	Row(L["Buff reminder"], "on", { { text = L["On"], value = true }, { text = L["Off"], value = false } })
	Row(L["Look of the reminder"], "look", { { text = L["Pictures"], value = "icons" }, { text = L["Words only"], value = "words" }, { text = L["Card"], value = "card" } })
	Row(L["Names below"], "names", { { text = L["Show"], value = true }, { text = L["Hide"], value = false } })
	Row(L["Size of the reminder"], "size", sizes)
	Row(L["When to remind"], "when", { { text = L["Always out of combat"], value = "always" }, { text = L["Not in cities and inns"], value = "away" },
		{ text = L["Only in a group"], value = "group" }, { text = L["Only in dungeons and raids"], value = "instance" } })
	local early = { { text = L["Not before they end"], value = 0 } }
	for _, n in ipairs({ 1, 2, 5, 10 }) do early[#early + 1] = { text = L["%d min before"]:format(n), value = n } end
	Row(L["Remind early"], "warn", early)
	local places = { { text = L["Everywhere"], value = "always" }, { text = L["Dungeons and raids"], value = "instance" }, { text = L["Only in dungeons"], value = "dungeon" },
		{ text = L["Only in raids"], value = "raid" } }
	choose.Head(L["Food, flasks and oils"])
	Row(L["Buff food"], "foodWhere", places)
	Row(L["Flasks"], "flaskWhere", places)
	Row(L["Elixirs"], "elixirWhere", places)
	Row(L["Several elixirs"], "elixirs", { { text = L["Each one"], value = "each" }, { text = L["One is enough"], value = "one" } })
	Row(L["Oils and stones"], "oilWhere", places)
	if select(2, UnitClass("player")) == "SHAMAN" then
		Row(L["Elemental shield"], "shield", { { text = L["By talents"], value = "talents" }, { text = L["The one cast last"], value = "last" },
			{ text = C_Spell.GetSpellName(408510) or "Water Shield", value = "water" }, { text = C_Spell.GetSpellName(324) or "Lightning Shield", value = "lightning" } })
		Row(L["Shield in combat"], "shieldFight", { { text = L["Remind me"], value = true }, { text = L["Leave out"], value = false } })
	end
	local buffs = K:BuffsForOthers()
	if #buffs > 0 then
		choose.Head(L["For others"])
		Row(L["Buffs for others"], "others", { { text = L["Remind me"], value = true }, { text = L["Leave out"], value = false } })
		for _, buff in ipairs(buffs) do
			choose.Add("   " .. buff.name, { { text = L["Remind me"], value = true }, { text = L["Leave out"], value = false } }, function()
				local db = K:GetDB("Remind").othersKinds
				if db[buff.key] == nil then db[buff.key] = buff.on end
				return db
			end, buff.key, function() K:RedrawRemind() end)
		end
	end
	page.drops = choose.drops
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, choose.y - 8)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Food, flasks, elixirs and oils only show while you carry some."])
	page.choose = UI.Button(page, L["Remind me of ..."], function() K:ChooseReminders() end)
	page.choose:SetWidth(O.INNER / 2 - 4)
	page.choose:SetPoint("TOPLEFT", page, "TOPLEFT", 0, choose.y - 58)
	page.example = UI.Button(page, L["Example: reminder"], function() K:ShowRemindExample() end)
	page.example:SetWidth(O.INNER / 2 - 4)
	page.example:SetPoint("TOPLEFT", page.choose, "TOPRIGHT", 8, 0)
	page.Refresh = choose.Refresh
end)
