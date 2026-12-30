-- Strict widget mocks. Each widget type has an explicit method table; anything else is nil, as in the game,
-- so calling an unimplemented method fails the test instead of silently doing nothing. Events go to every
-- frame registered for them and OnUpdate runs on visible frames, like the game, so tests never need to find
-- the addon's frames.
--
-- Fields tests can read: kind, name, parent, template, shown, scripts, attrs, events, text, texture, atlas,
-- point (last SetPoint args), strata, level, enabled, checked, desaturated, textColor, locked, protected,
-- inputKey, center (set by tests for GetCenter).
local W = { frames = {}, focused = nil, inSecure = false, violations = {} }
local world -- set by W.install

local function classOf(kind)
	if kind == "Button" or kind == "CheckButton" or kind == "EditBox" or kind == "Frame" or kind == "Minimap" then return "Frame" end
	return kind
end

local Region = {}
function Region:SetPoint(...) self.point = { ... }; self.points = self.points or {}; self.points[#self.points + 1] = self.point end
function Region:ClearAllPoints() self.point = nil; self.points = {} end
function Region:GetPoint() if self.point then return unpack(self.point) end end
function Region:SetAllPoints(target) self.point = { "ALL", target } end
function Region:SetSize(w, h) self.width, self.height = w, h end
function Region:SetWidth(w) self.width = w end
function Region:SetHeight(h) self.height = h end
function Region:GetWidth() return self.width or 0 end
function Region:GetHeight() return self.height or 0 end
function Region:GetAlpha() return self.alpha or 1 end
function Region:SetAlpha(a) self.alpha = a end
function Region:SetParent(parent) self.parent = parent end
function Region:IsShown() return self.shown end
function Region:IsVisible()
	if not self.shown then return false end
	if self.parent and self.parent.IsVisible then return self.parent:IsVisible() end
	return true
end
-- In combat, addon code can't show, hide or re-layer a protected frame, nor one holding protected frames (a
-- protected child makes its parents protected too): blocked, "Interface action failed".
local function RefusedInCombat(self)
	if not (self.scripts and world and world.inCombat() and not W.inSecure) then return false end
	local protected = self.protected
	for _, f in ipairs(W.frames) do
		if protected then break end
		if f.protected then
			local p = f.parent
			while p and p ~= self do p = p.parent end
			protected = p == self
		end
	end
	if protected then W.blockedMessages = (W.blockedMessages or 0) + 1 end
	return protected
end
-- ...nor move, size or re-level it.
for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight" }) do
	local plain = Region[method]
	Region[method] = function(self, ...) if not RefusedInCombat(self) then return plain(self, ...) end end
end
function Region:Show()
	if RefusedInCombat(self) then return end
	local was = self.shown
	self.shown = true
	if not was and self.scripts and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Region:Hide()
	if RefusedInCombat(self) then return end
	local was = self.shown
	self.shown = false
	if was and self.scripts and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Region:SetShown(v) if v then self:Show() else self:Hide() end end
function Region:GetParent() return self.parent end
function Region:GetObjectType() return self.kind end
function Region:IsForbidden() return self.forbidden == true end
function Region:GetSourceLocation() return self.sourceLocation end -- the file it was made in (nothing if unknown)
function Region:IsObjectType(t)
	if self.kind == t then return true end
	if t == "Button" and self.kind == "CheckButton" then return true end
	if t == "Frame" and classOf(self.kind) == "Frame" then return true end
	return false
end

local Texture = setmetatable({}, { __index = Region })
function Texture:SetSpriteSheetCell(cell, rows, columns)
	assert(type(cell) ~= "nil", "bad argument #1 to 'SetSpriteSheetCell'")
	self.cell = { cell, rows, columns }
