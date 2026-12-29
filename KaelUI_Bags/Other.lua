-- The window with what the other characters have: one at a time (bags, bank, worn), or a search through all of them.
local _, B = ...
local K = KaelUI
local L = K.L
local UI = K.UI

local ONE, ALL = 1000, 3000 -- (bags of our own numbers: no real bag has them)
local PAD, LINE, MOST = 16, 26, 120
local PARTS = { { "bags", "Bags" }, { "bank", "Bank" }, { "worn", "Worn" } }
local window
local who, part = nil, "bags" -- an owner's key, or "all"
local words = ""
local forgetting

local function Item(bag, slot, was)
	if not was then return { bag = bag, slot = slot, saved = true } end
	return B.Describe({ bag = bag, slot = slot, saved = true, quest = was.quest, info = { itemID = was.id, stackCount = was.count or 1, quality = was.quality, iconFileID = was.icon, itemName = was.name, hyperlink = was.link or "item:" .. was.id, isBound = was.bound } })
end

-- Everything of everyone that has the words in its name or kind, each thing once.
local function Everywhere(owners)
	local found, first, n = B.NewFind(), {}, 0
	for _, own in ipairs(owners) do
		for _, bags in pairs(own.parts) do
			for _, bag in ipairs(bags) do
				for _, was in pairs(bag.items) do
					local seen = first[was.id]
					if seen == nil then
						local item = n < MOST and Item(ALL, n + 1, was)
						if item and item.words:find(words, 1, true) then
							n = n + 1
							item.total = was.count or 1
							first[was.id] = item
							found.items[n], found.slots[n] = item, item
						else first[was.id] = false end
					elseif seen then seen.total = seen.total + (was.count or 1) end
				end
			end
		end
	end
	return found
end

local function Of(bags, worn)
	local found = B.NewFind()
	for i, bag in ipairs(bags or {}) do
		B.AddBag(found, ONE + i, bag.name, bag.size, bag.plain and not worn, function(slot) return Item(ONE + i, slot, bag.items[slot]) end)
	end
	if worn then found.slots = found.items end -- (no empty places)
	return found
end

local function Chips(pool, list, x, y, room)
	for i, own in ipairs(list) do
		local chip = pool[i]
		if not chip then
			chip = UI.Chip(window, "", function(chip) chip.own.pick() end)
			chip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			chip:SetScript("OnClick", function(_, button) if button == "RightButton" then if chip.own.drop then chip.own.drop() end else chip.own.pick() end end)
			pool[i] = chip
		end
		chip.own = own
		chip.Set(own.name, own.on)
		if x > PAD and x + chip:GetWidth() > room then x, y = PAD - 7, y + LINE end
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y)
		chip:Show()
		x = x + chip:GetWidth() + 2
	end
	for i = #list + 1, #pool do pool[i]:Hide() end
	return y + LINE
end

function B.DrawOther()
	if not window:IsShown() then return end
	local db, owners = K:GetDB("Bags"), B.Owners()
	local now
	for _, own in ipairs(owners) do if own.key == who then now = own end end
	if not now and who ~= "all" then -- (at first the next of one's characters)
		now = owners[2] or owners[1]
		who = now and now.key or "all"
	end
	local room = (db.columns + 4) * (db.size + 4) - 4 + PAD
	local list = { { name = L["Search everywhere"], on = who == "all", pick = function() who, forgetting = "all", nil; B.DrawOther() end } }
	for _, own in ipairs(owners) do
		list[#list + 1] = { name = own.name, on = own == now, pick = function() who, forgetting = own.key, nil; B.DrawOther() end,
			drop = not own.mine and function()
				if forgetting == own.key then
					forgetting = nil
					B.Forget(own)
				else who, forgetting = own.key, own.key end
				B.DrawOther()
			end }
	end
	local y = Chips(window.owners, list, PAD - 7, 40, room)
	local found, note, empty
	window.search:SetShown(who == "all")
	local parts = {}
	if who == "all" then
		window.search:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -y - 2)
		found = #words >= 2 and Everywhere(owners) or B.NewFind()
		empty = #words < 2 and L["Type what you are looking for. Point at a thing to see who has it."] or L["Nothing found."]
		y = y + 34
	else
		local there = now.parts
		if not there[part] or not there.bags then part = there.bags and "bags" or "bank" end
		if there.bags then
			for _, own in ipairs(PARTS) do parts[#parts + 1] = { name = L[own[2]], on = own[1] == part, pick = function() part = own[1]; B.DrawOther() end } end
		end
		if there.bags and not there.bank then parts[2].name = L["Bank"] .. " (?)" end
		found = Of(there[part], part == "worn")
		empty = L["Nothing here."]
		note = B.Ago(part == "bank" and now.bankTime or now.time)
		local gold = K:GetShared("Gold")[now.key]
		if type(gold) == "table" and gold.money then note = note .. "   " .. UI.Coins(gold.money) end
	end
	local after = Chips(window.parts, parts, PAD - 7, y, room)
	if #parts > 0 then y = after end
	local sections = {}
	if #found.slots > 0 then
		for _, section in ipairs(B.Sections(found, who == "all" and "groups" or db.view, who ~= "all" and db.together)) do
			if section.key ~= "free" or part ~= "worn" and who ~= "all" then sections[#sections + 1] = section end
		end
	end
	window.top = y + 6 + (#sections == 0 and 40 or 0)
	B.DrawSections(window, sections, false)
	window.empty:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -y - 8)
	window.empty:SetText(#sections == 0 and empty or "")
	B.DrawFree(window, found)
	window.free:SetShown(found.total > 0)
	window.note:SetText(forgetting and now and L["Forget %s? Right click it again."]:format(now.name) or note or #found.items >= MOST and L["More was found: be more exact."] or "")
	B.Shade()
end

function B.HideOther() window:Hide() end

function B.ToggleOther()
	if window:IsShown() then return window:Hide() end
	if B.AtBank() == false then B.HideBank() end
	window:Show()
	B.DrawOther()
end

function B.CreateOther()
	window = B.NewWindow(L["All characters"], true, B.HideOther)
	B.other = window
	window.owners, window.parts = {}, {}
	window.foot = 26
	window:SetFrameLevel(20) -- (over the bank, at the banker)
	window.search = UI.Field(window, L["Search"], function(text)
		words = K.Lower(strtrim(text))
		if window:IsShown() then B.DrawOther() end
	end)
	window.search:SetHeight(26)
	window.search:SetWidth(240)
	window.empty = UI.Text(window, "note", "muted")
	window.empty:SetPoint("RIGHT", window, "RIGHT", -PAD, 0)
	window.note = UI.Text(window, "note", "muted")
	window.note:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 10)
	window:SetScript("OnHide", function()
		window.search:ClearFocus()
		forgetting = nil
	end)
	B.StartStock()
end

K:RegisterCommand("chars", "Show what your other characters have", function() if not window:IsShown() then B.ToggleOther() end end)
