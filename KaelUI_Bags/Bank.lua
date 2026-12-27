-- The bank. At a banker it can be used; from anywhere else it shows what was there last, for the game tells an addon what is
-- in the bank only at a banker. The game's own bank window stays open behind, tiny and unseen: it decides what a right-click
-- puts away and closes the bank. Buying slots is allowed only there, so for that it is brought back.
local _, B = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local FIRST = Enum.BagIndex.CharacterBankTab_1

local bank
local wanted, theirs = false, false -- the bank from afar is open; the game's window is to be seen

function B.WindowOf(bag) return bag >= 1000 and B.other or bag >= FIRST and B.bank or B.window end -- (from 1000: Other.lua)
function B.AtBank() return BankFrame ~= nil and BankFrame:IsShown() end

local function Parts()
	return { { type = Enum.BankType.Character, key = UnitGUID("player") }, { type = Enum.BankType.Account, key = "account", name = L["Account bank"] } }
end

-- ---- remembering ------------------------------------------------------------------------------------------------
local function Live(part)
	if part.type == nil or not C_Bank.CanViewBank(part.type) then return end
	return B.Scan(C_Bank.FetchPurchasedBankTabIDs(part.type), true)
end

-- What was read, to be saved: { { id, name, size, plain, [slot] = { id, count, quality, icon, name, link, quest, set, bound } } }.
function B.Pack(found)
	local bags, byID = {}, {}
	for _, item in ipairs(found.slots) do
		local bag = byID[item.bag]
		if not bag then
			local _, family = C_Container.GetContainerNumFreeSlots(item.bag)
			bag = { id = item.bag, name = found.names[item.bag], size = 0, plain = (family or 0) == 0, items = {} }
			byID[item.bag] = bag
			bags[#bags + 1] = bag
		end
		bag.size = bag.size + 1
		local info = item.info
		if info then
			bag.items[item.slot] = { id = info.itemID, count = info.stackCount, quality = info.quality, icon = info.iconFileID, name = info.itemName,
				link = info.hyperlink, quest = item.quest or nil, set = item.set or nil, bound = info.isBound }
		end
	end
	return bags
end

local function Remember(part, found)
	if #found.slots == 0 then return end -- (not there yet)
	K:GetShared("banks")[part.key] = { time = time(), bags = B.Pack(found) }
end

function B.SaveBank()
	for _, part in ipairs(Parts()) do
		local found = Live(part)
		if found then Remember(part, found) end
	end
end

local function Recall(part)
	local saved = K:GetShared("banks")[part.key]
	if not saved then return end
	local found = B.NewFind()
	for _, bag in ipairs(saved.bags) do
		B.AddBag(found, bag.id, bag.name, bag.size, bag.plain, function(slot)
			local was = bag.items[slot]
			if not was then return { bag = bag.id, slot = slot, saved = true } end
			return B.Describe({ bag = bag.id, slot = slot, saved = true, quest = was.quest, set = was.set, info = { itemID = was.id, stackCount = was.count,
				quality = was.quality, iconFileID = was.icon, itemName = was.name, hyperlink = was.link, isBound = was.bound } })
		end)
	end
	return found, saved.time
end

function B.Ago(when)
	local minutes = math.floor((time() - when) / 60)
	if minutes < 1 then return L["Seen just now"] end
	if minutes < 60 then return L["Seen %d min ago"]:format(minutes) end
	if minutes < 48 * 60 then return L["Seen %d h ago"]:format(math.floor(minutes / 60)) end
	return L["Seen %d days ago"]:format(math.floor(minutes / 60 / 24))
end

-- ---- drawing ----------------------------------------------------------------------------------------------------
function B.DrawBank()
	if not bank:IsShown() then return end
	local at, view = B.AtBank(), K:GetDB("Bags").view
	local sections, all, seen = {}, { free = 0, total = 0 }, nil
	for _, part in ipairs(Parts()) do
		local found, when
		if at then found = Live(part) else found, when = Recall(part) end
		if found and #found.slots > 0 then
			seen = seen or when
			all.free, all.total = all.free + found.free, all.total + found.total
			for _, section in ipairs(B.Sections(found, view, B.Together())) do
				if part.name then section.name = section.name and part.name .. ": " .. section.name or part.name end
				sections[#sections + 1] = section
			end
		end
	end
	bank.slots:SetShown(at)
	bank.sort:SetShown(at)
	local open = at and bank.slotsOpen == true
	B.DrawSections(bank, sections, open)
	B.DrawFree(bank, all)
	bank.free:SetShown(#sections > 0)
	bank.note:SetText(at and "" or seen and B.Ago(seen) or L["Visit a banker once. From then on you can see your bank from anywhere."])
	bank.empty = #sections == 0
	bank.slots.on = open
	bank.slots.Draw()
	if at and open and not bank.strip then bank.strip = B.NewStrip(bank, B.BankPockets()) end
	if bank.strip then bank.strip.Draw(open, 38) end
end

-- ---- its bag slots ----------------------------------------------------------------------------------------------
-- (The first bank slot is the bank itself and holds no bag.)
function B.BankPockets()
	local list, own = {}, Enum.BankType.Character
	for n = 2, C_Bank.FetchMaxNumBankTabs(own) do
		local row = Enum.BagIndex.Characterbanktab
		local function Locked() return n > C_Bank.FetchNumPurchasedBankTabs(own) end
		list[#list + 1] = { bag = FIRST + n - 1, locked = Locked,
			take = function()
				if Locked() then return B.ShowTheirs(true) end
				C_Container.PickupContainerItem(row, n)
			end,
			tip = function() return GameTooltip:SetBagItem(row, n) end,
			picture = function()
				local info = C_Container.GetContainerItemInfo(row, n)
				return info and info.iconFileID
			end }
	end
	return list
end

-- ---- opening ----------------------------------------------------------------------------------------------------
-- Only its size and visibility are touched: hidden, it would close the bank.
function B.ShowTheirs(show)
	theirs = show
	K.UI.Unseen(BankFrame, not show)
end

local function Follow()
	local at = B.AtBank()
	if not at then theirs = false end
	B.ShowTheirs(theirs or not K:GetDB("Bags").bank)
	if at then
		wanted = false
		B.SaveBank()
	end
	bank:SetShown(at and K:GetDB("Bags").bank or wanted)
	B.Draw()
end

function B.HideBank()
	wanted = false
	if not B.AtBank() then bank:Hide() end
end

-- At a banker, closing the window ends the visit.
local function Close()
	if B.AtBank() then return C_Bank.CloseBankFrame() end
	B.HideBank()
	B.Draw()
end

function B.ToggleBank()
	if bank:IsShown() then return Close() end
	if B.AtBank() then return end
	wanted = true
	B.HideOther()
	bank:Show()
	B.Draw()
end

function K:ShowBank()
	if not bank:IsShown() then B.ToggleBank() end
end

function B.CreateBank()
	bank = B.NewWindow(L["Bank"], true, Close)
	B.bank = bank
	bank.top, bank.foot = 46, 26
	bank.sort = B.Symbol(bank, "bag_sort", 16, function()
		C_Container.SortBank(Enum.BankType.Character)
	end, function() return L["Clean up the bank"] end)
	bank.sort:SetPoint("RIGHT", bank.close, "LEFT", -6, 0)
	bank.slots = B.Beside(B.Symbol(bank, "menu_bag", 18, function()
		bank.slotsOpen = not bank.slotsOpen
		B.Draw()
	end, function() return L["Bag slots"], L["Swap the bank's bags or buy new places."] end), bank.sort)
	bank.note = UI.Text(bank, "note", "muted")
	bank.note:SetPoint("BOTTOMLEFT", bank, "BOTTOMLEFT", 16, 10)
	bank.note:SetPoint("BOTTOMRIGHT", bank, "BOTTOMRIGHT", -16, 10)
	bank.note:SetJustifyH("LEFT")
	if BankFrame then
		BankFrame:HookScript("OnShow", function() K.Safe(Follow) end)
		BankFrame:HookScript("OnHide", function() K.Safe(Follow) end)
	end
end

function B.RedrawBank()
	if B.AtBank() then K.Safe(Follow) end
end

K:RegisterCommand("bank", "Show your bank from anywhere", function() K:ShowBank() end)
