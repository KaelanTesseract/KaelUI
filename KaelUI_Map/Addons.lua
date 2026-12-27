-- The buttons other addons hang around the map, in one place: a symbol above the clock lays all of them over the map.
-- They keep their own clicks and tooltips. Pins on the map are no buttons with a name like that, so they stay.
local _, M = ...
local K = KaelUI
local L = K.L
local Style, UI = K.Style, K.UI

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local PAD, TOP, ICON = 10, 34, 20 -- (TOP: below the symbols in the map's upper corners)
local AWAY = 2 -- (seconds without the mouse until the window closes)
local RINGS = { [136430] = true, [136467] = true } -- (the golden ring and the ground under the icon)

local OURS = "KaelUIMinimapButton"

local taken, list = {}, {} -- button -> its place; in order
local symbol, window
local placing = false
M.taken = list

local function IsAddonButton(frame)
	local name = not frame:IsForbidden() and frame:IsObjectType("Button") and frame:GetName()
	if not name or taken[frame] then return false end
	if name:find("^LibDBIcon10_") then return true end
	name = name:lower()
	return not name:find("^minimap") and not name:find("^gametime") and name:find("minimap.*button") ~= nil
end

local function Arrange()
	placing = true
	local shown = 0
	for _, button in ipairs(list) do if button:IsShown() then shown = shown + 1 end end
	local columns = shown > 24 and 7 or 6 -- (four rows fit above the place's name; closer together when there are many)
	local cell = (M.WIDTH - 2 * PAD) / columns
	local n = 0
	for _, button in ipairs(list) do
		if button:IsShown() then -- (not the ones switched off in their addon)
			button:ClearAllPoints()
			button:SetPoint("CENTER", window, "TOPLEFT", PAD + (n % columns + 0.5) * cell, -TOP - (math.floor(n / columns) + 0.5) * cell)
			button:SetAlpha(1)
			n = n + 1
		end
	end
	placing = false
	M.others = n > 0
	symbol:SetShown(M.others or M.folded ~= nil and M.folded.count > 0)
	if n == 0 then window:Hide() end
end

local function Take(button)
	taken[button] = true
	list[#list + 1] = button
	if button.SetFixedFrameStrata then
		button:SetFixedFrameStrata(false)
		button:SetFixedFrameLevel(false)
	end
	button:SetParent(window)
	button:SetFrameStrata(window:GetFrameStrata())
	button:SetFrameLevel(window:GetFrameLevel() + 3)
	button:SetScript("OnDragStart", nil) -- (no pulling it around the map)
	button:SetScript("OnDragStop", nil)
	for _, region in ipairs({ button:GetRegions() }) do
		if region:IsObjectType("Texture") and RINGS[region:GetTextureFileID() or 0] then region:SetAlpha(0) end
	end
	if type(button.icon) == "table" and button.icon.SetSize then
		button.icon:ClearAllPoints()
		button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
		button.icon:SetSize(ICON, ICON)
	end
	-- Its addon puts it back at the map's edge now and then.
	hooksecurefunc(button, "SetPoint", function() if not placing then Arrange() end end)
	button:HookScript("OnShow", function() if not placing and window:IsShown() then Arrange() end end)
end

local function Collect()
	for _, parent in ipairs({ Minimap, MinimapBackdrop, MinimapCluster }) do
		for _, child in ipairs({ parent:GetChildren() }) do
			if IsAddonButton(child) then Take(child) end
		end
	end
	table.sort(list, function(a, b) -- (ours first)
		local x, y = a:GetName(), b:GetName()
		if x == OURS or y == OURS then return x == OURS and y ~= OURS end
		return x < y
	end)
	Arrange()
end

function M.CollectButtons() K:AfterCombat(Collect) end

-- The symbols beside it: all mounts, pets and toys to pick from (KaelUI_Windows/MountPick.lua), the library books and the
-- change of the layer (KaelUI_QoL/BookPick.lua, Layer.lua), fishing (KaelUI_Fishing).
-- They are folded away behind the first symbol until the mouse comes to it, or the lower edge gets full (setting "fold").
local STAY, FADE = 0.8, 0.12 -- (seconds without the mouse until they fold; and until they are there or gone)
local folded
local function Unfolded(share)
	folded.share = share
	folded:SetAlpha(share)
	MinimapCluster.MinimapContainer.PlayerCoords:SetAlpha(1 - share) -- (they reach over the coordinates)
end
local function Fold(open)
	folded.open, folded.away = open, 0
	for _, button in ipairs(folded.buttons) do button:EnableMouse(open) end
	folded:SetScript("OnUpdate", function(_, elapsed)
		if folded.open and K:GetDB("Map").fold then
			folded.away = (folded:IsMouseOver() or symbol:IsMouseOver()) and 0 or folded.away + elapsed
			if folded.away > STAY then return Fold(false) end
		end
		local share = folded.open and math.min(1, folded.share + elapsed / FADE) or math.max(0, folded.share - elapsed / FADE)
		if share ~= folded.share then Unfolded(share) end
		if share == 0 and not folded.open then folded:SetScript("OnUpdate", nil) end
	end)
end

local picks = {} -- { button, its setting, what opens it }, from the right
function K:RedrawMountButton()
	local db, beside, count = K:GetDB("Map"), symbol, 0
	for _, pick in ipairs(picks) do if K[pick[3]] and db[pick[2]] ~= false then count = count + 1 end end
	local gap = db.fold and -4 or count > 4 and 2 or -2 -- (always there: closer together, or they reach the coordinates)
	folded.count = count
	for _, pick in ipairs(picks) do
		local button = pick[1]
		local shown = K[pick[3]] ~= nil and db[pick[2]] ~= false
		button:SetShown(shown)
		button:ClearAllPoints()
		button:SetPoint("RIGHT", beside, "LEFT", gap, 0)
		if shown then beside = button end
	end
	folded:SetPoint("TOPLEFT", beside, "TOPLEFT", -4, 4)
	symbol:SetShown(M.others or count > 0)
	if db.fold then
		Fold(false)
		Unfolded(0)
	else
		Fold(true)
		folded:SetScript("OnUpdate", nil)
		folded:SetAlpha(1)
		folded.share = 1
		MinimapCluster.MinimapContainer.PlayerCoords:SetAlpha(1)
	end
end

local function Toggle()
	if window:IsShown() then return window:Hide() end
	M.CollectButtons()
	window.away = 0
	window:Show()
end

function M.PaintButtons()
	UI.Paint(window.back, "menu", 0.9)
	for _, button in ipairs({ symbol, M.ride, M.pet, M.toy, M.book, M.layer, M.fish }) do
		for layer, texture in pairs(button.art) do UI.Paint(texture, layer == "ARTWORK" and "ink" or "highlight", layer == "ARTWORK" and 0.85 or 1) end
	end
	K:RedrawMountButton()
end

local function Symbol(shape, tip, onClick, parent)
	local button = CreateFrame("Button", nil, parent or M.top)
	button:SetSize(22, 20)
	button.art = {}
	for _, layer in ipairs({ "ARTWORK", "HIGHLIGHT" }) do
		local texture = button:CreateTexture(nil, layer)
		texture:SetTexture(MEDIA .. shape)
		texture:SetSize(16, 16)
		texture:SetPoint("CENTER", button, "CENTER", 0, 0)
		button.art[layer] = texture
	end
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:SetText(tip)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return button
end

function M.CreateButtons()
	window = CreateFrame("Frame", nil, M.holder)
	window:Hide()
	window:SetAllPoints(M.holder)
	window:SetFrameLevel(M.top:GetFrameLevel() - 1) -- (over the map, but under its symbols and texts)
	window:EnableMouse(true)
	window.back = window:CreateTexture(nil, "BACKGROUND")
	window.back:SetTexture(MEDIA .. "map_mask")
	window.back:SetAllPoints(window)
	window:SetScript("OnUpdate", function(self, elapsed)
		self.away = (self:IsMouseOver() or symbol:IsMouseOver()) and 0 or self.away + elapsed
		if self.away > AWAY then self:Hide() end
	end)
	symbol = Symbol("map_addons", L["Addon buttons"], Toggle)
	symbol:SetPoint("BOTTOMRIGHT", M.holder, "BOTTOMRIGHT", -6, 27)
	symbol:HookScript("OnEnter", function() if K:GetDB("Map").fold and folded.count > 0 then Fold(true) end end)
	folded = CreateFrame("Frame", nil, M.top)
	folded:SetPoint("BOTTOMRIGHT", symbol, "BOTTOMLEFT", 0, -4)
	folded.buttons, folded.count, folded.share = {}, 0, 0
	M.folded = folded
	local function Pick(shape, tip, setting, method)
		local button = Symbol(shape, tip, function(self, which)
			GameTooltip:Hide()
			K[method](K, self, which)
		end, folded)
		folded.buttons[#folded.buttons + 1] = button
		button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		picks[#picks + 1] = { button, setting, method }
		return button
	end
	M.ride = Pick("map_mount", L["Pick a mount"], "mounts", "PickMount")
	M.pet = Pick("map_pet", L["Pick a pet"], "pets", "PickPet")
	M.toy = Pick("map_toy", L["Pick a toy"], "toys", "PickToy")
	M.book = Pick("map_book", L["All library books"], "books", "PickBook")
	M.layer = Pick("map_layer", L["Change the layer"], "layer", "PickLayer")
	M.fish = Pick("map_fish", L["Fishing guide; right click: start or stop fishing"], "fish", "PickFish")
	M.symbol, M.window = symbol, window
	M.PaintButtons()
	M.CollectButtons()
end
