-- The line under the map: the state of the equipment and the free bag slots.
local _, M = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

local SLOTS = 19
local FEW = 3 -- (free slots from which on it is a warning)
local row

-- Every worn thing with a state, the worst first, and the state of all together.
function M.Equipment()
	local things, now, full = {}, 0, 0
	for slot = 1, SLOTS do
		local current, most = GetInventoryItemDurability(slot)
		if current and most and most > 0 then
			things[#things + 1] = { slot = slot, part = current / most }
			now, full = now + current, full + most
		end
	end
	table.sort(things, function(a, b)
		if a.part ~= b.part then return a.part < b.part end
		return a.slot < b.slot
	end)
	return things, full > 0 and now / full or nil
end

local function FreeSlots()
	local free = 0
	for bag = 0, NUM_BAG_SLOTS do
		local count, family = C_Container.GetContainerNumFreeSlots(bag)
		if family == 0 then free = free + count end -- (not the ones only for herbs, arrows and the like)
	end
	return free
end

local function Tone(part) return part < 0.2 and "bad" or part < 0.35 and "warn" or "ink" end
local function Percent(part) return part > 0 and math.max(1, math.floor(part * 100)) or 0 end

local function Tooltip()
	local things = M.Equipment()
	GameTooltip:SetText(L["Equipment"])
	for _, thing in ipairs(things) do
		local r, g, b = Style.Color(Tone(thing.part))
		GameTooltip:AddDoubleLine(GetInventoryItemLink("player", thing.slot) or "?", Percent(thing.part) .. " %", 1, 1, 1, r, g, b)
	end
end

function M.DrawState()
	local things, all = M.Equipment()
	row.gear:SetShown(all ~= nil)
	if all then
		row.gear.value:SetText(Percent(all) .. " %")
		row.gear.value:SetTextColor(Style.Color(Tone(things[1].part))) -- (one nearly broken thing is enough for a warning)
	end
	local free = FreeSlots()
	row.free.value:SetText(free)
	row.free.value:SetTextColor(Style.Color(free == 0 and "bad" or free <= FEW and "warn" or "ink"))
	row.gear.Draw()
	row.free.Draw()
end

-- A symbol with a number, lighter under the mouse. tip() fills the tooltip.
function M.Figure(shape, tip, kind)
	local figure = CreateFrame(kind or "Frame", nil, row)
	figure:SetHeight(18)
	figure:EnableMouse(true)
	figure.icon = figure:CreateTexture(nil, "ARTWORK")
	figure.icon:SetTexture("Interface\\AddOns\\KaelUI\\media\\ui\\" .. shape)
	figure.icon:SetSize(15, 15)
	figure.icon:SetPoint("LEFT", figure, "LEFT", 0, 0)
	figure.value = Style.Font(figure:CreateFontString(nil, "OVERLAY"), "quest")
	figure.value:SetPoint("LEFT", figure.icon, "RIGHT", 5, 0)
	function figure.Draw()
		UI.Paint(figure.icon, figure.hover and "ink" or "muted")
		figure:SetWidth(20 + figure.value:GetStringWidth())
	end
	figure:SetScript("OnEnter", function()
		figure.hover = true
		figure.Draw()
		GameTooltip:SetOwner(figure, "ANCHOR_BOTTOMLEFT")
		K.Safe(tip)
		GameTooltip:Show()
	end)
	figure:SetScript("OnLeave", function()
		figure.hover = false
		figure.Draw()
		GameTooltip:Hide()
	end)
	return figure
end

function M.CreateState()
	row = CreateFrame("Frame", nil, M.holder)
	row:SetPoint("TOPLEFT", M.holder, "BOTTOMLEFT", 0, -6)
	row:SetSize(M.WIDTH, 18)
	M.row = row
	row.gear = M.Figure("map_gear", Tooltip)
	row.gear:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.free = M.Figure("menu_bag", function() GameTooltip:SetText(L["Free places in the bags: %d"]:format(FreeSlots())) end)
	row.free:SetPoint("RIGHT", row, "RIGHT", -20, 0) -- (beside it: the arrow that folds the quests)
	for _, event in ipairs({ "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD" }) do
		row:RegisterEvent(event)
	end
	row:SetScript("OnEvent", M.DrawState)
	M.DrawState()
end
