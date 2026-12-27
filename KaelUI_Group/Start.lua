-- The module's start: where the frames stand, and what the settings change.
local _, GR = ...
local K = KaelUI
local L = K.L

local PLACES = { party = { "Party", { "TOPRIGHT", "CENTER", -400, 60 } }, raid = { "Raid", { "TOPLEFT", "LEFT", 40, 160 } } }

local function Draw()
	if not GR.holders.party then return end
	for kind, place in pairs(PLACES) do
		K:RegisterMover(GR.holders[kind], kind, L[place[1]], place[2], function() return K:GetDB("Group")[kind .. "Size"] end)
	end
	GR.Apply()
	GR.DrawExample()
	if K:GetDB("Group").on then GR.HideBlizzard() end
end

function K:RedrawGroup() K:AfterCombat(Draw) end

-- "party", "raid" or nothing.
function K:ShowGroupExample(kind)
	GR.example = kind
	K:RedrawGroup()
end
function K:GroupExample() return GR.example end

K:RegisterModule("Group", {
	defaults = { on = true, party = "tiles", raid = "tiles", partyWay = "auto", raidColumns = 8, partySize = 0.85, raidSize = 0.85, partyMana = "all", raidMana = "all", partyFill = "up", raidFill = "up", solo = false, heals = true, harm = "mine", clicks = {}, ranks = false, card = "key", cardLook = "names", cardScale = 0.8 },
	OnEnable = function()
		K.Safe(GR.CreateCard)
		K:AfterCombat(function()
			GR.RefreshCurves()
			GR.CreateHeaders()
			GR.ApplyClicks()
			GR.Watch()
			Draw()
			-- A fight ends the example: then the real ones are needed. (This event comes just before the lock.)
			local fight = CreateFrame("Frame")
			fight:RegisterEvent("PLAYER_REGEN_DISABLED")
			fight:SetScript("OnEvent", function()
				if GR.example then
					GR.example = nil
					Draw()
				end
			end)
		end)
	end,
	OnStyle = function()
		if GR.card then K:RedrawClickCard() end
		if not GR.holders.party then return end
		GR.RefreshCurves()
		GR.ApplyClicks() -- (another profile has other clicks)
		K:RedrawGroup()
	end,
})
