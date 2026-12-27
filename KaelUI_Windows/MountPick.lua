-- All mounts, pets or toys one has in a small card: one click and it comes. Opens at its symbol on the map, or at the mouse with a key
-- (the game's key bindings, KaelUI). Favourites first; the right button makes one a favourite.
local _, M = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style

local ROW, WIDE, PAD, HIGH = 34, 184, 8, 12 -- (HIGH: rows before another column begins)
local MOST = 3 -- (columns; what is beyond them is reached with the wheel)

local card, from, caster -- from: the button it hangs on; nil: at the mouse
local kind = "mounts" -- (or "pets", "toys")
local NONE = { mounts = "You have no mounts yet.", pets = "You have no pets yet.", toys = "You have no toys yet." }
local rows = {}

BINDING_HEADER_KAELUI = "KaelUI"
BINDING_NAME_KAELUI_MOUNTS = L["Pick a mount"]
BINDING_NAME_KAELUI_PETS = L["Pick a pet"]
BINDING_NAME_KAELUI_TOYS = L["Pick a toy"]

local function Paint(row)
	local own = row.own
	local ready = (own.usable or own.active) and not own.waits
	UI.Paint(row.back, "ink", row.hover and 0.12 or own.active and 0.08 or 0)
	UI.Paint(row.star, "mana", own.favorite and 1 or 0)
	row.icon:SetDesaturated(not ready)
	row.icon:SetAlpha(ready and 1 or 0.5)
	row.name:SetTextColor(Style.Color(ready and "ink" or "muted"))
end

local function Enter(row)
	row.hover = true
	Paint(row)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(row.own.name)
	local r, g, b = Style.Color("muted")
	local _, words, _, fault = M.MountDetails(row.own)
	if kind == "toys" and words ~= "" then GameTooltip:AddLine(words, r, g, b, true) end
	if fault and not row.own.active then GameTooltip:AddLine(fault, Style.Color("bad")) end
	if row.own.alias then GameTooltip:AddLine(row.own.alias, r, g, b) end
	GameTooltip:AddLine(kind == "toys" and L["Click: use"] or kind == "mounts" and (row.own.active and L["Click: dismount"] or L["Click: mount up"])
		or row.own.active and L["Click: send away"] or L["Click: call"], r, g, b)
	GameTooltip:AddLine(L["Right-click: favorite"], r, g, b)
	GameTooltip:Show()
end
local function Leave(row)
	row.hover = false
	Paint(row)
	GameTooltip:Hide()
end
local function Like(own)
	M.LikeMount(own)
	C_Timer.After(0.1, function() if card:IsShown() then K.Safe(M.DrawPick) end end)
end

-- ---- using a toy: only a secure button may, so one lies over the row while the pointer is there ----
local function LetGo()
	if InCombatLockdown() or not caster or not caster:IsShown() then return end
	caster:Hide()
	Leave(caster.row)
end
local function CreateCaster()
	caster = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
	caster:Hide()
	caster:SetFrameStrata("FULLSCREEN")
	caster:RegisterForClicks("AnyUp")
	caster:SetAttribute("useOnKeyDown", false)
	caster:SetAttribute("type1", "toy")
	caster:SetScript("OnEnter", function() K.Safe(Enter, caster.row) end)
	caster:SetScript("OnLeave", LetGo)
	caster:SetScript("OnUpdate", function() -- (the wheel may have moved the row away under it)
		if not caster:IsMouseOver() or not card:IsShown() or math.abs(caster:GetBottom() - caster.row:GetBottom()) > 1 then LetGo() end
	end)
	caster:HookScript("OnClick", function(_, button)
		local own = caster.row.own
		LetGo()
		if button == "RightButton" then K.Safe(Like, own) else card:Hide() end
	end)
	caster:SetScript("OnEvent", LetGo) -- (this comes just before the fight locks it)
	caster:RegisterEvent("PLAYER_REGEN_DISABLED")
	M.pickCaster = caster
end
local function Over(row)
	if kind ~= "toys" or row.own.new or InCombatLockdown() then return end
	if not caster then CreateCaster() end
	caster.row = row
	caster:SetScale(card:GetScale())
	caster:ClearAllPoints()
	caster:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", row:GetLeft(), row:GetBottom())
	caster:SetSize(row:GetWidth(), row:GetHeight())
	caster:SetAttribute("toy", row.own.id)
	caster:Show()
end

local function Row()
	local row = CreateFrame("Button", nil, card.sheet)
	row:SetSize(WIDE, ROW)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.back = UI.Shape(row, "BACKGROUND", "button")
	row.back:SetAllPoints(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.star = UI.Shape(row, "ARTWORK", "star")
	row.star:SetSize(10, 10)
	row.star:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
	row.name:SetPoint("RIGHT", row.star, "LEFT", -4, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row:SetScript("OnEnter", function()
		K.Safe(Enter, row)
		K.Safe(Over, row)
	end)
	row:SetScript("OnLeave", function() Leave(row) end)
	row:SetScript("OnClick", function(_, button) K.Safe(function()
		if button == "RightButton" then
			return Like(row.own)
		end
		card:Hide()
		M.UseMount(row.own)
	end) end)
	return row
end

function M.DrawPick()
	local list, all = {}, kind == "toys" and M.ReadToys() or kind == "pets" and M.ReadPets() or M.ReadMounts()
	LetGo()
	for _, liked in ipairs({ true, false }) do
		for _, own in ipairs(all) do if own.have and (own.favorite or false) == liked then list[#list + 1] = own end end
	end
	local columns = math.max(1, math.min(MOST, math.ceil(#list / HIGH)))
	local lines = math.ceil(#list / columns)
	for i, own in ipairs(list) do
		local row = rows[i] or Row()
		rows[i] = row
		row.own = own
		if kind == "toys" then
			local start, long = C_Item.GetItemCooldown(own.id)
			own.waits = start and not issecretvalue(start) and start > 0 and long > 1.5
		end
		row.icon:SetTexture(own.icon)
		row.name:SetText(own.name)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", card.sheet, "TOPLEFT", math.floor((i - 1) / lines) * WIDE, -((i - 1) % lines) * ROW)
		row:Show()
		Paint(row)
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	card.none:SetText(L[NONE[kind]])
	card.none:SetShown(#list == 0)
	local seen = math.max(1, math.min(lines, HIGH)) * ROW
	card.sheet:SetSize(columns * WIDE, math.max(1, lines) * ROW)
	card.scroll.seen, card.scroll.all = seen, math.max(1, lines) * ROW
	card.scroll.To(card.scroll:GetVerticalScroll())
	card:SetSize(columns * WIDE + 2 * PAD, seen + 2 * PAD)
end

local function Create()
	card = UI.Panel(UIParent, WIDE, ROW, "DIALOG", "menu")
	card:SetClampedToScreen(true)
	card.scroll = UI.Scroller(card)
	card.scroll:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD)
	card.scroll:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -PAD, PAD)
	card.sheet = CreateFrame("Frame", nil, card.scroll)
	card.scroll:SetScrollChild(card.sheet)
	card.none = UI.Text(card, "body", "muted")
	card.none:SetPoint("CENTER", card, "CENTER", 0, 0)
	card:SetScript("OnShow", function()
		card:RegisterEvent("GLOBAL_MOUSE_DOWN")
		card:RegisterEvent("PLAYER_REGEN_DISABLED")
		card:RegisterEvent("TOYS_UPDATED")
	end)
	card:SetScript("OnHide", function() card:UnregisterAllEvents() end)
	card:SetScript("OnEvent", function(_, event)
		if event == "TOYS_UPDATED" then return kind == "toys" and K.Safe(M.DrawPick) end
		if event == "PLAYER_REGEN_DISABLED" or not card:IsMouseOver() and not (from and from:IsMouseOver()) then card:Hide() end
	end)
	-- Escape closes it, every other key goes on to the game. (It is never open in a fight, where this would be refused.)
	card:EnableKeyboard(true)
	card:SetPropagateKeyboardInput(true)
	card:SetScript("OnKeyDown", function(_, key)
		if InCombatLockdown() then return end
		card:SetPropagateKeyboardInput(key ~= "ESCAPE")
		if key == "ESCAPE" then card:Hide() end
	end)
	M.pick, M.pickRows = card, rows
end

-- button: hangs under it; without: at the mouse.
local function Pick(button, what)
	if card and card:IsShown() then
		card:Hide()
		if kind == what then return end
	end
	if InCombatLockdown() then return UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.3, 0.3) end
	if not card then Create() end
	from, kind = button, what
	if kind == "toys" then M.OpenToys() end
	card.scroll.To(0)
	M.DrawPick()
	card:ClearAllPoints()
	if button then
		card:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -6)
	else
		local x, y = GetCursorPosition()
		local scale = card:GetEffectiveScale()
		card:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale - 24, y / scale + 20)
	end
	card:SetPropagateKeyboardInput(true)
	card:Show()
end

function K:PickMount(button) Pick(button, "mounts") end
function K:PickPet(button) Pick(button, "pets") end
function K:PickToy(button) Pick(button, "toys") end
