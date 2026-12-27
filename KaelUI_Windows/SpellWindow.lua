-- The window with the spells and the talents: a card, narrow at the edge, or pictures with the words beside them.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local PAD, FOOT, LINE = M.PAD, 48, 27
local LOOKS = {
	card = { width = 900, body = 446, columns = 3 },
	side = { width = 400, columns = 1, one = true },
	tiles = { width = 930, body = 446, words = 226 },
}
local window, words
local tab = "spells"
local flipped = false -- (closed by us in a fight, when the game's window may not be touched)
local parts, sets = {}, {}

local function Name()
	local look = M.DB().spells
	return LOOKS[look] and look or "card"
end

-- The look with pictures has a place for the words; the others use the tooltip. fill(show): show(icon, name, line, text, missing).
function M.ShowDetails(_, fill)
	if Name() ~= "tiles" then return false end
	fill(function(icon, name, line, text, missing)
		words.icon:SetTexture(icon)
		words.name:SetText(name)
		words.line:SetText(line)
		words.text:SetText(text or "")
		words.missing:SetText(missing or "")
		words.icon:Show()
	end)
	return true
end

local function Chips(pool, list, x, y, chosen, most)
	local start = x
	for i, own in ipairs(list) do
		pool[i] = pool[i] or UI.Chip(window, "", function(chip) chip.pick() end)
		local chip = pool[i]
		chip.pick = own.pick
		chip.Set(own.word, own.key == chosen)
		if x > start and x + chip:GetWidth() > most then x, y = start, y + LINE end
		chip:ClearAllPoints()
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -y)
		chip:Show()
		x = x + chip:GetWidth() + 2
	end
	for i = #list + 1, #pool do pool[i]:Hide() end
	return y + LINE, x
end

local function Fold(chip, key)
	local on = M.DB()[key]
	chip.Set(chip.word, on)
end

local function Body(look, head) return look.body and look.body + 105 - head or 1080 / M.DB().scale - head - FOOT end

local function DrawBook(look)
	local list = { { word = L["All"], key = "all", pick = function() M.SpellPart("all") end } }
	for _, own in ipairs(M.Book()) do list[#list + 1] = { word = own.name, key = own.name, pick = function() M.SpellPart(own.name) end } end
	local head = Chips(parts, list, PAD - 7, 74, window.part, look.width - PAD) + 5
	local width, body = look.width - 2 * PAD - (look.words and look.words + 16 or 0), Body(look, head)
	local all, _, part = M.DrawSpells(width, look.columns)
	if part ~= window.part then -- (chosen, or gone from the book)
		window.part = part
		Chips(parts, list, PAD - 7, 74, part, look.width - PAD)
	end
	return head, body, width, all
end

local function DrawTrees(look)
	local head = 78
	local width, trees, alone = look.width - 2 * PAD - (look.words and look.words + 16 or 0), nil, nil
	if look.one then head = 74 + LINE + 5 end
	local body = Body(look, head)
	local high = look.one and math.min(body, 640) or body
	trees, alone = M.DrawTalents(width, high, look.one)
	local list = {}
	if look.one then
		for i, tree in ipairs(trees) do list[i] = { word = tree.name .. " " .. tree.spent, key = i, pick = function() M.TalentTree(i) end } end
	end
	Chips(parts, list, PAD - 7, 74, alone, look.width)
	local changed, can, why, own, two, group = M.TalentState()
	window.free:SetText(changed and why and not can and why or L["Points left: %d"]:format(trees.free or 0))
	window.free:SetTextColor(Style.Color((trees.free or 0) > 0 and "rep" or "muted"))
	window.apply:SetShown(own)
	window.apply.SetUsable(can)
	window.undo:SetShown(changed)
	window.use:SetShown(not own)
	window.use.SetUsable(not InCombatLockdown())
	list = {}
	if two then
		for i, word in ipairs({ L["First"], L["Second"] }) do list[i] = { word = word, key = i, pick = function() M.TalentGroup(i) end } end
	end
	Chips(sets, list, window.tabsEnd + 14, 42, group, look.width)
	return head, body, width, high
end

function M.DrawSpellWindow()
	if not window or not window:IsShown() then return end
	local look, spells = LOOKS[Name()], tab == "spells"
	window.name:SetText(spells and L["Spellbook"] or L["Talents"])
	local x = PAD - 7
	for _, chip in ipairs(window.tabs) do
		chip.Set(chip.word, chip.key == tab)
		chip:SetPoint("TOPLEFT", window, "TOPLEFT", x, -42)
		x = x + chip:GetWidth() + 2
	end
	window.tabsEnd = x
	window.search:SetShown(spells)
	window.ranks:SetShown(spells)
	window.future:SetShown(spells)
	Fold(window.ranks, "ranks")
	Fold(window.future, "future")
	for _, piece in ipairs({ window.free, window.apply, window.undo, window.use }) do piece:SetShown(not spells) end
	if spells then
		M.HideTalents()
		for _, chip in ipairs(sets) do chip:Hide() end
	else
		M.HideSpells()
	end
	window.ground.Set(Name() == "side" and "side" or "card")
	local head, body, width, all = (spells and DrawBook or DrawTrees)(look)
	window.Lay(look.width, head + body + FOOT)
	window.pane.Place(PAD, head, width, body, all)
	words:SetShown(look.words ~= nil)
	if look.words then
		words:ClearAllPoints()
		words:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -head)
		words:SetSize(look.words, body)
	end
