-- What is bought again at vendors: something dropped here, and how many of it to carry.
local _, O = ...
local K = KaelUI
local L = K.L
local UI = K.UI

if not K:GetModule("QoL") then return end

local ROW, ROWS = 44, 14
local START = 20 -- (how many of something new)
local MOST = 9999
local list, page

local function Name(id) return C_Item.GetItemInfo(id) or "..." end

local function Held()
	local kind, id = GetCursorInfo()
	if kind == "merchant" then return GetMerchantItemID(id) end
	return kind == "item" and id or nil
end

local function Drop()
	local id = Held()
	if not id then return end
	ClearCursor()
	local wants = K:RestockList()
	for _, own in ipairs(wants) do if own.id == id then return end end
	table.insert(wants, 1, { id = id, count = START })
	page.Refresh()
end

local function Create(row)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(30, 30)
	row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.off = UI.SmallButton(row, "×", function()
		for i, own in ipairs(K:RestockList()) do if own == row.item then table.remove(K:RestockList(), i) break end end
		page.Refresh()
	end)
	row.off:SetPoint("RIGHT", row, "RIGHT", -14, 0)
	row.count = UI.Field(row, "", function(text)
		local count = tonumber(text)
		if count and not row.filling then row.item.count = math.max(0, math.min(MOST, count)) end
	end)
	row.count:SetNumeric(true)
	row.count:SetMaxLetters(4)
	row.count:SetSize(64, 28)
	row.count:SetPoint("RIGHT", row.off, "LEFT", -8, 0)
	row.name = UI.Text(row, "body")
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 44, -5)
	row.name:SetWidth(O.INNER - 180)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.note = UI.Text(row, "note", "muted")
	row.note:SetPoint("TOPLEFT", row, "TOPLEFT", 44, -24)
	row:SetScript("OnReceiveDrag", Drop)
	row:SetScript("OnClick", Drop)
end

local function Fill(row, own)
	row.icon:SetTexture(C_Item.GetItemIconByID(own.id))
	row.name:SetText(Name(own.id))
	row.note:SetText(L["You carry %d"]:format(C_Item.GetItemCount(own.id)))
	row.filling = true
	row.count:SetText(tostring(own.count))
	row.filling = false
end

O.AddTab("restock", L["Supplies to restock"], function(own)
	page = own
	local note = UI.Text(page, "note", "muted")
	note:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -44)
	note:SetWidth(O.INNER - 8)
	note:SetText(L["Drag something from your bags or from a vendor onto the field and set how many you want to carry."] .. " " .. L["Every character has a list of its own."])
	local field = CreateFrame("Button", nil, page)
	page.field = field
	field:SetSize(O.INNER, 56)
	field:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -104)
	local back = UI.Shape(field, "BACKGROUND", "button")
	back:SetAllPoints(field)
	UI.OnStyle(function() UI.Paint(back, "ink", 0.07) end)
	field.word = UI.Text(field, "body", "muted")
	field.word:SetPoint("CENTER", field, "CENTER", 0, 0)
	field.word:SetText(L["Drop an item here"])
	field:SetScript("OnReceiveDrag", Drop)
	field:SetScript("OnClick", Drop)
	local word = UI.Text(page, "body")
	word:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -174)
	word:SetText(L["Restock at vendors"])
	O.Mark(page, L["Restock at vendors"], -174)
	page.switch = O.Switch(page, function()
		local db = K:GetDB("QoL")
		db.restock = not db.restock
		page.Refresh()
	end)
	page.switch:SetPoint("TOPRIGHT", page, "TOPRIGHT", -2, -177)
	list = O.List(page, O.INNER + 8, ROWS, ROW, Create, Fill)
	page.list = list
	list:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -212)
	page.none = UI.Text(page, "note", "muted")
	page.none:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -216)
	page.none:SetText(L["Nothing here yet."])
	function page.Refresh()
		page.switch.Set(K:GetDB("QoL").restock and "on" or "off")
		list.items = K:RestockList()
		page.none:SetShown(#list.items == 0)
		list.Refresh()
	end
	-- (Names not known yet come later.)
	page:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	page:SetScript("OnEvent", function() if page:IsVisible() then page.Refresh() end end)
end)
