local _, WildMaps = ...
local ICON = WildMaps:GetAddonIcon()
local DEFAULT_WIDTH = 680
local DEFAULT_HEIGHT = 480
local MIN_WIDTH = 540
local PREVIEW_DIR = "Interface\\AddOns\\WildMaps\\media\\previews\\"
local ADDED_0927 = "2026-09-27"
local ADDED_0928 = "2026-09-28"
local ADDED_1003 = "2026-10-03"
local ADDED_1004 = "2026-10-04"
local ADDED_1017 = "2026-10-17"
local ADDED_1019 = "2026-10-19"
local ADDED_1022 = "2026-10-22"
local ADDED_1104 = "2026-11-04"
local ADDED_1202 = "2026-12-02"
local SHARED_KEYS = {"DUNGEONWORLDMAPPINS", "MEETINGSTONEWORLDMAPPINS", "DUNGEONMINIMAPPINS", "MEETINGSTONEMINIMAPPINS", "INSTANCEMAPTOOLBAR", "INSTANCEMAPGROUPLIST", "INSTANCEPINS_BOSS", "INSTANCEPINS_PATROL", "INSTANCEPINS_ROUTE", "INSTANCEPINS_ROUTEFULL", "INSTANCEPINS_ITEM", "INSTANCEPINS_QUEST", "INSTANCEPINS_ENTRANCE", "INSTANCEPINS_LEVEL", "INSTANCEPLAYERPOS", "INSTANCEGROUPPOS", "BOSSDRAGONS", "BOSSRAREDRAGONS", "RAREALERT_DUNGEON", "RAREALERT_WORLD"}
local function SharedDefault(key)
	if key == "DESIGN" then return "modern" end

	return key ~= "BOSSDRAGONS" and key ~= "BOSSRAREDRAGONS" and key ~= "RAREALERT_WORLD" and key ~= "INSTANCEPINS_ROUTEFULL"
