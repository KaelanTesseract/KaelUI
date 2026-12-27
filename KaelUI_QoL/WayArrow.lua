-- The arrow to the quest, in five looks: a solid body in 128 turns, three chevrons that run ahead, a ring with a ray of light, a
-- drop of light, and a compass band. Below it how far it is, how long that takes, and what the quest is called.
local _, Q = ...
local K = KaelUI
local L = K.L
local UI, Style = K.UI, K.Style
local W = Q.way

local MEDIA = "Interface\\AddOns\\KaelUI\\media\\ui\\"
local TURNS, ACROSS, DOWN = 128, 16, 8 -- (the pictures of the solid arrow)
local BAND, SIGHT = 380, math.pi * 0.8 -- (the compass band: how wide, how much of the round it shows)
local COLORS = { class = "accent", white = "ink", blue = "water" }
local FULL = 2 * math.pi
local holder, texts, button
local looks = {} -- look -> { frame, Draw(turn, face, strength) }
W.looks = looks

local function DB() return K:GetDB("Way") end
local function Turn(angle) return (angle + math.pi) % FULL - math.pi end -- (from minus half a round to half a round)

-- By direction: green ahead, yellow to the side, orange behind.
function W.Color(turn)
	local own = COLORS[DB().color]
	if own then return Style.Color(own) end
	if DB().color == "gold" or not turn then -- (yellow alone turns olive in the shade)
		local r1, g1, b1 = Style.Color("neutral")
		local r2, g2, b2 = Style.Color("warn")
		return (r1 + r2) / 2, (g1 + g2) / 2, (b1 + b2) / 2
	end
	local off = math.min(math.abs(turn) / math.pi, 1) * 2
	local r1, g1, b1 = Style.Color(off < 1 and "rep" or "neutral")
	local r2, g2, b2 = Style.Color(off < 1 and "neutral" or "fire")
	local part = off < 1 and off or off - 1
	return r1 + (r2 - r1) * part, g1 + (g2 - g1) * part, b1 + (b2 - b1) * part
end

local function Picture(frame, layer, file, size, light)
	local texture = frame:CreateTexture(nil, layer)
	texture:SetTexture(MEDIA .. file)
	texture:SetSize(size, size)
	texture:SetPoint("CENTER", frame, "CENTER", 0, 0)
	if light then texture:SetBlendMode("ADD") end
	return texture
end

local function Frame(name)
	local frame = CreateFrame("Frame", nil, holder)
	frame:SetAllPoints(holder)
	looks[name] = frame
	return frame
end

local make = {}
function make.solid()
	local frame = Frame("solid")
	local shadow = Picture(frame, "BACKGROUND", "radar_shadow", 118)
	shadow:SetPoint("CENTER", frame, "CENTER", 0, -12)
	UI.Paint(shadow, "night", 0.42)
	local parts = {}
	for i, file in ipairs({ "way_arrow", "way_arrow", "way_shine", "way_shine" }) do
		parts[i] = Picture(frame, i < 3 and "ARTWORK" or "OVERLAY", file, 104, i > 2)
		if i == 2 then parts[i]:SetDrawLayer("ARTWORK", 1) end
	end
	local function Show(texture, i)
		local x, y = i % ACROSS, math.floor(i / ACROSS)
		texture:SetTexCoord(x / ACROSS, (x + 1) / ACROSS, y / DOWN, (y + 1) / DOWN)
	end
	function frame.Draw(turn, _, strength)
		local at = turn / FULL % 1 * TURNS
		local i = math.floor(at)
		local part = at - i
		local r, g, b = W.Color(turn)
		for n, texture in ipairs(parts) do
			Show(texture, (n % 2 == 1 and i or i + 1) % TURNS)
			if n < 3 then texture:SetVertexColor(r, g, b, n == 1 and strength or part * strength)
			else texture:SetVertexColor(1, 1, 1, (n == 3 and 1 - part or part) * 0.7 * strength) end
		end
	end
