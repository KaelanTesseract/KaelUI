-- Taking money and things out of letters, one command at a time as the game wants it. From the last letter to the first, so
-- that letters vanishing on the way don't shift the ones still to come. Cash on delivery is only paid when asked for that very
-- letter, and only once.
local _, M = ...
local K = KaelUI
local L = K.L

local PAUSE, AGAIN, TRIES = 0.15, 1.5, 3 -- (seconds between looks and before asking again; how often)

local job -- { index, one = the letter, count, pay = copper, sent, at, tries, failed = {}, full, gold = money only }
local worker = CreateFrame("Frame")
worker:Hide()

function M.Busy() return job ~= nil end

function M.StopCollecting()
	if not job then return end
	local full = job.full
	job = nil
	worker:Hide()
	if full then K:Print(L["Your bags are full."]) end
	M.Draw()
end

-- What to take next from this letter: "money", a slot, or nothing.
local function Next(letter)
	if letter.money > 0 and not job.failed[letter.index .. ":money"] then return "money" end
	if letter.items == 0 or job.gold then return end
	for slot = ATTACHMENTS_MAX_RECEIVE, 1, -1 do
		if HasInboxItem(letter.index, slot) and not job.failed[letter.index .. ":" .. slot] then
			if C_Container.CalculateTotalNumberOfFreeBagSlots() > 0 then return slot end
			job.full = true
			return
		end
	end
end

local function Wanted(letter)
	if job.one then return M.Same(job.one, letter) and GetInboxNumItems() >= job.count end
	return M.Matches(letter) and letter.cod == 0 and not letter.gm
end

local function Step()
	if C_Mail.IsCommandPending() then return end
	local letter = M.Read(job.index)
	local what
	if letter and Wanted(letter) then
		-- (paying: only the price that was shown, and only once)
		if letter.cod > 0 and job.pay ~= letter.cod then
			if job.sent and GetTime() - job.at < AGAIN then return end
			return M.StopCollecting()
		end
		what = Next(letter)
	end
	if not what then
		if job.one or job.index <= 1 then return M.StopCollecting() end
		job.index = job.index - 1
		return Step()
	end
	local mark = table.concat({ job.index, what, letter.money, letter.items }, ":")
	if job.sent == mark then
		if GetTime() - job.at < AGAIN then return end
		job.tries = job.tries + 1
		if job.tries >= TRIES then
			job.failed[job.index .. ":" .. what] = true
			return
		end
	else
		job.sent, job.tries = mark, 0
	end
	job.at = GetTime()
	job.pay = nil
	if what == "money" then TakeInboxMoney(job.index) else TakeInboxItem(job.index, what) end
end

local since = 0
worker:SetScript("OnUpdate", function(_, elapsed)
	since = since + elapsed
	if since < PAUSE then return end
	since = 0
	if not K.Safe(Step) then M.StopCollecting() end
end)

-- All letters shown in the list, or just one. pay: the price agreed to; gold: leave the things where they are.
function M.Collect(one, pay, gold)
	if job then return M.StopCollecting() end
	local letter = one and M.Find(one)
	if one and (not letter or letter.cod > 0 and letter.cod ~= pay) then return end
	job = { index = letter and letter.index or (GetInboxNumItems()), one = letter, count = (GetInboxNumItems()), pay = pay, gold = gold, failed = {} }
	worker:Show()
	M.Draw()
end

-- One thing out of a letter, without cash on delivery.
function M.TakeOne(ref, slot)
	local letter = M.Find(ref)
	if job or not letter or letter.cod > 0 or C_Mail.IsCommandPending() then return end
	TakeInboxItem(letter.index, slot)
end

-- Away for good: only what is empty. Otherwise back to who sent it.
function M.CanDelete(letter) return letter.money == 0 and letter.items == 0 and letter.cod == 0 and InboxItemCanDelete(letter.index) and true or false end
function M.CanReturn(letter) return not InboxItemCanDelete(letter.index) end

function M.Remove(ref)
	local letter = M.Find(ref)
	if job or not letter or C_Mail.IsCommandPending() then return end
	if M.CanReturn(letter) then
		ReturnInboxItem(letter.index)
	elseif M.CanDelete(letter) then
		DeleteInboxItem(letter.index)
	else
		return
	end
	M.open = nil
	M.Draw()
end
