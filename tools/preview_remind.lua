-- For tools/preview.lua: the reminder of missing buffs; remind-choose: what to be reminded of.
return function(G, K, B, look)
	G.class = "PRIEST"
	B.ReadBook()
	K:GetDB("Remind").names = look ~= "bare"
	if look == "bare" then look = "icons" end
	K:GetDB("Remind").look = look == "choose" and "icons" or look
	K:RedrawRemind()
	K:ShowRemindExample()
	if look == "choose" then K:ChooseReminders() end
	for i, b in ipairs(B.buttons) do b.icon:SetColorTexture(0.2 + i * 0.15, 0.35, 0.55 - i * 0.1, 1) b.icon.texture = nil end
	for i, r in ipairs(B.rows or {}) do r.icon:SetColorTexture(0.2 + i * 0.08, 0.35, 0.5, 1) r.icon.texture = nil end
	assert(#G.errors == 0, G.errors[1])
end
