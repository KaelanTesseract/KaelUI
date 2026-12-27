-- Writes what Arrange put in order into the game's tooltip, with lines of the game's own: so it knows how big it is, and what
-- others add comes below. Picture and tiles are laid over lines kept free for them.
local _, M = ...
local UI, Style = KaelUI.UI, KaelUI.Style

local ICON, BESIDE = 32, 42
local TILE, WIDE = 36, 58
local EDGE = 10
local extras = {} -- tooltip -> { icon, rows = { frames with tiles }, hairs, before = { line of the game -> its font object } }

local function Extras(tooltip)
	local own = extras[tooltip]
	if own then return own end
	own = { rows = {}, hairs = {}, before = {} }
	own.icon = tooltip:CreateTexture(nil, "ARTWORK")
	own.icon:SetSize(ICON, ICON)
	own.icon:SetPoint("TOPLEFT", tooltip, "TOPLEFT", 10, -10)
	own.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	own.icon:Hide()
	extras[tooltip] = own
	tooltip:HookScript("OnSizeChanged", function() if own.used then M.Fit(tooltip) end end)
	return own
end

local function Hair(own, tooltip, n)
	local hair = own.hairs[n]
	if not hair then
		hair = tooltip:CreateTexture(nil, "ARTWORK")
		hair:SetColorTexture(1, 1, 1, 1)
		hair:SetHeight(1)
		own.hairs[n] = hair
	end
	UI.Paint(hair, "ink", 0.1)
	return hair
end

local function Row(own, tooltip, n)
	local row = own.rows[n]
	if row then return row end
	row = CreateFrame("Frame", nil, tooltip)
	row:SetHeight(TILE)
	row.tiles = {}
	for i = 1, 3 do
		local tile = CreateFrame("Frame", nil, row)
		tile:SetHeight(TILE)
		local back = UI.Shape(tile, "BACKGROUND", "button")
		back:SetAllPoints(tile)
		tile.back = back
		tile.number = tile:CreateFontString(nil, "ARTWORK")
		tile.number:SetPoint("TOP", tile, "TOP", 0, -3)
		tile.word = tile:CreateFontString(nil, "ARTWORK")
		tile.word:SetPoint("BOTTOM", tile, "BOTTOM", 0, 3)
		row.tiles[i] = tile
	end
	function row.Fit(width)
		row:SetWidth(width)
		local wide = (width - (row.n - 1) * 5) / row.n
		for i = 1, row.n do
			row.tiles[i]:SetWidth(math.max(1, wide))
			row.tiles[i]:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * (wide + 5), 0)
		end
	end
	own.rows[n] = row
	return row
end

local function Color(color)
	if type(color) == "string" then
		local r, g, b = Style.Color(color)
		return r, g, b
	end
	if not color then return Style.Color("ink") end
	-- the game's white and loud green are too loud for fine letters
	if color.r > 0.95 and color.g > 0.95 and color.b > 0.95 then return Style.Color("soft") end
	if color.r < 0.2 and color.g > 0.95 and color.b < 0.2 then return Style.Color("rep") end
	return color.r, color.g, color.b
end

-- Tiles and hairs as wide as the tooltip has become.
function M.Fit(tooltip)
	local own = extras[tooltip]
	local width = tooltip:GetWidth()
	if issecretvalue(width) or width <= EDGE * 2 then return end
	for _, row in ipairs(own.rows) do if row:IsShown() then row.Fit(width - EDGE * 2) end end
	for _, hair in ipairs(own.hairs) do if hair:IsShown() then hair:SetWidth(width - EDGE * 2) end end
end

local function Line(tooltip, n, side) return _G[tooltip:GetName() .. (side or "TextLeft") .. n] end

