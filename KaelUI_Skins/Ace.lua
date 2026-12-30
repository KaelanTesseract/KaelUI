-- Windows built from AceGUI's blocks, in our looks. The blocks are shared: whoever needs one takes it from a common heap and lays it back.
-- So a block is dressed while the window has it, and gets its own look back when it is laid down.
local _, M = ...
local K = KaelUI
local Style = K.Style

local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }

local worn = setmetatable({}, { __mode = "k" }) -- block -> what to undo, while it is dressed
local pieces = setmetatable({}, { __mode = "k" }) -- frame -> { [piece] = { our pictures, their refresh } }

-- ---- the small steps, each with its way back ---------------------------------------------------------------------------------------------------
local function Hide(undo, texture)
	if not texture or M.own[texture] or undo[texture] then return end
	local alpha = texture:GetAlpha()
	undo[texture] = function() texture:SetAlpha(alpha) end
	texture:SetAlpha(0)
end
local function HideAll(undo, frame)
	if not frame then return end
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then Hide(undo, region) end
	end
end
local function Bare(undo, frame) -- (a backdrop's nine pieces)
	for _, key in ipairs(NINE) do if frame and frame[key] then Hide(undo, frame[key]) end end
end

-- make(frame) adds pictures of ours; they are made once and then only shown and hidden.
local function Put(undo, frame, name, make)
	if not frame then return end
	pieces[frame] = pieces[frame] or {}
	local own = pieces[frame][name]
	if not own then
		local before = {}
		for _, region in ipairs({ frame:GetRegions() }) do before[region] = true end
		own = { refresh = make(frame) }
		for _, region in ipairs({ frame:GetRegions() }) do if not before[region] and M.own[region] then own[#own + 1] = region end end
		pieces[frame][name] = own
	end
	if not undo[own] then
		for _, texture in ipairs(own) do texture:Show() end
		undo[own] = function() for _, texture in ipairs(own) do texture:Hide() end end
	end
	if type(own.refresh) == "function" then own.refresh() end
end

-- least: a word smaller than that grows to it.
local function Words(undo, text, color, least)
	if not text then return end
	local r, g, b, a = text:GetTextColor()
	if issecretvalue(r) or type(r) ~= "number" then return end
	if not undo[text] then
		local font, across, down = text:GetFontObject(), text:GetJustifyH(), text:GetJustifyV()
		undo[text] = function()
			if font then Style.FontBack(text, font) end
			text:SetTextColor(r, g, b, a)
			text:SetJustifyH(across) -- (a font brings its own)
			text:SetJustifyV(down)
		end
	end
	local file, size, flags = text:GetFont()
	local want = type(size) == "number" and size > 0 and math.max(size, least or 0)
	if want and (file ~= Style.File("text") or want > size + 0.1) then
		Style.Face(text, want, flags)
		text:SetTextColor(r, g, b, a)
	end
	if color or r > 0.9 and g > 0.7 and g < 0.9 and b < 0.2 then text:SetTextColor(Style.Color(color or "ink")) end -- (golden words)
end

local STATES = { "Normal", "Highlight", "Disabled" }
local function Press(undo, button, piece)
	if not button then return end
	HideAll(undo, button)
	if not undo[button] then
		local fonts = {}
		for _, state in ipairs(STATES) do fonts[state] = button["Get" .. state .. "FontObject"](button) end
		undo[button] = function()
			M.FreeWords(button)
			for state, font in pairs(fonts) do button["Set" .. state .. "FontObject"](button, font) end
		end
		if pieces[button] and pieces[button][piece] then M.ButtonWords(button, piece == "tab" and "muted" or "ink", piece == "tab" and "ink" or "muted") end
	end
	Put(undo, button, piece, M.Piece[piece])
end

-- ---- the blocks ---------------------------------------------------------------------------------------------------------------------------------
local BLOCK = {}

function BLOCK.Frame(undo, own)
	Bare(undo, own.frame)
	HideAll(undo, own.frame)
	Put(undo, own.frame, "window", M.Piece.window)
	Words(undo, own.titletext, "ink")
	if own.statustext then
		local bar = own.statustext:GetParent()
		Bare(undo, bar)
		Put(undo, bar, "inset", M.Piece.inset)
		Words(undo, own.statustext)
	end
	HideAll(undo, own.sizer_se)
	for _, child in ipairs({ own.frame:GetChildren() }) do -- ("Close" is the only button with a word of its own)
		if child:IsObjectType("Button") and child:GetFontString() then Press(undo, child, "button") end
	end
end

local function Box(undo, own, border)
	Words(undo, own.titletext, "ink")
	Bare(undo, border)
	Put(undo, border, "inset", M.Piece.inset)
end
function BLOCK.InlineGroup(undo, own) Box(undo, own, own.content:GetParent()) end
function BLOCK.TabGroup(undo, own)
	Box(undo, own, own.border)
	for _, tab in ipairs(own.tabs) do if tab:IsShown() then Press(undo, tab, "tab") end end
end

local function Slider(undo, bar)
	if not bar then return end
	Bare(undo, bar)
	HideAll(undo, bar)
	for _, child in ipairs({ bar:GetChildren() }) do HideAll(undo, child) end -- (the arrows at its ends)
	Put(undo, bar, "thumb", function()
		local thumb = bar:GetThumbTexture()
		if not thumb then return end
		local ours = M.Add(bar, "ARTWORK", 1, "tip_flat", "ink", 0.35)
		ours:SetPoint("TOP", thumb, "TOP", 0, 0)
		ours:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
		ours:SetWidth(5)
	end)
end
function BLOCK.ScrollFrame(undo, own) Slider(undo, own.scrollbar) end

function BLOCK.Button(undo, own) Press(undo, own.frame, "button") end

function BLOCK.CheckBox(undo, own)
	Hide(undo, own.checkbg)
	Hide(undo, own.highlight)
	Put(undo, own.frame, "tick", function(frame)
		for i, layer in ipairs({ "BACKGROUND", "HIGHLIGHT" }) do
			local box = M.Add(frame, layer, i == 1 and -6 or 0, "tip_flat", "ink", i == 1 and 0.16 or 0.12)
			box:SetSize(15, 15)
			box:SetPoint("CENTER", own.checkbg, "CENTER", 0, 0)
		end
	end)
	if not undo[own.check] then
		local r, g, b, a = own.check:GetVertexColor()
		local grey = own.check:IsDesaturated()
		undo[own.check] = function()
			own.check:SetDesaturated(grey)
			own.check:SetVertexColor(r, g, b, a)
		end
		own.check:SetDesaturated(true)
		local r2, g2, b2 = Style.Color("highlight")
		own.check:SetVertexColor(r2, g2, b2, a)
	end
	Words(undo, own.text)
	Words(undo, own.desc, "soft") -- (only some have an explanation)
end

local CHOICE, ABOVE = 14, 13 -- (the chosen word in a field to choose from; what stands above it)
function BLOCK.Dropdown(undo, own)
	Words(undo, own.label, "soft", ABOVE)
	Words(undo, own.text, nil, CHOICE)
	HideAll(undo, own.dropdown)
	Put(undo, own.dropdown, "field", function(frame)
		local back = M.Add(frame, "BACKGROUND", -6, "button", "ink", 0.08)
		back:SetPoint("TOPLEFT", frame, "TOPLEFT", 17, -1)
		back:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -17, 1)
	end)
	if own.button and not undo[own.button] then
		local arrows = {}
		for _, region in ipairs({ own.button:GetRegions() }) do
			if region:GetObjectType() == "Texture" then
				arrows[region] = region:IsDesaturated()
				region:SetDesaturated(true)
			end
		end
		undo[own.button] = function() for arrow, grey in pairs(arrows) do arrow:SetDesaturated(grey) end end
	end
	if own.pullout then M.DressBlock(own.pullout) end
end
BLOCK["Dropdown-Pullout"] = function(undo, own)
	Bare(undo, own.frame)
	Put(undo, own.frame, "window", M.Piece.window)
	Slider(undo, own.slider)
	for _, item in ipairs(own.items or {}) do M.DressBlock(item) end
end
for _, kind in ipairs({ "Toggle", "Execute" }) do
	BLOCK["Dropdown-Item-" .. kind] = function(undo, own) Words(undo, own.text, nil, CHOICE) end
end

function BLOCK.EditBox(undo, own)
	Words(undo, own.label, "soft")
	Words(undo, own.editbox)
	HideAll(undo, own.editbox)
	Put(undo, own.editbox, "field", M.Piece.field)
	Press(undo, own.button, "button")
end

function BLOCK.Heading(undo, own)
	Words(undo, own.label, "ink")
	Hide(undo, own.left)
	Hide(undo, own.right)
	Put(undo, own.frame, "lines", function(frame)
		local lines = {}
		for _, side in ipairs({ own.left, own.right }) do
			local line = M.Add(frame, "BACKGROUND", 0, "tip_flat", "ink", 0.14)
			line:SetPoint("LEFT", side, "LEFT", 0, 0)
			line:SetPoint("RIGHT", side, "RIGHT", 0, 0)
			line:SetHeight(1)
			lines[line] = side
		end
		return function() for line, side in pairs(lines) do line:SetShown(side:IsShown()) end end
	end)
end

function BLOCK.Label(undo, own) Words(undo, own.label) end
BLOCK.InteractiveLabel = BLOCK.Label

-- Its tables: grey lines instead of golden ones. They are its own, not from the heap, so there is no way back.
local function Lines(frame, back, line)
	local r, g, b = Style.Color("ink")
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then
			local layer = region:GetDrawLayer()
			if layer == "HIGHLIGHT" then region:SetDesaturated(true)
			elseif layer == "BACKGROUND" then region:SetColorTexture(r, g, b, back)
			elseif frame.cells and not back then region:SetVertexColor(r, g, b, line) -- (dots below a row)
			else region:SetColorTexture(r, g, b, line) end
		end
	end
end
local function Table(frame)
	if type(frame.header) ~= "table" or type(frame.header.cells) ~= "table" or type(frame.rows) ~= "table" then return end
	Lines(frame.header, 0.06, 0.14)
	for _, cell in ipairs(frame.header.cells) do Lines(cell, 0, 0.14) end
	for _, row in ipairs(frame.rows) do Lines(row, nil, 0.18) end
end

-- Frames the addon hangs into a block without AceGUI: only their words.
local function Loose(undo, frame)
	for _, region in ipairs({ frame:GetRegions() }) do if region:GetObjectType() == "FontString" then Words(undo, region) end end
	for _, child in ipairs({ frame:GetChildren() }) do if not child:IsForbidden() and child:IsShown() then Loose(undo, child) end end
end
function BLOCK.SimpleGroup(undo, own)
	for _, child in ipairs({ own.frame:GetChildren() }) do
		if child ~= own.content and not child.obj and not child:IsForbidden() and child:IsShown() then
			Loose(undo, child)
			Table(child)
		end
	end
end

-- ---- on and off ---------------------------------------------------------------------------------------------------------------------------------
local function Undress(own)
	local undo = worn[own]
	if not undo then return end
	worn[own] = nil
	for _, Back in pairs(undo) do K.Safe(Back) end
end

local watched = false
local function Watch()
	if watched or not LibStub then return watched end
	local lib = LibStub("AceGUI-3.0", true)
	if not lib or type(lib.Release) ~= "function" then return false end
	watched = true
	hooksecurefunc(lib, "Release", function(_, own) if own then Undress(own) end end)
	return true
end

-- A block with all that is in it. Nothing is dressed if we couldn't tell when it is laid back.
function M.DressBlock(own)
	if type(own) ~= "table" or not own.frame or not Watch() then return end
	local undo = worn[own]
	if not undo then
		undo = {}
		worn[own] = undo
	end
	if BLOCK[own.type] then K.Safe(BLOCK[own.type], undo, own) end
	if own.children then for _, child in ipairs(own.children) do M.DressBlock(child) end end
end
