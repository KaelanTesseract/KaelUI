-- The calendar: the days stand right, events open, answers and one's own events go to the game, nothing is deleted by one click.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
for _, name in ipairs({ "bags", "loot", "talk", "character", "calendar" }) do dofile(lib .. name .. ".lua")(G) end
local H, W = G.H, G.W
local function check(name, ok, why) H.check(ok and true or false, name .. (ok and "" or " (" .. tostring(why) .. ")")) end
local K, M = G.load(), {}
H.loadModule("KaelUI_Windows", M)
G.start({ version = 1 })
check("it starts", #G.errors == 0, G.errors[1])
local window = M.calendar
local function shown(kind) local list = {} for _, one in ipairs(window.pools[kind] or {}) do if one:IsShown() then list[#list + 1] = one end end return list end
local function word(one) return one.name and one.name.text or one.label and one.label.text or type(one.text) == "table" and one.text.text or one.text end
local function find(kind, text) for _, one in ipairs(shown(kind)) do if (word(one) or ""):find(text, 1, true) then return one end end end
local function said(text) return find("text", text) end
local function box(day) for _, own in ipairs(window.days) do if own.offset == 0 and own.day == day then return own end end end
local function pick(text) for _, chip in ipairs(window.menu.chips) do if chip:IsShown() and word(chip):find(text, 1, true) then return chip:Click() end end error("not in the list: " .. text) end

local feast = { hour = 6, minute = 0, year = 2026, month = 12, monthDay = 16, weekday = 4 }
local over = { hour = 6, minute = 0, year = 2027, month = 1, monthDay = 2, weekday = 7 }
G.put("2026-12-16", { title = "Winter Veil", text = "Presents!", calendarType = "HOLIDAY", sequenceType = "START", startTime = feast, endTime = over })
G.put("2026-12-23", { title = "Winter Veil", text = "Presents!", calendarType = "HOLIDAY", sequenceType = "ONGOING", startTime = feast, endTime = over })
G.put("2026-12-24", { title = "Molten Core", calendarType = "RAID_LOCKOUT" })
local raid = G.put("2026-12-28", { title = "Raid night", calendarType = "PLAYER", modStatus = "", inviteStatus = 0, info = { creator = "Jaina", description = "Bring food", hasPendingInvite = true, eventType = 0, textureIndex = 1 },
	invites = { { name = "Jaina", inviteStatus = 3, modStatus = "CREATOR", classFilename = "MAGE" }, { name = "Kael", inviteStatus = 0, modStatus = "", classFilename = "SHAMAN" } } })
local guild = G.put("2027-1-5", { title = "Guild run", calendarType = "GUILD_EVENT", modStatus = "", inviteStatus = 7, inviteType = 1, info = {} })

G.openCalendar()
G.tick()
check("ours opens, the game's is unseen", window:IsShown() and CalendarFrame.alpha == 0 and #G.errors == 0, G.errors[1])
check("month and today", window.name.text == "December 2026" and box(23).now and box(23).on and window.date.text == "Wednesday, December 23 2026", window.date.text)
check("weeks begin on Monday in Europe: the 1st is a Tuesday", window.days[2].day == 1 and window.days[2].offset == 0 and window.days[1].day == 30 and window.days[1].offset == -1)
check("what goes on is listed beside, not in the month", find("row", "Winter Veil") and not box(23).lines[1].text:IsShown() and box(16).lines[1].text:IsShown())
find("row", "Winter Veil"):Click()
check("a holiday tells about itself", said("Presents!") and said("From Wednesday, December 16") and said("Until Saturday, January 2"))
window.back:Click()
check("and back", find("row", "Winter Veil"))
box(24):Click()
find("row", "Molten Core Unlocks"):Click()
check("a raid's lock", said("Your Molten Core instance unlocks at 19:30."))

-- An invitation
check("invitations are counted", window.wait:IsShown() and window.wait.text.text:find("1"))
window.after:Click()
window.wait:Click()
G.tick()
check("and lead to the event", window.date.text:find("December 28") and said("Raid night") and said("Bring food") and said("Raid: Deadmines") and said("By Jaina") and said("1 of 2 are coming"), window.date.text)
find("strong", "Accept"):Click()
G.tick()
check("accepted", raid.inviteStatus == 1 and said("You: Accepted") and said("2 of 2") == nil and not window.wait:IsShown())
find("button", "Off my calendar"):Click()
check("leaving asks first", G.count("RemoveEvent") == 0 and find("button", "Really?"))
find("button", "Really?"):Click()
G.tick()
check("then does it", G.count("RemoveEvent") == 1 and #G.dates["2026-12-28"] == 0 and said("Nothing on this day."))
window.after:Click()
check("the next month", window.name.text == "January 2027")
box(5):Click()
find("row", "Guild run"):Click()
G.tick()
find("strong", "Sign up"):Click()
G.tick()
check("signed up", guild.inviteStatus == 6 and find("button", "Sign off") and not find("strong", "Sign up"))
window.before:Click()

-- One's own
box(1):Click()
check("nothing new in the past", not find("strong", "New event"))
box(26):Click()
find("strong", "New event"):Click()
check("the sheet, not to be sent without a name", window.title:IsShown() and window.title:HasFocus() and find("strong", "Create event"):IsEnabled() == false)
window.title:SetText("My raid")
check("with one it is", find("strong", "Create event"):IsEnabled() ~= false and select(2, G.count("EventSetTitle"))[2] == "My raid")
window.body:SetText("At the gate")
find("chip", "20:00"):Click() pick("19:00")
find("chip", ":00"):Click()
if not window.menu.from:IsShown() then error("menu") end
window.menu:Hide()
find("chip", "Other"):Click() pick("Dungeon")
check("then: where to", said("Where to?") and find("row", "Shadowfang Keep"))
find("row", "Shadowfang Keep"):Click()
check("is taken", select(2, G.count("EventSetTextureID"))[2] == 2 and find("row", "Shadowfang Keep") and window.title:GetText() == "My raid")
window.invite:SetText("Thrall")
window.invite.scripts.OnEnterPressed(window.invite)
G.tick()
check("invited", find("row", "Thrall") and window.invite:GetText() == "")
find("strong", "Create event"):Click()
G.tick()
local mine = G.dates["2026-12-26"] and G.dates["2026-12-26"][1]
check("made, on the right day", mine and mine.title == "My raid" and mine.info.time.hour == 19 and mine.info.description == "At the gate" and find("row", "My raid") and not window.title:IsShown())

find("row", "My raid"):Click()
G.tick()
check("one's own opens to be changed", window.title:IsShown() and window.title:GetText() == "My raid" and window.body:GetText() == "At the gate" and find("strong", "Save"):IsEnabled() == false)
window.title:SetText("Our raid")
W.fireEvent("CALENDAR_UPDATE_EVENT")
G.tick()
check("news from the game don't take what is being written", window.title:GetText() == "Our raid" and find("strong", "Save"):IsEnabled() ~= false)
find("strong", "Save"):Click()
G.tick()
check("saved", mine.title == "Our raid" and find("strong", "Save"):IsEnabled() == false)
find("row", "Thrall"):Click() pick("Remove")
check("sent away", not find("row", "Thrall"))
find("button", "Copy"):Click()
find("button", "Delete"):Click()
check("deleting asks first", #G.dates["2026-12-26"] == 1)
find("button", "Really delete?"):Click()
G.tick()
check("then does it", #G.dates["2026-12-26"] == 0 and said("Nothing on this day."))
find("button", "Paste"):Click()
check("the copy", G.count("Paste") == 1 and select(2, G.count("Paste"))[3] == 26)

-- Bounds, filters, secrets
window.today:Click()
window.before:Click()
check("not before the first month", window.name.text == "November 2026" and window.before:IsEnabled() == false)
window.scripts.OnMouseWheel(window, 1)
check("nor by the wheel", window.name.text == "November 2026")
window.today:Click()
window.filter:Click() pick("Darkmoon")
check("a filter", C_CVar.GetCVarBool("calendarShowDarkmoon") == true and #G.errors == 0, G.errors[1])
G.put("2026-12-23", { title = H.secret and H.secret("x") or "x", calendarType = "PLAYER", info = {} })
W.fireEvent("CALENDAR_UPDATE_EVENT_LIST")
G.tick()
check("what is secret is left out", #G.errors == 0, G.errors[1])
G.region = 1
M.DrawCalendar()
check("in America on Sunday", window.days[3].day == 1 and window.days[3].offset == 0)

-- Closing, looks
G.combat = true
window.cross:Click()
check("in a fight ours alone closes", not window:IsShown() and CalendarFrame:IsShown())
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check("after it the game's", not CalendarFrame:IsShown())
for _, look in ipairs({ "side", "haze", "card" }) do
	M.DB().calendar = look
	G.openCalendar()
	K:RedrawWindows()
	check("look " .. look, window:IsShown() and #G.errors == 0, G.errors[1])
end
window.game:Click()
check("the game's window", not window:IsShown() and CalendarFrame.alpha == 1)
CalendarFrame:Hide()
G.openCalendar()
check("ours again next time", window:IsShown())
G.finish()
