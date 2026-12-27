-- The menus of the right mouse button and those under the game's choices. The game lends their pictures and words from a common
-- stock and sets them back when a menu closes, so ours are put on anew each time. Nothing is added to a menu and none of its own
-- functions is called: in it are things only the game may do (focus, group).
local _, M = ...
local K = KaelUI
local UI, Style = K.UI, K.Style

local AGAIN = 0.05 -- (seconds: a list that is scrolled, a tick that is set)

local open = {} -- the menus that are shown
local plain = UIParent:CreateFontString() -- (its methods: a menu's words have some of their own)

local PICTURES = {
	{ "titlehighlight", function(texture)
		local r, g, b = Style.Color("ink")
		texture:SetColorTexture(r, g, b, 0.10)
		texture:SetBlendMode("BLEND")
	end },
	{ "tooltipdivider", "ink", 0.3 },
	{ "chatframeexpandarrow", "muted", 1 },
	{ "common%-dropdown%-tick", "ink", 0.6 },
	{ "common%-dropdown%-icon", "highlight", 1 },
	{ "scrollbar", "ink", 0.5 },
}

local function Picture(texture)
	local name = M.NameOf(texture)
	if not name then return end
	for _, rule in ipairs(PICTURES) do
		if name:find(rule[1]) then
			if type(rule[2]) == "function" then return rule[2](texture) end
			texture:SetDesaturated(true)
			return UI.Paint(texture, rule[2], rule[3])
		end
	end
end

local function Words(text)
	local file, size, flags = plain.GetFont(text)
	if file ~= Style.File("text") and type(size) == "number" and size > 5 then Style.Face(text, size, flags, plain.SetFont) end
	local r, g, b = plain.GetTextColor(text)
	if issecretvalue(r) then return end
	if r > 0.9 and g > 0.7 and g < 0.9 and b < 0.2 then -- (gold: a heading)
		plain.SetTextColor(text, Style.Color("muted"))
	elseif r > 0.85 and g > 0.85 and b > 0.85 then
		plain.SetTextColor(text, Style.Color("ink"))
	end -- (what has a colour of its own, a name, a quality, keeps it)
end

local Walk
local function Regions(...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region:IsObjectType("Texture") then Picture(region) elseif region:IsObjectType("FontString") then Words(region) end
	end
end
local function Children(...)
	for i = 1, select("#", ...) do Walk((select(i, ...))) end
end
function Walk(frame)
	if frame:IsForbidden() or not frame:IsShown() then return end
	if not frame:IsObjectType("EditBox") then Regions(frame:GetRegions()) end
	Children(frame:GetChildren())
end

local watch = CreateFrame("Frame")
watch:Hide()
watch:SetScript("OnUpdate", function(self, elapsed)
	self.wait = (self.wait or 0) - elapsed
	if self.wait > 0 then return end
	self.wait = AGAIN
	for menu in pairs(open) do
		if menu:IsShown() then K.Safe(Walk, menu) else open[menu] = nil end
	end
	if next(open) == nil then self:Hide() end
end)

-- The ground is the only picture there when a menu has just been made.
local function Ground(menu)
	for _, region in ipairs({ menu:GetRegions() }) do
		local name = region:IsObjectType("Texture") and M.NameOf(region)
		if name and name:find("common%-dropdown%-.*bg") then
			UI.Lend(region, "card")
			UI.Paint(region, "menu", 0.97)
			region:SetAlpha(1)
			region:ClearAllPoints()
			region:SetPoint("TOPLEFT", menu, "TOPLEFT", -4, 2)
			region:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", 4, 5)
		end
	end
	open[menu] = true
	watch.wait = 0 -- (this very frame, before it is seen)
	watch:Show()
end

local taken
function M.TakeMenus()
	if taken or not M.DB().menus then return end
	taken = true
	for _, style in ipairs({ "MenuStyle1Mixin", "MenuStyle2Mixin" }) do
		if _G[style] then hooksecurefunc(_G[style], "Generate", function(menu) if M.DB().menus then K.Safe(Ground, menu) end end) end
	end
end
