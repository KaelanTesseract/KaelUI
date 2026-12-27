-- What a picture of the game's is, told by its name (atlas or file): the first rule that fits counts.
local _, M = ...

-- What is done with it: "keep", "hide", "grey" (its shape in our greys), or a piece of a button, tab, field ... that is
-- hidden while its frame gets ours (see Pieces.lua).
local RULES = {
	{ "hide", "^[_!]?ui%-frame%-[%a_!]*corner", "^ui%-frame%-portrait", "transfer%-panel%-background" }, -- (before "portrait")
	-- Signs on buttons: light, so they can be read.
	{ "mark", "spellbookicon%-", "sortarrow", "squarebuttontextures", "common%-dropdown%-a%-button", "redbutton%-expand", "redbutton%-condense", "redbutton%-minicondense",
		"redbutton%-plus", "moneyframe/arrow", "collapseexpand", "^bag%-arrow", "listexpand", "categorybutton%-arrow", "morearrow", "ui%-checkbox%-check", "^checkmark%-minimal" },
	{ "chosen", "%-select$", "%-selected", "row%-select", "selectedarrow" },
	-- Pictures that say something stay.
	{ "keep", "tab%-highlight", "^interface/icons/", "^interface/addons/", "portrait", "emblem", "tabard", "roleicon", "moneyicon", "flag", "raidtargeting",
		"questtypeicon", "talents%-node", "talents%-background", "dressingroom", "statusbar", "fill", "skills%-bar$", "healthbar", "createcharacter%-class",
		"charactercreate%-classes", "classicon", "groupfinder%-background%-", "background%-dungeon", "model%-bg", "voicechat", "battlenet%-status",
		"%-icon$", "%-icon%-", "icons$", "availablequesticon", "checkmark", "readycheck", "help%-i$", "leadericon", "tradeframe%-highlight", "achievement%-shields", "stat%-bar%-white",
		"questionmark" },
	-- Pieces.
	{ "close", "redbutton%-exit", "redbutton%-highlight" },
	{ "grey", "bluemenu%-main", "bluemenu%-ring", "calendarbackground", "calendareventbackground", "divider$", "divider%-", "barborder", "progressbar%-border", "questitemnameframe", "ui%-button%-borders", "itemheaderframe",
		"ring%-gold", "ring%-blue", "emblemborder", "emptyslot", "quickslot", "square%-box", "skillbar%-frame", "skillbar%-bg", "ui%-achievement%-borders", "comparisonheader",
		"tabardframe.*frame$", "noteframe", "slot%-frame", "auctionpost%-", "castingbar%-frame", "groupfinder%-button%-cover", "progressbar%-frame" },
	{ "button", "ui%-panel%-button", "redbutton", "ui%-dialogbox%-button", "dialogbox%-goldbutton", "silver%-?button", "goldframe%-button", "common%-button%-tertiary",
		"common%-dropdown%-textholder", "common%-dropdown%-b%-button", "columntabs" },
	{ "tab", "uiframe%-tab", "uiframe%-activetab", "ui%-achievement%-header%-tab", "minimaltab" },
	{ "field", "common%-search%-border", "common%-input%-border", "ui%-inputfield", "chatinputborder", "filterborder" },
	{ "check", "ui%-checkbox%-up", "ui%-checkbox%-down", "ui%-checkbox%-highlight", "^checkbox%-minimal" },
	{ "thumb", "scrollbar.*thumb", "scrollbar%-knob" },
	{ "track", "scrollbar" },
	-- Frames and grounds.
	{ "hide", "^[_!]?ui%-frame", "^[_!]?uiframe", "background%-rock", "background%-marble", "dialog%-border", "ui%-dialogbox", "options_innerframe", "diamondmetal", "diamonddialogbox", "streaks",
		"parchment", "parchement", "innershadow", "bluemenu", "goldborder", "macropopup", "horizontalbar$", "talentframe%-parts", "metalborder", "woodborder", "watermark",
		"achievement%-achievementbackground", "rightddlinset", "achievement%-header$", "guildbankframe/corners", "guildbankframe/verttile", "guildbankframe/horiztile",
		"guildvaultbg", "tabnameborder", "calendarframe_", "calendarshadows", "spellbook%-page", "spellbook%-background", "spellbook%-corner", "spec%-background",
		"professions%-book%-", "profession%-background", "professions%-background", "auctionhouse%-background", "auctionhouse%-selltab", "itemsocketingframe", "ui%-itemsockets?$",
		"questlog%-main%-background", "questlog%-frame", "questdetailsbackgrounds", "questlog%-reward", "mapquestlog", "mapcornershadow", "communities%-widebackground",
		"guildinspect", "character%-info%-general%-bg", "character%-info%-stat", "character%-panel%-background", "char%-paperdoll%-parts", "legacy%-tree%-frame%-background", "legacy%-challenge%-bg",
		"rewards%-tracker%-background", "ui%-stables%-.*%-bg", "wood%-topper", "pet%-list%-bg", "collections%-background", "mountjournal%-bg", "campcollection%-bg",
		"friends%-frame%-.*bg$", "friendsframe%-onlinedivider", "questpaper", "lfg%-bluebg", "groupfinder%-background$", "ui%-achievement%-parchment", "moneyframe" },
}

local known = {} -- name -> what to do (or false)
local LOW = { BACKGROUND = true, BORDER = true }
function M.Low(layer) return LOW[layer] or false end

-- layer: a ground nobody knows by name turns grey, so nothing brown is left.
function M.Rule(name, layer)
	local what = known[name]
	if what == nil then
		what = false
		for _, rule in ipairs(RULES) do
			for i = 2, #rule do
				if name:find(rule[i]) then what = rule[1]; break end
			end
			if what then break end
		end
		known[name] = what
	end
	if what then return what ~= "keep" and what or nil end
	return LOW[layer] and "grey" or nil
end

-- A picture's name in small letters, with "/" (nothing: a plain colour, or a picture with only a number).
function M.NameOf(texture)
	local name = texture:GetAtlas()
	if type(name) ~= "string" or name == "" then name = texture:GetTextureFilePath() end
	if type(name) ~= "string" or name == "" then return end
	return (name:lower():gsub("\\", "/"):gsub("%.[bt][lg][pa]$", ""))
end
