-- At a vendor, if wanted: sell the grey things and have everything repaired. Both are off until switched on.
local _, Q = ...
local K = KaelUI
local L = K.L
local Coins = K.UI.Coins

local function AtVendor()
	local db = K:GetDB("QoL")
	if db.sell and C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() > 0 then
		local worth = K:JunkWorth()
		C_MerchantFrame.SellAllJunkItems()
		K:Print(L["Junk sold for %s."]:format(Coins(worth)))
	end
	if db.repair and CanMerchantRepair() then
		local cost, needed = GetRepairAllCost()
		if not needed or cost <= 0 then return end
		if cost > GetMoney() then return K:Print(L["Not enough money to repair everything (%s)."]:format(Coins(cost))) end
		RepairAllItems()
		K:Print(L["Everything repaired for %s."]:format(Coins(cost)))
	end
end

K:RegisterModule("QoL", {
	defaults = { sell = false, repair = false, quests = false, films = false, flights = false, view = "line", back = "windows", best = false, invites = false, raise = false, duels = false, wear = false,
		loot = false, restock = false, errors = false, pictures = false, layerLeave = true },
	OnEnable = function()
		local db, bags = K:GetDB("QoL"), K:GetDB("Bags")
		for _, key in ipairs({ "sell", "repair" }) do -- (both used to be settings of the bags)
			if rawget(bags, key) then db[key] = true end
			bags[key] = nil
		end
		local watch = CreateFrame("Frame")
		watch:RegisterEvent("MERCHANT_SHOW")
		watch:SetScript("OnEvent", function() K.Safe(AtVendor) end)
		Q.CreateFlight()
		Q.CreateWear()
		Q.Start()
	end,
})

function K:RedrawHelpers() Q.DrawWear() end
