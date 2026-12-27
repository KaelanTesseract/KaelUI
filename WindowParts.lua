-- Pieces the windows (mail, vendor, loot) share: words to choose from, small buttons, things with a number, text that scrolls.
local K = KaelUI
local UI, Style = K.UI, K.Style

-- A word to click, on a patch while chosen.
function UI.Chip(parent, text, onClick)
	local chip = CreateFrame("Button", nil, parent)
	chip:SetHeight(24)
	local back = UI.Shape(chip, "BACKGROUND", "button")
	back:SetAllPoints(chip)
	chip.text = UI.Text(chip, "note")
	chip.text:SetPoint("CENTER", chip, "CENTER", 0, 0)
	local line
	function chip.Draw()
		local design = UI.Design() -- (a line under the chosen word, or a small star)
		local high, picture, wide = unpack(design and design.mark or {})
		if design and not line then line = chip:CreateTexture(nil, "ARTWORK") end
		if design then
			line:ClearAllPoints()
			line:SetSize(wide and math.max(1, chip:GetWidth() - 6) or high, high)
			if picture then
				UI.Reshape(line, picture)
				line:SetPoint("BOTTOM", chip, "BOTTOM", 0, wide and -3 or 3 - high * 0.66)
			else
				line:SetColorTexture(1, 1, 1, 1)
				line:SetPoint("BOTTOMLEFT", chip, "BOTTOMLEFT", 6, 0)
				line:SetPoint("BOTTOMRIGHT", chip, "BOTTOMRIGHT", -6, 0)
			end
		end
		if line then
			line:SetShown(design ~= nil and chip.on == true)
			UI.Paint(line, picture and "ink" or "accent")
		end
		UI.Paint(back, "ink", chip.on and (picture and 0 or design and 0.07 or 0.12) or 0)
		chip.text:SetTextColor(Style.Color((chip.on or chip.hover) and "ink" or "muted"))
	end
	function chip.Set(word, on)
		chip.text:SetText(word)
		chip:SetWidth(chip.text:GetStringWidth() + 14)
		chip.on = on
		chip.Draw()
	end
	chip:SetScript("OnEnter", function() chip.hover = true; chip.Draw() end)
	chip:SetScript("OnLeave", function() chip.hover = false; chip.Draw() end)
	chip:SetScript("OnClick", function() onClick(chip) end)
	UI.OnStyle(chip.Draw)
	chip.Set(text, false)
	return chip
end

function UI.SmallButton(parent, text, onClick, strong)
	local button = UI.Button(parent, text, onClick, strong)
	button:SetHeight(26)
	Style.Font(button.label, "note")
	button.SetUsable(true) -- (the font brought its own colour)
	function button.Word(word)
		button.label:SetText(word)
		button:SetWidth(button.label:GetStringWidth() + 22)
	end
	button.Word(text)
	return button
end

-- A thing: picture and number. tip(): fills the tooltip.
function UI.Tile(parent, size, tip, onClick)
	local tile = CreateFrame("Button", nil, parent)
	tile:SetSize(size, size)
	tile:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local back = UI.Shape(tile, "BACKGROUND", "button")
	back:SetAllPoints(tile)
	tile.icon = tile:CreateTexture(nil, "ARTWORK")
	tile.icon:SetAllPoints(tile)
	UI.Slot(tile, tile, back)
	tile.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	tile.count = UI.Text(tile, "bagCount")
	tile.count:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -2, 1)
	function tile.Set(texture, count)
		tile.icon:SetShown(texture ~= nil)
		if texture then tile.icon:SetTexture(texture) end
		tile.count:SetText(count and count > 1 and count or "")
	end
	tile:SetScript("OnEnter", function()
		GameTooltip:SetOwner(tile, "ANCHOR_RIGHT")
		K.Safe(tip, tile)
		GameTooltip:Show()
	end)
	tile:SetScript("OnLeave", function() GameTooltip:Hide() end)
	tile:SetScript("OnClick", function(_, button) onClick(tile, button) end)
	return tile
end

-- A window onto something higher; the wheel moves it.
function UI.Scroller(parent)
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	scroll:EnableMouseWheel(true)
	-- How far it goes. Where something the game keeps secret is written on it (figures in a raid), so is its range: then by the
	-- heights, which we gave it ourselves. A window that knows them says so: .seen, .all.
	local function Range()
		if scroll.all then return scroll.all - scroll.seen end
		local range, child = scroll:GetVerticalScrollRange(), scroll:GetScrollChild()
		if not issecretvalue(range) then return range end
		local all, seen = child and child:GetHeight(), scroll:GetHeight()
		return all and not issecretvalue(all) and not issecretvalue(seen) and all - seen or 0
	end
	function scroll.To(value)
		scroll:SetVerticalScroll(math.max(0, math.min(value, Range())))
	end
	scroll:SetScript("OnMouseWheel", function(_, delta) scroll.To(scroll:GetVerticalScroll() - delta * 36) end)
	return scroll
end

-- One of the game's windows stays open but unseen, or is seen again. The game works out its place by its size, so once it is
-- big again it needs a new one (or it would stand far off the screen).
function UI.Unseen(frame, unseen)
	local small = frame:GetScale() < 0.5
	frame:SetScale(unseen and 0.01 or 1)
	frame:SetAlpha(unseen and 0 or 1)
	if small and not unseen then K:AfterCombat(function() if frame:IsShown() then UpdateUIPanelPositions(frame) end end) end
end

-- What the grey things in the bags bring, in copper.
function K:JunkWorth()
	local worth = 0
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.quality == 0 and not info.hasNoValue then
				worth = worth + (select(11, C_Item.GetItemInfo(info.itemID)) or 0) * info.stackCount
			end
		end
	end
	return worth
end