end
function Texture:SetTexture(t) self.texture = t end
function Texture:ClearTextureSlice() self.margins = nil end
function Texture:SetTextureSliceMargins(...) self.margins = { ... } end
function Texture:SetTextureSliceMode(mode) assert(mode, "bad argument #1 to 'SetTextureSliceMode'") end
function Texture:SetGradient(way, from, to) assert(way and from.r and to.r); self.gradient = { from, to, way } end
function Texture:SetRotation(angle) self.rotation = assert(tonumber(angle)) end
function Texture:SetAtlas(a) self.atlas = a end
function Texture:GetAtlas() return self.atlas end
function Texture:SetHorizTile(v) self.horizTile = v end
function Texture:SetVertTile(v) self.vertTile = v end
function Texture:GetHorizTile() return self.horizTile or false end
function Texture:GetVertTile() return self.vertTile or false end
function Texture:GetTextureFilePath() return type(self.texture) == "string" and self.texture or nil end
function Texture:SetDrawLayer(layer, sub) self.layer, self.sub = layer, sub end
function Texture:GetDrawLayer() return self.layer or "ARTWORK", self.sub or 0 end
function Texture:GetVertexColor() local c = self.vertexColor or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] or 1 end
function Texture:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
function Texture:SetTexCoord(...) self.texCoord = { ... } end
function Texture:SetBlendMode(m) self.blend = m end
function Texture:GetTextureFileID() return type(self.texture) == "number" and self.texture or nil end
function Texture:SetDesaturated(v) self.desaturated = v end
function Texture:IsDesaturated() return self.desaturated and true or false end
function Texture:SetVertexColor(r, g, b, a)
	assert(a == nil or tonumber(a) or type(a) == "table", "SetVertexColor: the alpha must be a number")
	self.vertexColor = { r, g, b, a }