end
local maset = nil
if WildMaps.RegisterInstancePinScale ~= nil then WildMaps:RegisterInstancePinScale(function() return MAUTTAB end) end
local sharedCheckboxes = {}
local cvarCheckboxes = {}
local guildCheckboxes = {}
local optionCheckboxes = {}
local styleControls = {}
local Appearance = {}
local Preset = {}
Preset.LIST = {
	{
		["key"] = "CLASSIC",
		["label"] = "LID_PRESETCLASSIC",
		["desc"] = "LID_PRESETCLASSICDESC",
		["oneMap"] = false,
		["mapStyle"] = "MAP",
		["cityStyle"] = "MAP",
		["reveal"] = false,
		["simple"] = false,
		["fade"] = false,
		["widgets"] = {
			["COORDSWIDGET"] = true,
			["TOOLTIPWIDGET"] = true,
			["TOGGLEWIDGET"] = false,
			["NOTIFYWIDGET"] = false,
			["MAPSETTINGSWIDGET"] = false,
			["PARTYWIDGET"] = false,
			["PLAYERWIDGET"] = false
		},
		["pins"] = {
			["WORLDMAPPINS"] = false,
			["DUNGEONWORLDMAPPINS"] = true,
			["FLIGHTWORLDMAPPINS"] = true,
			["VESSELWORLDMAPPINS"] = false,
			["MEETINGSTONEWORLDMAPPINS"] = false,
			["CROSSINGWORLDMAPPINS"] = false,
			["TOWNPOIS"] = false,
			["CAPITALPOIS"] = false,
			["QUESTGIVERWORLDMAPPINS"] = true,
			["QUESTTURNINWORLDMAPPINS"] = false,
			["GUILDMEMBERPINS"] = true,
			["FRIENDMEMBERPINS"] = false,
			["COMMUNITYMEMBERPINS"] = false,
			["LIBRARYBOOKWORLDMAPPINS"] = false,
			["PROFESSIONWORLDMAPPINS"] = false,
			["DARKMOONWORLDMAPPINS"] = false,
			["NPCSERVICEWORLDMAPPINS"] = false,
			["CONVERGENCEWORLDMAPPINS"] = false
		},
		["pinAzeroth"] = {
			["FLIGHTWORLDMAPPINS"] = false,
			["GUILDMEMBERPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true
		}
	},
	{
		["key"] = "RETAIL",
		["label"] = "LID_PRESETRETAIL",
		["desc"] = "LID_PRESETRETAILDESC",
		["oneMap"] = false,
		["mapStyle"] = "MAP",
		["cityStyle"] = "MAP",
		["reveal"] = true,
		["simple"] = false,
		["zoom"] = true,
		["fade"] = true,
		["zoneLevels"] = true,
		["widgets"] = {
			["COORDSWIDGET"] = true,
			["TOOLTIPWIDGET"] = true,
			["TOGGLEWIDGET"] = true,
			["NOTIFYWIDGET"] = true,
			["MAPSETTINGSWIDGET"] = false,
			["PARTYWIDGET"] = false,
			["PLAYERWIDGET"] = false
		},
		["pins"] = {
			["WORLDMAPPINS"] = true,
			["DUNGEONWORLDMAPPINS"] = true,
			["FLIGHTWORLDMAPPINS"] = true,
			["MEETINGSTONEWORLDMAPPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true,
			["QUESTTURNINWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["FRIENDMEMBERPINS"] = true,
			["COMMUNITYMEMBERPINS"] = true,
			["LIBRARYBOOKWORLDMAPPINS"] = true,
			["PROFESSIONWORLDMAPPINS"] = true,
			["DARKMOONWORLDMAPPINS"] = true,
			["NPCSERVICEWORLDMAPPINS"] = true,
			["CONVERGENCEWORLDMAPPINS"] = true,
			["VESSELWORLDMAPPINS"] = false,
			["CROSSINGWORLDMAPPINS"] = false,
			["TOWNPOIS"] = false,
			["CAPITALPOIS"] = false
		},
		["pinAzeroth"] = {
			["FLIGHTWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true
		}
	},
	{
		["key"] = "ONEMAP",
		["label"] = "LID_PRESETONEMAP",
		["desc"] = "LID_PRESETONEMAPDESC",
		["oneMap"] = true,
		["mapStyle"] = "MIXED",
		["cityStyle"] = "MIXED",
		["reveal"] = true,
		["zoom"] = true,
		["fade"] = true,
		["zoneLevels"] = true,
		["widgets"] = {
			["COORDSWIDGET"] = true,
			["TOOLTIPWIDGET"] = true,
			["TOGGLEWIDGET"] = true,
			["NOTIFYWIDGET"] = true,
			["MAPSETTINGSWIDGET"] = true,
			["PARTYWIDGET"] = true,
			["PLAYERWIDGET"] = false
		},
		["pins"] = {
			["WORLDMAPPINS"] = true,
			["VESSELWORLDMAPPINS"] = true,
			["DUNGEONWORLDMAPPINS"] = true,
			["MEETINGSTONEWORLDMAPPINS"] = true,
			["FLIGHTWORLDMAPPINS"] = true,
			["CROSSINGWORLDMAPPINS"] = true,
			["TOWNPOIS"] = true,
			["CAPITALPOIS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true,
			["QUESTTURNINWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["FRIENDMEMBERPINS"] = true,
			["COMMUNITYMEMBERPINS"] = true,
			["LIBRARYBOOKWORLDMAPPINS"] = true,
			["PROFESSIONWORLDMAPPINS"] = true,
			["DARKMOONWORLDMAPPINS"] = true,
			["NPCSERVICEWORLDMAPPINS"] = true,
			["CONVERGENCEWORLDMAPPINS"] = true
		},
		["pinAzeroth"] = {
			["FLIGHTWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true
		}
	}
}

function Preset.MarkWhatsNewSeen()
	if maset == nil or type(MAUTTAB) ~= "table" then return end
	MAUTTAB.WHATSNEW = MAUTTAB.WHATSNEW or {}
	MAUTTAB.WHATSNEW.seen = MAUTTAB.WHATSNEW.seen or {}
	local since = "2026-11-13"
	for _, element in ipairs(maset.elements or {}) do
		if element.settingLabel and not element.isCategory and not element.hidden and element.whatsNew ~= false then
			local added = element.added
			if type(added) == "number" then added = date("%Y-%m-%d", added) end
			if type(added) == "string" and added:match("^%d%d%d%d%-%d%d%-%d%d$") and added >= since then
				local id = tostring(element.added) .. ":" .. element.settingLabel
				if element.frame and element.frame.slider and element.keywords and element.keywords ~= "" then id = id .. ":" .. element.keywords end
				local category = element.category
				local visible = true
				while category do
					if category.hidden then
						visible = false
						break
					end

					id = (category.settingLabel or category.key) .. ":" .. id
					category = category.category
				end

				if visible then MAUTTAB.WHATSNEW.seen[id] = true end
			end
		end
	end
end

function Preset.FindByKey(key)
	for _, entry in ipairs(Preset.LIST) do
		if entry.key == key then return entry end
	end

	return Preset.LIST[2] or Preset.LIST[1]
end

function WildMaps:SetModuleEnabled(key, enabled)
	if key == nil then return end
	local val = enabled == true
	MAUTTAB = MAUTTAB or {}
	if key == "INSTANCEMAPS" then
		if WildMaps.nativeInstanceMaps then
			WildMaps:SetMapOption("DUNGEONMAPS", val)
			WildMaps:SetMapOption("RAIDMAPS", val)
		else
			WildMaps:SetMapOption("SHOWINSTANCEMAPS", val, function()
				if not WildMaps:IsInstanceMapEnabled() and WildMaps:IsInstanceMapShown() then WildMaps:ToggleInstanceMap() end
			end)
		end
	elseif key == "RAREALERTS" then
		if val then
			if not WildMaps:IsModuleEnabled("RAREALERTS") then WildMaps:SetSharedOption("RAREALERT_DUNGEON", true) end
		else
			WildMaps:SetSharedOption("RAREALERT_DUNGEON", false)
			WildMaps:SetSharedOption("RAREALERT_WORLD", false)
			if WildMaps.RareAlert ~= nil then WildMaps.RareAlert:Hide() end
		end
	elseif key == "GATHERNODES" then
		WildMaps:SV(MAUTTAB, "GATHERNODEMINIMAPICONS", val)
		if WildMaps.RefreshGatherNodes then WildMaps:RefreshGatherNodes() end
	else
		WildMaps:SV(MAUTTAB, "MOD_" .. key, val)
		if maset ~= nil and maset.SyncModuleToggle ~= nil then
			maset:SyncModuleToggle(key, WildMaps:IsModuleEnabled(key))
		end
		if key == "MAPWINDOW" then
			if WildMaps.RefreshWorldMapFrame then WildMaps:RefreshWorldMapFrame() end
			if WildMaps.RefreshSimpleMapFrame then WildMaps:RefreshSimpleMapFrame() end
			if WildMaps.OnOneMapChanged then WildMaps:OnOneMapChanged() end
			if WildMaps.RefreshReveal then WildMaps:RefreshReveal() end
			if WildMaps.RefreshDiscoveryAreas then WildMaps:RefreshDiscoveryAreas() end
			if WildMaps.RefreshCoords then WildMaps:RefreshCoords() end
			if WildMaps.RefreshZoneInfo then WildMaps:RefreshZoneInfo() end
		elseif key == "MAPICONS" or (WildMaps.PinVisibility ~= nil and WildMaps.PinVisibility.parentModules[key] == "MAPICONS") then
			if WildMaps.RefreshPins then WildMaps:RefreshPins() end
			if WildMaps.RefreshTransports then WildMaps:RefreshTransports() end
			if WildMaps.RefreshAreaPOIs then WildMaps:RefreshAreaPOIs() end
			if WildMaps.RefreshLibraryBooks then WildMaps:RefreshLibraryBooks() end
			if WildMaps.RefreshProfessionLocations then WildMaps:RefreshProfessionLocations() end
			if WildMaps.RefreshDarkmoonFaire then WildMaps:RefreshDarkmoonFaire() end
			if WildMaps.RefreshNpcServices then WildMaps:RefreshNpcServices() end
			if WildMaps.RefreshGatherNodes then WildMaps:RefreshGatherNodes() end
			if WildMaps.RefreshQuestGivers then WildMaps:RefreshQuestGivers() end
			if WildMaps.RefreshQuestTurnIns then WildMaps:RefreshQuestTurnIns() end
			if WildMaps.RefreshPinToggles then WildMaps:RefreshPinToggles() end
			if key == "MAPICONS" then Appearance.Sync() end
		elseif key == "NAVIGATION" then
			if WildMaps.UpdateWaypointPinBadge then WildMaps:UpdateWaypointPinBadge() end
		elseif key == "SOCIAL" then
			if WildMaps.RefreshPartyMembers then WildMaps:RefreshPartyMembers() end
			if WildMaps.RefreshGuildMembers then WildMaps:RefreshGuildMembers() end
			if WildMaps.RefreshFriendMembers then WildMaps:RefreshFriendMembers() end
			if WildMaps.RefreshCommunityMembers then WildMaps:RefreshCommunityMembers() end
			if WildMaps.RefreshCustomMarkers then WildMaps:RefreshCustomMarkers() end
			if WildMaps.RefreshPinToggles then WildMaps:RefreshPinToggles() end
		elseif key == "BATTLEFIELDMAP" then
			if WildMaps.RefreshBattlefieldMap then WildMaps:RefreshBattlefieldMap() end
		end
	end

	if maset ~= nil and maset.SyncModuleToggle ~= nil then
		maset:SyncModuleToggle(key, WildMaps:IsModuleEnabled(key))
	end
end

function Appearance.Sync()
	if Appearance.modeCards ~= nil then
		Appearance.modeCards:SetValue(WildMaps:GetConfig("ONEMAP", true) and "ONEMAP" or "ZONES")
	end

	if Appearance.frameCards ~= nil then
		Appearance.frameCards:SetValue(WildMaps:GetConfig("WORLDMAPSIMPLE", false) and "SIMPLE" or "STANDARD")
	end

	if Appearance.styleCards ~= nil then
		Appearance.styleCards:SetValue(WildMaps:GetMapStyleOption("MAPSTYLE"))
	end

	if Appearance.cityStyleCards ~= nil then
		Appearance.cityStyleCards:SetValue(WildMaps:GetMapStyleOption("CITYMAPSTYLE"))
	end

	if Appearance.moduleGrid ~= nil then
		Appearance.moduleGrid:Refresh()
	end

	if Appearance.mapIconsGrid ~= nil then
		Appearance.mapIconsGrid:Refresh()
	end

	if maset ~= nil and maset.moduleCategories ~= nil then
		for key, header in pairs(maset.moduleCategories) do
			if header.SetModuleEnabled ~= nil then header:SetModuleEnabled(WildMaps:IsModuleEnabled(key), true) end
		end
	end
end

function WildMaps:OpenMapEditMode()
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, "EDITMODETIPSHOWN", true)
	if WildMaps.HideUIHelpTip ~= nil then WildMaps:HideUIHelpTip("WildMapsEditMode") end
	if maset ~= nil and maset:IsShown() then maset:Hide() end
	if WorldMapFrame ~= nil and not WorldMapFrame:IsShown() and (InCombatLockdown == nil or not InCombatLockdown()) then
		if ToggleWorldMap ~= nil then
			pcall(ToggleWorldMap)
		elseif ShowUIPanel ~= nil then
			pcall(ShowUIPanel, WorldMapFrame)
		else
			WorldMapFrame:Show()
		end
	end

	if WildMaps.SetMapEditMode ~= nil then
		C_Timer.After(0, function()
			if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then WildMaps:SetMapEditMode(true) end
		end)
	end
end

function Preset.Apply(entry, overrides)
	if entry == nil then return end
	MAUTTAB = MAUTTAB or {}
	if MAUTTAB["PRESETSHOWN"] == false then Preset.MarkWhatsNewSeen() end
	WildMaps:SV(MAUTTAB, "PRESETSHOWN", true)
	WildMaps:SV(MAUTTAB, "MAPPRESET", entry.key)
	local useOneMap = overrides and overrides.oneMap ~= nil and overrides.oneMap or (entry.oneMap == true)
	if (useOneMap or entry.zoom ~= nil) and WildMaps.IsWorldMapWheelZoomAvailable and WildMaps:IsWorldMapWheelZoomAvailable() then
		WildMaps:SetMapOption("WORLDMAPZOOM", useOneMap or entry.zoom == true)
	end

	WildMaps:SetOneMapEnabled(useOneMap)
	local mapStyle = overrides and overrides.mapStyle or entry.mapStyle
	local cityStyle = overrides and overrides.mapStyle or entry.cityStyle
	WildMaps:SetMapStyleOption("MAPSTYLE", mapStyle)
	WildMaps:SetMapStyleOption("CITYMAPSTYLE", cityStyle)
	if WildMaps:HasRevealData() and entry.reveal ~= nil then
		WildMaps:SetMapOption(
			"REVEALMAP",
			entry.reveal == true,
			function()
				WildMaps:RefreshReveal()
				WildMaps:RefreshZoneDetail()
			end
		)
	end

	local useSimple = overrides and overrides.simple ~= nil and overrides.simple or entry.simple
	if useSimple ~= nil and WildMaps.IsSimpleMapFrameAvailable and WildMaps:IsSimpleMapFrameAvailable() then
		WildMaps:SetMapOption("WORLDMAPSIMPLE", useSimple == true, function() WildMaps:RefreshSimpleMapFrame() end)
	end

	if entry.fade ~= nil then WildMaps:SetMapOption("WORLDMAPFADE", entry.fade == true, function() WildMaps:RefreshWorldMapFrame() end) end
	if entry.zoneLevels ~= nil then WildMaps:SetMapOption("ZONELEVELS", entry.zoneLevels == true) end
	for key, shown in pairs(entry.widgets or {}) do
		WildMaps:SV(MAUTTAB, key .. "_SHOWN", shown == true)
	end

	for key, enabled in pairs(entry.pins or {}) do
		WildMaps:SetMapOption(key .. "_ENABLED", enabled == true)
	end

	for key, azeroth in pairs(entry.pinAzeroth or {}) do
		if key == "GUILDMEMBERPINS" then
			WildMaps:SV(MAUTTAB, "GUILDMEMBERPINS_ZONE", true)
			WildMaps:SV(MAUTTAB, "GUILDMEMBERPINS_AZEROTH", azeroth == true)
			WildMaps:SetGuildOption("GUILDMEMBERPINS", true)
		else
			WildMaps:SV(MAUTTAB, key, true)
			if WildMaps.SetPinAzerothShown ~= nil then WildMaps:SetPinAzerothShown(key, true, azeroth == true) end
		end
	end

	if WildMaps.RefreshMapEditElements ~= nil then WildMaps:RefreshMapEditElements() end
	if WildMaps.RefreshCoords ~= nil then WildMaps:RefreshCoords() end
	if WildMaps.RefreshPins ~= nil then WildMaps:RefreshPins() end
	if WildMaps.RefreshTransports ~= nil then WildMaps:RefreshTransports() end
	if WildMaps.RefreshAreaPOIs ~= nil then WildMaps:RefreshAreaPOIs() end
	if WildMaps.RefreshQuestGivers ~= nil then WildMaps:RefreshQuestGivers() end
	if WildMaps.RefreshQuestTurnIns ~= nil then WildMaps:RefreshQuestTurnIns() end
	if WildMaps.RefreshGuildMembers ~= nil then WildMaps:RefreshGuildMembers() end
	if WildMaps.RefreshFriendMembers ~= nil then WildMaps:RefreshFriendMembers() end
	if WildMaps.RefreshCommunityMembers ~= nil then WildMaps:RefreshCommunityMembers() end
	if WildMaps.RefreshLibraryBooks ~= nil then WildMaps:RefreshLibraryBooks() end
	if WildMaps.RefreshNpcServices ~= nil then WildMaps:RefreshNpcServices() end
	if WildMaps.RefreshPinToggles ~= nil then WildMaps:RefreshPinToggles() end
	Appearance.Sync()
	if maset ~= nil then maset:UpdateDependencies() end
	if Preset.wizard ~= nil and Preset.wizard.win ~= nil then Preset.wizard.win:Hide() end
end

function Preset.CreateWizard()
	if Preset.wizard ~= nil then return Preset.wizard end
	local state = {
		["oneMap"] = true,
		["simple"] = false,
		["mapStyle"] = "MIXED",
		["presetKey"] = "ONEMAP",
	}
	local simpleAvail = WildMaps.IsSimpleMapFrameAvailable and WildMaps:IsSimpleMapFrameAvailable()
	local modeGroup, frameGroup, styleGroup, presetGroup
	local editPreviewTitle, editPreviewDesc

	local function CommitWizard()
		local entry = Preset.FindByKey(state.presetKey)
		local overrides = {
			["oneMap"] = state.oneMap == true,
			["simple"] = simpleAvail and (state.simple == true) or nil,
			["mapStyle"] = not simpleAvail and state.mapStyle or nil,
		}
		Preset.Apply(entry, overrides)
	end

	local wizard = WildMaps:CreateUIWizard({
		["name"] = "WildMapsPresetDialog",
		["title"] = format("|T%d:16:16:0:0|t %s", ICON, WildMaps:Trans("LID_WIZARDTITLE")),
		["width"] = 560,
		["height"] = 472,
		["steps"] = {
			{
				["title"] = "LID_WIZARDSTEP1TITLE",
				["subtitle"] = "LID_WIZARDSTEP1DESC",
				["build"] = function(panel, wiz)
					modeGroup = wiz:CreateChoiceGroup(panel, {
						["label"] = "LID_MAPMODE",
						["columns"] = 2,
						["imageHeight"] = 78,
						["maxImageHeight"] = 84,
						["cardHeight"] = 130,
						["value"] = "ONEMAP",
						["choices"] = {
							{
								["value"] = "ZONES",
								["label"] = "LID_MAPMODEZONES",
								["desc"] = "LID_MAPMODEZONESDESC",
								["texture"] = PREVIEW_DIR .. "mode_zones.blp",
							},
							{
								["value"] = "ONEMAP",
								["label"] = "LID_MAPMODEONEMAP",
								["desc"] = "LID_MAPMODEONEMAPDESC",
								["texture"] = PREVIEW_DIR .. "mode_onemap.blp",
							},
						},
						["func"] = function(val)
							state.oneMap = val == "ONEMAP"
							if state.oneMap and state.presetKey == "CLASSIC" then
								state.presetKey = "ONEMAP"
							elseif not state.oneMap and state.presetKey == "ONEMAP" then
								state.presetKey = "RETAIL"
							end
						end,
					})
					modeGroup:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)

					if simpleAvail then
						frameGroup = wiz:CreateChoiceGroup(panel, {
							["label"] = "LID_MAPFRAME",
							["columns"] = 2,
							["imageHeight"] = 78,
							["maxImageHeight"] = 84,
							["cardHeight"] = 130,
							["value"] = "STANDARD",
							["choices"] = {
								{
									["value"] = "STANDARD",
									["label"] = "LID_MAPFRAMESTANDARD",
									["desc"] = "LID_MAPFRAMESTANDARDDESC",
									["texture"] = PREVIEW_DIR .. "frame_standard.blp",
								},
								{
									["value"] = "SIMPLE",
									["label"] = "LID_MAPFRAMESIMPLE",
									["desc"] = "LID_MAPFRAMESIMPLEDESC",
									["texture"] = PREVIEW_DIR .. "frame_simple.blp",
								},
							},
							["func"] = function(val) state.simple = val == "SIMPLE" end,
						})
						frameGroup:SetPoint("TOPLEFT", modeGroup, "BOTTOMLEFT", 0, -10)
					else
						styleGroup = wiz:CreateChoiceGroup(panel, {
							["label"] = "LID_ZONEMAPSTYLE",
							["columns"] = 4,
							["imageHeight"] = 72,
							["cardHeight"] = 128,
							["value"] = "MIXED",
							["choices"] = {
								{
									["value"] = "MAP",
									["label"] = "LID_MAPSTYLEMAP",
									["desc"] = "LID_MAPSTYLEMAPSHORT",
									["texture"] = PREVIEW_DIR .. "style_map.blp",
								},
								{
									["value"] = "MIXED",
									["label"] = "LID_MAPSTYLEMIXED",
									["desc"] = "LID_MAPSTYLEMIXEDSHORT",
									["texture"] = PREVIEW_DIR .. "style_mixed.blp",
								},
								{
									["value"] = "TERRAIN",
									["label"] = "LID_MAPSTYLETERRAIN",
									["desc"] = "LID_MAPSTYLETERRAINSHORT",
									["texture"] = PREVIEW_DIR .. "style_terrain.blp",
								},
								{
									["value"] = "WAYBOUND",
									["label"] = "LID_MAPSTYLEWAYBOUND",
									["desc"] = "LID_MAPSTYLEWAYBOUNDSHORT",
									["texture"] = PREVIEW_DIR .. "style_map.blp",
								},
							},
							["func"] = function(val) state.mapStyle = val end,
						})
						styleGroup:SetPoint("TOPLEFT", modeGroup, "BOTTOMLEFT", 0, -10)
					end
				end,
				["onShow"] = function()
					if modeGroup then modeGroup:SetValue(state.oneMap and "ONEMAP" or "ZONES") end
					if frameGroup then frameGroup:SetValue(state.simple and "SIMPLE" or "STANDARD") end
					if styleGroup then styleGroup:SetValue(state.mapStyle) end
				end,
			},
			{
				["title"] = "LID_WIZARDSTEP2TITLE",
				["subtitle"] = "LID_WIZARDSTEP2DESC",
				["build"] = function(panel, wiz)
					presetGroup = wiz:CreateChoiceGroup(panel, {
						["columns"] = 3,
						["imageHeight"] = 72,
						["cardHeight"] = 148,
						["value"] = "ONEMAP",
						["choices"] = {
							{
								["value"] = "CLASSIC",
								["label"] = "LID_PRESETCLASSIC",
								["desc"] = "LID_PRESETCLASSICDESC",
								["texture"] = PREVIEW_DIR .. "style_map.blp",
							},
							{
								["value"] = "RETAIL",
								["label"] = "LID_PRESETRETAIL",
								["desc"] = "LID_PRESETRETAILDESC",
								["texture"] = PREVIEW_DIR .. "mode_zones.blp",
							},
							{
								["value"] = "ONEMAP",
								["label"] = "LID_PRESETONEMAP",
								["desc"] = "LID_PRESETONEMAPDESC",
								["texture"] = PREVIEW_DIR .. "mode_onemap.blp",
							},
						},
						["func"] = function(val) state.presetKey = val end,
					})
					presetGroup:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)

					local box = CreateFrame("Frame", nil, panel)
					box:SetPoint("TOPLEFT", presetGroup, "BOTTOMLEFT", 0, -14)
					box:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -162)
					box:SetHeight(106)
					local bg = box:CreateTexture(nil, "BACKGROUND")
					bg:SetAllPoints(box)
					WildMaps.UI:SetSolidColor(bg, 0.08, 0.09, 0.12, 0.85)
					local topLine = box:CreateTexture(nil, "BORDER")
					topLine:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
					topLine:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0)
					topLine:SetHeight(1)
					WildMaps.UI:SetSolidColor(topLine, 1, 0.82, 0, 0.5)

					local preview = box:CreateTexture(nil, "ARTWORK")
					preview:SetSize(164, 82)
					preview:SetPoint("LEFT", box, "LEFT", 12, 0)
					preview:SetTexture(PREVIEW_DIR .. "editmode.blp")

					editPreviewTitle = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
					editPreviewTitle:SetPoint("TOPLEFT", preview, "TOPRIGHT", 12, -4)
					editPreviewTitle:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, -14)
					editPreviewTitle:SetJustifyH("LEFT")
					editPreviewTitle:SetTextColor(1, 0.85, 0.25)

					editPreviewDesc = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
					editPreviewDesc:SetPoint("TOPLEFT", editPreviewTitle, "BOTTOMLEFT", 0, -6)
					editPreviewDesc:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -12, 10)
					editPreviewDesc:SetJustifyH("LEFT")
					editPreviewDesc:SetJustifyV("TOP")
					editPreviewDesc:SetWordWrap(true)
				end,
				["onShow"] = function()
					if presetGroup then presetGroup:SetValue(state.presetKey) end
					if editPreviewTitle then editPreviewTitle:SetText(WildMaps:Trans("LID_WIZARDEDITMODETITLE")) end
					if editPreviewDesc then editPreviewDesc:SetText(WildMaps:Trans("LID_WIZARDEDITMODEDESC")) end
				end,
			},
		},
		["onFinish"] = function() CommitWizard() end,
		["extraFinish"] = {
			["label"] = "LID_WIZARDFINISHANDEDIT",
			["func"] = function() WildMaps:OpenMapEditMode() end,
		},
		["onClose"] = function(_, finished)
			if not finished and MAUTTAB ~= nil and MAUTTAB["PRESETSHOWN"] == false then
				Preset.MarkWhatsNewSeen()
				WildMaps:SV(MAUTTAB, "PRESETSHOWN", true)
			end
		end,
	})

	Preset.state = state
	Preset.wizard = wizard

	return wizard
