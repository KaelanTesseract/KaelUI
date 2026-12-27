-- The loot list: what the messages say, adding up, fading, looks.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "helpers" }) do dofile(lib .. name .. ".lua")(G) end
local H, W, check = G.H, G.W, G.check
local K = G.load()
local Q = {}
local info = {}
C_Item.GetItemInfoInstant = function(link) return tonumber(link:match("item:(%d+)")) end
C_Item.GetItemInfo = function(link) local t = info[tonumber(link:match("item:(%d+)"))] if t then return t[1], link, t[2] end end
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetItemCount = function(link) return G.carry[tonumber(link:match("item:(%d+)"))] or 0 end
C_Item.GetItemQualityColor = function(q) return q / 10, 0.5, 1, "ff" end
LOOT_ITEM_BONUS_ROLL_MULTIPLE = "Bonus: %2$sx%3$d, %1$s."
H.loadModule("KaelUI_QoL", Q)
AlertFrame, BossBanner = CreateFrame("Frame"), CreateFrame("Frame")
for _, event in ipairs({ "SHOW_LOOT_TOAST", "LOOT_ITEM_ROLL_WON", "ACHIEVEMENT_EARNED" }) do AlertFrame:RegisterEvent(event) end
for _, event in ipairs({ "BOSS_KILL", "ENCOUNTER_LOOT_RECEIVED" }) do BossBanner:RegisterEvent(event) end
G.start({ version = 1 })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db, fire, news, rows = K:GetDB("Feed"), W.fireEvent, Q.feed.news, Q.feed.rows
fire("PLAYER_ENTERING_WORLD")
local function told(frame, event) return frame:IsEventRegistered(event) and true or false end
check(not told(AlertFrame, "SHOW_LOOT_TOAST") and not told(AlertFrame, "LOOT_ITEM_ROLL_WON") and not told(BossBanner, "ENCOUNTER_LOOT_RECEIVED"), "the game's own loot notices stay away")
check(told(AlertFrame, "ACHIEVEMENT_EARNED"), "its others don't")
db.hideGame = false
K:RedrawFeed()
check(told(AlertFrame, "SHOW_LOOT_TOAST") and told(BossBanner, "ENCOUNTER_LOOT_RECEIVED") and not told(AlertFrame, "QUEST_LOOT_RECEIVED"), "and come back if wanted, only those that were there")
db.hideGame = true
db.on = false
K:RedrawFeed()
check(told(AlertFrame, "SHOW_LOOT_TOAST"), "and without our list")
db.on = true
K:RedrawFeed()
OneForAllLootFeed = CreateFrame("Frame") -- (made only now, as in the game)
fire("CHAT_MSG_MONEY", "")
G.tick()
check(OneForAllLootFeed.alpha == 0, "OneForAll's list is out of sight")
db.hideGame = false
K:RedrawFeed()
check(OneForAllLootFeed.alpha == 1, "and back if wanted")
db.hideGame = true
K:RedrawFeed()
local function link(id, name) return "|cff0070dd|Hitem:" .. id .. "::::|h[" .. name .. "]|h|r" end
info[1], info[2], info[3] = { "Linen", 1 }, { "Tooth", 0 }, { "Blade", 3 }
local function text(i) return rows[i].name:GetText() .. "/" .. (rows[i].more:GetText() or "") end
local function clear() wipe(news) K:RedrawFeed() end

