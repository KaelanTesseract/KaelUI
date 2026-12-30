-- The module's start: each window is dressed when it shows, and looked at again when it may have changed.
local _, M = ...
local K = KaelUI

M.skip = setmetatable({}, { __mode = "k" }) -- (frames the walk leaves alone)
M.bare = setmetatable({}, { __mode = "k" })
M.open = {} -- the dressed windows that are shown

function M.DB() return K:GetDB("Skins") end

local taken = {}
local watch = CreateFrame("Frame")

local function Shown(frame)
	M.open[frame] = true
	watch:RegisterEvent("GLOBAL_MOUSE_UP")
	K.Safe(M.Dress, frame)
	M.Soon(frame)
end
local function Gone(frame)
	M.open[frame] = nil
	if next(M.open) == nil then watch:UnregisterEvent("GLOBAL_MOUSE_UP") end
end

-- The map in our own window needs no other ground.
local function Elsewhere(name)
	return name == "WorldMapFrame" and K:GetModule("Windows") and (K:GetDB("Windows") or {}).map ~= "game"
end

function M.Take()
	local db = M.DB()
	M.TakeGuests()
	K.Safe(M.TakeWrits)
	M.TakeMenus()
	for _, window in ipairs(M.LIST) do
		for i = 3, #window do
			local frame = db[window[1]] and not taken[window[i]] and not Elsewhere(window[i]) and _G[window[i]]
			if frame and frame.HookScript and not frame:IsForbidden() then
				taken[window[i]] = true
				M.bare[frame] = M.BARE[window[i]]
				-- (The map itself: hundreds of pins with pictures of their own.)
				if frame.ScrollContainer then M.skip[frame.ScrollContainer] = true end
				local own = M.OWN[window[i]] -- (dressed by hand)
				local Show = own and function() K.Safe(own, frame) end or Shown
				frame:HookScript("OnShow", Show)
				if not own then frame:HookScript("OnHide", Gone) end
				if frame:IsShown() then Show(frame) end
			end
		end
	end
end

watch:SetScript("OnEvent", function(_, event)
	if event == "ADDON_LOADED" then return K.Safe(M.Take) end
	for frame in pairs(M.open) do M.Soon(frame) end
end)

function K:SkinList() return M.LIST end
-- Undressing needs the interface to load anew: the game's own pictures are only hidden, some for good.
function K:SkinChanged() M.Take() end

local defaults = {}
for _, window in ipairs(M.LIST) do defaults[window[1]] = true end
K:RegisterModule("Skins", {
	defaults = defaults,
	OnEnable = function()
		watch:RegisterEvent("ADDON_LOADED")
		watch:RegisterEvent("ITEM_TEXT_READY")
		M.Take()
	end,
	OnStyle = function() M.Repaint() end,
})
