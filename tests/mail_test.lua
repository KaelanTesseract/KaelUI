-- The mailbox: letters, collecting without paying by mistake, one letter in three looks, sending.
local lib = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/\\]*$", "") .. "lib/"
local G = dofile(lib .. "world.lua")
dofile(lib .. "bags.lua")(G)
dofile(lib .. "mail.lua")(G)
local H, W, check = G.H, G.W, G.check
local K = G.load()
local M = {}
H.loadModule("KaelUI_Mail", M)
local function sold(name, money) return G.letter({ sender = "Auktionshaus", subject = "Auktion erfolgreich: " .. name, auction = true, money = money, bill = { "seller", name, "Tarok", money + 50, 0, 100, 150, 0, 0, 0, 1 } }) end
local function fill()
	G.letters = {}
	sold("Leder", 42000)
	sold("Leder", 42000)
	G.letter({ sender = "Kael Stonei", subject = "Kräuter", player = true, items = { [1] = 5, [2] = 5, [5] = 1 }, text = "Hallo!", days = 27.2 })
	G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Robe", auction = true, items = { [1] = 4 } })
	G.letter({ sender = "Tarok", subject = "Trank", player = true, cod = 8000, items = { [1] = 1, [2] = 1 }, days = 2.5 })
	G.letter({ sender = "Spielleiter", subject = "Wichtig", gm = true, items = { [1] = 7 } })