-- The size of the line just written: said for every line, as the game's lines are used again and again and keep what they were
-- given. (The same font object once more does not undo it, so the game's own size is put back by hand.)
local Back = Style.FontBack

local function Size(tooltip, own, key)
	for _, side in ipairs({ "TextLeft", "TextRight" }) do
		local line = Line(tooltip, tooltip:NumLines(), side)
		if line then
			own.before[line] = own.before[line] or line:GetFontObject()
			M.Font(line, key)
		end
	end
end

local function Free(tooltip, height) -- lines kept free; the first of them comes back
	local first = tooltip:NumLines() + 1
	tooltip:AddLine(" ")
	local line = Line(tooltip, first)
	local each = math.max(8, line:GetLineHeight()) + 2
	for _ = 2, math.ceil(height / each) do tooltip:AddLine(" ") end
	return line
end

function M.Write(tooltip, list)
	local own = Extras(tooltip)
	local rows, hairs, widest = 0, 0, 0
	local offset = list.icon and BESIDE or 0
	for _, it in ipairs(list) do
		local r, g, b = Color(it.color)
		if it.kind == "name" or it.kind == "under" then
			if it.from then r, g, b = Color(it.from.leftColor) end -- (the game chose the colour just now)
			if it.kind == "name" then r, g, b = r + (1 - r) * 0.25, g + (1 - g) * 0.25, b + (1 - b) * 0.25 end -- (deep colours are hard to read in fine letters)
			tooltip:AddLine(it.text, r, g, b, false, offset)
			if it.kind == "under" then Size(tooltip, own, "tipSmall") end
		elseif it.kind == "gap" then
			tooltip:AddLine(" ")
			Size(tooltip, own, "tipGap")
			local line = Line(tooltip, tooltip:NumLines())
			hairs = hairs + 1
			local hair = Hair(own, tooltip, hairs)
			hair:ClearAllPoints()
			hair:SetPoint("LEFT", line, "LEFT", 0, 0)
			hair:Show()
		elseif it.kind == "tiles" then
			local line = Free(tooltip, TILE + 9)
			rows = rows + 1
			local row = Row(own, tooltip, rows)
			row.n = #it
			widest = math.max(widest, #it * (WIDE + 5) + 15)
			for i, tile in ipairs(row.tiles) do
				tile:SetShown(it[i] ~= nil)
				if it[i] then
					M.Font(tile.number, "tile")
					M.Font(tile.word, "tileWord")
					tile.number:SetText(it[i][1])
					tile.word:SetText(it[i][2])
					tile.number:SetTextColor(Style.Color("ink"))
					tile.word:SetTextColor(Style.Color("muted"))
					UI.Paint(tile.back, "ink", 0.06)
				end
			end
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", line, "TOPLEFT", 0, -6)
			row:Show()
		elseif it.right then
			local rr, rg, rb = Color(it.rightColor)
			tooltip:AddDoubleLine(it.text, it.right, r, g, b, rr, rg, rb)
			Size(tooltip, own, it.small and "tipSmall" or "tip")
		elseif it.text then
			tooltip:AddLine(it.text, r, g, b, it.wrap)
			Size(tooltip, own, it.small and "tipSmall" or "tip")
		end
	end
	if list.icon then
		own.icon:SetTexture(list.icon)
		own.icon:Show()
	end
	own.used = true
	M.Fit(tooltip)
	if widest > 0 then tooltip:SetMinimumWidth(widest) own.wide = true end
end

function M.Clear(tooltip)
	local own = extras[tooltip]
	if not own or not own.used then return end
	own.used = nil
	for line, font in pairs(own.before) do Back(line, font) end
	own.icon:Hide()
	for _, row in ipairs(own.rows) do row:Hide() end
	for _, hair in ipairs(own.hairs) do hair:Hide() end
	if own.wide then tooltip:SetMinimumWidth(0) own.wide = nil end
end

-- Another size or weight was chosen: lines once touched don't follow the game's font by themselves.
function M.Redraw()
	for _, own in pairs(extras) do
		for line, font in pairs(own.before) do Back(line, font) end
	end
end
M.extras = extras
