-- Player, target, target of target and pet: what they show, when they redraw, and combat.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "units.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local UF = H.loadModule("KaelUI_UnitFrames", {})
local function near(a, b) return math.abs(H.reveal(a) - b) < 0.001 end

-- ---- loading in the middle of a fight ------------------------------------------------------------------------
G.combat = true
G.start(nil)
check(next(UF.frames) == nil and #G.errors == 0, "loaded in combat: nothing is built yet")
G.leaveCombat()
G.tick()
local player, target, tot = UF.frames.player, UF.frames.target, UF.frames.targettarget
check(player and target and tot and UF.frames.pet, "after combat all four are there")
check((W.blockedMessages or 0) == 0, "and nothing was blocked")
check(#G.errors == 0, "without errors (" .. table.concat(G.errors, "; ") .. ")")

-- ---- secure buttons -------------------------------------------------------------------------------------------
check(player.template == "SecureUnitButtonTemplate" and player.attrs.unit == "player"
	and player.attrs["*type1"] == "target" and player.attrs["*type2"] == "togglemenu", "left click targets, right click opens the menu")
check(G.watched[player] and G.watched[target] and G.watched[tot], "the game shows and hides them")
for _, f in ipairs({ PlayerFrame, TargetFrame, PetFrame, PlayerCastingBarFrame }) do
	check(not f:IsVisible(), "a Blizzard display is away")
end

-- ---- health -----------------------------------------------------------------------------------------------------
G.target({ health = 90, max = 100, name = H.secret("Wolf"), reaction = 2, level = 24, rank = "elite", powerMax = 0, class = nil })
check(H.reveal(target.health.value) == 90 and H.reveal(target.health.high) == 100, "the bar gets the health")
check(target.value.format == "%d" and H.reveal(target.value.args[1]) == 90, "the number")
check(near(target.percent.args[1], 90), "the percentage, from 0 to 100")
check(near(target.health.barColor[1], 0xF2 / 255), "text colour above 35 %")
G.units.target.health = 30
W.fireEvent("UNIT_HEALTH", "target"); G.tick()
check(near(target.health.barColor[2], 0xB4 / 255) and near(target.value.textColor[2], 0xB4 / 255), "warning below 35 %, bar and number")
G.units.target.health = 10
W.fireEvent("UNIT_HEALTH", "target"); G.tick()
check(near(target.health.barColor[2], 0x5C / 255), "danger below 20 %")
local sets = target.health.sets
W.fireEvent("UNIT_HEALTH", "target"); W.fireEvent("UNIT_HEALTH", "target"); W.fireEvent("UNIT_MAXHEALTH", "target")
G.tick()
check(target.health.sets == sets + 1, "three events in one frame: drawn once")
W.fireEvent("UNIT_HEALTH", "party1"); G.tick()
check(target.health.sets == sets + 1 and player.events.UNIT_HEALTH == nil, "other units' events don't reach it")
G.units.target.dead = true
W.fireEvent("UNIT_HEALTH", "target"); G.tick()
check(target.value.text == "" and target.percent.text == "Dead", "dead")
local place = target.percent.points[#target.percent.points]
check(#target.percent.points == 1 and place[2] == target and place[5] <= -40, "the word stands under the name, not on it")
G.units.target.dead = false
W.fireEvent("UNIT_FLAGS", "target"); G.tick()
place = target.percent.points[#target.percent.points]
check(target.percent.text ~= "Dead" and place[2] == target.value, "alive again, also when that comes after the health")
G.units.player.dead = true
W.fireEvent("PLAYER_DEAD"); G.tick()
check(player.percent.text == "Dead", "oneself dead")
G.units.player.dead = false
W.fireEvent("PLAYER_UNGHOST"); G.tick()
check(player.percent.text ~= "Dead", "and back")
G.units.target.dead = true
G.units.target.offline = true
W.fireEvent("UNIT_CONNECTION", "target"); G.tick()
check(target.percent.text == "Offline", "offline")

-- ---- who it is --------------------------------------------------------------------------------------------------
check(H.reveal(target.name.text) == "Wolf", "a secret name is handed on as it is")
check(UnitLevel("player") == 22 and target.level.textColor[2] == 0.82, "two above us: the level is yellow")
check(target.level.text == "24 Elite" and near(target.name.textColor[2], 0x5C / 255), "level, elite, hostile")
check(not target.power.shown, "no power bar without power")
G.target({ health = 1, max = 1, name = "B", player = true, class = "DRUID", level = -1, powerMax = 100, powerType = "RAGE", mark = 8, leader = true })
check(near(target.name.textColor[2], 0.49) and target.level.text == "??", "a player in the class colour; unknown level")
check(target.power.shown and near(target.power.barColor[2], 0x5C / 255), "rage")
check(target.mark.shown and H.reveal(target.mark.cell[1]) == 8 and target.leader.shown, "raid mark and leader")
G.target({ health = 1, max = 1, name = "Kael", surname = "Stone", player = true, class = "DRUID" })
check(target.name.args and target.name.args[2] == "Stone", "a character's full name")
G.target({ health = 1, max = 1, name = "C", surname = H.secret("D"), player = true, class = H.secret("MAGE"), reaction = 4, leader = H.secret(true) })
check(near(target.name.textColor[2], 0xB4 / 255) and not target.leader.shown, "a secret class: coloured by reaction")
check(not target.mark.shown, "no raid mark, no icon")
G.units.target.tapped = true
W.fireEvent("UNIT_FACTION", "target"); G.tick()
check(near(target.name.textColor[1], 0x9A / 255), "someone else's kill: grey")

-- ---- target of target ---------------------------------------------------------------------------------------------
local function tickers() local n = 0; for _, t in ipairs(G.timers) do if t.seconds then n = n + 1 end end; return n end
check(tickers() == 0, "no timer without a target's target")
G.units.targettarget = { health = 5, max = 10, name = "D", reaction = 5 }
W.fireEvent("UNIT_TARGET", "target"); G.tick(); G.tick()
check(tickers() == 1 and H.reveal(tot.health.value) == 5, "it's followed while there is one")
W.fireEvent("UNIT_TARGET", "target")
check(tickers() == 1, "by one timer only")
G.units.targettarget = nil
G.tick(); G.tick()
check(tickers() == 0, "and the timer stops with it")

-- ---- settings -----------------------------------------------------------------------------------------------------
local db = K:GetDB("UnitFrames")
db.units.player.text = "percent"
db.units.pet.enabled = false
db.units.target.size = 1.5
K:RefreshStyle(); G.tick()
check(player.value.format == "%.0f" and near(player.value.args[1], 100), "percentage only")
check(not G.watched[UF.frames.pet] and not UF.frames.pet.shown, "a display switched off")
check(math.abs(target.scale - 0.72 * 1.5 * 768 / 1080) < 0.001, "a bigger target")

G.enterCombat()
W.fireEvent("UNIT_HEALTH", "player"); G.tick()
check((W.blockedMessages or 0) == 0 and player.fight.shown and not player.rest.shown, "in combat: redraws, shows the swords, nothing blocked")
G.leaveCombat()
local updates = 0
for _, f in ipairs(W.frames) do if f.scripts and f.scripts.OnUpdate then updates = updates + 1 end end
check(updates == 0, "nothing runs every frame")
check(#G.errors == 0, "no errors (" .. table.concat(G.errors, "; ") .. ")")
local before = target.scale
K:GetDB("UnitFrames").scale = 0.36
K:RefreshStyle()
G.tick()
check(math.abs(target.scale - before / 2) < 1e-6, "all displays follow the common size")
-- Experience and reputation
local xp, rep = UF.progress.experience, UF.progress.reputation
G.units.player.level = 30
W.fireEvent("PLAYER_XP_UPDATE")
check(xp.parent.strata == "LOW", "behind whatever opens over the bars")
check(xp.shown and near(xp.bar.value, 0.62) and xp.percent.args[1] == 62 and not rep.shown, "experience below the highest level")
check(not xp.rested:IsShown() and xp.name.text == K.L["Experience"], "nothing about rest when not rested")
G.rested = 250
UF.DrawProgress()
check(xp.rested:IsShown() and near(xp.rested.width, 75) and xp.name.text:find("25"), "rested: a piece ahead of the bar and its percent")
G.rested = 1500
UF.DrawProgress()
check(near(xp.rested.width, 114) and xp.name.text:find("150"), "more than the level needs: to the bar's end")
G.rested = nil
UF.DrawProgress()
-- What the quests in the log bring
local log = { { isHeader = true, title = "Barrens" }, { questID = 11, xp = 100, done = true }, { questID = 12, xp = 150 }, { questID = 13, xp = 900, isHidden = true } }
C_QuestLog.GetNumQuestLogEntries = function() return #log, 2 end
C_QuestLog.GetInfo = function(i) return log[i] end
local function quest(id) for _, q in ipairs(log) do if q.questID == id then return q end end end
C_QuestLog.ReadyForTurnIn = function(id) return quest(id).done end
C_QuestLog.IsComplete = C_QuestLog.ReadyForTurnIn
function GetQuestLogRewardXP(id) return quest(id).xp end
BreakUpLargeNumbers = BreakUpLargeNumbers or tostring
local unitDB = K:GetDB("UnitFrames")
check(not xp.quests:IsShown() and not xp.ready:IsShown(), "nothing about quests unless wanted")
unitDB.questsReady = true
W.fireEvent("QUEST_LOG_UPDATE")
check(xp.quests:IsShown() and xp.quests.text:find("100") and xp.quests.text:find("10 %%") and not xp.quests.text:find("250"), "finished quests: " .. tostring(xp.quests.text))
check(near(xp.ready.width, 30) and not xp.all:IsShown(), "and their stretch of the bar")
unitDB.questsAll = true
UF.DrawProgress()
check(xp.quests.text:find("250") and xp.quests.text:find("25 %%") and near(xp.all.width, 45), "the whole log, without what is hidden")
log[2].xp = 5000
W.fireEvent("QUEST_LOG_UPDATE")
check(near(xp.ready.width, 114) and not xp.all:IsShown(), "at most to the bar's end")
log[2].xp = 100
UF.DrawProgress()
G.faction = { factionID = 576, name = "Timbermaw Hold", reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 6000 }
W.fireEvent("UPDATE_FACTION")
check(rep.shown and near(rep.bar.value, 0.5) and rep.name.text == "Timbermaw Hold, Friendly" and rep.point[5] < 0, "the watched reputation below it")
G.units.player.level = 60
G.faction.reaction, G.faction.currentReactionThreshold, G.faction.nextReactionThreshold = 8, 42000, 42000
W.fireEvent("UPDATE_FACTION")
check(not xp.shown and rep.bar.value == 1 and rep.point[5] == 0, "at the highest level only the reputation, full at the last standing")
G.faction = nil
W.fireEvent("UPDATE_FACTION")
check(not xp.shown and not rep.shown, "neither: nothing shown")
check(not StatusTrackingBarManager:IsVisible(), "Blizzard's bars are away")
check(#G.errors == 0, "no errors (" .. table.concat(G.errors, "; ") .. ")")
-- Resting: a moon, but not on the highest level.
G.combat, G.resting = false, true
local level = G.units.player.level
G.units.player.level = 22
W.fireEvent("PLAYER_UPDATE_RESTING")
G.tick()
check(player.rest.shown and not player.fight.shown, "a moon while resting")
G.units.player.level = 60
W.fireEvent("PLAYER_LEVEL_CHANGED")
G.tick()
check(not player.rest.shown, "none on the highest level")
G.combat = true
W.fireEvent("PLAYER_REGEN_DISABLED")
G.tick()
check(player.fight.shown, "but the swords in a fight")
G.combat, G.resting, G.units.player.level = false, nil, level
G.finish()