G.carry[1] = 24
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(1, "Linen") .. "x3")
check(#news == 1 and text(1) == "Linen  x3/24" and rows[1].icon.texture == 1001 and rows[1]:IsShown(), "an item, how many, how many in the bags: " .. text(1))
fire("CHAT_MSG_LOOT", "You receive item: " .. link(1, "Linen"))
check(#news == 1 and text(1) == "Linen  x4/24", "the same again adds to its line")
G.carry[1] = 28
fire("BAG_UPDATE_DELAYED")
check(text(1) == "Linen  x4/28", "the bags' number follows")
fire("CHAT_MSG_MONEY", "You loot 2 Silver, 14 Copper")
check(#news == 2 and rows[1].name:GetText() == K.UI.Coins(214), "money, the newest first")
fire("CHAT_MSG_MONEY", "Your share of the loot is 1 Gold, 1 Copper.")
fire("QUEST_TURNED_IN", 5, 100, 50)
check(#news == 2 and rows[1].name:GetText() == K.UI.Coins(214 + 10001 + 50), "a share and a quest's reward add up")
fire("CHAT_MSG_LOOT", "Berta receives loot: " .. link(3, "Blade") .. ".")
check(#news == 2, "what others loot isn't told at first")
db.others = "good"
fire("CHAT_MSG_LOOT", "Berta-Realm receives loot: " .. link(3, "Blade") .. ".")
fire("CHAT_MSG_LOOT", "Berta receives loot: " .. link(1, "Linen") .. "x2.")
check(#news == 3 and text(1) == "Blade/Berta", "then the rare things: " .. text(1))
clear()
db.junk = false
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(2, "Tooth"))
check(#news == 0, "no grey things if they aren't wanted")
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(9, "Unknown"))
check(text(1) == "Unknown/", "an item the game has yet to ask for: by its link")
info[9] = { "Unknown thing", 4 }
G.tick()
check(text(1) == "Unknown thing/", "and properly a moment later")
clear()
fire("CHAT_MSG_CURRENCY", "You receive currency: |cffffffff|Hcurrency:7:0|h[Coin]|h|rx5")
check(text(1) == "Coin  x5/" and rows[1].icon.texture ~= nil, "a currency: " .. text(1))
fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Reputation with Booty Bay increased by 25.")
fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Reputation with Booty Bay increased by 10.")
check(text(1) == "+35/Booty Bay" and #news == 2, "reputation adds up: " .. text(1))
fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Reputation with Bloodsail decreased by 5.")
check(text(1) == "-5/Bloodsail", "and falls")
fire("CHAT_MSG_SKILL", "Your skill in Fishing has increased to 120.")
check(text(1) == "Fishing 120/", "a skill")
clear()
G.xp = 340
fire("PLAYER_XP_UPDATE", "player")
check(text(1) == "+240 " .. K.L["XP"] .. "/", "experience: " .. text(1))
G.xp, G.xpMax = 50, 1200
fire("PLAYER_XP_UPDATE", "player")
check(text(1) == "+950 " .. K.L["XP"] .. "/", "over a new level too: " .. text(1))

-- fading
clear()
local step = Q.feed.holder
fire("CHAT_MSG_SKILL", "Your skill in Fishing has increased to 121.")
G.now = G.now + db.stays - 0.3
step.scripts.OnUpdate(step, 0.1)
check(rows[1].alpha > 0.4 and rows[1].alpha < 0.6, "it fades at the end")
rows[1].scripts.OnEnter(rows[1])
G.now = G.now + 60
step.scripts.OnUpdate(step, 0.1)
check(#news == 1 and rows[1].alpha == 1 and rows[1].clicks == false, "not under the mouse, which can still click through it")
rows[1].scripts.OnLeave(rows[1])
G.now = G.now + 3
step.scripts.OnUpdate(step, 0.1)
check(#news == 0 and not rows[1]:IsShown() and not step.scripts.OnUpdate, "then it goes, and nothing runs any more")

-- how many, where, off, secrets
db.lines = 4
for i = 1, 6 do fire("CHAT_MSG_SKILL", "Your skill in S" .. i .. " has increased to 1.") end
check(#news == 4 and text(1) == "S6 1/" and not (rows[5] and rows[5]:IsShown()), "no more lines than wanted")
for _, look in ipairs({ "plain", "cards", "haze", "?" }) do for _, newest in ipairs({ "top", "bottom" }) do db.look, db.newest = look, newest K:RedrawFeed() end end
K:ShowFeedExample()
check(#news == 4 and rows[1]:IsShown(), "the example")
db.on = false
K:RedrawFeed()
fire("CHAT_MSG_SKILL", "Your skill in Fishing has increased to 122.")
check(#news == 0, "off is off")
db.on = true
fire("CHAT_MSG_LOOT", H.secret("You receive loot: x"))
check(#news == 0 and #G.errors == 0, "what the game hides is left out: " .. tostring(G.errors[1]))

db.others, db.look = "all", "plain"
fire("CHAT_MSG_LOOT", "Bonus: " .. link(1, "Linen") .. "x2, Berta.")
check(text(1) == "Linen  x2/Berta", "a language with another order: " .. text(1))
G.finish()