end
fill()
G.start({ version = 1, addons = { chars = { ["Player-1-B"] = { name = "Kael Stonei", class = "DRUID" }, ["Player-9-C"] = { name = "Weit Weg", class = "MAGE" } } } })
check(#G.errors == 0, "it starts: " .. tostring(G.errors[1]))
local db = K:GetDB("Mail")
local window = M.window
check(not window:IsShown(), "nothing without a mailbox")
MailFrame:Show()
check(window:IsShown() and MailFrame.alpha == 0 and MailFrame.scale < 0.1, "at a mailbox: ours, the game's unseen")
local function rows() local n = 0 for _, row in ipairs(window.rows) do if row:IsShown() then n = n + 1 end end return n end
check(rows() == 6 and window.rows[1].sender.text == "Auktionshaus" and window.rows[5].worth.text:find("80"), "six letters")
check(window.rows[5].days.textColor[1] == (K.Style.Color("bad")) and window.rows[3].worth.text:find("3"), "short of time is red, three things")
window.filters[2]:Click()
check(rows() == 3 and M.Letters()[3].subject:find("abgelaufen"), "auctions, also the ones without a bill")
window.filters[3]:Click()
check(rows() == 2, "from players")
window.filters[1]:Click()
window.search:SetText("robe")
check(rows() == 1, "searching")
window.search:SetText("")

-- Collecting everything.
local function run(steps)
	for _ = 1, steps or 80 do
		G.time = G.time + 0.2
		W.update(0.2)
		G.answer()
	end
end
local before, calls = G.money, #G.calls
window.collect:Click()
check(M.Busy() and window.collect.label.text == K.L["Stop"], "collecting, with a way to stop")
run()
check(not M.Busy() and G.money == before + 84000, "all the money")
check(#G.letters == 3 and #M.Letters() == 3 and not next(G.letters[1].items), "the emptied are gone, the letter stays")
check(G.letters[2].cod == 8000 and G.letters[2].items[2] and G.letters[3].items[1], "never cash on delivery, nor the game masters' letters")
check(#G.calls - calls == 6, "each thing asked for once: " .. #G.calls - calls)

-- Paying: two clicks, and only that letter.
G.letter({ sender = "Tarok", subject = "Trank", player = true, cod = 8000, items = { [1] = 1 }, days = 2.5 })
W.fireEvent("MAIL_INBOX_UPDATE")
window.rows[2]:Click()
local pane = M.pane
check(pane:IsShown() and pane.subject.text == "Trank", "the letter opens")
pane.tiles[1]:Click()
check(not G.answer(), "a click on a thing pays nothing")
before = G.money
pane.take:Click()
run(5)
check(G.money == before and pane.take.label.text:find("80"), "the first click only asks")
G.letters[2].cod = 9000
W.fireEvent("MAIL_INBOX_UPDATE")
check(not pane.take.label.text:find("90.*%?"), "another price: asked again")
pane.take:Click()
pane.take:Click()
run()
check(G.money == before - 9000 and not next(G.letters[2].items), "paid once, everything taken")
check(G.letters[4].cod == 8000 and G.letters[4].items[1], "the other one like it is untouched")
G.money = 10
M.Open(M.Read(4))
check(not pane.take:IsEnabled(), "too poor")
G.money = before

-- Full bags, things that can't be taken, two letters alike.
fill()
G.free = 1
M.Open(nil)
M.Collect()
run(200)
check(not M.Busy() and G.letters[1].sender == "Kael Stonei" and G.printed[#G.printed]:find(K.L["Your bags are full."], 1, true), "full: the money still comes, then it says so")
G.free = 10
G.letters[1].stuck = true
M.Collect()
run(200)
check(not M.Busy(), "what can't be taken doesn't hold it up for ever")
fill()
G.shift = true
W.fireEvent("MAIL_INBOX_UPDATE")
window.rows[1]:Click()
G.shift = false
run()
check(#G.letters == 5 and G.letters[1].money == 42000, "shift-click empties that one, not its twin")

-- Away with it.
G.letters = {}
G.letter({ sender = "Mira", subject = "Danke", player = true, text = "Danke!" })
G.letter({ sender = "Mira", subject = "Geld", player = true, money = 5 })
W.fireEvent("MAIL_INBOX_UPDATE")
M.Open(M.Read(2))
pane.remove:Click()
check(not G.answer() and pane.remove.label.text == K.L["Really?"], "asks first")
M.Open(M.Read(1))
check(pane.remove.label.text == K.L["Delete"], "another letter: the question is forgotten")
pane.remove:Click()
pane.remove:Click()
G.answer()
check(#G.letters == 1 and G.letters[1].subject == "Geld" and G.calls[#G.calls] == "delete Danke", "an empty one is deleted")
G.letters[1].player = nil
check(not M.CanDelete(M.Read(1)), "never one with something in it")
G.letters[1].player = true
M.Open(M.Read(1))
pane.remove:Click()
pane.remove:Click()
check(G.calls[#G.calls] == "return Geld", "that goes back")
G.answer()

-- The three looks.
fill()
W.fireEvent("MAIL_INBOX_UPDATE")
M.Open(M.Read(1))
check(pane.text.text:find("Tarok") and rows() == 6, "beside the list, with the bill")
db.look = "compact"
K:RedrawMail()
check(rows() == 0 and pane:IsShown() and window.back:IsShown(), "compact: in place of the list")
window.back:Click()
check(rows() == 6 and not pane:IsShown(), "and back")
db.look = "side"
K:RedrawMail()
window.rows[2]:Click()
check(pane:IsShown() and window.rows[3].point[5] < window.rows[2].point[5] - 80 and window.shade:IsShown(), "at the edge: under its row, the others make room")
check(window.point[1] == "BOTTOMLEFT", "at the left, away from the bags")
db.edge = "right"
K:RedrawMail()
check(window.point[1] == "BOTTOMRIGHT" and rows() > 2, "or at the right")
window.rows[2]:Click()
check(not pane:IsShown(), "a second click closes it")

-- Sending.
check(G.attaching == false, "bags: nothing goes into a letter while reading")
M.Reply(M.Read(3))
local send = M.send
check(send:IsShown() and G.attaching and send.to:GetText() == "Kael Stonei" and send.subject:GetText() == "AW: Kräuter", "answering")
send.clear:Click()
check(send.chips[1].name == "Kael Stonei" and not (send.chips[2] and send.chips[2]:IsShown()), "our characters of this realm to click")
check(not send.go:IsEnabled(), "not without a name")
send.chips[1]:Click()
G.cursor = true
send.tiles[1]:Click()
check(send.subject:GetText():find("Heiltrank") and send.tiles[2]:IsShown() and not send.tiles[3]:IsShown(), "a thing names the letter, one more place is free")
send.gold:SetText("3")
send.silver:SetText("20")
send.cash:Click()
send.tiles[1]:Click("RightButton")
M.DrawSend()
check(not send.go:IsEnabled() and send.cash:IsShown(), "taken out again: a price without a thing goes nowhere")
G.cursor = true
send.tiles[1]:Click()
check(send.go:IsEnabled(), "ready")
send.go:Click()
send.go:Click()
check(G.calls[#G.calls]:find("^send Kael Stonei|Heiltrank %(2%)||0|32000$"), "sent once, as cash on delivery: " .. G.calls[#G.calls])
G.answer()
check(send.to:GetText() == "" and send.gold:GetText() == "" and K:GetShared("Mail").names[1] == "Kael Stonei", "then empty again, and the name is remembered")
send.to:SetText("Neu Hier")
send.subject:SetText("x")
send.gold:SetText("99999")
check(not send.go:IsEnabled() and send.note.text == K.L["You don't have that much money."], "says what is missing")

-- Only the gold.
send.clear:Click()
window.tabs.inbox:Click()
M.Open(nil)
db.look = "split"
fill()
G.letters[3].money = 700
W.fireEvent("MAIL_INBOX_UPDATE")
before = G.money
window.gold:Click()
check(M.Busy() and not window.gold:IsEnabled(), "collecting the gold")
G.free = 0
run()
G.free = 10
check(G.money == before + 84700 and #G.letters == 4, "all the gold")
check(G.letters[1].items[1] and G.letters[1].items[5] and G.letters[2].items[1] and G.letters[3].cod == 8000, "every thing stays, full bags don't matter")
check(not window.gold:IsEnabled() and window.collect:IsEnabled(), "no gold left, but things")

-- The space bar.
check(not G.keys.SPACE, "no letter open: the space bar jumps")
window.rows[1]:Click()
check(G.keys.SPACE, "an open letter has it")
G.keys.SPACE:Click()
G.keys.SPACE:Click()
check(M.Busy(), "pressing twice doesn't stop it")
run()
check(not next(G.letters[1].items) and G.letters[2].items[1], "takes what is in this letter only")
M.Open(M.Read(3))
before = #G.calls
G.keys.SPACE:Click()
G.keys.SPACE:Click()
run(5)
check(#G.calls == before and G.letters[3].cod == 8000, "never pays")
W.fireEvent("PLAYER_REGEN_DISABLED")
G.combat = true
check(not G.keys.SPACE, "a fight: the game has it back")
M.Open(M.Read(1))
G.combat = false
W.fireEvent("PLAYER_REGEN_ENABLED")
check(G.keys.SPACE, "and afterwards it is ours again")
window.tabs.book:Click()
check(not G.keys.SPACE, "not on the other pages")

-- The ledger.
local shared = K:GetShared("Mail")
local function lines() local t = {} for _, l in ipairs(shared.book) do t[#t + 1] = l.k .. " " .. l.n .. " " .. l.m .. (l.own and " own" or "") end return table.concat(t, "|") end
check(lines():find("sold Leder 41900", 1, true) and lines():find("paid Tarok -9000", 1, true), "it has counted: " .. lines())
check(lines():find("post Kael Stonei -30", 1, true) and lines():find("got Kael Stonei 700 own", 1, true), "postage, and money from oneself")
shared.book = {}
G.letters = {}
G.letter({ sender = "Auktionshaus", subject = "Ersteigert", auction = true, items = { [1] = 1, [2] = 1 }, bill = { "buyer", "Trank", "X", 500, 500, 0, 0, 0, 0, 0, 2 } })
G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Zurück", auction = true, money = 900 })
G.letter({ sender = "Mira", subject = "Geschenk", player = true, money = 250, items = { [1] = 5 } })
AutoLootMailItem(3)
G.answer()
TakeInboxItem(1, 1)
G.answer()
check(lines() == "got Mira 250", "another addon's taking counts too: " .. lines())
G.free = 0
TakeInboxItem(1, 2)
G.answer()
check(lines() == "got Mira 250", "what fails isn't written down")
G.free = 10
TakeInboxItem(1, 2)
G.answer()
check(lines() == "got Mira 250|bought Trank (2) -500", "a purchase once, with its last thing: " .. lines())
TakeInboxMoney(1)
G.answer()
check(#shared.book == 2, "a bid coming back is no income")
SetSendMailCOD(0)
SetSendMailMoney(1000)
SendMail("Mira", "x", "")
G.answer()
SetSendMailMoney(300)
SendMail("Kael Stonei", "x", "")
G.answer()
local list, got, spent = M.ReadBook(0)
check(#list == 6 and got == 250 and spent == 500 + 1000 + 60, "sums, own characters aside: " .. got .. " " .. spent)
shared.book[1].t = G.now - 86400 * 20
shared.book[2].who = "Player-1-B"
M.Draw()
local book = M.book
local function entries() local n = 0 for _, row in ipairs(book.rows) do if row:IsShown() then n = n + 1 end end return n end
check(book:IsShown() and entries() == 4, "this character, seven days")
book.spans[3]:Click()
check(entries() == 5, "thirty days")
check(book.begun:IsShown() and book.begun.text:find("counts since"), "a young ledger says since when it counts")
shared.bookSince = G.now - 86400 * 31
M.Draw()
check(not book.begun:IsShown(), "an older one needn't")
shared.book[3].t = G.now - 86400 * 3
book.spans[1]:Click()
check(entries() == 3, "today: " .. entries())
shared.book[3].t = G.now
book.spans[3]:Click()
book.who:Click()
check(entries() == 6, "all characters")
for i = 1, 60 do shared.book[#shared.book + 1] = { t = G.now, who = "Player-1-A", k = "sold", n = "Nr " .. i, m = i } end
M.Draw()
local topmost = book.rows[1].name.text
window.scripts.OnMouseWheel(window, -1)
check(topmost == "Nr 60" and book.rows[1].name.text == "Nr 58" and book.thumb:IsShown(), "the wheel moves it")
for _, look in ipairs({ "side", "compact" }) do
	db.look = look
	K:RedrawMail()
	check(entries() >= 8, "also in " .. look)
end

-- Names while writing.
M.page = "send"
M.Draw()
local realm = UnitGUID("player"):match("^Player%-(%w+)%-")
G.known = { { "Tarok Stein", 3 }, { "Tamara", 4 }, { "Kael Stonei", 3 } }
G.pals = { { isOnline = true, wowProjectID = 16, playerGuid = "Player-" .. realm .. "-9", factionName = "Horde", characterName = "Tanja" },
	{ isOnline = true, wowProjectID = 16, playerGuid = "Player-" .. realm .. "-8", factionName = "Alliance", characterName = "Tabea" },
	{ isOnline = true, wowProjectID = 1, playerGuid = "Player-" .. realm .. "-7", factionName = "Horde", characterName = "Tassilo" } }
local names = M.names
local function write(text)
	send.to:SetFocus()
	send.to.text = text
	send.to.scripts.OnTextChanged(send.to, true)
end
local function offered()
	local n = {}
	for _, r in ipairs(names:IsShown() and names.rows or {}) do if r:IsShown() then n[#n + 1] = r.name.text .. "/" .. r.one.kind end end
	return table.concat(n, ",")
end
write("ta")
check(offered() == "Tamara/friend,Tanja/friend,Tarok Stein/guild", "friends and guild, nobody who can't get letters: " .. offered())
send.to.scripts.OnArrowPressed(send.to, "DOWN")
send.to.scripts.OnArrowPressed(send.to, "DOWN")
send.to.scripts.OnEnterPressed(send.to)
check(send.to:GetText() == "Tarok Stein" and not names:IsShown() and send.subject:HasFocus(), "arrows and Enter take one and go on: " .. send.to:GetText())
write("sto")
check(offered() == "Kael Stonei/own", "by the last name, once, and as our own although the guild has it too: " .. offered())
names.rows[1]:Click()
check(send.to:GetText() == "Kael Stonei" and not names:IsShown(), "a click takes one")
write("ta")
send.to.scripts.OnEscapePressed(send.to)
check(not names:IsShown() and send.to:HasFocus(), "Escape closes the list first")
write("xyz")
check(not names:IsShown(), "nobody")
write("")
check(not names:IsShown(), "nothing written")
local own
for _, char in ipairs(K.State.Characters()) do if char.name ~= K.State.FullName("player") and char.guid:match("^Player%-(%w+)%-") == realm then own = own or char.name end end
if own then
	write(own:sub(1, 2))
	check(offered():find(own .. "/own", 1, true) == 1, "our own characters first: " .. offered())
else check(false, "the test needs a second character") end
send.to:SetText("")

-- Leaving.
window.close:Click()
check(not window:IsShown() and not MailFrame:IsShown() and send.to:GetText() == "", "closing ends the visit")
db.on = false
MailFrame:Show()
check(not window:IsShown() and MailFrame.alpha == 1 and MailFrame.scale == 1, "or the game's own window")
local O = {}
H.loadModule("KaelUI_Options", O)
O.window:Show()
O.Show("mail")
check(O.tabs.mail.page.drops, "the page")
check(#G.errors == 0, "no errors: " .. tostring(G.errors[1]))
-- Deposits: back with a sale, lost otherwise.
shared.book, shared.deposits, G.letters = {}, {}, {}
local function thing(name, id) return { name = name, id = id, IsValid = function() return true end } end
local function lost(id, ...) C_AuctionHouse[select(3, ...) == 1 and "PostItem" or "PostCommodity"](...) W.fireEvent("AUCTION_HOUSE_AUCTION_CREATED", id) end
lost(1, thing("Leder", 5), 1, 20, 50)
lost(2, thing("Robe", 4), 3, 1, 900)
lost(3, thing("Kolben", 3), 3, 1, 900)
C_AuctionHouse.PostItem(thing("Helm", 7), 3, 1, 900)
W.fireEvent("AUCTION_HOUSE_CLOSED")
W.fireEvent("AUCTION_HOUSE_AUCTION_CREATED", 4)
check(#shared.deposits == 3 and shared.deposits[1].m == 200 and shared.deposits[2].m == 300, "deposits are remembered once it is up")
G.cancelCost = 50
C_AuctionHouse.CancelAuction(3)
W.fireEvent("AUCTION_CANCELED", 0)
check(#shared.book == 0 and #shared.deposits == 3, "taking back that failed costs nothing")
C_AuctionHouse.CancelAuction(3)
W.fireEvent("AUCTION_CANCELED", 3)
check(lines() == "lost Kolben -350" and #shared.deposits == 2, "taken back: lost, with what it cost: " .. lines())
shared.book = {}
G.letter({ sender = "Auktionshaus", subject = "Auktion erfolgreich: Leder", auction = true, money = 580, bill = { "seller", "Leder", "X", 500, 500, 80, 0, 0, 0, 0, 8 } })
TakeInboxMoney(1)
G.answer()
check(lines() == "sold Leder (8) 500" and shared.deposits[1].count == 12 and shared.deposits[1].m == 120, "sold in part: so much is back")
G.letters = {}
G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Leder (12)", auction = true, items = { [1] = 5 } })
G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Unbekannt", auction = true, items = { [1] = 5 } })
shared.book = {}
TakeInboxItem(1, 1)
G.answer()
check(#shared.book == 0, "one still running is not the one that ran out")
G.now = G.now + 3 * 3600
G.letters = {}
G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Unbekannt", auction = true, items = { [1] = 5 } })
G.letter({ sender = "Auktionshaus", subject = "Auktion abgelaufen: Leder (12)", auction = true, items = { [1] = 5 } })
AutoLootMailItem(2)
G.answer()
check(lines() == "lost Leder (12) -120" and #shared.deposits == 1, "ran out: the rest is lost: " .. lines())
TakeInboxItem(1, 1)
G.answer()
check(#shared.book == 1 and #G.errors == 0, "nothing known of it: nothing written " .. tostring(G.errors[1]))
G.finish()
