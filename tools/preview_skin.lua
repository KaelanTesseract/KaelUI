-- For tools/preview.lua: a window like the game's, made of its pieces, for the module that dresses them.
return function()
	hooksecurefunc = hooksecurefunc or function(object, method, after)
		if type(object) == "string" then object, method, after = _G, object, method end
		local before = assert(object[method])
		object[method] = function(...) before(...) after(...) end
	end
	function CreateFont() return { SetFont = function(f, _, size) f.size = size end, SetTextColor = function(f, ...) f.color = { ... } end } end
	local function New(kind, parent, x, y, w, h)
		local f = CreateFrame(kind, nil, parent)
		f:SetSize(w, h)
		f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
		return f
	end
	local function Art(f, atlas, layer) local t = f:CreateTexture(nil, layer or "BACKGROUND") t:SetAtlas(atlas) t:SetAllPoints(f) return t end
	local function Say(f, text, x, y, r, g, b, size)
		local t = f:CreateFontString()
		t:SetFont("FRIZQT", size or 13, "")
		t:SetTextColor(r, g, b)
		t:SetText(text)
		if x then t:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y) else t:SetPoint("CENTER", f, "CENTER", 0, 0) end
		return t
	end
	local function Button(parent, text, x, y, w, art)
		local b = New("Button", parent, x, y, w, 24)
		Art(b, art or "ui-panel-button-up")
		b.fontString = Say(b, text, nil, nil, 1, 0.82, 0)
		return b
	end
	local window = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
	window:Hide()
	window:SetSize(420, 330)
	window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -40)
	Art(window, "ui-background-rock")
	Say(window, "Lehrer: Erste Hilfe", 150, 8, 1, 0.82, 0, 14)
	Art(New("Button", window, 392, 6, 20, 20), "redbutton-exit", "ARTWORK")
	local inset = New("Frame", window, 12, 70, 396, 190)
	inset.NineSlice = New("Frame", inset, 0, 0, 396, 190)
	inset.NineSlice.TopLeftCorner, inset.NineSlice.TopEdge = Art(inset.NineSlice, "ui-frame-innertopleft"), Art(inset.NineSlice, "_ui-frame-innertoptile")
	for i, row in ipairs({ { "Leinenstoffverband", 0.1, 0.05, 0 }, { "Schwerer Leinenstoffverband", 0.25, 1, 0.25 }, { "Wollstoffverband", 1, 0.82, 0 }, { "Gegengift", 1, 0.13, 0.13 } }) do
		local line = New("Button", inset, 6, 8 + (i - 1) * 32, 372, 28)
		Art(line, i == 2 and "auctionhouse-ui-row-select" or "professions-recipe-header-middle")
		Say(line, row[1], 10, 7, row[2], row[3], row[4])
	end
	Art(New("Frame", inset, 382, 20, 8, 60), "minimal-scrollbar-small-thumb-middle")
	Art(New("EditBox", window, 20, 38, 150, 22), "common-search-border-middle")
	local tick = New("CheckButton", window, 190, 36, 26, 26)
	Art(tick, "checkbox-minimal")
	Say(window, "Nur Lernbares", 220, 42, 1, 1, 1)
	Button(window, "Alle Arten", 312, 37, 96, "common-dropdown-textholder")
	Button(window, "Lernen", 190, 276, 104)
	Button(window, "Schließen", 304, 276, 104)
	for i, name in ipairs({ "Rezepte", "Buch", "Bestellungen" }) do
		local tab = Button(window, name, 12 + (i - 1) * 104, 332, 100, "uiframe-tab-left")
		tab.LeftActive = Art(tab, "uiframe-activetab-left")
		if i > 1 then tab.LeftActive:Hide() end
	end
	return window
end
