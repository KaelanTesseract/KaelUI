-- A shaman's Lightning or Water Shield, asked for in a fight as well. Addons may neither read effects then nor show or move a
-- button that casts. So the game does both: its own container looks for the shield and grows very wide while it is there, and
-- the button hangs on the container's far edge. With the shield it is far off the screen, without it in its place.
local _, B = ...
local K = KaelUI

local AWAY = 6000 -- (wider than any screen)
local button, finder, wanted, driver

local function DB() return K:GetDB("Remind") end

local function Filters(ids)
	local map = {}
	for _, id in ipairs(ids) do map[id] = true end
	return { includeSpellIDs = map }
end

local function Create(ids)
	finder = CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
	finder:SetAlpha(0)
	finder:SetFlowLayoutAnchorPoint("LEFT")
	finder:SetPoint("LEFT", B.remind, "TOP", 0, 0)
	finder:AddAuraGroup("shield", "HELPFUL", {
		maxFrameCount = 1,
		candidateFilters = Filters(ids),
		initializeFrame = function(icon)
			icon:SetSize(1, 1)
			icon:EnableMouse(false)
		end,
		layout = { elementWidth = AWAY, elementHeight = 1 },
	})
	finder:SetUnit("player")
	finder:SetEnabled(true)
	-- (what hangs on a container has to do without scripts for its own size: the game asks for this template)
	button = B.CreateButton("KaelUI_RemindFight", UIParent, "SecureActionButtonTemplate, DisableUntrustedLayoutScriptsTemplate")
	button.quiet = true -- (no tooltip: nothing may ask where this button is)
	button:SetPoint("TOP", finder, "RIGHT", 0, 0)
	B.fight = button
end

-- Out of combat: everything ready for the next fight.
function B.ReadyFight()
	local cast, ids, icon = B.FightShield()
	local on = cast and DB().shieldFight and not B.Unwanted()
	if on and not button then Create(ids) end
	if not button then return end
	if on then
		local key = table.concat(ids, " ")
		if key ~= wanted then
			wanted = key
			finder:SetAuraGroupCandidateFilters("shield", Filters(ids))
		end
		local need = { key = "shield", name = cast, spell = cast, icon = icon }
		button.need = need
		button:SetScale(B.remind:GetScale())
		B.FillButton(button, need, DB().look == "words" and "words" or "icons")
	end
	local want = on and "[combat,nomounted]show;hide" or "hide"
	if want == driver then return end
	driver = want
	RegisterStateDriver(button, "visibility", want)
end
