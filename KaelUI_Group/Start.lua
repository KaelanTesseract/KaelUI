-- The module's start: where the frames stand, and what the settings change.
local _, GR = ...
local K = KaelUI
local L = K.L

local PLACES = { party = { "Party", { "TOPRIGHT", "CENTER", -400, 60 } }, raid = { "Raid", { "TOPLEFT", "LEFT", 40, 160 } } }

-- The pets stand below their masters, beside a party that goes downwards, until they are moved themselves.
local PETS = { partypet = "Pets of the party", raidpet = "Pets of the raid" } -- (L["Pets of the party"], L["Pets of the raid"])
local AWAY = 12
local function Beside(kind)
	local group = GR.PETS[kind]
	local p, size = K:PlaceOf(group), K:GetDB("Group")[group .. "Size"]
	local _, _, _, row = GR.Spread(kind)
	if group == "party" and not row then return { p[1], p[2], p[3] - (GR.holders.party:GetWidth() + AWAY) * size, p[4] } end
	return { p[1], p[2], p[3], p[4] - (GR.holders[group]:GetHeight() + AWAY) * size }
end

local function Draw()
	if not GR.holders.party then return end
	for kind, place in pairs(PLACES) do
		K:RegisterMover(GR.holders[kind], kind, L[place[1]], place[2], function() return K:GetDB("Group")[kind .. "Size"] end)
	end
	GR.Apply()
	for kind, name in pairs(PETS) do
		if GR.PetsOf(kind) then
			K:RegisterMover(GR.holders[kind], kind, L[name], function() return Beside(kind) end, function() return K:GetDB("Group")[GR.PETS[kind] .. "Size"] end)
		end
	end
	GR.DrawExample()
	GR.DrawHealers()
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
	defaults = { on = true, party = "tiles", raid = "tiles", partyWay = "auto", raidColumns = 8, partySize = 0.85, raidSize = 0.85, partyMana = "all", raidMana = "all", partyFill = "up", raidFill = "up", solo = false, heals = true, harm = "mine", clicks = {}, ranks = false, partyPets = "off", raidPets = "off", healers = "off", healersWho = "role", healersMe = true, healersSize = 1, card = "key", cardLook = "names", cardScale = 0.8 },
	OnEnable = function()
		K.Safe(GR.CreateCard)
		K:AfterCombat(function()
			GR.RefreshCurves()
			GR.CreateHeaders()
			GR.ApplyClicks()
			GR.Watch()
			GR.WatchHealers()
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
