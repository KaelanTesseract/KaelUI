-- Experience until the highest level, and the reputation being watched: a thin line each, under the player.
local _, UF = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, LINE = 300, 30
local lines = {}
UF.progress = lines

local function Line(holder)
	local line = CreateFrame("Frame", nil, holder)
	line:SetSize(WIDTH, LINE)
	line.bar = Style.Bar(line, "thin")
	line.bar:SetPoint("TOPLEFT", line, "TOPLEFT", 0, 0)
	line.bar:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, 0)
	line.percent = Style.Font(line:CreateFontString(nil, "OVERLAY"), "small")
	line.percent:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, -6)
	line.name = Style.Font(line:CreateFontString(nil, "OVERLAY"), "small")
	line.name:SetPoint("TOPLEFT", line, "TOPLEFT", 0, -6)
	line.name:SetPoint("RIGHT", line.percent, "LEFT", -8, 0)
	line.name:SetJustifyH("LEFT")
	line.name:SetWordWrap(false)
	return line
end

local function Fill(line, name, part, color)
	line.name:SetText(name)
	line.percent:SetFormattedText("%d %%", math.floor(part * 100))
	line.bar:SetMinMaxValues(0, 1)
	line.bar:SetValue(part)
	line.bar:SetStatusBarColor(Style.Color(color))
	line:Show()
end

local function DrawExperience(line)
	local most = UnitXPMax("player")
	if UnitLevel("player") >= GetMaxPlayerLevel() or IsXPUserDisabled() or most == 0 then return line:Hide() end
	local part, rested = UnitXP("player") / most, (GetXPExhaustion() or 0) / most
	Fill(line, rested > 0 and L["Experience, %d %% rested"]:format(math.floor(rested * 100 + 0.5)) or L["Experience"], part, "xp")
	-- As far as the kills count double; at most to the bar's end.
	local ahead = math.min(rested, 1 - part)
	line.rested:SetShown(ahead > 0)
	if ahead > 0 then
		line.rested:ClearAllPoints()
		line.rested:SetPoint("TOPLEFT", line.bar, "TOPLEFT", part * WIDTH, 0)
		line.rested:SetPoint("BOTTOMLEFT", line.bar, "BOTTOMLEFT", part * WIDTH, 0)
		line.rested:SetWidth(ahead * WIDTH)
		UI.Paint(line.rested, "mana", 0.7)
	end
end

local function DrawReputation(line)
	local faction = C_Reputation.GetWatchedFactionData()
	if not faction or faction.factionID == 0 then return line:Hide() end
	local low, high = faction.currentReactionThreshold, faction.nextReactionThreshold
	local part = high > low and (faction.currentStanding - low) / (high - low) or 1 -- (nothing above the last standing)
	local standing = _G["FACTION_STANDING_LABEL" .. faction.reaction]
	Fill(line, standing and (faction.name .. ", " .. standing) or faction.name, math.max(0, math.min(part, 1)),
		faction.reaction < 4 and "bad" or faction.reaction == 4 and "warn" or "rep")
end

function UF.DrawProgress()
	if not lines.reputation then return end
	DrawExperience(lines.experience)
	DrawReputation(lines.reputation)
	lines.reputation:ClearAllPoints()
	lines.reputation:SetPoint("TOPLEFT", lines.holder, "TOPLEFT", 0, lines.experience:IsShown() and -LINE or 0)
end

function UF.CreateProgress()
	local holder = CreateFrame("Frame", nil, UIParent)
	holder:SetFrameStrata("LOW") -- (behind the bars and what opens over them, such as the list of totems)
	holder:SetSize(WIDTH, 2 * LINE)
	lines.holder = holder
	lines.experience = Line(holder)
	lines.experience:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	lines.experience.rested = UI.Shape(lines.experience.bar, "ARTWORK", "tip_flat")
	lines.reputation = Line(holder)
	K:RegisterMover(holder, "progress", L["Experience and reputation"], { "TOP", "CENTER", 0, -272 }, function()
		return K:GetDB("UnitFrames").scale
	end)
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "UPDATE_FACTION" }) do
		holder:RegisterEvent(event)
	end
	holder:SetScript("OnEvent", UF.DrawProgress)
	UF.DrawProgress()
end

-- Blizzard's own bars, once ours stand.
function UF.HideBlizzardProgress()
	local attic = CreateFrame("Frame")
	attic:Hide()
	StatusTrackingBarManager:UnregisterAllEvents()
	StatusTrackingBarManager:SetParent(attic)
end