end

function M.SpellTab(key)
	if key == tab then return end
	tab = key
	GameTooltip:Hide()
	words.Clear()
	window.pane.To(0)
	M.DrawSpellWindow()
end

-- ---- open and closed ------------------------------------------------------------------------------------------------------------
-- Another player's talents stay in the game's window.
local function Foreign() return PlayerSpellsFrame:IsInspecting() end

function M.FollowSpells()
	if not PlayerSpellsFrame then return end
	local open, ours = PlayerSpellsFrame:IsShown(), M.DB().spells ~= "game" and not Foreign()
	UI.Unseen(PlayerSpellsFrame, ours)
	if not open then flipped = false end
	window:SetShown(ours and open and not flipped)
	M.DrawSpellWindow()
end

local function Close()
	if InCombatLockdown() then -- (after the fight the game's window closes too)
		flipped = true
		return M.FollowSpells()
	end
	HideUIPanel(PlayerSpellsFrame)
end

local function CreateWords()
	words = CreateFrame("Frame", nil, window)
	local back = UI.Shape(words, "BACKGROUND", "button")
	back:SetAllPoints(words)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.05) end)
	words.icon = words:CreateTexture(nil, "ARTWORK")
	words.icon:SetSize(46, 46)
	words.icon:SetPoint("TOPLEFT", words, "TOPLEFT", 14, -14)
	words.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local above = words.icon
	for _, own in ipairs({ { "name", "title", "ink", -10 }, { "line", "note", "muted", -2 }, { "text", "note", "soft", -10 }, { "missing", "note", "bad", -10 } }) do
		local text = UI.Text(words, own[2], own[3])
		text:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, own[4])
		text:SetWidth(LOOKS.tiles.words - 28)
		text:SetJustifyH("LEFT")
		words[own[1]], above = text, text
	end
	function words.Clear()
		words.icon:Hide()
		for _, key in ipairs({ "name", "line", "missing" }) do words[key]:SetText("") end
		words.text:SetText(L["Point at a picture to read about it."])
	end
	words.Clear()
end

local function Create()
	window = M.Window("spells", function() return Name() == "side" and "side" or "card" end, function() M.DrawSpellWindow() end, Close)
	M.spells = window
	window.part = "all"
	window.pane = M.Pane(window, function() M.LetGo() end)
	window.tabs = {}
	for i, own in ipairs({ { "spells", L["Spells"] }, { "talents", L["Talents"] } }) do
		window.tabs[i] = UI.Chip(window, own[2], function() M.SpellTab(own[1]) end)
		window.tabs[i].key, window.tabs[i].word = own[1], own[2]
	end
	window.search = UI.Field(window, L["Search"], function(text) M.SearchSpells(text) end)
	window.search:SetSize(180, 26)
	window.search:SetPoint("TOPRIGHT", window, "TOPRIGHT", -PAD, -40)
	local x
	for _, own in ipairs({ { "ranks", L["All ranks"] }, { "future", L["Not learned yet"] } }) do
		local chip = UI.Chip(window, own[2], function()
			M.DB()[own[1]] = not M.DB()[own[1]]
			M.DrawSpellWindow()
		end)
		chip.word = own[2]
		if x then chip:SetPoint("LEFT", x, "RIGHT", 2, 0) else chip:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD - 7, 12) end
		window[own[1]], x = chip, chip
	end
	window.free = UI.Text(window, "note", "muted")
	window.free:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, 17)
	window.apply = UI.SmallButton(window, L["Apply"], function() M.ApplyTalents() end, true)
	window.apply:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	window.undo = UI.SmallButton(window, L["Undo"], function() M.UndoTalents() end)
	window.undo:SetPoint("RIGHT", window.apply, "LEFT", -6, 0)
	window.use = UI.SmallButton(window, L["Use these talents"], function() M.UseTalents() end, true)
	window.use:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAD, 12)
	M.CreateSpells(window)
	CreateWords()
	window.words = words
	window:HookScript("OnHide", function()
		M.LetGo()
		GameTooltip:Hide()
		words.Clear()
	end)
end

function M.StartSpells()
	Create()
	local function Follow() K.Safe(M.FollowSpells) end
	local known = false
	local function Know() -- (the game loads its window when it is first opened)
		if known or not PlayerSpellsFrame then return end
		known = true
		PlayerSpellsFrame:HookScript("OnShow", Follow)
		PlayerSpellsFrame:HookScript("OnHide", Follow)
		for key, frame in pairs({ spells = PlayerSpellsFrame.SpellBookFrame, talents = PlayerSpellsFrame.TalentsFrame }) do
			frame:HookScript("OnShow", function()
				flipped = false
				K.Safe(M.SpellTab, key)
				Follow()
			end)
		end
		Follow()
	end
	Know()
	local waiting = false
	local watch = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PET_BAR_UPDATE", "TRAIT_NODE_CHANGED", "TRAIT_CONFIG_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "CONFIG_COMMIT_FAILED",
		"ACTIVE_COMBAT_CONFIG_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do watch:RegisterEvent(event) end
	watch:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" then return Know() end
		if event == "PLAYER_REGEN_ENABLED" and flipped and PlayerSpellsFrame:IsShown() then return K.Safe(HideUIPanel, PlayerSpellsFrame) end
		if waiting or not window:IsShown() then return end
		waiting = true
		C_Timer.After(0.05, function()
			waiting = false
			K.Safe(M.DrawSpellWindow)
		end)
	end)
end