end
function make.chevrons()
	local frame = Frame("chevrons")
	local parts = {}
	for i = 1, 3 do parts[i] = { Picture(frame, "BACKGROUND", "way_chevron", 60), Picture(frame, "ARTWORK", "way_chevron", 58, true) } end
	for _, part in ipairs(parts) do part[1]:SetVertexColor(0, 0, 0) end
	function frame.Draw(turn, _, strength)
		local r, g, b = W.Color(turn)
		local now = GetTime() * 0.9
		for i, part in ipairs(parts) do
			local ahead = (i - 2) * 19
			local x, y = -math.sin(turn) * ahead, math.cos(turn) * ahead
			local light = 0.5 + 0.5 * math.cos((now - i * 0.22) * FULL)
			for n, texture in ipairs(part) do
				texture:SetRotation(turn)
				texture:ClearAllPoints()
				texture:SetPoint("CENTER", frame, "CENTER", x, y - (n == 1 and 1.5 or 0))
				if n == 2 then texture:SetVertexColor(r, g, b, (0.35 + 0.65 * light * light) * strength) else texture:SetAlpha(0.5 * strength) end
			end
		end
	end
end
function make.ring()
	local frame = Frame("ring")
	local ground = Picture(frame, "BACKGROUND", "radar_disc", 90)
	UI.Paint(ground, "panel", 0.5)
	local edge = Picture(frame, "BORDER", "radar_ring", 92)
	UI.Paint(edge, "ink", 0.3)
	local ray = Picture(frame, "ARTWORK", "way_ray", 92, true)
	local glow, tip = Picture(frame, "OVERLAY", "glow", 40, true), Picture(frame, "OVERLAY", "radar_me", 17)
	frame.middle = true -- (how far it is stands inside)
	function frame.Draw(turn, _, strength)
		local r, g, b = W.Color(turn)
		ray:SetRotation(turn)
		ray:SetVertexColor(r, g, b, 0.75 * strength)
		tip:SetRotation(turn)
		tip:SetVertexColor(r, g, b, strength)
		glow:SetVertexColor(r, g, b, 0.4 * strength)
		for _, texture in ipairs({ glow, tip }) do
			texture:ClearAllPoints()
			texture:SetPoint("CENTER", frame, "CENTER", -math.sin(turn) * 46, math.cos(turn) * 46)
		end
	end
end
function make.light()
	local frame = Frame("light")
	local veil, drop = Picture(frame, "ARTWORK", "way_comet", 128, true), Picture(frame, "OVERLAY", "way_comet", 104, true)
	function frame.Draw(turn, _, strength)
		local r, g, b = W.Color(turn)
		local breath = 0.5 + 0.5 * math.sin(GetTime() * 3)
		veil:SetSize(124 + 10 * breath, 124 + 10 * breath)
		for _, texture in ipairs({ veil, drop }) do texture:SetRotation(turn) end
		veil:SetVertexColor(r, g, b, (0.55 + 0.2 * breath) * strength)
		drop:SetVertexColor(r ^ 0.5, g ^ 0.5, b ^ 0.5, 0.9 * strength)
	end
