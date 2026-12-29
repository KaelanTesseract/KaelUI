-- Experience until the highest level, and the reputation being watched: a thin line each, under the player.
local _, UF = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local WIDTH, LINE, MORE = 300, 30, 14 -- (MORE: each line about the quests under the experience)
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

-- What the quests in the log bring: those ready to hand in, and all of them together.
local function QuestExperience()
	local ready, all = 0, 0
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and not info.isHidden then
			local id = info.questID
			local xp = GetQuestLogRewardXP(id) or 0
			all = all + xp
			if C_QuestLog.ReadyForTurnIn(id) or C_QuestLog.IsComplete(id) then ready = ready + xp end
		end
	end
	return ready, all
end

-- A stretch of the bar, from one part of it to another; at most to its end.
local function Stretch(shape, line, from, to, color, strength)
	to = math.min(to, 1)
	shape:SetShown(to > from)
	if to <= from then return end
	shape:ClearAllPoints()
	shape:SetPoint("TOPLEFT", line.bar, "TOPLEFT", from * WIDTH, 0)
	shape:SetPoint("BOTTOMLEFT", line.bar, "BOTTOMLEFT", from * WIDTH, 0)
	shape:SetWidth((to - from) * WIDTH)
	UI.Paint(shape, color, strength)
end

local function DrawQuests(line, part, most)
	local db = K:GetDB("UnitFrames")
	local wantReady, wantAll = db.questsReady, db.questsAll
	line.quests:SetShown(wantReady or wantAll)
	line.ready:Hide()
	line.all:Hide()
	if not (wantReady or wantAll) then return end
	local ready, all = QuestExperience()
	local words = {}
	local function Say(text, xp) words[#words + 1] = text:format(BreakUpLargeNumbers(xp), math.floor(xp / most * 100 + 0.5)) end
	if wantReady then
		Say(L["Finished quests: %s (%d %%)"], ready)
		Stretch(line.ready, line, part, part + ready / most, "rep", 0.9)
	end
	if wantAll then
		Say(L["Quest log: %s (%d %%)"], all)
		Stretch(line.all, line, wantReady and math.min(part + ready / most, 1) or part, part + all / most, "ink", 0.35)
	end
	line.quests:SetText(table.concat(words, "\n"))
	line.quests.rows = #words
end

local function DrawExperience(line)
	local most = UnitXPMax("player")
	if UnitLevel("player") >= GetMaxPlayerLevel() or IsXPUserDisabled() or most == 0 then return line:Hide() end
	local part, rested = UnitXP("player") / most, (GetXPExhaustion() or 0) / most
	Fill(line, rested > 0 and L["Experience, %d %% rested"]:format(math.floor(rested * 100 + 0.5)) or L["Experience"], part, "xp")
	-- As far as the kills count double; at most to the bar's end.
	Stretch(line.rested, line, part, part + rested, "mana", 0.7)
	DrawQuests(line, part, most)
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
	lines.reputation:SetPoint("TOPLEFT", lines.holder, "TOPLEFT", 0, lines.experience:IsShown() and -(LINE + (lines.experience.quests:IsShown() and MORE * lines.experience.quests.rows or 0)) or 0)
end

function UF.CreateProgress()
	local holder = CreateFrame("Frame", nil, UIParent)
	holder:SetFrameStrata("LOW") -- (behind the bars and what opens over them, such as the list of totems)
	holder:SetSize(WIDTH, 2 * LINE)
	lines.holder = holder
	lines.experience = Line(holder)
	lines.experience:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	local experience = lines.experience
	experience.rested = UI.Shape(experience.bar, "ARTWORK", "tip_flat")
	experience.all = UI.Shape(experience.bar, "OVERLAY", "tip_flat") -- (over the rest)
	experience.ready = UI.Shape(experience.bar, "OVERLAY", "tip_flat")
	experience.quests = Style.Font(experience:CreateFontString(nil, "OVERLAY"), "small")
	experience.quests:SetPoint("TOPLEFT", experience, "TOPLEFT", 0, -6 - MORE)
	experience.quests:SetJustifyH("LEFT")
	experience.quests:Hide()
	lines.reputation = Line(holder)
	K:RegisterMover(holder, "progress", L["Experience and reputation"], { "TOP", "CENTER", 0, -272 }, function()
		return K:GetDB("UnitFrames").scale
	end)
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "UPDATE_FACTION", "QUEST_LOG_UPDATE" }) do
		holder:RegisterEvent(event)
	end
	holder:SetScript("OnEvent", function(_, event)
		if event == "QUEST_LOG_UPDATE" then -- (comes often)
			local db = K:GetDB("UnitFrames")
			if not (db.questsReady or db.questsAll) then return end
		end
		UF.DrawProgress()
	end)
	UF.DrawProgress()
end

-- Blizzard's own bars, once ours stand.
function UF.HideBlizzardProgress()
	local attic = CreateFrame("Frame")
	attic:Hide()
	StatusTrackingBarManager:UnregisterAllEvents()
	StatusTrackingBarManager:SetParent(attic)
end
