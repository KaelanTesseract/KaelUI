-- Fishing: the key, what is set for the time of it, and the bar.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("Fishing") then return end

local ALONE = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

O.AddTab("fishing", L["Fishing"], function(page)
	local function DB() return K:GetDB("Fishing") end
	local rows = O.Rows(page, -44, 38)
	local function Row(label, key, choices) rows.Add(label, choices, DB, key, function() K:RedrawFishing() end) end
	local function OnOff() return { { text = L["On"], value = true }, { text = L["Off"], value = false } } end

	-- The key: the button waits for the next one pressed.
	local pick
	local function Word() pick.label:SetText(pick.waits and L["Press a key ..."] or L["Key to cast and reel in: %s"]:format(GetBindingText(DB().key))) end
	local function Take(key)
		pick.waits = false
		pick:EnableKeyboard(false)
		if key and key ~= "ESCAPE" then
			DB().key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
			K:RedrawFishing()
		end
		Word()
	end
	pick = UI.Button(page, "", function(_, button)
		if pick.waits then return Take(MOUSE[button]) end
		if button ~= "LeftButton" or InCombatLockdown() then return end
		pick.waits = true
		pick:EnableKeyboard(true)
		pick:SetPropagateKeyboardInput(false)
		Word()
	end, true)
	pick:RegisterForClicks("AnyUp")
	pick:SetWidth(O.INNER)
	pick:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -44)
	pick:EnableKeyboard(false)
	pick:SetScript("OnKeyDown", function(_, key) if pick.waits and not ALONE[key] then Take(key) end end)
	pick:SetScript("OnHide", function() if pick.waits then Take() end end)
	page.pick = pick

	rows.y = rows.y - 42
	Row(L["Start with the pole"], "auto", OnOff())
	Row(L["Lure"], "lure", { { text = L["Only by my click"], value = "click" }, { text = L["The best first"], value = "best" }, { text = L["The weakest first"], value = "weak" }, { text = L["Only where it is needed"], value = "need" } })
	Row(L["Sound for fishing"], "sound", OnOff())
	Row(L["Loot at once"], "loot", OnOff())
	Row(L["Interface meanwhile"], "quiet", { { text = L["Hidden"], value = 0 }, { text = L["Faint"], value = 0.3 }, { text = L["As always"], value = 1 } })
	Row(L["Size"], "size", { { text = "85 %", value = 0.85 }, { text = "100 %", value = 1 }, { text = "115 %", value = 1.15 }, { text = "130 %", value = 1.3 } })
	if K:GetModule("Map") then
		rows.Add(L["Fishing button at the map"], { { text = L["Show"], value = true }, { text = L["Hide"], value = false } }, function() return K:GetDB("Map") end, "fish", function() K:RedrawMountButton() end)
	end
	Row(L["Spots on the map"], "spots", { { text = L["Show"], value = true }, { text = L["Hide"], value = false } })
	Row(L["Share catches"], "share", OnOff())
	page.drops = rows.drops
	-- What came from others: how much, and away with it (the second click does it).
	page.others = UI.Text(page, "note", "muted")
	page.others:SetWidth(O.INNER - 8)
	page.others:SetJustifyH("LEFT")
	page.others:SetPoint("TOPLEFT", page, "TOPLEFT", 4, rows.y - 4)
	page.others:SetText(L["Shared with guild and group: place, fish and number, no name. You only get something from others while it is on."])
	page.forget = UI.Button(page, "", function()
		if not page.sure and K:FishOthers() > 0 then
			page.sure = true
			page.forget.label:SetText(L["Really delete? Click again"])
			return
		end
		page.sure = false
		K:ForgetFishOthers()
		page.Refresh()
	end)
	page.forget:SetWidth(O.INNER)
	page.forget:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 44)
	rows.y = rows.y - 84
	page.guide = UI.Button(page, L["Fishing guide"], function() K:ToggleFishGuide() end)
	page.guide:SetWidth(O.INNER)
	page.guide:SetPoint("TOPLEFT", page, "TOPLEFT", 0, rows.y - 8)
	page.note = UI.Text(page, "note", "muted")
	page.note:SetPoint("TOPLEFT", page.guide, "BOTTOMLEFT", 4, -12)
	page.note:SetWidth(O.INNER - 8)
	page.note:SetJustifyH("LEFT")
	page.note:SetText(L["Start with /kui fish, by putting on a pole, or with a right click on the button at the map. While you walk, the key does its usual work. A fight ends it and gives your weapons back."])
	page.Refresh = function()
		rows.Refresh()
		page.sure = false
		page.forget.label:SetText(L["Delete what others told (players: %d, spots: %d)"]:format(K:FishOthers()))
		Word()
	end
end)