end
function Texture:AddMaskTexture(m) self.masks = self.masks or {}; self.masks[#self.masks + 1] = m end
-- (an empty mask leaves nothing to see)
function Texture:IsVisible() return not (self.blanked and tostring(self.blanked.texture):find("blank$")) and Region.IsVisible(self) end
do
	local add = Texture.AddMaskTexture
	function Texture:AddMaskTexture(mask) self.blanked = mask; return add(self, mask) end
end
function Region:GetRight() end -- (unknown here, as in the game before a frame is laid out)
function Region:GetTop() end
function Region:GetBottom() end
function Region:GetLeft() end

local Line = setmetatable({}, { __index = Texture })
function Line:SetThickness(n) self.thickness = assert(tonumber(n)) end
function Line:SetStartPoint(by, to, x, y) assert(by and to and x == x and y == y) self.from = { by, to, x, y } end
function Line:SetEndPoint(by, to, x, y) assert(by and to and x == x and y == y) self.to = { by, to, x, y } end

local MaskTexture = setmetatable({}, { __index = Region })
function MaskTexture:SetTexture(t) self.texture = t end

local FontString = setmetatable({}, { __index = Region })
function FontString:SetText(t) self.text = t end
function FontString:GetText() return self.text end
function FontString:SetAlphaGradient(start, length) self.fadeFrom = { assert(tonumber(start)), assert(tonumber(length)) } end
function FontString:SetJustifyH(v) self.justifyH = v end
function FontString:SetJustifyV(v) self.justifyV = v end
function FontString:SetWordWrap(v) self.wordWrap = v end
function FontString:SetMaxLines(v) self.maxLines = v end
function FontString:SetTextColor(r, g, b, a)
	assert(a == nil or tonumber(a) or type(a) == "table", "SetTextColor: the alpha must be a number") -- (as in the game; a table: a secret one)
	self.textColor = { r, g, b, a }
end
function FontString:SetFormattedText(format, ...) self.text = nil; self.format, self.args = format, { ... } end
function FontString:GetStringHeight() return self.text ~= "" and 16 or 0 end
function FontString:GetStringWidth() -- (colours take no room, a picture as much as two letters)
	local text = tostring(self.text or self.format and self.format:format(unpack(self.args)) or "")
	return #text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "xx") * 7
end
function FontString:SetFont(path, size, flags) self.font = { path, size, flags }; return true end
function FontString:GetFont() local f = self.font or { "FRIZQT", 12, "" } return f[1], f[2], f[3] end
function FontString:GetTextColor() local c = self.textColor or { 1, 1, 1 } return c[1], c[2], c[3], c[4] or 1 end
function FontString:SetShadowOffset() end
function FontString:SetShadowColor() end
function FontString:GetShadowOffset() return 1, -1 end
function FontString:GetShadowColor() return 0, 0, 0, 1 end
function FontString:GetJustifyH() return self.justifyH or "CENTER" end
function FontString:GetJustifyV() return self.justifyV or "MIDDLE" end
function FontString:GetSpacing() return self.spacing or 0 end
function FontString:SetSpacing(v) self.spacing = v end
function FontString:SetFontObject(font) -- (as in the game: it brings its colour and place along, and the same one again changes nothing)
	if self.fontObject == font then return end
	self.fontObject = font
	if type(font) == "table" and font.members then
		self.font, self.textColor, self.justifyH = { font.members.roman.file, font.members.roman.height, font.members.roman.flags }, nil, nil
	elseif type(font) == "table" and rawget(font, "GetFont") and rawget(font, "GetTextColor") then
		self.font, self.textColor, self.justifyH = { font:GetFont() }, { font:GetTextColor() }, nil
	end
end
function FontString:GetFontObject() return self.fontObject end

local Frame = setmetatable({}, { __index = Region })
function Frame:SetScript(k, fn) self.scripts[k] = fn end
function Frame:GetScript(k) return self.scripts[k] end
function Frame:HookScript(k, fn)
	local old = self.scripts[k]
	self.scripts[k] = function(...) if old then old(...) end; fn(...) end
end
function Frame:RegisterEvent(e) self.events[e] = true end
function Frame:UnregisterEvent(e) self.events[e] = nil end
function Frame:IsEventRegistered(e) return self.events[e] ~= nil end
function Frame:RegisterUnitEvent(e, ...) self.events[e] = {}; for _, u in ipairs({ ... }) do self.events[e][u] = true end end
function Frame:UnregisterAllEvents() self.events = {} end
function Frame:SetParent(p) if not RefusedInCombat(self) then self.parent = p end end
function Frame:SetAttribute(k, v)
	if self.protected and world.inCombat() and not W.inSecure then
		W.blockedMessages = (W.blockedMessages or 0) + 1 -- (an addon's SetAttribute on a protected frame in combat)
		return
	end
	if self.blizzard and not W.inSecure then W.violations[#W.violations + 1] = tostring(k) end
	if world.onSetAttribute then world.onSetAttribute(self, k, v) else self.attrs[k] = v end
end
function Frame:GetAttribute(k) return self.attrs[k] end
function Frame:CreateAnimationGroup()
	local group = { Play = function(g) g.played = (g.played or 0) + 1 end, Stop = function() end,
		SetLooping = function(_, kind) assert(kind == "NONE" or kind == "REPEAT" or kind == "BOUNCE") end }
	function group:CreateAnimation(kind)
		assert(kind == "Alpha" or kind == "Translation")
		if kind == "Translation" then return { SetOffset = function(_, x, y) assert(x and y) end, SetDuration = function() end } end
		return { SetFromAlpha = function() end, SetToAlpha = function() end, SetDuration = function() end }
	end
	return group
end
function Frame:CreateTexture(_, layer) local t = W.region("Texture", self) t.layer = layer return t end
function Frame:CreateFontString() return W.region("FontString", self) end
function Frame:CreateLine(_, layer) local l = W.region("Line", self) l.layer = layer return l end
function Frame:CreateMaskTexture() return W.region("MaskTexture", self) end
function Frame:SetFrameStrata(v) if not RefusedInCombat(self) then self.strata = v end end
function Frame:GetFrameStrata() return self.strata or "MEDIUM" end
function Frame:SetFrameLevel(v) if not RefusedInCombat(self) then self.frameLevel = v end end
function Frame:SetClipsChildren(v) assert(type(v) == "boolean"); self.clips = v end
function Frame:GetFrameLevel() return self.frameLevel or 1 end
function Frame:EnableMouse(v) self.mouse = v end
function Frame:SetMouseClickEnabled(v) self.clicks = v end
function Frame:EnableMouseWheel(v) self.mouseWheel = v end
function Frame:SetScale(v) if not RefusedInCombat(self) then self.scale = v end end
function Frame:GetScale() return self.scale or 1 end
function Frame:SetIgnoreParentScale(v) self.ignoreParentScale = v end
function Frame:SetIgnoreParentAlpha(v) self.ignoreParentAlpha = v end
function Frame:IsIgnoringParentAlpha() return self.ignoreParentAlpha == true end
function Frame:IsMouseOver() return false end
local function Below(self, frames)
	local found = {}
	for _, f in ipairs(W.frames) do if f.parent == self and (f.kind ~= "Texture" and f.kind ~= "FontString" and f.kind ~= "MaskTexture") == frames then found[#found + 1] = f end end
	return unpack(found)
end
function Frame:GetChildren() return Below(self, true) end
function Frame:GetRegions() return Below(self, false) end
function Frame:EnableKeyboard(v) self.keyboardEnabled = v end
-- Restricted in Forever (HasRestrictions; in combat at least). Treated as refused to addon code, the worst
-- case: a frame it lets hear keys keeps every key (off until set). Only the addon calls it here.
function Frame:SetPropagateKeyboardInput(v)
	W.blockedMessages = (W.blockedMessages or 0) + 1
end
function Frame:SetMovable(v) self.movable = v end
function Frame:RegisterForDrag(...) self.drag = { ... } end
function Frame:StartMoving() if not RefusedInCombat(self) then self.moving = true end end
function Frame:StopMovingOrSizing() self.moving = false end
function Frame:SetClampedToScreen(v) self.clamped = v end
function Frame:IsProtected() return self.protected == true end
function Frame:SetClampRectInsets(l, r, t, b) self.clampInsets = { l, r, t, b } end
function Frame:SetToplevel(v) self.toplevel = v end
function Frame:GetName() return self.name end
-- A set centre, else from a point at an offset in its parent (the keys: TOPLEFT, x, y).
function Frame:GetCenter()
	if self.center then return self.center[1], self.center[2] end
	if self.point and type(self.point[2]) == "number" then return self.point[2] + (self.width or 0) / 2, -self.point[3] end
end
function Frame:GetEffectiveScale() return self.scale or 1 end
function Frame:GetID() return self.id or 0 end
function Frame:SetID(id) self.id = id end

local PlayerModel = setmetatable({}, { __index = Frame })
function PlayerModel:SetUnit(unit) self.unit = unit end
function PlayerModel:ClearModel() self.unit, self.display = nil, nil end
function PlayerModel:SetCreature(id) self.creature = assert(tonumber(id)) end
function PlayerModel:SetRotation(angle) self.rotation = assert(tonumber(angle)) end
function PlayerModel:SetDisplayInfo(id) self.display = assert(tonumber(id)) end
local DressUpModel = setmetatable({}, { __index = PlayerModel })
function DressUpModel:SetUnit(unit) self.unit, self.worn, self.bare = unit, {}, false end
function DressUpModel:Undress() self.worn, self.bare = {}, true end
function DressUpModel:TryOn(item) self.worn[#self.worn + 1] = assert(tonumber(item)) end

local StatusBar = setmetatable({}, { __index = Frame })
function StatusBar:SetStatusBarTexture(t) self.barTexture = t end
function StatusBar:SetStatusBarColor(r, g, b, a) self.barColor = { r, g, b, a } end
function StatusBar:SetMinMaxValues(low, high) self.low, self.high = low, high end
function StatusBar:GetMinMaxValues() return self.low or 0, self.high or 1 end
function StatusBar:SetValue(v) self.value = v; self.sets = (self.sets or 0) + 1 end
function StatusBar:SetOrientation(v) assert(v == "HORIZONTAL" or v == "VERTICAL"); self.orientation = v end
function StatusBar:GetStatusBarTexture() -- (a region that ends where the bar's value ends)
	self.fill = self.fill or self:CreateTexture()
	self.fill.fillOf = self
	return self.fill
end
function StatusBar:SetReverseFill(v)
	if type(v) ~= "boolean" then error("bad argument #1 to 'SetReverseFill'", 2) end -- (the game refuses nil)
	self.reverse = v
end
function StatusBar:SetTimerDuration(duration, _, direction) self.duration, self.direction = duration, direction end

local ScrollFrame = setmetatable({}, { __index = Frame })
function ScrollFrame:SetScrollChild(child) assert(child.kind); self.child = child end
function ScrollFrame:SetVerticalScroll(v) assert(type(v) == "number"); self.scroll = v end
function ScrollFrame:GetVerticalScroll() return self.scroll or 0 end
function ScrollFrame:GetScrollChild() return self.child end
function ScrollFrame:GetVerticalScrollRange() if self.hiddenRange then return self.hiddenRange end return math.max(0, (self.child and self.child.height or 0) - (self.height or 0)) end

local Button = setmetatable({}, { __index = Frame })
function Button:RegisterForClicks(...) self.clicks = { ... } end
function Button:SetHighlightTexture(t) self.highlight = t end
for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do Button[get] = function() end end
function Button:SetEnabled(v) self.enabled = not not v end
function Button:GetFontString() return self.fontString end
function Button:SetNormalFontObject(f) assert(f.SetFont or f.members); self.normalFont = f end
function Button:SetHighlightFontObject(f) assert(f.SetFont or f.members); self.highlightFont = f end
function Button:SetDisabledFontObject(f) assert(f.SetFont or f.members); self.disabledFont = f end
function Button:GetHighlightFontObject() return self.highlightFont end
function Button:GetNormalFontObject() return self.normalFont end
function Button:GetDisabledFontObject() return self.disabledFont end
function Button:Enable() self.enabled = true end
function Button:Disable() self.enabled = false end
function Button:IsEnabled() return self.enabled end
function Button:LockHighlight() self.locked = true end
function Button:UnlockHighlight() self.locked = false end
function Button:SetText(t) self.text = t end
function Button:GetText() return self.text end
function Button:Click(mouseButton)
	if not self.enabled then return end -- a disabled button doesn't click, as in the game
	-- A secure button clicked from an addon's code runs its secure action as the addon's: blocked in the game.
	if self.protected and world and world.isAddonCaller and world.isAddonCaller(2) then
		W.violations[#W.violations + 1] = "Click() on a secure button from the addon"
		return
	end
	if self.kind == "CheckButton" then self.checked = not self.checked end
	if self.scripts.OnClick then self.scripts.OnClick(self, mouseButton or "LeftButton", false) end
end

local CheckButton = setmetatable({}, { __index = Button })
function CheckButton:SetChecked(v) self.checked = not not v end
function CheckButton:GetChecked() return self.checked end

-- Edit boxes as the game runs them: SetText fires OnTextChanged(self, userInput = false); moving keyboard
-- focus fires OnEditFocusLost on the old box, then OnEditFocusGained on the new one.
local EditBox = setmetatable({}, { __index = Frame })
function EditBox:SetText(t)
	self.text = t
	if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, false) end
end
function EditBox:SetTextInsets() end
function EditBox:SetFont(path, size) self.font = { path, size }; return true end
function EditBox:SetShadowOffset() end
function EditBox:SetShadowColor() end
for _, name in ipairs({ "GetFont", "GetTextColor", "GetShadowOffset", "GetShadowColor", "GetJustifyH", "GetJustifyV", "SetJustifyH", "SetJustifyV", "GetSpacing", "SetSpacing", "SetFontObject", "GetFontObject" }) do
	EditBox[name] = EditBox[name] or FontString[name]
end
function EditBox:SetTextColor(r, g, b) self.textColor = { r, g, b } end
function EditBox:GetText() return self.text or "" end
function EditBox:SetAutoFocus(v) self.autoFocus = v end -- on unless turned off, as CreateFrame makes them
function EditBox:SetMaxLetters(n) self.maxLetters = n end
function EditBox:GetMaxLetters() return self.maxLetters or 0 end
function EditBox:IsNumeric() return self.numeric == true end
function EditBox:SetNumeric(v) self.numeric = v end
function EditBox:SetMultiLine(v) self.multiLine = v end
function EditBox:SetAltArrowKeyMode(v) self.altArrows = v end
function EditBox:SetCursorPosition(n) self.cursor = n end
function EditBox:GetCursorPosition() return self.cursor or #self:GetText() end
function EditBox:HighlightText() end
function EditBox:SetCountInvisibleLetters() end
function EditBox:Insert(t)
	local at, all = self:GetCursorPosition(), self:GetText()
	self.cursor = at + #t
	self:SetText(all:sub(1, at) .. t .. all:sub(at + 1))
end
function EditBox:IsMultiLine() return self.multiLine == true end
function EditBox:SetFocus()
	if W.focused == self then return end
	local old = W.focused
	W.focused = self
	if old and old.scripts.OnEditFocusLost then old.scripts.OnEditFocusLost(old) end
	if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function EditBox:ClearFocus()
	if W.focused ~= self then return end
	W.focused = nil
	if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function EditBox:HasFocus() return W.focused == self end
function EditBox:IsEnabled() return self.enabled ~= false end

-- InputIconTextureFrameTemplate (Blizzard's controller-glyph widget).
local InputIcon = setmetatable({}, { __index = Frame })
function InputIcon:SetInputKey(key) assert(type(key) == "string", "SetInputKey needs a key name"); self.inputKey = key end
-- The press-and-hold glyph: BeginHold / EndHold do nothing unless it's a hold action (assertsafe).
function InputIcon:SetIsHoldAction(v) self.isHoldAction = v end
function InputIcon:BeginHold(duration)
	if not self.isHoldAction then W.violations[#W.violations + 1] = "BeginHold on a plain glyph"; return end
	self.holding = duration
end
function InputIcon:EndHold()
	if not self.isHoldAction then W.violations[#W.violations + 1] = "EndHold on a plain glyph"; return end
	self.holding = nil
end

local CLASSES = { Texture = Texture, Line = Line, FontString = FontString, MaskTexture = MaskTexture, Frame = Frame, Button = Button,
	CheckButton = CheckButton, EditBox = EditBox, InputIcon = InputIcon, StatusBar = StatusBar, ScrollFrame = ScrollFrame, PlayerModel = PlayerModel, DressUpModel = DressUpModel }

-- A forbidden object (Blizzard's store, Communities' secure boxes): addon code may only ask IsForbidden, any
-- other method errors (world.isAddonCaller says whether the caller is the addon's - past C functions between;
-- the test's own calls stand for the game's).
local function new(kind, parent, class)
	local o = { kind = kind, parent = parent, shown = true, scripts = {}, attrs = {}, events = {}, enabled = true, checked = false }
	local methods = CLASSES[class or kind] or Frame
	local forbidden = { __index = function(_, k)
		local v = methods[k]
		if type(v) == "function" and k ~= "IsForbidden" and world and world.isAddonCaller and world.isAddonCaller(2) then
			return function() error("forbidden object: " .. k .. " called from the addon", 2) end
		end
		return v
	end }
	return setmetatable(o, { __index = methods, __newindex = function(t, k, v)
		rawset(t, k, v)
		if k == "forbidden" and v then setmetatable(t, forbidden) end
	end })
end

function W.region(kind, parent)
	local r = new(kind, parent)
	W.frames[#W.frames + 1] = r
	return r
end

local function hasTemplate(template, name)
	return template ~= nil and (", " .. template .. ","):find(", " .. name .. ",", 1, true) ~= nil
end
W.hasTemplate = hasTemplate

function W.CreateFrame(kind, name, parent, template)
	local class = kind
	if hasTemplate(template, "UICheckButtonTemplate") then kind, class = "CheckButton", "CheckButton" end
	if hasTemplate(template, "InputBoxTemplate") then kind, class = "EditBox", "EditBox" end -- autoFocus="false"
	if hasTemplate(template, "InputIconTextureFrameTemplate") then class = "InputIcon" end
	assert(CLASSES[class] or class == "Frame", "CreateFrame: unsupported type " .. tostring(kind))
	local f = new(kind, parent, class)
	f.name, f.template = name, template
	if template and (template:find("SecureHandler") or template:find("SecureActionButton") or template:find("SecureUnitButton")) then f.protected = true end
	if hasTemplate(template, "BasicFrameTemplateWithInset") then
		-- UIPanelCloseButton_OnClick -> HideUIPanel, which refuses addon (insecure) code in combat with
		-- "Interface action failed" (UIParentPanelManager.lua's CheckProtectedFunctionsAllowed).
		f.CloseButton = W.CreateFrame("Button", nil, f)
		f.CloseButton.scripts.OnClick = function(self)
			if world.inCombat() then
				W.blockedMessages = (W.blockedMessages or 0) + 1
				return
			end
			self.parent:Hide()
		end
	end
	if hasTemplate(template, "SettingsDropdownWithButtonsTemplate") then
		-- Blizzard's dropdown with < > steppers (DropdownWithSteppersTemplate + WowStyle2DropdownTemplate). The
		-- menu: SetupMenu's generator builds radios (CreateRadio(text, isSelected, setSelected)); the shown text
		-- is the selected radio's; picking one (from the open menu, or a stepper) calls its setter, then the
		-- dropdown updates to the selection. A click: OnMouseDown_Intrinsic -> SetMenuOpen -> OpenMenu, which
		-- opens Blizzard's menu - in the controller UI that's FrameControlsManager's MenuProxy.OnShow (not
		-- isolated): opened from an addon, the focus manager is tainted (menusOpened counts them).
		local dropdown = W.CreateFrame("Button", nil, f)
		function dropdown:GenerateMenu()
			if self.menuOpen then -- (RegisterMenu: the open menu gets the new description, rebuilt without closing)
				self.rebuiltWhileOpen = (self.rebuiltWhileOpen or 0) + 1
			end
			local radios = {}
			local root = { CreateRadio = function(_, text, isSelected, setSelected) radios[#radios + 1] = { text = text, isSelected = isSelected, setSelected = setSelected } end }
			self.generator(self, root)
			self.radios, self.text = radios, nil
			for i, radio in ipairs(radios) do if radio.isSelected() then self.text, self.selected = radio.text, i end end
		end
		function dropdown:SetupMenu(generator) self.generator = generator; self:GenerateMenu() end
		function dropdown:Pick(i) self.radios[i].setSelected(); self.menuOpen = false; self:GenerateMenu() end
		function dropdown:Increment() if self.radios[self.selected + 1] then self:Pick(self.selected + 1) end end
		function dropdown:Decrement() if self.radios[self.selected - 1] then self:Pick(self.selected - 1) end end
		function dropdown:OpenMenu() self:GenerateMenu(); self.menuOpen = true; self.menusOpened = (self.menusOpened or 0) + 1 end
		function dropdown:CloseMenu() self.menuOpen = false end
		function dropdown:SetMenuOpen(open) if open then self:OpenMenu() else self:CloseMenu() end end
		function dropdown:IsMenuOpen() return self.menuOpen == true end
		function dropdown:MouseDown() self:SetMenuOpen(not self:IsMenuOpen()) end
		function dropdown:MouseUp() end
		f.Dropdown = dropdown
		f.IncrementButton = W.CreateFrame("Button", nil, f); f.IncrementButton.scripts.OnClick = function() dropdown:Increment() end
		f.DecrementButton = W.CreateFrame("Button", nil, f); f.DecrementButton.scripts.OnClick = function() dropdown:Decrement() end
		f.Label = W.region("FontString", f)
	end
	if hasTemplate(template, "FocusFramesInterfaceTemplate") then
		for _, key in ipairs({ "LeftJumpHint", "RightJumpHint", "FocusJumpHint" }) do
			f[key] = W.CreateFrame("Frame", nil, f, "InputIconTextureFrameTemplate")
			f[key].shown, f[key].level = false, 515
		end
		local glow = W.CreateFrame("Frame", nil, f)
		glow.shown, glow.level = false, 505 -- (FocusEffectTemplates.xml: frameLevel 505, the jump hints 515)
		glow.OnLoad = function(self) self.loadedWithLayout = rawget(f, "layoutType") end
		f.FrameGlow = glow
	end
	if class == "EditBox" and hasTemplate(template, "InputBoxTemplate") then f.autoFocus = false end
	if name then _G[name] = f end
	f.sourceLocation = world and world.sourceLocation -- (made by the test: an addon's file, unless it says otherwise)
	W.frames[#W.frames + 1] = f
	return f
end

-- The game's event delivery: every frame registered for the event, in creation order.
function W.fireEvent(event, ...)
	for _, f in ipairs(W.frames) do
		local wants = f.events and f.events[event]
		if wants and f.scripts.OnEvent and (wants == true or wants[W.reveal and W.reveal((...)) or (...)]) then f.scripts.OnEvent(f, event, ...) end
	end
end

-- One frame: a text box shown with auto-focus on takes the keyboard (once per showing), then OnUpdate on
-- every visible frame.
function W.update(elapsed)
	for _, f in ipairs(W.frames) do
		if f.kind == "EditBox" and f.autoFocus ~= false and f:IsVisible() and not f.autoFocused then
			f.autoFocused = true
			f:SetFocus()
		end
	end
	for _, f in ipairs(W.frames) do
		if f.scripts and f.scripts.OnUpdate and f:IsVisible() then f.scripts.OnUpdate(f, elapsed or 0.016) end
	end
end

function W.findByText(text, parent)
	for _, f in ipairs(W.frames) do
		if f.text == text and (not parent or f.parent == parent) then return f end
	end
end

-- world: inCombat(), onSetAttribute(frame, k, v) (optional).
function W.install(w)
	world = w
	CreateFrame = W.CreateFrame
	STANDARD_TEXT_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	GameFontNormal = GameFontNormal or { GetFont = function() return "FRIZQT", 12, "" end }
	W.families = 0
	function CreateFontFamily(name, members)
		local family = { members = {} }
		for _, own in ipairs(members) do
			assert(own.file and own.height > 0 and type(own.flags) == "string")
			local font = { file = own.file, height = own.height, flags = own.flags }
			for _, set in ipairs({ "ShadowOffset", "ShadowColor", "IndentedWordWrap", "Spacing", "JustifyH", "TextColor" }) do font["Set" .. set] = function(f, ...) f[set] = { ... } end end
			family.members[own.alphabet] = font
		end
		for _, alphabet in ipairs({ "roman", "korean", "simplifiedchinese", "traditionalchinese", "russian" }) do assert(family.members[alphabet], "no letters for " .. alphabet) end
		function family:GetFontObjectForAlphabet(alphabet) return self.members[alphabet] end
		function family:GetFont() local own = self.members.roman return own.file, own.height, own.flags end
		function family:GetTextColor() return unpack(self.members.roman.TextColor or { 1, 1, 1 }) end
		function family:GetJustifyH() return (self.members.roman.JustifyH or { "CENTER" })[1] end
		W.families = W.families + 1
		_G[name] = family
		return family
	end
end

return W