end

function Preset.Show(confirm)
	Preset.confirm = confirm == true
	local wiz = Preset.CreateWizard()
	Preset.state.oneMap = WildMaps:IsOneMap() == true
	Preset.state.simple = WildMaps:GetConfig("WORLDMAPSIMPLE", false) == true
	Preset.state.mapStyle = WildMaps:GetMapStyleOption("MAPSTYLE")
	Preset.state.presetKey = WildMaps:GetConfig("MAPPRESET", Preset.state.oneMap and "ONEMAP" or "RETAIL")
	wiz:Open(1)
end

function WildMaps:ShowPresetDialog(confirm)
	Preset.Show(confirm ~= false)
end

WildMaps:RegisterSharedSettings({
	keys = {"GUILDMEMBERPINS", "GUILDMEMBERLEVEL", "GUILDMEMBERNAME", "GUILDMEMBERSHARE", "GUILDMEMBERZONES"},
	getDB = function()
		MAUTTAB = MAUTTAB or {}

		return MAUTTAB
	end,
	get = function(key)
		local value = MAUTTAB[key]
		if value == nil and GHTABPC then value = GHTABPC[key] end
		if value == nil then value = key == "GUILDMEMBERPINS" or key == "GUILDMEMBERSHARE" or key == "GUILDMEMBERZONES" end
		MAUTTAB[key] = value

		return value
	end,
	set = function(key, value) MAUTTAB[key] = value end,
	onChange = function(key, value)
		if guildCheckboxes[key] then
			guildCheckboxes[key]:SetChecked(value)
			maset:UpdateDependencies()
		end
		if WildMaps.RefreshGuildMembers then WildMaps:RefreshGuildMembers() end
	end
})

function WildMaps:GetConfig(key, value)
	MAUTTAB = MAUTTAB or {}
	if MAUTTAB[key] == nil then MAUTTAB[key] = value end

	return MAUTTAB[key]
end

function WildMaps:GetMapViewMode()
	MAUTTAB = MAUTTAB or {}
	if MAUTTAB["MAPVIEWMODE"] == nil then MAUTTAB["MAPVIEWMODE"] = MAUTTAB["REMEMBERMAPVIEW"] and "LOCATION" or "PLAYER" end
	if WildMaps.IsModuleEnabled ~= nil and not WildMaps:IsModuleEnabled("MAPWINDOW") then return "PLAYER" end

	return MAUTTAB["MAPVIEWMODE"]
end

function WildMaps:ToggleSettings()
	if maset == nil then return end
	maset:Toggle()
end

function WildMaps:IsBossDragonShown(rank)
	return WildMaps:GetConfig((rank == 2 or rank == 4) and "BOSSRAREDRAGONS" or "BOSSDRAGONS", false) ~= false
end

function WildMaps:SyncDesignControl(value)
	if Appearance.designDropdown ~= nil and Appearance.designDropdown.SetValue ~= nil and Appearance.designDropdown.value ~= value then
		Appearance.designDropdown:SetValue(value)
	end
end

function WildMaps:OnSharedOptionChanged(key, value)
	if key == "DESIGN" then
		if WildMaps.SetDesign ~= nil then WildMaps:SetDesign(value, true) end
		return
	end

	if sharedCheckboxes[key] ~= nil then sharedCheckboxes[key]:SetChecked(value) end
	if maset ~= nil then maset:UpdateDependencies() end
	if key == "RAREALERT_DUNGEON" or key == "RAREALERT_WORLD" then
		if not WildMaps:IsModuleEnabled("RAREALERTS") and WildMaps.RareAlert ~= nil then WildMaps.RareAlert:Hide() end
		if maset ~= nil and maset.SyncModuleToggle ~= nil then maset:SyncModuleToggle("RAREALERTS", WildMaps:IsModuleEnabled("RAREALERTS")) end
		Appearance.Sync()
		return
	end

	WildMaps:RefreshPins()
	if WildMaps.RefreshInstanceMap ~= nil then WildMaps:RefreshInstanceMap() end
	if WildMaps.RefreshInstancePosition ~= nil then WildMaps:RefreshInstancePosition() end
	if WildMaps.RefreshInstanceOverlay ~= nil then WildMaps:RefreshInstanceOverlay() end
	Appearance.Sync()
end

function WildMaps:SetSharedOption(key, value)
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, key, value)
	WildMaps:SetSharedSetting(key, value)
	WildMaps:OnSharedOptionChanged(key, value)
end

function WildMaps:SetMapOption(key, value, func)
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, key, value)
	if optionCheckboxes[key] then optionCheckboxes[key]:SetChecked(value) end
	if maset ~= nil then maset:UpdateDependencies() end
	if func then func() end
	Appearance.Sync()
end

function WildMaps:OnOneMapChanged()
	WildMaps:RefreshZoneDetail()
	WildMaps.OneMapPinCache = {}
	WildMaps:RefreshPins()
	WildMaps:InstallCombatPins()
	if WildMaps.RefreshMapSettingsWidget ~= nil then WildMaps:RefreshMapSettingsWidget() end
	Appearance.Sync()
end

function WildMaps:SetOneMapEnabled(value)
	WildMaps:SetMapOption("ONEMAP", value == true, function() WildMaps:OnOneMapChanged() end)
end

function WildMaps:GetMapStyleOption(key)
	MAUTTAB = MAUTTAB or {}
	if key == "CITYMAPSTYLE" then return MAUTTAB["CITYMAPSTYLE"] or MAUTTAB["MAPSTYLE"] or "MIXED" end

	return MAUTTAB["MAPSTYLE"] or "MIXED"
end

function WildMaps:OnMapStyleChanged(key, style)
	local controls = styleControls[key]
	if controls ~= nil and controls[2] ~= nil then controls[2](style) end
	WildMaps:RefreshZoneDetail()
	if WildMaps.RefreshMapSettingsWidget ~= nil then WildMaps:RefreshMapSettingsWidget() end
	Appearance.Sync()
end

function WildMaps:SetMapStyleOption(key, style)
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, key, style)
	local controls = styleControls[key]
	if controls ~= nil and controls[1] ~= nil and controls[1].SetValue ~= nil then controls[1]:SetValue(style) end
	if maset ~= nil then maset:UpdateDependencies() end
	WildMaps:OnMapStyleChanged(key, style)
end

function WildMaps:SetGuildOption(key, value)
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, key, value)
	WildMaps:SetSharedSetting(key, value)
	if guildCheckboxes[key] then
		guildCheckboxes[key]:SetChecked(value)
		if maset ~= nil then maset:UpdateDependencies() end
	end
	if WildMaps.RefreshGuildMembers then WildMaps:RefreshGuildMembers() end
end

WildMaps:RegisterSharedSettings(
	{
		["keys"] = SHARED_KEYS,
		["rawKeys"] = {"DESIGN"},
		["getDB"] = function() return MAUTTAB end,
		["get"] = function(key)
			if key == "DESIGN" and WildMaps.GetDesign ~= nil then return WildMaps:GetDesign() end

			return WildMaps:GetConfig(key, SharedDefault(key))
		end,
		["set"] = function(key, value) MAUTTAB[key] = value end,
		["onChange"] = function(key, value) WildMaps:OnSharedOptionChanged(key, value) end,
	}
)

local function GetCollapsed(key)
	if key == nil then return nil end
	if type(MAUTTAB) ~= "table" then return nil end
	if type(MAUTTAB["COLLAPSED"]) ~= "table" then return nil end

	return MAUTTAB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil then return end
	if type(MAUTTAB) ~= "table" then return end
	if type(MAUTTAB["COLLAPSED"]) ~= "table" then MAUTTAB["COLLAPSED"] = {} end
	if collapsed then
		MAUTTAB["COLLAPSED"][key] = true
	else
		MAUTTAB["COLLAPSED"][key] = nil
	end
end

local function AddCategory(key, level, label, added, desc, toggle, isPage)
	return maset:AddCategory({
		["label"] = label or ("LID_" .. key),
		["desc"] = desc,
		["key"] = key,
		["search"] = key,
		["level"] = level,
		["added"] = added,
		["toggle"] = toggle,
		["isPage"] = isPage
	})
end

local function Requires(control, key)
	return maset:AddDependency(control, function() return type(MAUTTAB) == "table" and MAUTTAB[key] == true end)
end

local function AddCheckbox(key, default, func, label, added, icon, suffixFunc)
	local labelKey = label or ("LID_" .. key)
	optionCheckboxes[key] = maset:AddCheckbox({
		["label"] = labelKey,
		["textFunc"] = (icon ~= nil or suffixFunc ~= nil) and function()
			local prefix
			if type(icon) == "table" then
				local atlas = icon.atlas
				if atlas ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(atlas) then
					prefix = CreateAtlasMarkup ~= nil and CreateAtlasMarkup(atlas, 16, 16) or format("|A:%s:16:16|a", atlas)
				elseif icon.fallback ~= nil then
					prefix = format("|T%s:16:16:0:0|t", icon.fallback)
				end
			elseif icon ~= nil then
				prefix = format("|T%s:16:16:0:0|t", icon)
			end

			local text = WildMaps:Trans(labelKey)
			if prefix ~= nil then text = prefix .. " " .. text end
			if suffixFunc ~= nil then
				local suffix = suffixFunc()
				if suffix ~= nil and suffix ~= "" then text = text .. " " .. suffix end
			end

			return text
		end or nil,
		["search"] = key,
		["added"] = added,
		["value"] = WildMaps:GetConfig(key, default),
		["func"] = function(value)
			WildMaps:SV(MAUTTAB, key, value)
			if func then func() end
			Appearance.Sync()
			maset:UpdateDependencies()
		end
	})

	return optionCheckboxes[key]
end

function WildMaps:SyncOptionCheckbox(key, value)
	local box = optionCheckboxes[key]
	if box ~= nil and box.SetChecked ~= nil then box:SetChecked(value == true) end
end

local function AddSharedCheckbox(key, label, added)
	sharedCheckboxes[key] = maset:AddCheckbox(
		{
			["label"] = label,
			["search"] = key,
			["added"] = added,
			["value"] = WildMaps:GetConfig(key, SharedDefault(key)),
			["func"] = function(value) WildMaps:SetSharedOption(key, value) end
		}
	)
	return sharedCheckboxes[key]
end

local function GetCVarValue(cvar)
	local getter = C_CVar and C_CVar.GetCVar or GetCVar
	if getter == nil then return nil end

	return getter(cvar)
end

local function AddCVarCheckbox(cvar, label, added)
	if GetCVarValue(cvar) == nil then return AddCheckbox(strupper(cvar), WildMaps:GetCoordsOptionDefault(cvar), function() WildMaps:RefreshCoords() end, label, added) end
	cvarCheckboxes[strlower(cvar)] = maset:AddCheckbox(
		{
			["label"] = label,
			["search"] = cvar,
			["added"] = added,
			["value"] = GetCVarValue(cvar) == "1",
			["func"] = function(value)
				local setter = C_CVar and C_CVar.SetCVar or SetCVar
				if setter ~= nil then setter(cvar, value and "1" or "0") end
				WildMaps:RefreshCoords()
				maset:UpdateDependencies()
			end
		}
	)

	return cvarCheckboxes[strlower(cvar)]
end

local function IsAnyCoordsShown()
	return WildMaps:IsCoordsOptionEnabled("worldMapShowPlayerCoords") or WildMaps:IsCoordsOptionEnabled("worldMapShowCursorCoords")
end

local function AddTooltip(control, titleKey, textKey)
	if control == nil then return end
	local function OnEnter(sel)
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
		GameTooltip:SetText(WildMaps:Trans(titleKey), 1, 1, 1)
		GameTooltip:AddLine(WildMaps:Trans(textKey), nil, nil, nil, true)
		GameTooltip:Show()
	end

	local function OnLeave(sel)
		if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end
	end

	for _, region in ipairs({control, control.holder}) do
		if region.EnableMouse ~= nil and (region ~= control or region.IsMouseEnabled ~= nil and not region:IsMouseEnabled()) then region:EnableMouse(true) end
		region:HookScript("OnEnter", OnEnter)
		region:HookScript("OnLeave", OnLeave)
	end
end

local function AddExploreCheckbox(prefix)
	AddTooltip(AddCheckbox(prefix .. "SHOWUNEXPLORED", true, function() WildMaps:RefreshExploredPins() end, "LID_SHOWUNEXPLORED", ADDED_1022), "LID_SHOWUNEXPLORED", "LID_SHOWUNEXPLOREDDESC")
end

local function AddDropdown(key, default, choices, func, label, added)
	return maset:AddDropdown({
		["label"] = label or ("LID_" .. key),
		["search"] = key,
		["added"] = added,
		["value"] = WildMaps:GetConfig(key, default),
		["choices"] = choices,
		["func"] = function(value)
			WildMaps:SV(MAUTTAB, key, value)
			if func then func(value) end
		end
	})
end

local function AddSlider(key, default, minValue, maxValue, step, func, label, added, commitOnRelease)
	return maset:AddSlider({
		["label"] = label or ("LID_" .. key),
		["search"] = key,
		["added"] = added,
		["value"] = WildMaps:GetConfig(key, default),
		["min"] = minValue,
		["max"] = maxValue,
		["step"] = step,
		["decimals"] = 0,
		["commitOnRelease"] = commitOnRelease,
		["func"] = function(value)
			WildMaps:SV(MAUTTAB, key, value)
			if func then func() end
		end
	})
end

local function AddPinEnabled(key, refresh, label, added, icon)
	return AddCheckbox(key .. "_ENABLED", true, function()
		if refresh then refresh() end
		if WildMaps.RefreshPinToggles then WildMaps:RefreshPinToggles() end
	end, label or "LID_WORLDMAPPINS", added, icon)
end

local function AddPinSize(key, refresh, added)
	local pv = WildMaps.PinVisibility
	local slider = AddSlider(key .. "_SIZE", WildMaps:GetPinSizeDefault(key), pv.sizeMin, pv.sizeMax, pv.sizeStep, refresh, "LID_PINSIZE", added or "2026-11-13", true)
	Requires(slider, key .. "_ENABLED")

	return slider
end

local function AddPinCategory(key, refresh, label, added, icon)
	local control = AddPinEnabled(key, refresh, label, added, icon)
	AddPinSize(key, refresh)

	return control
end

local function RefreshPins()
	WildMaps:RefreshPins()
end

local function AddPinMinimapSize(key, minimapKey, refresh)
	local pv = WildMaps.PinVisibility
	local slider = AddSlider(key .. "_MINIMAPSIZE", 100, pv.sizeMin, pv.sizeMax, pv.sizeStep, refresh or RefreshPins, "LID_MINIMAPPINSIZE", "2026-12-02", true)
	Requires(slider, minimapKey)

	return slider
