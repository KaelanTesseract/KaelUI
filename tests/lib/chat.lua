-- The game's chat windows, as far as KaelUI_Chat touches them.
return function(G)
	local W = G.W
	function hooksecurefunc(owner, name, after)
		if type(owner) == "string" then owner, name, after = _G, owner, name end
		local before = owner[name]
		rawset(owner, name, function(...) before(...) after(...) end)
	end
	CHAT_FRAMES = {}
	G.windows, G.cvars = {}, {}
	Constants = { ChatFrameConstants = { MaxChatWindows = 10 } }
	C_CVar = { SetCVar = function(name, value) G.cvars[name] = value end }
	G.reloads = 0
	function ReloadUI() G.reloads = G.reloads + 1 end
	local function Art(parent, name)
		local t = parent:CreateTexture(nil, "BACKGROUND")
		t:SetTexture("Blizzard")
		if name then _G[name] = t end
		return t
	end
	function G.artButton(name, parent)
		local button = W.CreateFrame("Button", name, parent)
		button.art = { Art(button), Art(button), Art(button), Art(button) }
		for i, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
			button[get] = function() return button.art[i] end
		end
		return button
	end
	function G.chatFrame(id)
		local name = "ChatFrame" .. id
		local frame = W.CreateFrame("Frame", name, UIParent)
		function frame:SetFont(file, size, flags) self.font = { file, size, flags } end -- (answers nothing, as in the game)
		function frame:SetShadowOffset() end
		function frame:SetShadowColor() end
		for _, art in ipairs({ "Background", "TopTexture", "ButtonFrameBackground" }) do Art(frame, name .. art) end
		local at = G.place or { 10, 26, 462, 204 } -- left, bottom, width, height
		function frame:GetLeft() return at[1] end
		function frame:GetBottom() return at[2] end
		function frame:GetRight() return at[1] + at[3] end
		function frame:GetTop() return at[2] + at[4] end
		local bar = W.CreateFrame("Frame", nil, frame)
		bar.Track = W.CreateFrame("Frame", nil, bar)
		bar.Track.Thumb = W.CreateFrame("Button", nil, bar.Track)
		for _, part in ipairs({ bar.Track, bar.Track.Thumb }) do part.Begin, part.Middle, part.End = Art(part), Art(part), Art(part) end
		for _, key in ipairs({ "Back", "Forward" }) do
			bar[key] = W.CreateFrame("Button", nil, bar)
			bar[key].Texture = Art(bar[key])
		end
		frame.ScrollBar = bar
		frame.ScrollToBottomButton = G.artButton(nil, frame)
		frame.ScrollToBottomButton.Flash = Art(frame.ScrollToBottomButton)
		local box = W.CreateFrame("EditBox", name .. "EditBox", frame)
		box:SetAutoFocus(false)
		box.where = { chatType = "SAY" }
		function box:GetAttribute(key) return self.where[key] end
		function box:AddHistoryLine(line) self.history = line end
		box.SetShadowOffset, box.SetShadowColor = function() end, function() end
		Art(box, name .. "EditBoxMid")
		box.header = box:CreateFontString()
		frame.editBox = box
		local tab = W.CreateFrame("Button", name .. "Tab", UIParent)
		tab.Text = tab:CreateFontString()
		tab.fontString = tab.Text
		tab:SetNormalFontObject({ SetFont = function() end, GetFont = function() return "Fonts\\FRIZQT__.TTF", 10, "" end }) -- (as in ChatTabTemplate)
		tab.Middle, tab.ActiveMiddle, tab.glow = Art(tab), Art(tab), Art(tab)
		table.insert(CHAT_FRAMES, name)
		return frame, tab
	end
	function FCFTab_UpdateColors(tab) tab.Text:SetTextColor(1, 0.8, 0) end
	function FCF_OpenTemporaryWindow() end
	GENERAL_CHAT_DOCK = W.CreateFrame("Frame", "GeneralDockManager", UIParent)
	local dock = GENERAL_CHAT_DOCK
	dock.DOCKED_CHAT_FRAMES = {}
	dock.overflowButton = W.CreateFrame("Button", nil, dock)
	dock:SetSize(480, 26)
	function dock:GetLeft() return 8 end
	function dock:GetTop() return 260 end
	function FCF_SetChatWindowFontSize(_, frame, size) frame:SetFont("Fonts\\FRIZQT__.TTF", size, "") end
	function FCFDock_UpdateTabs()
		for _, frame in ipairs(dock.DOCKED_CHAT_FRAMES) do
			local tab = _G[frame.name .. "Tab"]
			tab.Text:SetWidth(20) -- (cut)
			tab:SetWidth(40)
			tab:SetAlpha(0.2)
			tab:Show()
		end
		dock.overflowButton:SetShown(#dock.DOCKED_CHAT_FRAMES > 5)
	end
	function G.whisper(id, name) -- a tab opens
		local frame = _G["ChatFrame" .. id] or G.chatFrame(id)
		frame.isTemporary = true
		frame:Hide() -- (not the selected one)
		_G["ChatFrame" .. id .. "Tab"].Text:SetText(name)
		frame:SetFont("x", 12, "")
		table.insert(dock.DOCKED_CHAT_FRAMES, frame)
		FCFDock_UpdateTabs()
		FCF_OpenTemporaryWindow()
		return _G["ChatFrame" .. id .. "Tab"], frame
	end
	function G.closeWhisper(id)
		for i, frame in ipairs(dock.DOCKED_CHAT_FRAMES) do if frame.name == "ChatFrame" .. id then table.remove(dock.DOCKED_CHAT_FRAMES, i) break end end
		_G["ChatFrame" .. id .. "Tab"]:Hide()
		FCFDock_UpdateTabs()
	end
	G.artButton("ChatFrameMenuButton", UIParent)
	G.artButton("ChatFrameChannelButton", UIParent)
	ChatFrameChannelButton.Icon = Art(ChatFrameChannelButton)

	local function Window(id)
		G.windows[id] = G.windows[id] or { name = "" }
		return G.windows[id]
	end
	function GetChatWindowInfo(id)
		local w = Window(id)
		return w.name, 12, 0, 0, 0, 0.4, w.shown or false, true, w.docked, false
	end
	function SetChatWindowDocked(id, position) Window(id).docked = position end
end
