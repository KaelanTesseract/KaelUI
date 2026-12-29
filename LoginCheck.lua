-- At login: if this character's addons differ from its profile, a small message offers to put that right.
-- Nothing is changed or reloaded unasked.
local K = KaelUI
local L = K.L
local State = K.State
local UI = K.UI

local message

local function Build()
	message = UI.Panel(UIParent, 460, 132, "DIALOG", "menu")
	message:SetPoint("TOP", UIParent, "TOP", 0, -140)
	message.title = UI.Text(message, "title")
	message.title:SetPoint("TOPLEFT", message, "TOPLEFT", 18, -16)
	message.text = UI.Text(message, "note", "muted")
	message.text:SetPoint("TOPLEFT", message, "TOPLEFT", 18, -46)
	message.later = UI.Button(message, L["Later"], function() message:Hide() end)
	message.later:SetWidth(130)
	message.later:SetPoint("BOTTOMLEFT", message, "BOTTOMLEFT", 18, 16)
	message.apply = UI.Button(message, L["Apply + reload"], function()
		local ok, why = State.Apply(State.DiffChanges(message.diff))
		if ok then ReloadUI() else K:Print(why) end
	end, true)
	message.apply:SetWidth(284)
	message.apply:SetPoint("BOTTOMRIGHT", message, "BOTTOMRIGHT", -18, 16)
	K.loginMessage = message
end

local function Check()
	local profile = State.Assigned()
	if not profile or KaelUIDB.addons.quiet then return end
	local diff = State.Diff(profile, State.List())
	if #diff.enable + #diff.disable == 0 then return end
	if not message then Build() end
	message.diff = diff
	message.title:SetFormattedText(L["Addons differ from \"%s\""], profile)
	message.text:SetFormattedText(L["%d to switch on, %d to switch off"], #diff.enable, #diff.disable)
	message:Show()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, _, isLogin)
	events:UnregisterEvent("PLAYER_ENTERING_WORLD")
	local guid, unasked = UnitGUID("player"), K:GetShared("unasked")
	local chars = KaelUIDB.addons.chars
	if not KaelUIDB.welcome and not (chars and chars[guid]) then unasked[guid] = true end -- (its first time with KaelUI: until it answered)
	State.SeeCharacter()
	if KaelUIDB.welcome then K.SeeNews() end -- (all of it is new to them)
	if KaelUIDB.welcome or unasked[guid] then return K:AfterCombat(function() K:Welcome() end) end
	K.Safe(K.TellNews)
	if isLogin then K:AfterCombat(Check) end -- (not after a /reload: that is often how a change was made)
end)