end

local function AddTerrainFadeSliders(prefix, city, dep)
	local startValue, endValue = WildMaps:GetTerrainFadeThresholds(city, city)
	local modeDropdown, start, finish
	local currentStyle = WildMaps:GetMapStyleOption(city and "CITYMAPSTYLE" or "MAPSTYLE")
	local function UpdateVisibility(style)
		if style ~= nil then currentStyle = style end
		local mixed = currentStyle == "MIXED"
		if modeDropdown ~= nil then maset:SetElementShown(modeDropdown, mixed) end
		local showSliders = mixed and (not city or WildMaps:GetCityTerrainFadeMode() == "CUSTOM")
		maset:SetElementShown(start, showSliders)
		maset:SetElementShown(finish, showSliders)
	end

	if city then
		modeDropdown = AddDropdown(
			"CITYTERRAINFADEMODE",
			WildMaps:GetCityTerrainFadeMode(),
			{
				{["value"] = "MAP", ["label"] = WildMaps:Trans("LID_CITYTERRAINFADEMAP")},
				{["value"] = "CUSTOM", ["label"] = WildMaps:Trans("LID_CITYTERRAINFADECUSTOM")}
			},
			function()
				UpdateVisibility()
				WildMaps:RefreshZoneDetail()
			end,
			nil,
			"2026-12-12"
		)
	end

	start = AddSlider(prefix .. "START", startValue, 0, 1990, 10, function()
		if start.value >= finish.value then
			finish.slider:SetValue(start.value + 10)
		else
			WildMaps:RefreshZoneDetail()
		end
	end, nil, "2026-11-11", true)
	finish = AddSlider(prefix .. "END", endValue, 10, 2000, 10, function()
		if finish.value <= start.value then
			start.slider:SetValue(finish.value - 10)
		else
			WildMaps:RefreshZoneDetail()
		end
	end, nil, "2026-11-11", true)
	if dep ~= nil then
		if modeDropdown ~= nil then maset:AddDependency(modeDropdown, dep, 0) end
		maset:AddDependency(start, dep, 0)
		maset:AddDependency(finish, dep, 0)
	end

	return UpdateVisibility
end

local function HandleSlash(args)
	local sub = strlower(strtrim(args or ""))
	if sub:match("^debug%s+help$") then
		WildMaps:PrintDebugHelp()
	elseif sub == "debug masks" then
		WildMaps:ToggleDebugMaskWindow()
	elseif sub == "debug" then
		WildMaps:ToggleDebug()
	elseif sub == "profile" or sub:match("^profile%s") then
		WildMaps:ProfilerCommand(strtrim(sub:sub(8)))
	elseif sub == "layers" and WildMaps.ToggleRenderProfiler ~= nil then
		WildMaps:ToggleRenderProfiler()
	elseif sub == "count" and WildMaps.ToggleProfilerTextureCount ~= nil then
		WildMaps:ToggleProfilerTextureCount()
	elseif sub == "report" and WildMaps.ShowProfilerReport ~= nil then
		WildMaps:ShowProfilerReport()
	elseif sub == "bench" and WildMaps.RunRenderBenchmark ~= nil then
		WildMaps:RunRenderBenchmark()
	elseif sub == "pos" then
		WildMaps:PrintPlayerPosition()
	elseif sub == "instpos" and WildMaps.PrintInstancePositionStatus ~= nil then
		WildMaps:PrintInstancePositionStatus()
	elseif (sub == "insttest" or sub == "instprobe") and WildMaps.ShowInstancePosProbe ~= nil then
		WildMaps:ShowInstancePosProbe()
	elseif sub == "instrec" and WildMaps.ToggleInstancePosRecord ~= nil then
		WildMaps:ToggleInstancePosRecord()
	elseif (sub == "instmon" or sub == "instdebug") and WildMaps.ToggleInstancePosMonitor ~= nil then
		WildMaps:ToggleInstancePosMonitor()
	elseif sub == "instcal" and WildMaps.ToggleInstanceCalibration ~= nil then
		if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
		WildMaps:ToggleInstanceCalibration(MAUTTAB)
	elseif sub == "fade" then
		WildMaps:PrintFadeDebug()
	elseif sub == "preload" and WildMaps.TogglePreloadVisible ~= nil then
		WildMaps:TogglePreloadVisible()
	elseif sub == "tiles" and WildMaps.PrintMinimapTileDebug ~= nil then
		WildMaps:PrintMinimapTileDebug()
	elseif sub == "map" then
		WildMaps:ToggleInstanceMap()
	elseif sub == "overlay" then
		if WildMaps.ToggleInstanceOverlay ~= nil then WildMaps:ToggleInstanceOverlay() end
	elseif sub == "transports" and WildMaps.PrintTransports ~= nil then
		WildMaps:PrintTransports()
	elseif sub == "shiplog clear" and WildMaps.ClearTransportLog ~= nil then
		WildMaps:ClearTransportLog()
	elseif sub == "shiplog" and WildMaps.ToggleTransportLog ~= nil then
		WildMaps:ToggleTransportLog()
	elseif sub == "taint" and WildMaps.PrintTaintReport ~= nil then
		WildMaps:PrintTaintReport()
	elseif sub == "preset" then
		WildMaps:ShowPresetDialog(true)
	elseif sub == "raretest" or sub:match("^raretest%s") then
		if WildMaps.RareAlert ~= nil then WildMaps.RareAlert:Test(strtrim(sub:sub(9))) end
	else
		WildMaps:ToggleSettings()
	end
end

