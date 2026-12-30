-- Goes through a window of the game's and dresses what it finds. Only what is seen is looked at; the rest has its turn when
-- it shows (a click, a list that fills, the window opening).
local _, M = ...
local K = KaelUI
local Style = K.Style

local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }
local GREY, CHOSEN = 0.34, 0.5
local STRANGE = { -- (kinds of frames that draw themselves)
	PlayerModel = true, DressUpModel = true, TabardModel = true, CinematicModel = true, Model = true, ModelScene = true, Minimap = true, Cooldown = true,
	ScrollingMessageFrame = true, MessageFrame = true, MovieFrame = true, Browser = true, FogOfWarFrame = true, UnitPositionFrame = true, ColorSelect = true,
}
local seen = setmetatable({}, { __mode = "k" }) -- frame -> { piece = its refresh or true }
local hooked, waits = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

local function Dress(frame, piece)
	local pieces = seen[frame]
	if pieces[piece] == nil then pieces[piece] = M.Piece[piece](frame) or true end
	if type(pieces[piece]) == "function" then pieces[piece]() end
end

local function Texture(frame, texture, bar)
	if M.own[texture] or texture == bar then return end
	local name, layer = M.NameOf(texture), texture:GetDrawLayer()
	if not name then
		-- (Rock and marble do not always tell their name. Only such grounds are laid like tiles in both directions.)
		if M.Low(layer) and texture:GetHorizTile() and texture:GetVertTile() then texture:SetAlpha(0) end
		return
	end
	local what = M.Rule(name, layer)
	if not what then
		if layer == "HIGHLIGHT" then texture:SetDesaturated(true) end
		return
	end
	if what == "grey" or what == "chosen" then
		local tone = what == "grey" and GREY or CHOSEN
		local _, _, _, alpha = texture:GetVertexColor()
		texture:SetDesaturated(true)
		texture:SetVertexColor(tone, tone, tone, alpha)
	elseif what == "mark" then
		local r, g, b = Style.Color("highlight")
		local _, _, _, alpha = texture:GetVertexColor()
		texture:SetDesaturated(true)
		texture:SetVertexColor(r, g, b, alpha)
	else
		texture:SetAlpha(0)
		if M.Piece[what] and layer ~= "HIGHLIGHT" then Dress(frame, what) end -- (a light alone makes no button)
	end
end

-- The game gives a text another font whenever it likes: ours comes back at once, not at the next click.
local minded, busy = setmetatable({}, { __mode = "k" }), false
local Words
local function Mind(text)
	if minded[text] then return end
	minded[text] = true
	local function Again()
		if busy then return end
		busy = true
		K.Safe(Words, text)
		busy = false
	end
	hooksecurefunc(text, "SetFontObject", Again)
	hooksecurefunc(text, "SetFont", Again)
end

function Words(text)
	local file, size, flags = text:GetFont()
	local ours = Style.File("text")
	if type(size) == "number" and size > 0 and file ~= ours then
		local was = busy
		busy = true
		K.Safe(Style.Face, text, size, flags)
		busy = was
	end
	Mind(text)
	local r, g, b = text:GetTextColor()
	if issecretvalue(r) or type(r) ~= "number" then return end
	if M.Lighter(r, g, b) then text:SetTextColor(Style.Color("ink")) end
end

-- The nine pieces of a frame's edge. Whose edge it is decides what comes in its place: a window's ground or a soft patch.
local function Edge(frame, parent, root)
	if not (frame.TopLeftCorner and (frame.TopEdge or frame.TopBorder)) then return end
	for _, key in ipairs(NINE) do
		local piece = frame[key]
		if piece and piece.SetAlpha then piece:SetAlpha(0) end
	end
	if frame == root or parent == root then return end
	local whose = frame
	if parent and (parent.NineSlice == frame or parent.Border == frame) then whose = parent end
	if not seen[whose] then seen[whose] = {} end
	local own = whose.TitleContainer or whose.CloseButton or whose:GetFrameStrata() == "DIALOG"
	Dress(whose, own and "window" or "inset")
end

local Walk
local function Children(frame, root, ...)
	for i = 1, select("#", ...) do Walk((select(i, ...)), frame, root) end
end
local function Regions(frame, bar, ...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if not region:IsForbidden() and region:GetObjectType() == "Texture" then Texture(frame, region, bar) end
	end
	-- (A button that changes its font under the mouse has one for each state.)
	local label = frame:IsObjectType("Button") and (seen[frame].button or seen[frame].tab or frame:GetNormalFontObject() or frame:GetHighlightFontObject()) and frame:GetFontString()
	if label and not (seen[frame].button or seen[frame].tab) then K.Safe(M.TwinWords, frame) end
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region ~= label and not region:IsForbidden() and region:GetObjectType() == "FontString" then Words(region) end
	end
end

function Walk(frame, parent, root)
	if frame:IsForbidden() then return end
	local kind = frame:GetObjectType()
	if STRANGE[kind] or M.skip[frame] then return end
	if not frame:IsShown() then
		if not waits[frame] then -- (it may show without a click)
			waits[frame] = true
			frame:HookScript("OnShow", function() M.Soon(frame, root) end)
		end
		return
	end
	if parent and parent.PortraitContainer == frame then return frame:SetAlpha(0) end
	if not seen[frame] then seen[frame] = {} end
	Edge(frame, parent, root)
	Regions(frame, kind == "StatusBar" and frame:GetStatusBarTexture() or nil, frame:GetRegions())
	if kind == "SimpleHTML" then
		for _, part in ipairs({ "P", "H1", "H2", "H3" }) do frame:SetTextColor(part, Style.Color("ink")) end
	end
	-- (A list fills itself anew while it is scrolled.)
	if not hooked[frame] and frame.ScrollTarget and type(frame.Update) == "function" then
		hooked[frame] = true
		hooksecurefunc(frame, "Update", function() M.Soon(frame, root) end)
	end
	Children(frame, root, frame:GetChildren())
end

-- The buttons below a question of the game (you have died, delete this, ...) are known by their place: their pictures don't always
-- tell their name.
local STATES = { "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }
local function Press(button)
	if button:IsForbidden() then return end
	if not seen[button] then seen[button] = {} end
	for _, get in ipairs(STATES) do
		local texture = button[get](button)
		if texture and not M.own[texture] then texture:SetAlpha(0) end
	end
	Dress(button, "button")
end
local function Answers(root)
	local row = root.ButtonContainer
	if type(row) == "table" then
		for i = 1, 4 do if row["Button" .. i] then K.Safe(Press, row["Button" .. i]) end end
	end
	if row and root.ExtraButton then K.Safe(Press, root.ExtraButton) end
end

function M.Dress(root)
	if root:IsForbidden() or not root:IsShown() then return end
	if not seen[root] then seen[root] = {} end
	if not M.bare[root] then Dress(root, "window") end
	Answers(root)
	Walk(root, nil, root)
end

-- Once in the next frame, however often it is asked for.
local waiting = {}
local function Run()
	local now = waiting
	waiting = {}
	for frame, root in pairs(now) do
		if frame == root then K.Safe(M.Dress, root)
		elseif frame:IsVisible() then K.Safe(Walk, frame, frame:GetParent(), root) end
	end
end
function M.Soon(frame, root)
	if next(waiting) == nil then C_Timer.After(0, Run) end
	waiting[frame] = root or frame
end
