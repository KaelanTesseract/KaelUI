-- The trainer for the tests. G.lessons[i] = { name, state, cost, level, kind, rank, craft, skill = { name, rank, has }, abilities = { { name, has } } }
return function(G)
	local W = G.W
	G.lessons, G.lessonFilter, G.trainerType, G.trainPoints = {}, { available = true, unavailable = true, used = false }, 0, { 10, 4 }
	local function shown() local t = {} for _, own in ipairs(G.lessons) do if G.lessonFilter[own[2]] then t[#t + 1] = own end end return t end
	Enum.TrainerType = { General = 0, TalentsObsolete = 1, Tradeskills = 2, Pet = 3 }
	C_Trainer = { GetTrainerType = function() return G.trainerType end }
	C_PetInfo = C_PetInfo or {}
	C_PetInfo.GetPetTrainingPoints = function() return G.trainPoints[1], G.trainPoints[2] end
	function GetNumTrainerServices() return #shown() end
	function GetTrainerServiceInfo(i) local own = shown()[i] return own[1], own[2], 8000 + i, own[4] or 0, own[6] or "", own[5] or "" end
	function GetTrainerServiceStepIndex() return nil end
	function GetTrainerServiceCost(i) local own = shown()[i] return own[3], own[7] or false end
	function GetTrainerServiceSkillReq(i) local skill = shown()[i].skill if skill then return unpack(skill) end end
	function GetTrainerServiceNumAbilityReq(i) return #(shown()[i].abilities or {}) end
	function GetTrainerServiceAbilityReq(i, n) return unpack(shown()[i].abilities[n]) end
	function GetTrainerServiceTypeFilter(kind) return G.lessonFilter[kind] end
	function SetTrainerServiceTypeFilter(kind, on) assert(type(on) == "boolean") G.lessonFilter[kind] = on W.fireEvent("TRAINER_UPDATE") end
	function GetTrainerTradeskillRankValues() if G.lessonRank then return unpack(G.lessonRank) end return 0, 0, 0 end
	function BuyTrainerService(i)
		local own = shown()[i]
		G.calls[#G.calls + 1] = "learn " .. own[1]
		if G.refuse then return end
		assert(own[2] == "available" and own[3] <= G.money, "can't be learned")
		own[2], G.money = "used", G.money - own[3]
		W.fireEvent("TRAINER_UPDATE")
	end
	function GameTooltip:SetTrainerService(i) G.tip = { "lesson " .. i } end
	local close = HideUIPanel
	function HideUIPanel(frame) if frame == ClassTrainerFrame then assert(not G.combat, "closed in a fight") frame:Hide() else close(frame) end end
	function G.openTrainer()
		if not ClassTrainerFrame then
			ClassTrainerFrame = W.CreateFrame("Frame", "ClassTrainerFrame", UIParent)
			ClassTrainerFrame:Hide()
			W.fireEvent("ADDON_LOADED", "Blizzard_TrainerUI")
		end
		ClassTrainerFrame:Show()
		G.tick()
	end
end