function WildMaps:InitSetting()
	if maset ~= nil then return end
	MAUTTAB = MAUTTAB or {}
	local isFirstUse = MAUTTAB["PRESETSHOWN"] == nil and MAUTTAB["MMBTN"] == nil and MAUTTAB["WINDOWWIDTH"] == nil
	if isFirstUse then
		MAUTTAB["PRESETSHOWN"] = false
	elseif MAUTTAB["PRESETSHOWN"] == nil then
		MAUTTAB["PRESETSHOWN"] = true
	end

	WildMaps:SetVersion()
	WildMaps:SetAppendTab(MAUTTAB)
	maset = WildMaps:CreateUIWindow({
		["name"] = "WildMapsSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, WildMaps:GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = WildMaps:GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT),
		["minWidth"] = MIN_WIDTH,
		["navigation"] = "pages",
		["minHeight"] = 280,
		["onResize"] = function(width, height)
			WildMaps:SV(MAUTTAB, "WINDOWWIDTH", width)
			WildMaps:SV(MAUTTAB, "WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = format("|T%d:16:16:0:0|t WildMaps v%s", ICON, WildMaps:GetAddonVersion())
	})
	if maset.RemoveSideTab ~= nil then
		for _, id in ipairs({"diagnostics", "discord", "addons"}) do
			maset:RemoveSideTab(id)
		end
	end

	MAUTTAB.WHATSNEW = MAUTTAB.WHATSNEW or {}
	if type(MAUTTAB.WHATSNEW.seen) == "table" then
		local seen = MAUTTAB.WHATSNEW.seen
		local oldPrefix = "LID_MAPICONS:LID_QUESTS:2026-12-03:"
		local migrated = false
		local staleKeys = {}
		for key, value in pairs(seen) do
			if value and type(key) == "string" and key:sub(1, #oldPrefix) == oldPrefix and key:sub(#oldPrefix + 1, #oldPrefix + 4) ~= "LID_" then
				migrated = true
				tinsert(staleKeys, key)
			end
		end

		if migrated then
			seen[oldPrefix .. "LID_QUESTNAMEPLATES"] = true
			for _, key in ipairs(staleKeys) do
				seen[key] = nil
			end
		end
	end

	WildMaps.WhatsNew = WildMaps:CreateUIWhatsNew({
		["name"] = "WildMapsWhatsNew",
		["title"] = format("|T%d:16:16:0:0|t WildMaps v%s", ICON, WildMaps:GetAddonVersion()),
		["db"] = MAUTTAB.WHATSNEW,
		["since"] = "2026-11-13",
		["getSettings"] = function() return maset end
	})

	maset:SuspendLayout()
	local canImport = WildMaps:CanImportExport()
	maset:AddSearch({["rightInset"] = canImport and 128 or 0})
	if canImport then
		local importBtn = CreateFrame("Button", "WildMapsSettingsImportExport", maset.header, "UIPanelButtonTemplate")
		importBtn:SetSize(120, 22)
		importBtn:SetPoint("RIGHT", maset.header, "RIGHT", -2, 1)
		importBtn:SetText(WildMaps:Trans("LID_IMPORTEXPORT"))
		importBtn:SetScript("OnClick", function() WildMaps:ToggleImportExport() end)
	end

	local wheelZoomAvailable = WildMaps.IsWorldMapWheelZoomAvailable and WildMaps:IsWorldMapWheelZoomAvailable()
	local simpleAvail = WildMaps.IsSimpleMapFrameAvailable and WildMaps:IsSimpleMapFrameAvailable()

	AddCategory("APPEARANCE", 1, "LID_APPEARANCE", ADDED_1202, "LID_APPEARANCEDESC")
	maset:AddActionRow({
		["search"] = "editmode layout preset wizard",
		["whatsNew"] = false,
		["buttons"] = {
			{
				["label"] = "LID_OPENEDITMODE",
				["tooltip"] = "LID_OPENEDITMODEDESC",
				["func"] = function() WildMaps:OpenMapEditMode() end,
			},
			{
				["label"] = "LID_MAPPRESET",
				["tooltip"] = "LID_MAPPRESETDESC",
				["func"] = function() Preset.Show(true) end,
			},
		},
	})

	WildMaps:IsOneMap()
	Appearance.modeCards = maset:AddChoiceCards({
		["label"] = "LID_MAPMODE",
		["search"] = "onemap zones stepless zoom mode " .. WildMaps:Trans("LID_ONEMAP"),
		["whatsNew"] = false,
		["columns"] = 2,
		["imageHeight"] = 74,
		["cardHeight"] = 128,
		["value"] = WildMaps:IsOneMap() and "ONEMAP" or "ZONES",
		["choices"] = {
			{
				["value"] = "ZONES",
				["label"] = "LID_MAPMODEZONES",
				["desc"] = "LID_MAPMODEZONESDESC",
				["texture"] = PREVIEW_DIR .. "mode_zones.blp",
			},
			{
				["value"] = "ONEMAP",
				["label"] = "LID_MAPMODEONEMAP",
				["desc"] = "LID_MAPMODEONEMAPDESC",
				["tooltip"] = "LID_ONEMAPDESC",
				["texture"] = PREVIEW_DIR .. "mode_onemap.blp",
			},
		},
		["func"] = function(val)
			local on = val == "ONEMAP"
			if on and wheelZoomAvailable and not WildMaps:GetConfig("WORLDMAPZOOM", true) then
				WildMaps:SetMapOption("WORLDMAPZOOM", true)
			end
			WildMaps:SetOneMapEnabled(on)
		end,
	})

	if simpleAvail then
		Appearance.frameCards = maset:AddChoiceCards({
			["label"] = "LID_MAPFRAME",
			["search"] = "worldmapsimple simple frame border " .. WildMaps:Trans("LID_WORLDMAPSIMPLE"),
			["whatsNew"] = false,
			["columns"] = 2,
			["imageHeight"] = 74,
			["cardHeight"] = 128,
			["value"] = WildMaps:GetConfig("WORLDMAPSIMPLE", false) and "SIMPLE" or "STANDARD",
			["choices"] = {
				{
					["value"] = "STANDARD",
					["label"] = "LID_MAPFRAMESTANDARD",
					["desc"] = "LID_MAPFRAMESTANDARDDESC",
					["texture"] = PREVIEW_DIR .. "frame_standard.blp",
				},
				{
					["value"] = "SIMPLE",
					["label"] = "LID_MAPFRAMESIMPLE",
					["desc"] = "LID_MAPFRAMESIMPLEDESC",
					["tooltip"] = "LID_WORLDMAPSIMPLEDESC",
					["texture"] = PREVIEW_DIR .. "frame_simple.blp",
				},
			},
			["func"] = function(val)
				WildMaps:SetMapOption("WORLDMAPSIMPLE", val == "SIMPLE", function() WildMaps:RefreshSimpleMapFrame() end)
			end,
		})
	end

	local function MakeStyleChoices(city)
		local choices = {
			{
				["value"] = "MAP",
				["label"] = "LID_MAPSTYLEMAP",
				["desc"] = city and "LID_CITYMAPSTYLEMAPSHORT" or "LID_MAPSTYLEMAPSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_map.blp",
			},
			{
				["value"] = "MIXED",
				["label"] = "LID_MAPSTYLEMIXED",
				["desc"] = "LID_MAPSTYLEMIXEDSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_mixed.blp",
			},
			{
				["value"] = "TERRAIN",
				["label"] = "LID_MAPSTYLETERRAIN",
				["desc"] = "LID_MAPSTYLETERRAINSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_terrain.blp",
			},
		}
		if not city then
			local WS = WildMaps.WorldStyles
			local hasTerrain = WS ~= nil and WS.HasTerrain ~= nil and WS.HasTerrain()
			local hasBastian = WS ~= nil and WS.HasBastian ~= nil and WS.HasBastian("BASTIANMODERN")
			local hasDeno = WS ~= nil and WS.HasDenoMap ~= nil and WS.HasDenoMap()
			local wmd = rawget(_G, "WildMapsData")
			local terraPreview = hasTerrain and wmd ~= nil and type(wmd.terracarta) == "table" and (wmd.terracarta.media .. "Icon.tga") or (PREVIEW_DIR .. "style_terrain.blp")
			tinsert(choices, {
				["value"] = "WAYBOUND",
				["label"] = "LID_MAPSTYLEWAYBOUND",
				["desc"] = "LID_MAPSTYLEWAYBOUNDSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_map.blp",
			})
			if hasTerrain then
				tinsert(choices, {
					["value"] = "PALIMPSEST",
					["label"] = "LID_MAPSTYLEPALIMPSEST",
					["desc"] = "LID_MAPSTYLEPALIMPSESTSHORT",
					["tooltip"] = "LID_MAPSTYLEDESC",
					["texture"] = PREVIEW_DIR .. "style_terrain.blp",
				})
				tinsert(choices, {
					["value"] = "TERRACARTA",
					["label"] = "LID_MAPSTYLETERRACARTA",
					["desc"] = "LID_MAPSTYLETERRACARTASHORT",
					["tooltip"] = "LID_MAPSTYLEDESC",
					["texture"] = terraPreview,
				})
			end
			if hasBastian then
				for _, entry in ipairs({
					{"BASTIANMODERN", "LID_MAPSTYLEBASTIANMODERN", "LID_MAPSTYLEBASTIANMODERNSHORT", "style_map.blp"},
					{"BASTIANPENCIL", "LID_MAPSTYLEBASTIANPENCIL", "LID_MAPSTYLEBASTIANPENCILSHORT", "style_mixed.blp"},
					{"BASTIANPARCHMENT", "LID_MAPSTYLEBASTIANPARCHMENT", "LID_MAPSTYLEBASTIANPARCHMENTSHORT", "style_terrain.blp"},
				}) do
					tinsert(choices, {
						["value"] = entry[1],
						["label"] = entry[2],
						["desc"] = entry[3],
						["tooltip"] = "LID_MAPSTYLEDESC",
						["texture"] = PREVIEW_DIR .. entry[4],
					})
				end
			end
			if hasDeno then
				tinsert(choices, {
					["value"] = "DENOMAP4K",
					["label"] = "LID_MAPSTYLEDENOMAP4K",
					["desc"] = "LID_MAPSTYLEDENOMAP4KSHORT",
					["tooltip"] = "LID_MAPSTYLEDESC",
					["texture"] = PREVIEW_DIR .. "style_map.blp",
				})
			end
		end
		return choices
	end

	Appearance.styleCards = maset:AddChoiceCards({
		["label"] = "LID_ZONEMAPSTYLE",
		["search"] = "mapstyle terrain mixed map nintendo palimpsest terracarta bastian denomap dungeon",
		["whatsNew"] = false,
		["columns"] = 4,
		["imageHeight"] = 66,
		["cardHeight"] = 120,
		["value"] = WildMaps:GetMapStyleOption("MAPSTYLE"),
		["choices"] = MakeStyleChoices(false),
		["func"] = function(val) WildMaps:SetMapStyleOption("MAPSTYLE", val) end,
	})
	local function IsMapWindowEnabled()
		return WildMaps:IsModuleEnabled("MAPWINDOW")
	end

	maset:AddDependency(Appearance.modeCards, IsMapWindowEnabled, 0)
	if Appearance.frameCards ~= nil then maset:AddDependency(Appearance.frameCards, IsMapWindowEnabled, 0) end
	maset:AddDependency(Appearance.styleCards, IsMapWindowEnabled, 0)
	styleControls["MAPSTYLE"] = {Appearance.styleCards, AddTerrainFadeSliders("ZONETERRAINFADE", false, IsMapWindowEnabled)}
	styleControls["MAPSTYLE"][2](WildMaps:GetMapStyleOption("MAPSTYLE"))

	local function MakeModuleEntry(key, label, desc, icon, hasPage)
		return {
			["key"] = key,
			["label"] = label,
			["desc"] = desc,
			["icon"] = icon,
			["hasPage"] = hasPage,
			["getEnabled"] = function() return WildMaps:IsModuleEnabled(key) end,
			["setEnabled"] = function(val) WildMaps:SetModuleEnabled(key, val) end,
		}
	end

	local function MakeModuleToggle(key)
		return {
			["value"] = WildMaps:IsModuleEnabled(key),
			["hideChildrenWhenOff"] = true,
			["func"] = function(val) WildMaps:SetModuleEnabled(key, val) end,
		}
	end

	Appearance.moduleGrid = maset:AddModuleGrid({
		["label"] = "LID_MODULES",
		["search"] = "modules overview",
		["whatsNew"] = false,
		["columns"] = 2,
		["modules"] = {
			MakeModuleEntry("MAPWINDOW", "LID_MODMAPBEHAVIOR", "LID_MODMAPBEHAVIORDESC", "Interface\\Icons\\INV_Misc_Map_01"),
			MakeModuleEntry("MAPICONS", "LID_MAPICONS", "LID_MODMAPICONSDESC", "Interface\\Icons\\Ability_Tracking"),
			MakeModuleEntry("NAVIGATION", "LID_NAVIGATION", "LID_MODNAVIGATIONDESC", "Interface\\Icons\\INV_Misc_Spyglass_02"),
			MakeModuleEntry("INSTANCEMAPS", "LID_INSTANCEMAPS", "LID_MODINSTANCESDESC", "Interface\\Icons\\INV_Misc_Key_14"),
			MakeModuleEntry("RAREALERTS", "LID_RAREALERTS", "LID_MODRAREALERTSDESC", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"),
			MakeModuleEntry("SOCIAL", "LID_SOCIAL", "LID_MODSOCIALDESC", "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend"),
			MakeModuleEntry("BATTLEFIELDMAP", "LID_BATTLEFIELDMAP", "LID_MODBATTLEFIELDDESC", "Interface\\Icons\\INV_Misc_Map02"),
		},
	})

	AddCategory("GENERAL", 1, nil, nil, "LID_MODGENERALDESC")
	if WildMaps.GetDesign ~= nil then
		Appearance.designDropdown = maset:AddDropdown({
			["label"] = "LID_DESIGN",
			["search"] = "DESIGN",
			["added"] = ADDED_1202,
			["value"] = WildMaps:GetDesign(),
			["choices"] = {
				{["value"] = "modern", ["label"] = WildMaps:Trans("LID_DESIGNMODERN")},
				{["value"] = "materialdark", ["label"] = WildMaps:Trans("LID_DESIGNMATERIALDARK")},
				{["value"] = "materiallight", ["label"] = WildMaps:Trans("LID_DESIGNMATERIALLIGHT")},
				{["value"] = "forever", ["label"] = WildMaps:Trans("LID_DESIGNFOREVER")},
			},
			["func"] = function(value) WildMaps:SetDesign(value) end
		})
	end

	AddCheckbox("MMBTN", WildMaps:GetWoWBuild() ~= "RETAIL", function()
		if MAUTTAB["MMBTN"] then
			WildMaps:ShowMMBtn("WildMaps")
		else
			WildMaps:HideMMBtn("WildMaps")
		end
	end)

	if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon and WildMaps.SetAddonCompartmentEnabled then
		AddCheckbox("ADDONCOMPARTMENT", true, function()
			WildMaps:SetAddonCompartmentEnabled("WildMaps", WildMaps:GetConfig("ADDONCOMPARTMENT", true))
		end, nil, "2026-11-16")
	end

	WildMaps.WhatsNew:AddSettingsCheckbox(maset, "2026-11-13")
	if WildMaps.RefreshCommChannel then AddTooltip(AddCheckbox("COMMCHANNEL", true, function() WildMaps:RefreshCommChannel() end, nil, "2026-10-28"), "LID_COMMCHANNEL", "LID_COMMCHANNELDESC") end

	AddCategory("MAPWINDOW", 1, "LID_MODMAPBEHAVIOR", ADDED_0927, "LID_MODMAPBEHAVIORDESC", MakeModuleToggle("MAPWINDOW"))
	AddCategory("MAPWINDOWOPTS", 2, "LID_MAPWINDOW", ADDED_0927)
	local mover = WildMaps:GetWorldMapMover()
	local moverSuffix = mover and function() return "|cffff8000(" .. WildMaps:Trans("LID_HANDLEDBYADDON", nil, mover) .. ")|r" end or nil
	for _, key in ipairs({"WORLDMAPMOVE", "WORLDMAPSCALE"}) do
		local checkbox = AddCheckbox(key, true, function() WildMaps:RefreshWorldMapFrame() end, nil, ADDED_0927, nil, moverSuffix)
		if mover then maset:AddDependency(checkbox, function() return false end, 0) end
	end

	if WildMaps.FullscreenButton ~= nil then AddTooltip(AddCheckbox("WORLDMAPFULLSCREEN", true, function() WildMaps:RefreshWorldMapFrame() end, nil, "2026-12-17"), "LID_WORLDMAPFULLSCREEN", "LID_WORLDMAPFULLSCREENDESC") end
	if WildMaps.HasAzerothNoText ~= nil and WildMaps:HasAzerothNoText() then AddTooltip(AddCheckbox("WORLDMAPAZEROTHNOTEXT", true, function() if WildMaps.RefreshZoneDetail ~= nil then WildMaps:RefreshZoneDetail() end end, nil, "2026-12-23"), "LID_WORLDMAPAZEROTHNOTEXT", "LID_WORLDMAPAZEROTHNOTEXTDESC") end
	if WildMaps.HasZephrasShortcut ~= nil and WildMaps:HasZephrasShortcut() then AddTooltip(AddCheckbox("WORLDMAPZEPHRAS", false, function() if WildMaps.RefreshZoneDetail ~= nil then WildMaps:RefreshZoneDetail() end end, nil, "2026-12-23"), "LID_WORLDMAPZEPHRAS", "LID_WORLDMAPZEPHRASDESC") end
	if wheelZoomAvailable then AddCheckbox("WORLDMAPZOOM", true, nil, nil, "2026-10-08") end
	if WildMaps.RefreshMapSearch ~= nil then AddTooltip(AddCheckbox("MAPSEARCH", true, function() WildMaps:RefreshMapSearch() end, "LID_MAPSEARCHSETTING", "2026-12-25"), "LID_MAPSEARCHSETTING", "LID_MAPSEARCHSETTINGDESC") end
	if WildMaps.RefreshZoneLeftPanel ~= nil then AddTooltip(AddCheckbox("ZONELEFTPANEL", true, function() WildMaps:RefreshZoneLeftPanel() end, "LID_ZONELEFTPANEL", "2026-12-25"), "LID_ZONELEFTPANEL", "LID_ZONELEFTPANELDESC") end
	WildMaps:GetMapViewMode()
	AddTooltip(
		AddDropdown(
			"MAPVIEWMODE",
			"PLAYER",
			{
				{["value"] = "PLAYER", ["label"] = WildMaps:Trans("LID_MAPVIEWPLAYER")},
				{["value"] = "CENTERED", ["label"] = WildMaps:Trans("LID_MAPVIEWCENTERED")},
				{["value"] = "ZOOM", ["label"] = WildMaps:Trans("LID_MAPVIEWZOOM")},
				{["value"] = "LOCATION", ["label"] = WildMaps:Trans("LID_MAPVIEWLOCATION")}
			}, nil, nil, "2026-11-14"
		),
		"LID_MAPVIEWMODE",
		"LID_MAPVIEWMODEDESC"
	)
	local function IsOneMapSelected()
		return type(MAUTTAB) == "table" and MAUTTAB["ONEMAP"] == true
	end

	maset:AddDependency(AddCheckbox("ONEMAPTRANSITIONS", false, nil, nil, "2026-11-16"), IsOneMapSelected, 0)
	maset:AddDependency(AddCheckbox("ONEMAPHOVER", false, function() WildMaps:RefreshOneMapHover() end, nil, "2026-11-22"), IsOneMapSelected, 0)
	maset:AddDependency(
		maset:AddColorPicker(
			{
				["label"] = "LID_ONEMAPHOVERCOLOR",
				["search"] = "ONEMAPHOVERCOLOR",
				["added"] = "2026-11-22",
				["value"] = {WildMaps:GetOneMapHoverColor()},
				["func"] = function(r, g, b, a)
					WildMaps:SV(MAUTTAB, "ONEMAPHOVERCOLOR", {["r"] = r, ["g"] = g, ["b"] = b, ["a"] = a})
					WildMaps:RefreshOneMapHover()
				end
			}
		),
		function() return IsOneMapSelected() and MAUTTAB["ONEMAPHOVER"] == true end,
		1
	)
	AddCategory("TERRAINVIEW", 2, nil, ADDED_1022)
	Appearance.cityStyleCards = maset:AddChoiceCards({
		["label"] = "LID_CITYMAPSTYLE",
		["search"] = "citymapstyle terrain mixed map " .. WildMaps:Trans("LID_CITYMAPSTYLE"),
		["added"] = ADDED_1022,
		["whatsNew"] = false,
		["columns"] = 3,
		["imageHeight"] = 66,
		["cardHeight"] = 120,
		["value"] = WildMaps:GetMapStyleOption("CITYMAPSTYLE"),
		["choices"] = MakeStyleChoices(true),
		["func"] = function(val) WildMaps:SetMapStyleOption("CITYMAPSTYLE", val) end,
	})
	styleControls["CITYMAPSTYLE"] = {Appearance.cityStyleCards, AddTerrainFadeSliders("CITYTERRAINFADE", true)}
	styleControls["CITYMAPSTYLE"][2](WildMaps:GetMapStyleOption("CITYMAPSTYLE"))
	if WildMaps.HasMinimapCaves and WildMaps:HasMinimapCaves() then
		AddTooltip(AddCheckbox("WORLDMAPCAVES", true, function() WildMaps:RefreshZoneDetail() end, nil, "2026-11-27"), "LID_WORLDMAPCAVES", "LID_WORLDMAPCAVESDESC")
	end
	if WildMaps.HasMinimapBuildings and WildMaps:HasMinimapBuildings() then
		AddTooltip(AddCheckbox("WORLDMAPBUILDINGS", true, function() WildMaps:RefreshZoneDetail() end, nil, "2026-11-28"), "LID_WORLDMAPBUILDINGS", "LID_WORLDMAPBUILDINGSDESC")
	end

	AddCategory("MAPFADE", 2, nil, ADDED_0927)
	AddCheckbox("WORLDMAPFADE", true, function() WildMaps:RefreshWorldMapFrame() end, nil, ADDED_0927)
	Requires(AddSlider("WORLDMAPFADEOPACITY", 50, 0, 100, 5, nil, nil, ADDED_0927), "WORLDMAPFADE")

	AddCategory("MAPLABELS", 2)
	AddCVarCheckbox("worldMapShowPlayerCoords", "LID_SHOWPLAYERCOORDS", ADDED_1019)
	AddCVarCheckbox("worldMapShowCursorCoords", "LID_SHOWCURSORCOORDS", ADDED_1019)
	maset:AddDependency(
		AddDropdown(
			"COORDSSTYLE",
			"WIDGET",
			{
				{["value"] = "WIDGET", ["label"] = WildMaps:Trans("LID_COORDSSTYLEWIDGET")},
				{["value"] = "POSITION", ["label"] = WildMaps:Trans("LID_COORDSSTYLEPOSITION")}
			},
			function() WildMaps:RefreshCoords() end, nil, "2026-11-12"
		),
		IsAnyCoordsShown
	)
	maset:AddDependency(AddCVarCheckbox("coordsByTenths", "LID_COORDSBYTENTHS", ADDED_1019), IsAnyCoordsShown)
	AddCheckbox("ZONELEVELS", true)
	AddCheckbox("ZONERECLEVELS", true, nil, nil, "2026-10-02")
	AddCheckbox("FISHINGLEVELS", true)
	if WildMaps.GetLegacyProgressLines ~= nil then AddCheckbox("LEGACYPROGRESS", true, function() if WildMaps.RefreshZoneInfo ~= nil then WildMaps:RefreshZoneInfo() end end, nil, "2026-11-19") end

	if WildMaps:HasRevealData() or (WildMaps.HasDiscoveryAreas ~= nil and WildMaps:HasDiscoveryAreas()) then
		AddCategory("REVEAL", 2, nil, ADDED_0928)
		if WildMaps:HasRevealData() then
			local revealSuffix = WildMaps:IsRevealedByLeatrix() and function() return "|cffff8000(" .. WildMaps:Trans("LID_REVEALLEATRIX") .. ")|r" end or nil
			AddCheckbox("REVEALMAP", true, function() WildMaps:RefreshReveal() WildMaps:RefreshZoneDetail() end, nil, ADDED_0928, nil, revealSuffix)
			local tint = AddDropdown("REVEALTINT", "BLUE", WildMaps:GetRevealTintChoices(), function() WildMaps:RefreshReveal() WildMaps:RefreshZoneDetail() end, nil, ADDED_0928)
			maset:AddDependency(tint, function() return type(MAUTTAB) == "table" and (MAUTTAB["REVEALMAP"] == true or MAUTTAB["MAPSTYLE"] ~= "MAP" or (MAUTTAB["CITYMAPSTYLE"] or MAUTTAB["MAPSTYLE"]) ~= "MAP") end, 0)
		end

		if WildMaps.HasDiscoveryAreas ~= nil and WildMaps:HasDiscoveryAreas() then
			AddTooltip(AddCheckbox("DISCOVERYAREAS", false, function() WildMaps:RefreshDiscoveryAreas() end, nil, "2026-12-12"), "LID_DISCOVERYAREAS", "LID_DISCOVERYAREASDESC")
			local areaTint = AddDropdown("DISCOVERYAREATINT", "GOLD", WildMaps:GetDiscoveryAreaTintChoices(), function() WildMaps:RefreshDiscoveryAreas() end, nil, "2026-12-12")
			maset:AddDependency(areaTint, function() return type(MAUTTAB) == "table" and MAUTTAB["DISCOVERYAREAS"] == true end, 0)
		end
	end

	AddCategory("MAPICONS", 1, nil, nil, "LID_MODMAPICONSDESC", MakeModuleToggle("MAPICONS"))
	local iconModules = {
		MakeModuleEntry("PIERS", "LID_PIERS", "LID_SUBPIERSDESC", "Interface\\AddOns\\WildMaps\\media\\vessel_ship"),
		MakeModuleEntry("DUNGEONS", "LID_DUNGEONS", "LID_SUBDUNGEONSDESC", "Interface\\Icons\\INV_Misc_Bone_Skull_02"),
		MakeModuleEntry("MEETINGSTONES", "LID_MEETINGSTONES", "LID_SUBMEETINGSTONESDESC", "Interface\\AddOns\\WildMaps\\media\\meetingstone"),
	}
	if WildMaps:IsForever() then
		tinsert(iconModules, MakeModuleEntry("SPIRITHEALERS", "LID_SPIRITHEALERS", "LID_SUBSPIRITHEALERSDESC", "Interface\\AddOns\\WildMaps\\media\\spirithealer"))
		tinsert(iconModules, MakeModuleEntry("CONVERGENCES", "LID_CONVERGENCES", "LID_SUBCONVERGENCESDESC", "Interface\\Icons\\Spell_Arcane_Arcane04"))
	end
	if WildMaps.CanShowGatherNodes ~= nil and WildMaps:CanShowGatherNodes() then
		tinsert(iconModules, MakeModuleEntry("GATHERNODES", "LID_GATHERNODES", "LID_SUBGATHERNODESDESC", "Interface\\Icons\\Trade_Herbalism", false))
	end
	tinsert(iconModules, MakeModuleEntry("FLIGHTPOINTS", "LID_FLIGHTPOINTS", "LID_SUBFLIGHTPOINTSDESC", "Interface\\Icons\\Ability_Mount_Gryphon_01"))
	tinsert(iconModules, MakeModuleEntry("ZONECROSSINGS", "LID_ZONECROSSINGS", "LID_SUBZONECROSSINGSDESC", "Interface\\Icons\\INV_Misc_Map_01"))
	if WildMaps.RefreshAreaPOIs ~= nil then
		tinsert(iconModules, MakeModuleEntry("AREAPOIS", "LID_AREAPOIS", "LID_SUBAREAPOISDESC", "Interface\\Icons\\Spell_Arcane_TeleportStormWind"))
	end
	if WildMaps.LibraryBookPinsAvailable ~= nil and WildMaps:LibraryBookPinsAvailable() then
		tinsert(iconModules, MakeModuleEntry("LIBRARYBOOKS", "LID_LIBRARYBOOKS", "LID_SUBLIBRARYBOOKSDESC", "Interface\\Icons\\INV_Misc_Book_09"))
	end
	if WildMaps.RefreshProfessionLocations ~= nil then
		tinsert(iconModules, MakeModuleEntry("PROFESSIONLOCATIONS", "LID_PROFESSIONLOCATIONS", "LID_SUBPROFESSIONLOCATIONSDESC", "Interface\\Icons\\Spell_Nature_MoonGlow"))
	end
	if WildMaps.RefreshDarkmoonFaire ~= nil then
		tinsert(iconModules, MakeModuleEntry("DARKMOONFAIRE", "LID_DARKMOONFAIRE", "LID_SUBDARKMOONFAIREDESC", "Interface\\Icons\\INV_Misc_Ticket_Darkmoon_01"))
	end
	if WildMaps.HasNpcServicesData ~= nil and WildMaps:HasNpcServicesData() then
		tinsert(iconModules, MakeModuleEntry("NPCSERVICES", "LID_NPCSERVICES", "LID_SUBNPCSERVICESDESC", "Interface\\Icons\\INV_Misc_Coin_02"))
	end
	if WildMaps:IsForever() or WildMaps.RefreshQuestTurnIns or WildMaps.RefreshQuestGivers or WildMaps.HasQuestItemTooltip then
		tinsert(iconModules, MakeModuleEntry("QUESTS", "LID_QUESTS", "LID_MODQUESTSDESC", "Interface\\GossipFrame\\AvailableQuestIcon"))
	end
	Appearance.mapIconsGrid = maset:AddModuleGrid({
		["label"] = "LID_SUBMODULES",
		["search"] = "mapicons submodules",
		["whatsNew"] = false,
		["columns"] = 2,
		["modules"] = iconModules,
	})

	AddCategory("PIERS", 2, nil, nil, "LID_SUBPIERSDESC", MakeModuleToggle("PIERS"), true)
	AddDropdown("PIERICONSTYLE", "NEW", {
		{value = "NEW", label = WildMaps:Trans("LID_PIERICONNEW")},
		{value = "PORTALS", label = WildMaps:Trans("LID_PIERICONPORTALS")},
	}, function() WildMaps:RefreshPins() end)
	AddPinCategory("WORLDMAPPINS", RefreshPins)
	AddCheckbox("MINIMAPPINS", true, function() WildMaps:RefreshPins() end)
	AddPinMinimapSize("WORLDMAPPINS", "MINIMAPPINS")
	if WildMaps.TRANSPORTROUTES ~= nil then
		AddPinCategory("VESSELWORLDMAPPINS", function() WildMaps:RefreshTransports() end, "LID_VESSELWORLDMAPPINS", "2026-10-28")
		AddCheckbox("VESSELMINIMAPPINS", true, function() WildMaps:RefreshTransports() end, nil, "2026-10-28")
		AddPinMinimapSize("VESSELWORLDMAPPINS", "VESSELMINIMAPPINS", function() WildMaps:RefreshTransports() end)
	end

	AddExploreCheckbox("PIER")
	AddCategory("DUNGEONS", 2, nil, nil, "LID_SUBDUNGEONSDESC", MakeModuleToggle("DUNGEONS"), true)
	AddPinCategory("DUNGEONWORLDMAPPINS", RefreshPins)
	AddSharedCheckbox("DUNGEONMINIMAPPINS", "LID_MINIMAPPINS")
	AddPinMinimapSize("DUNGEONWORLDMAPPINS", "DUNGEONMINIMAPPINS")
	AddExploreCheckbox("DUNGEON")
	AddCategory("MEETINGSTONES", 2, nil, ADDED_0928, "LID_SUBMEETINGSTONESDESC", MakeModuleToggle("MEETINGSTONES"), true)
	AddPinCategory("MEETINGSTONEWORLDMAPPINS", RefreshPins, nil, ADDED_0928)
	AddSharedCheckbox("MEETINGSTONEMINIMAPPINS", "LID_MINIMAPPINS", ADDED_0928)
	AddPinMinimapSize("MEETINGSTONEWORLDMAPPINS", "MEETINGSTONEMINIMAPPINS")
	AddExploreCheckbox("MEETINGSTONE")

	if WildMaps:IsForever() then
		AddCategory("SPIRITHEALERS", 2, nil, "2026-10-06", "LID_SUBSPIRITHEALERSDESC", MakeModuleToggle("SPIRITHEALERS"), true)
		AddPinCategory("SPIRITHEALERWORLDMAPPINS", RefreshPins)
		AddCheckbox("SPIRITHEALERMINIMAPPINS", false, function() WildMaps:RefreshPins() end, "LID_MINIMAPPINS")
		AddPinMinimapSize("SPIRITHEALERWORLDMAPPINS", "SPIRITHEALERMINIMAPPINS")
		AddDropdown("SPIRITHEALERSTYLE", "NORMAL", {
			{value = "NORMAL", label = WildMaps:Trans("LID_NORMAL")},
			{value = "CHIBI", label = "Chibi"},
			{value = "SIMPLE", label = WildMaps:Trans("LID_SPIRITHEALERSIMPLE")},
		}, function() WildMaps:RefreshPins() end)
		AddExploreCheckbox("SPIRITHEALER")
		AddCategory("CONVERGENCES", 2, nil, ADDED_1017, "LID_SUBCONVERGENCESDESC", MakeModuleToggle("CONVERGENCES"), true)
		AddPinCategory("CONVERGENCEWORLDMAPPINS", RefreshPins, nil, ADDED_1017)
		AddCheckbox("CONVERGENCEMINIMAPPINS", false, function() WildMaps:RefreshPins() end, "LID_MINIMAPPINS", ADDED_1017)
		AddPinMinimapSize("CONVERGENCEWORLDMAPPINS", "CONVERGENCEMINIMAPPINS")
		AddCheckbox("CONVERGENCENONSKYBORNE", false, function()
			WildMaps:RefreshPins()
			if WildMaps.RefreshPinToggles ~= nil then WildMaps:RefreshPinToggles() end
		end, "LID_CONVERGENCENONSKYBORNE", ADDED_1017)
		AddExploreCheckbox("CONVERGENCE")
	end

	AddCategory("FLIGHTPOINTS", 2, nil, nil, "LID_SUBFLIGHTPOINTSDESC", MakeModuleToggle("FLIGHTPOINTS"), true)
	AddPinCategory("FLIGHTWORLDMAPPINS", RefreshPins)
	AddCheckbox("FLIGHTMINIMAPPINS", true, function() WildMaps:RefreshPins() end, "LID_MINIMAPPINS")
	AddPinMinimapSize("FLIGHTWORLDMAPPINS", "FLIGHTMINIMAPPINS")
	AddTooltip(AddCheckbox("FLIGHTOPPOSITEFACTION", false, RefreshPins, nil, "2026-12-12"), "LID_FLIGHTOPPOSITEFACTION", "LID_FLIGHTOPPOSITEFACTIONDESC")
	AddExploreCheckbox("FLIGHT")
	AddCategory("ZONECROSSINGS", 2, nil, ADDED_1003, "LID_SUBZONECROSSINGSDESC", MakeModuleToggle("ZONECROSSINGS"), true)
	AddPinCategory("CROSSINGWORLDMAPPINS", RefreshPins, nil, ADDED_1003)
	AddExploreCheckbox("CROSSING")
	if WildMaps.RefreshAreaPOIs ~= nil then
		AddCategory("AREAPOIS", 2, nil, "2026-10-28", "LID_SUBAREAPOISDESC", MakeModuleToggle("AREAPOIS"), true)
		AddPinEnabled("TOWNPOIS", function() WildMaps:RefreshAreaPOIs() end, "LID_TOWNPOIS", "2026-10-28")
		AddTooltip(Requires(AddCheckbox("TOWNPOISEXTENDED", false, function() WildMaps:RefreshAreaPOIs() end, nil, "2026-12-17"), "TOWNPOIS_ENABLED"), "LID_TOWNPOISEXTENDED", "LID_TOWNPOISEXTENDEDDESC")
		AddTooltip(Requires(AddCheckbox("TOWNPOISOPPOSITEFACTION", false, function() WildMaps:RefreshAreaPOIs() end, nil, "2026-12-12"), "TOWNPOIS_ENABLED"), "LID_TOWNPOISOPPOSITEFACTION", "LID_TOWNPOISOPPOSITEFACTIONDESC")
		AddPinEnabled("CAPITALPOIS", function() WildMaps:RefreshAreaPOIs() end, "LID_CAPITALPOIS", "2026-10-28")
		AddTooltip(Requires(AddCheckbox("CAPITALPOISOPPOSITEFACTION", false, function() WildMaps:RefreshAreaPOIs() end, nil, "2026-12-12"), "CAPITALPOIS_ENABLED"), "LID_CAPITALPOISOPPOSITEFACTION", "LID_CAPITALPOISOPPOSITEFACTIONDESC")
	end

	if WildMaps.LibraryBookPinsAvailable ~= nil and WildMaps:LibraryBookPinsAvailable() then
		AddCategory("LIBRARYBOOKS", 2, nil, "2026-11-13", "LID_SUBLIBRARYBOOKSDESC", MakeModuleToggle("LIBRARYBOOKS"), true)
		AddPinCategory("LIBRARYBOOKWORLDMAPPINS", function() WildMaps:RefreshLibraryBooks() end, nil, "2026-11-13")
		AddCheckbox("LIBRARYBOOKMINIMAPPINS", true, function() WildMaps:RefreshPins() end, "LID_MINIMAPPINS", "2026-11-13")
		AddPinMinimapSize("LIBRARYBOOKWORLDMAPPINS", "LIBRARYBOOKMINIMAPPINS")
		AddTooltip(AddCheckbox("LIBRARYBOOKSHOWUNEXPLORED", true, function() WildMaps.LibraryBooks.Set("LIBRARYBOOKSHOWUNEXPLORED", MAUTTAB["LIBRARYBOOKSHOWUNEXPLORED"] == true) end, "LID_SHOWUNEXPLORED", "2026-11-13"), "LID_SHOWUNEXPLORED", "LID_LIBRARYBOOKSHOWUNEXPLOREDDESC")
	end

	if WildMaps.RefreshProfessionLocations ~= nil then
		local refreshProf = function() WildMaps:RefreshProfessionLocations() end
		AddCategory("PROFESSIONLOCATIONS", 2, nil, "2026-12-12", "LID_SUBPROFESSIONLOCATIONSDESC", MakeModuleToggle("PROFESSIONLOCATIONS"), true)
		AddTooltip(AddPinCategory("PROFESSIONWORLDMAPPINS", refreshProf, "LID_PROFESSIONWORLDMAPPINS", "2026-12-12"), "LID_PROFESSIONWORLDMAPPINS", "LID_PROFESSIONWORLDMAPPINSDESC")
		AddCheckbox("PROFESSIONMINIMAPPINS", true, refreshProf, "LID_MINIMAPPINS", "2026-12-12")
		AddPinMinimapSize("PROFESSIONWORLDMAPPINS", "PROFESSIONMINIMAPPINS", refreshProf)
		AddExploreCheckbox("PROFESSION")
	end

	if WildMaps.RefreshDarkmoonFaire ~= nil then
		local refreshDmf = function() WildMaps:RefreshDarkmoonFaire() end
		AddCategory("DARKMOONFAIRE", 2, nil, "2026-12-16", "LID_SUBDARKMOONFAIREDESC", MakeModuleToggle("DARKMOONFAIRE"), true)
		AddTooltip(AddPinCategory("DARKMOONWORLDMAPPINS", refreshDmf, "LID_DARKMOONWORLDMAPPINS", "2026-12-16"), "LID_DARKMOONWORLDMAPPINS", "LID_DARKMOONWORLDMAPPINSDESC")
		AddCheckbox("DARKMOONMINIMAPPINS", true, refreshDmf, "LID_MINIMAPPINS", "2026-12-16")
		AddPinMinimapSize("DARKMOONWORLDMAPPINS", "DARKMOONMINIMAPPINS", refreshDmf)
	end

	if WildMaps.HasNpcServicesData ~= nil and WildMaps:HasNpcServicesData() then
		local refreshNpc = function() WildMaps:RefreshNpcServices() end
		AddCategory("NPCSERVICES", 2, nil, "2026-12-22", "LID_SUBNPCSERVICESDESC", MakeModuleToggle("NPCSERVICES"), true)
		AddTooltip(AddPinCategory("NPCSERVICEWORLDMAPPINS", refreshNpc, "LID_NPCSERVICEWORLDMAPPINS", "2026-12-22"), "LID_NPCSERVICEWORLDMAPPINS", "LID_NPCSERVICEWORLDMAPPINSDESC")
		AddCheckbox("NPCSERVICEMINIMAPPINS", true, refreshNpc, "LID_MINIMAPPINS", "2026-12-22")
		AddPinMinimapSize("NPCSERVICEWORLDMAPPINS", "NPCSERVICEMINIMAPPINS", refreshNpc)
		AddTooltip(Requires(AddCheckbox("NPCSERVICEALLCLASSES", false, refreshNpc, nil, "2026-12-22"), "NPCSERVICEWORLDMAPPINS_ENABLED"), "LID_NPCSERVICEALLCLASSES", "LID_NPCSERVICEALLCLASSESDESC")
		local function AddNpcServiceNodes(nodes, level)
			for _, node in ipairs(nodes or {}) do
				if WildMaps:IsNpcServiceNodeAvailable(node) then
					if node.children ~= nil then
						AddCategory("NPCSERVICES_" .. strupper(node.id), level, node.label)
						AddNpcServiceNodes(node.children, level + 1)
					elseif node.key ~= nil then
						local icon = node.atlas ~= nil and {["atlas"] = node.atlas[1], ["fallback"] = node.file} or node.file
						Requires(AddCheckbox(node.key, node.default, refreshNpc, node.label, nil, icon), "NPCSERVICEWORLDMAPPINS_ENABLED")
					end
				end
			end
		end

		AddNpcServiceNodes(WildMaps:GetNpcServiceTree(), 3)
	end

	if WildMaps:IsForever() or WildMaps.RefreshQuestTurnIns or WildMaps.RefreshQuestGivers or WildMaps.HasQuestItemTooltip then
		AddCategory("QUESTS", 2, nil, ADDED_1104, "LID_MODQUESTSDESC", MakeModuleToggle("QUESTS"), true)
		if WildMaps.RefreshQuestGivers then
			local questIcons = {
				["QUESTGIVERNORMAL"] = "Interface\\GossipFrame\\AvailableQuestIcon",
				["QUESTGIVERDUNGEON"] = WildMaps.QUEST_DUNGEON_START_ICON or "Interface\\AddOns\\WildMaps\\media\\quest_dungeon_start",
				["QUESTGIVERRAID"] = WildMaps.QUEST_RAID_START_ICON or "Interface\\AddOns\\WildMaps\\media\\quest_raid_start",
				["QUESTGIVEREVENT"] = WildMaps.QUEST_EVENT_START_ICON or "Interface\\AddOns\\WildMaps\\media\\quest_event_start",
				["QUESTGIVERDAILY"] = "Interface\\GossipFrame\\DailyQuestIcon",
				["QUESTGIVERREP"] = {
					["atlas"] = "quest-recurring-available",
					["fallback"] = "Interface\\GossipFrame\\DailyQuestIcon"
				},
				["QUESTGIVERPVP"] = WildMaps.QUEST_PVP_START_ICON or "Interface\\AddOns\\WildMaps\\media\\quest_pvp_start",
				["QUESTGIVERCLOTH"] = WildMaps.QUEST_CLOTH_START_ICON or "Interface\\AddOns\\WildMaps\\media\\quest_cloth_start",
			}
			AddTooltip(AddPinCategory("QUESTGIVERWORLDMAPPINS", function() WildMaps:RefreshQuestGivers() end, "LID_QUESTGIVERWORLDMAPPINS", ADDED_1104, "Interface\\GossipFrame\\AvailableQuestIcon"), "LID_QUESTGIVERWORLDMAPPINS", "LID_QUESTGIVERWORLDMAPPINSDESC")
			for _, key in ipairs({"QUESTGIVERNORMAL", "QUESTGIVERDUNGEON", "QUESTGIVERRAID"}) do
				Requires(AddCheckbox(key, true, function() WildMaps:RefreshQuestGivers() end, nil, "2026-11-30", questIcons[key]), "QUESTGIVERWORLDMAPPINS_ENABLED")
			end

			for _, key in ipairs({"QUESTGIVEREVENT", "QUESTGIVERDAILY", "QUESTGIVERREP", "QUESTGIVERPVP", "QUESTGIVERCLOTH"}) do
				local added = key == "QUESTGIVERCLOTH" and "2026-11-20" or (key == "QUESTGIVERREP" or key == "QUESTGIVERPVP") and "2026-11-16" or ADDED_1104
				Requires(AddCheckbox(key, false, function() WildMaps:RefreshQuestGivers() end, nil, added, questIcons[key]), "QUESTGIVERWORLDMAPPINS_ENABLED")
			end

			local unexplored = AddCheckbox("QUESTGIVERSHOWUNEXPLORED", true, function() WildMaps:RefreshQuestGivers() end, "LID_SHOWUNEXPLORED", "2026-12-07")
			Requires(unexplored, "QUESTGIVERWORLDMAPPINS_ENABLED")
			AddTooltip(unexplored, "LID_SHOWUNEXPLORED", "LID_QUESTGIVERSHOWUNEXPLOREDDESC")
			local hideRep = AddCheckbox("QUESTGIVERHIDEREPUTATION", true, function()
				WildMaps:RefreshQuestGivers()
				if WildMaps.RefreshQuestNameplates ~= nil then WildMaps:RefreshQuestNameplates() end
			end, nil, "2026-12-20")
			Requires(hideRep, "QUESTGIVERWORLDMAPPINS_ENABLED")
			AddTooltip(hideRep, "LID_QUESTGIVERHIDEREPUTATION", "LID_QUESTGIVERHIDEREPUTATIONDESC")
			if hideRep.uiElement ~= nil and hideRep.uiElement.setting ~= nil then hideRep.uiElement.setting.tooltip = "LID_QUESTGIVERHIDEREPUTATIONDESC" end
			if WildMaps:GetQuestTurnInDefault() then AddTooltip(AddCheckbox("QUESTGIVERTURNIN", true, function() WildMaps:RefreshQuestGivers() end, nil, ADDED_1104, "Interface\\GossipFrame\\ActiveQuestIcon"), "LID_QUESTGIVERTURNIN", "LID_QUESTGIVERTURNINDESC") end
		end

		if WildMaps.RefreshQuestTurnIns then AddPinCategory("QUESTTURNINWORLDMAPPINS", function() WildMaps:RefreshQuestTurnIns() end, "LID_QUESTTURNINWORLDMAPPINS", "2026-10-07", "Interface\\GossipFrame\\ActiveQuestIcon") end
		if WildMaps.HasQuestItemTooltip then AddTooltip(AddCheckbox("QUESTITEMTOOLTIP", true, nil, nil, "2026-11-24"), "LID_QUESTITEMTOOLTIP", "LID_QUESTITEMTOOLTIPDESC") end
		if WildMaps.HasQuestNpcTooltip then AddTooltip(AddCheckbox("QUESTNPCTOOLTIP", true, nil, nil, "2026-12-12"), "LID_QUESTNPCTOOLTIP", "LID_QUESTNPCTOOLTIPDESC") end
		if WildMaps.RefreshQuestNameplates then
			local function RefreshNameplates()
				WildMaps:RefreshQuestNameplates()
			end

			local owner = WildMaps:GetQuestNameplatesOwner()
			local function RequiresNameplates(control)
				return maset:AddDependency(control, function() return owner == nil and type(MAUTTAB) == "table" and MAUTTAB["QUESTNAMEPLATES"] == true end)
			end

			local nameplateSuffix = owner and function() return "|cffff8000(" .. WildMaps:Trans("LID_HANDLEDBYADDON", nil, owner) .. ")|r" end or nil
			local nameplates = AddCheckbox("QUESTNAMEPLATES", false, RefreshNameplates, nil, "2026-12-03", "Interface\\Cursor\\Attack", nameplateSuffix)
			AddTooltip(nameplates, "LID_QUESTNAMEPLATES", "LID_QUESTNAMEPLATESDESC")
			if owner then maset:AddDependency(nameplates, function() return false end, 0) end
			AddTooltip(RequiresNameplates(AddCheckbox("QUESTNAMEPLATESTARTERS", true, RefreshNameplates, nil, "2026-12-10", "Interface\\AddOns\\WildMaps\\media\\quest_item_start")), "LID_QUESTNAMEPLATESTARTERS", "LID_QUESTNAMEPLATESTARTERSDESC")
			AddTooltip(RequiresNameplates(AddCheckbox("QUESTNAMEPLATETEXT", true, RefreshNameplates, nil, "2026-12-07")), "LID_QUESTNAMEPLATETEXT", "LID_QUESTNAMEPLATETEXTDESC")
			AddTooltip(RequiresNameplates(AddCheckbox("QUESTNAMEPLATEBAR", false, RefreshNameplates, nil, "2026-12-07")), "LID_QUESTNAMEPLATEBAR", "LID_QUESTNAMEPLATEBARDESC")
			maset:AddDependency(
				AddSlider("QUESTNAMEPLATEBARGAP", 4, 0, 20, 1, RefreshNameplates, nil, "2026-12-07"),
				function() return owner == nil and type(MAUTTAB) == "table" and MAUTTAB["QUESTNAMEPLATES"] == true and MAUTTAB["QUESTNAMEPLATEBAR"] == true end,
				2
			)
			RequiresNameplates(
				AddDropdown(
					"QUESTNAMEPLATEANCHOR",
					"LEFT",
					{
						{["value"] = "LEFT", ["label"] = WildMaps:Trans("LID_QUESTNAMEPLATELEFT")},
						{["value"] = "RIGHT", ["label"] = WildMaps:Trans("LID_QUESTNAMEPLATERIGHT")},
						{["value"] = "TOP", ["label"] = WildMaps:Trans("LID_QUESTNAMEPLATETOP")}
					},
					RefreshNameplates,
					nil,
					"2026-12-03"
				)
			)

			RequiresNameplates(AddSlider("QUESTNAMEPLATEX", -25, -60, 60, 1, RefreshNameplates, nil, "2026-12-03"))
			RequiresNameplates(AddSlider("QUESTNAMEPLATEY", 0, -40, 40, 1, RefreshNameplates, nil, "2026-12-03"))
			RequiresNameplates(AddSlider("QUESTNAMEPLATESIZE", 18, 8, 40, 1, RefreshNameplates, nil, "2026-12-03"))
		end
	end

	AddCategory("NAVIGATION", 1, nil, ADDED_0928, "LID_MODNAVIGATIONDESC", MakeModuleToggle("NAVIGATION"))
	AddTooltip(AddCheckbox("ALWAYSSHOWWAYPOINT", false, nil, nil, ADDED_0928), "LID_ALWAYSSHOWWAYPOINT", "LID_ALWAYSSHOWWAYPOINTDESC")
	AddTooltip(AddCheckbox("WAYPOINTPINICON", true, function() if WildMaps.UpdateWaypointPinBadge ~= nil then WildMaps:UpdateWaypointPinBadge() end end, nil, "2026-12-01"), "LID_WAYPOINTPINICON", "LID_WAYPOINTPINICONDESC")
	AddTooltip(AddCheckbox("WAYPOINTFADE", true, nil, nil, "2026-11-30"), "LID_WAYPOINTFADE", "LID_WAYPOINTFADEDESC")
	Requires(AddSlider("WAYPOINTFADERADIUS", 15, 5, 100, 5, nil, nil, "2026-11-30"), "WAYPOINTFADE")
	if (C_Navigation and C_Navigation.GetDistance) or WorldMapPin_GetDistance then
		AddDropdown("WAYPOINTDISTANCE", "METERS", {
			{["value"] = "METERS", ["label"] = WildMaps:Trans("LID_DISTANCEMETERS")},
			{["value"] = "YARDS", ["label"] = WildMaps:Trans("LID_DISTANCEYARDS")}
		})
	end

	AddCategory("INSTANCEMAPS", 1, nil, ADDED_1004, "LID_MODINSTANCESDESC", MakeModuleToggle("INSTANCEMAPS"))
	if WildMaps.nativeInstanceMaps then
		AddCheckbox("DUNGEONMAPS", true, nil, nil, ADDED_0927)
		AddCheckbox("RAIDMAPS", true, nil, nil, ADDED_0927)
	else
		if WildMaps.IsInstancePositionAvailable ~= nil and WildMaps:IsInstancePositionAvailable() then
			AddTooltip(AddSharedCheckbox("INSTANCEPLAYERPOS", "LID_INSTANCEPLAYERPOS", "2026-11-26"), "LID_INSTANCEPLAYERPOS", "LID_INSTANCEPLAYERPOSDESC")
			AddTooltip(AddSharedCheckbox("INSTANCEGROUPPOS", "LID_INSTANCEGROUPPOS", "2026-11-28"), "LID_INSTANCEGROUPPOS", "LID_INSTANCEGROUPPOSDESC")
		end
		if WildMaps.GetInstancePinScale ~= nil then
			local pinScale = maset:AddSlider({
				["label"] = "LID_INSTANCEPINSCALE",
				["search"] = "INSTANCEPINSCALE",
				["added"] = "2026-11-30",
				["value"] = math.floor(WildMaps:GetInstancePinScale() * 100 + 0.5),
				["min"] = 50,
				["max"] = 250,
				["step"] = 5,
				["decimals"] = 0,
				["func"] = function(value) WildMaps:SetInstancePinScale(value / 100) end
			})
			maset:AddDependency(pinScale, function() return type(MAUTTAB) ~= "table" or MAUTTAB["INSTANCEPLAYERPOS"] ~= false or MAUTTAB["INSTANCEGROUPPOS"] ~= false end, 0)
		end
		AddTooltip(AddCheckbox("INSTANCEOVERLAY", true, function()
			if WildMaps.RefreshInstanceOverlay ~= nil then WildMaps:RefreshInstanceOverlay() end
		end, nil, "2026-12-23"), "LID_INSTANCEOVERLAY", "LID_INSTANCEOVERLAYDESC")
		AddTooltip(AddCheckbox("INSTANCEOVERLAYAUTOOPEN", true, function()
			if WildMaps.RefreshInstanceOverlay ~= nil then WildMaps:RefreshInstanceOverlay() end
		end, nil, "2026-12-25"), "LID_INSTANCEOVERLAYAUTOOPEN", "LID_INSTANCEOVERLAYAUTOOPENDESC")
		AddTooltip(AddCheckbox("INSTANCEOVERLAYMINIMAPROUTE", true, function()
			if WildMaps.RefreshInstanceOverlayMinimapRoute ~= nil then WildMaps:RefreshInstanceOverlayMinimapRoute() end
		end, nil, "2026-12-25"), "LID_INSTANCEOVERLAYMINIMAPROUTE", "LID_INSTANCEOVERLAYMINIMAPROUTEDESC")
		AddTooltip(AddSharedCheckbox("INSTANCEMAPTOOLBAR", "LID_INSTANCEMAPTOOLBAR", "2026-12-17"), "LID_INSTANCEMAPTOOLBAR", "LID_INSTANCEMAPTOOLBARDESC")
		AddTooltip(AddSharedCheckbox("INSTANCEMAPGROUPLIST", "LID_INSTANCEMAPGROUPLIST", "2026-12-17"), "LID_INSTANCEMAPGROUPLIST", "LID_INSTANCEMAPGROUPLISTDESC")
		AddSharedCheckbox("INSTANCEPINS_BOSS", "LID_SHOWBOSSPINS", ADDED_1004)
		AddTooltip(AddSharedCheckbox("INSTANCEPINS_PATROL", "LID_ANIMATEPATROLBOSSES", "2026-12-11"), "LID_ANIMATEPATROLBOSSES", "LID_ANIMATEPATROLBOSSESDESC")
		AddTooltip(AddSharedCheckbox("INSTANCEPINS_ROUTE", "LID_SHOWINSTANCEROUTE", "2026-12-17"), "LID_SHOWINSTANCEROUTE", "LID_SHOWINSTANCEROUTEDESC")
		AddTooltip(AddSharedCheckbox("BOSSDRAGONS", "LID_BOSSDRAGONS", "2026-11-30"), "LID_BOSSDRAGONS", "LID_BOSSDRAGONSDESC")
		AddTooltip(AddSharedCheckbox("BOSSRAREDRAGONS", "LID_BOSSRAREDRAGONS", "2026-11-30"), "LID_BOSSRAREDRAGONS", "LID_BOSSRAREDRAGONSDESC")
		AddSharedCheckbox("INSTANCEPINS_ITEM", "LID_SHOWQUESTITEMPINS", ADDED_1004)
		AddSharedCheckbox("INSTANCEPINS_QUEST", "LID_SHOWQUESTPINS", "2026-11-15")
		AddSharedCheckbox("INSTANCEPINS_ENTRANCE", "LID_SHOWENTRANCEPINS", ADDED_1004)
		AddSharedCheckbox("INSTANCEPINS_LEVEL", "LID_SHOWLEVELPINS", ADDED_1004)
	end

	AddCategory("RAREALERTS", 1, nil, ADDED_1202, "LID_MODRAREALERTSDESC", MakeModuleToggle("RAREALERTS"))
	AddSharedCheckbox("RAREALERT_DUNGEON", "LID_RAREALERT_DUNGEON", ADDED_1202)
	AddSharedCheckbox("RAREALERT_WORLD", "LID_RAREALERT_WORLD", ADDED_1202)
	maset:AddActionRow({
		["search"] = "rarealert raretest test",
		["whatsNew"] = false,
		["buttons"] = {
			{
				["label"] = "LID_RAREALERTTEST",
				["func"] = function()
					if WildMaps.RareAlert ~= nil then WildMaps.RareAlert:Test() end
				end,
			},
		},
	})

	AddCategory("SOCIAL", 1, nil, ADDED_1202, "LID_MODSOCIALDESC", MakeModuleToggle("SOCIAL"))
	if WildMaps.RefreshPartyMembers then
		AddCategory("SOCIALPARTY", 2, "LID_PARTYWIDGET", "2026-11-28")
		local refreshParty = function() WildMaps:RefreshPartyMembers() end
		AddTooltip(AddPinEnabled("PARTYMEMBERPINS", refreshParty, "LID_PARTYMEMBERPINS", "2026-11-28"), "LID_PARTYMEMBERPINS", "LID_PARTYMEMBERPINSDESC")
		AddPinSize("PARTYMEMBERPINS", refreshParty, ADDED_1202)
		AddTooltip(AddCheckbox("GROUPTOOLTIPCLASSCOLOR", true, nil, nil, "2026-12-17"), "LID_GROUPTOOLTIPCLASSCOLOR", "LID_GROUPTOOLTIPCLASSCOLORDESC")
	end
	if WildMaps.RefreshGuildMembers then
		AddCategory("SOCIALGUILD", 2, "LID_GUILDMEMBERS", "2026-10-29")
		local refreshGuild = function() WildMaps:RefreshGuildMembers() end
		local guildPins = AddPinEnabled("GUILDMEMBERPINS", refreshGuild, "LID_GUILDMEMBERPINS", "2026-10-29")
		AddTooltip(guildPins, "LID_GUILDMEMBERPINS", "LID_GUILDMEMBERPINSDESC")
		AddPinSize("GUILDMEMBERPINS", refreshGuild, ADDED_1202)
		for _, key in ipairs({"GUILDMEMBERLEVEL", "GUILDMEMBERNAME", "GUILDMEMBERSHARE", "GUILDMEMBERZONES"}) do
			local default = key == "GUILDMEMBERSHARE" or key == "GUILDMEMBERZONES"
			local control = AddCheckbox(key, default, function()
				WildMaps:SetSharedSetting(key, WildMaps:GetConfig(key, default))
				WildMaps:RefreshGuildMembers()
			end, nil, key == "GUILDMEMBERZONES" and "2026-11-11" or (default and "2026-10-29" or "2026-11-06"))
			guildCheckboxes[key] = control
			if key ~= "GUILDMEMBERSHARE" then Requires(control, "GUILDMEMBERPINS_ENABLED") end
			AddTooltip(control, "LID_" .. key, "LID_" .. key .. "DESC")
		end
	end
	if WildMaps.RefreshFriendMembers then
		AddCategory("SOCIALFRIENDS", 2, "LID_FRIENDMEMBERS", "2026-11-18")
		local refreshFriends = function() WildMaps:RefreshFriendMembers() end
		AddTooltip(AddPinEnabled("FRIENDMEMBERPINS", refreshFriends, "LID_FRIENDMEMBERPINS", "2026-11-18"), "LID_FRIENDMEMBERPINS", "LID_FRIENDMEMBERPINSDESC")
		AddPinSize("FRIENDMEMBERPINS", refreshFriends, ADDED_1202)
		AddTooltip(AddCheckbox("FRIENDMEMBERSHARE", true, refreshFriends, nil, "2026-11-18"), "LID_FRIENDMEMBERSHARE", "LID_FRIENDMEMBERSHAREDESC")
	end
	if WildMaps.RefreshCommunityMembers then
		AddCategory("SOCIALCOMMUNITY", 2, "LID_COMMUNITYMEMBERS", "2026-12-07")
		local refreshCommunity = function() WildMaps:RefreshCommunityMembers() end
		AddTooltip(AddPinEnabled("COMMUNITYMEMBERPINS", refreshCommunity, "LID_COMMUNITYMEMBERPINS", "2026-12-07"), "LID_COMMUNITYMEMBERPINS", "LID_COMMUNITYMEMBERPINSDESC")
		AddPinSize("COMMUNITYMEMBERPINS", refreshCommunity, "2026-12-07")
		AddTooltip(Requires(AddCheckbox("COMMUNITYMEMBERZONES", true, refreshCommunity, nil, "2026-12-07"), "COMMUNITYMEMBERPINS_ENABLED"), "LID_COMMUNITYMEMBERZONES", "LID_COMMUNITYMEMBERZONESDESC")
		AddTooltip(AddCheckbox("COMMUNITYMEMBERSHARE", true, refreshCommunity, nil, "2026-12-07"), "LID_COMMUNITYMEMBERSHARE", "LID_COMMUNITYMEMBERSHAREDESC")
	end
	if WildMaps.RefreshCustomMarkers then
		AddCategory("SOCIALMARKERS", 2, "LID_CUSTOMMARKERS", "2026-11-13")
		AddTooltip(AddPinCategory("CUSTOMMARKERWORLDMAPPINS", function() WildMaps:RefreshCustomMarkers() end, "LID_CUSTOMMARKERWORLDMAPPINS", "2026-11-13"), "LID_CUSTOMMARKERWORLDMAPPINS", "LID_CUSTOMMARKERWORLDMAPPINSDESC")
	end

	AddCategory("BATTLEFIELDMAP", 1, nil, ADDED_0927, "LID_MODBATTLEFIELDDESC", MakeModuleToggle("BATTLEFIELDMAP"))
	AddCheckbox("BATTLEFIELDMAPSCALE", true, function() WildMaps:RefreshBattlefieldMap() end, nil, ADDED_0927)
	AddCheckbox("BATTLEFIELDMAPFADE", true, function() WildMaps:RefreshBattlefieldMap() end, nil, ADDED_0927)
	Requires(AddSlider("BATTLEFIELDMAPFADEOPACITY", 50, 0, 100, 5, function() WildMaps:RefreshBattlefieldMap() end, "LID_WORLDMAPFADEOPACITY", ADDED_0927), "BATTLEFIELDMAPFADE")

	Appearance.Sync()
	maset:UpdateDependencies()
	maset:ResumeLayout()
	WildMaps:CreateMinimapButton({
		["name"] = "WildMaps",
		["icon"] = ICON,
		["dbtab"] = MAUTTAB,
		["vTT"] = {{format("|T%d:16:16:0:0|t WildMaps", ICON), "v" .. WildMaps:GetAddonVersion()}, {WildMaps:Trans("LID_LEFTCLICK"), WildMaps:Trans("LID_OPENSETTINGS")}, {WildMaps:Trans("LID_RIGHTCLICK"), WildMaps:Trans("LID_OPENSETTINGS")}, {WildMaps:Trans("LID_SHIFTRIGHTCLICK"), WildMaps:Trans("LID_HIDEMINIMAPBUTTON")}},
		["funcL"] = function() WildMaps:ToggleSettings() end,
		["funcR"] = function() WildMaps:ToggleSettings() end,
		["funcSR"] = function()
			WildMaps:SV(MAUTTAB, "MMBTN", false)
			WildMaps:INFO("Minimap Button is now hidden.")
			WildMaps:HideMMBtn("WildMaps")
		end,
		["addoncompEnabled"] = WildMaps:GetConfig("ADDONCOMPARTMENT", true),
		["dbkey"] = "MMBTN"
	})

	WildMaps:AddSlash("wildmaps", HandleSlash)
	WildMaps:AddSlash("mu", HandleSlash)
	if WildMaps.SetInstanceGroupPosEnabled ~= nil then
		WildMaps:SetInstanceGroupPosEnabled(WildMaps:GetConfig("INSTANCEGROUPPOS", true) ~= false)
	end
end

local loader = CreateFrame("FRAME")
WildMaps:RegisterEvent(loader, "PLAYER_LOGIN")

function WildMaps:RegisterCompendiumTabs()
	local api = _G["AzerothCompendiumAPI"]
	if type(api) ~= "table" or type(api.RegisterTab) ~= "function" then return end
	api.RegisterTab("WildMaps", {
		label = "WildMaps",
		icon = ICON,
		onClick = function()
			if maset ~= nil then maset:Show() end
		end
	})
end

loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("CVAR_UPDATE")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:SetScript("OnEvent", function(_, event, name)
	if event == "CVAR_UPDATE" then
		local checkbox = type(name) == "string" and cvarCheckboxes[strlower(name)]
		if checkbox then
			checkbox:SetChecked(GetCVarValue(name) == "1")
			maset:UpdateDependencies()
		end
	elseif event == "PLAYER_LOGIN" then
		WildMaps:InitSetting()
		WildMaps:RegisterCompendiumTabs()
	elseif event == "PLAYER_ENTERING_WORLD" then
		loader:UnregisterEvent(event)
		if MAUTTAB ~= nil and MAUTTAB["PRESETSHOWN"] == false then
			Preset.MarkWhatsNewSeen()
			Preset.Show(false)
		elseif WildMaps.WhatsNew ~= nil then
			WildMaps.WhatsNew:ShowIfNew()
		end
	elseif name == "AzerothCompendium" then
		WildMaps:RegisterCompendiumTabs()
	end
end)
WildMaps:RegisterCompendiumTabs()