end
function make.band()
	local frame = Frame("band")
	local names = { [0] = L["N"], [90] = L["W"], [180] = L["S"], [270] = L["E"] }
	local ground = Picture(frame, "BACKGROUND", "radar_shadow", 1)
	ground:SetSize(BAND * 1.15, 54)
	UI.Paint(ground, "night", 0.55)
	local line = frame:CreateLine(nil, "BORDER")
	line:SetTexture(MEDIA .. "way_line")
	line:SetThickness(5)
	line:SetStartPoint("CENTER", frame, -BAND / 2, -13)
	line:SetEndPoint("CENTER", frame, BAND / 2, -13)
	local marks = {}
	for degrees = 0, 345, 15 do
		local mark = { at = math.rad(degrees), wind = names[degrees] }
		if mark.wind then mark.piece = UI.Text(frame, "quest", "ink") else
			mark.piece = frame:CreateTexture(nil, "ARTWORK")
			mark.piece:SetColorTexture(1, 1, 1, 1)
			mark.piece:SetSize(1.5, degrees % 45 == 0 and 9 or 5)
			mark.piece:SetVertexColor(Style.Color("ink"))
		end
		if mark.wind then mark.piece:SetText(mark.wind) end
		marks[#marks + 1] = mark
	end
	local glow, tip = Picture(frame, "ARTWORK", "glow", 44, true), Picture(frame, "OVERLAY", "radar_me", 19)
	local function Place(angle) return -angle / SIGHT * BAND end
	function frame.Draw(turn, face, strength)
		local r, g, b = W.Color(turn)
		line:SetVertexColor(r, g, b, 0.55)
		for _, mark in ipairs(marks) do
			local x = Place(Turn(mark.at - face))
			local seen = math.max(1 - (math.abs(x) / (BAND / 2)) ^ 3, 0)
			mark.piece:SetShown(math.abs(x) < BAND / 2)
			mark.piece:SetAlpha(seen * (mark.wind and 0.95 or 0.5))
			mark.piece:ClearAllPoints()
			mark.piece:SetPoint("CENTER", frame, "CENTER", x, 2)
		end
		-- (behind one's back it waits at the edge and lies on its side)
		local x = Place(turn)
		local out = math.abs(x) > BAND / 2 - 8
		if out then x = (x < 0 and -1 or 1) * (BAND / 2 - 8) end
		tip:SetRotation(out and (x < 0 and math.pi / 2 or -math.pi / 2) or 0)
		tip:SetVertexColor(r, g, b, strength)
		glow:SetVertexColor(r, g, b, 0.45 * strength)
		for _, texture in ipairs({ glow, tip }) do
			texture:ClearAllPoints()
			texture:SetPoint("CENTER", frame, "CENTER", x, -14)
		end
	end
end

local function Tip()
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip:SetText(button.name or "")
	GameTooltip:AddLine(L["Left click: the next quest of the list"], Style.Color("muted"))
	GameTooltip:AddLine(L["Right click: no arrow for this one"], Style.Color("muted"))
	GameTooltip:Show()
end

function W.CreateArrow()
	holder = CreateFrame("Frame", nil, UIParent)
	holder:SetSize(110, 100)
	holder:SetFrameStrata("LOW")
	W.holder = holder
	texts = CreateFrame("Frame", nil, holder)
	texts:SetAllPoints(holder)
	texts:SetFrameLevel(holder:GetFrameLevel() + 5)
	texts.far, texts.name = UI.Text(texts, "name"), UI.Text(texts, "note", "soft")
	texts.name:SetWidth(280)
	texts.name:SetWordWrap(false)
	texts.name:SetJustifyH("CENTER")
	W.texts = texts
	button = CreateFrame("Button", nil, holder)
	button:SetSize(56, 56)
	button:SetPoint("CENTER", holder, "CENTER", 0, 0)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", function(_, which)
		GameTooltip:Hide()
		if which == "RightButton" then W.Quiet() else W.Next() end
	end)
	button:SetScript("OnEnter", Tip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	W.button = button
	K:RegisterMover(holder, "way", L["Quest arrow"], { "CENTER", "CENTER", 0, 280 }, function() return DB().size end)
	W.PaintArrow()
	holder:Hide()
end

function W.PaintArrow()
	local want = make[DB().look] and DB().look or "solid"
	if not looks[want] then make[want]() end
	for name, frame in pairs(looks) do frame:SetShown(name == want) end
	W.look = looks[want]
	texts.far:ClearAllPoints()
	texts.name:ClearAllPoints()
	if W.look.middle then
		texts.far:SetPoint("CENTER", holder, "CENTER", 0, 0)
		texts.name:SetPoint("TOP", holder, "BOTTOM", 0, -6)
	else
		texts.far:SetPoint("TOP", holder, "CENTER", 0, want == "band" and -28 or -46)
		texts.name:SetPoint("TOP", texts.far, "BOTTOM", 0, -3)
	end
	Style.Font(texts.far, W.look.middle and "note" or "small")
end

local function Time(it)
	if not DB().time or not it.pace or it.pace < 1.5 then return end
	local left = it.whole / it.pace
	if left < 3600 then return ("%d:%02d"):format(left / 60, left % 60) end
end

function W.DrawArrow(it, turn, face)
	turn = Turn(turn)
	W.turn = turn
	W.look.Draw(turn, face, it.here and 0.35 or 1)
	local far, time = L["%d yd"]:format(it.whole + 0.5), Time(it)
	if it.here then far = it.far < 12 and L["You are there"] or L["In the quest's area"]
	elseif time and not W.look.middle then far = far .. "   " .. time end
	if W.look.middle and it.here then far = "" end
	texts.far:SetText(far)
	texts.name:SetText(DB().name and it.name or "")
	button.name = it.name
	holder:Show()
end
function W.HideArrow()
	if holder:IsShown() then holder:Hide() end
end
