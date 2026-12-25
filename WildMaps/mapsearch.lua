local _, WildMaps = ...
if WildMaps == nil then return end

local MS = {}
WildMaps.MapSearch = MS

local MAX_RESULTS = 10
local ROW_HEIGHT = 22
local SEARCH_WIDTH = 240
local INDEX_RETRY = 5
local KIND_ORDER = {
	["zone"] = 1,
	["dungeon"] = 2,
	["flight"] = 3,
	["npc"] = 4,
	["marker"] = 5,
	["giver"] = 6,
}

local frame, box, dropdown, rows
local results, totalResults, selectedIndex
local index, indexTime, indexBuilding
local indexVersion = 0

local function Translate(key, fallback)
	local text = WildMaps.Trans ~= nil and WildMaps:Trans(key) or nil
	if type(text) == "string" and text ~= "" and text ~= key then return text end
	return fallback or key
end

local function Enabled()
	if WildMaps.GetConfig == nil then return true end
	return WildMaps:GetConfig("MAPSEARCH", true) ~= false
end

local function IsSecretValue(value)
	if WildMaps.IsSecret == nil then return false end
	local ok, secret = pcall(WildMaps.IsSecret, WildMaps, value)
	return ok and secret == true
end

local function ValidNumber(value)
	if type(value) ~= "number" or value ~= value then return false end
	if IsSecretValue(value) then return false end
	return true
end

local function Lower(value)
	if type(value) ~= "string" then return "" end
	return string.lower(value)
end

local function Trim(value)
	if type(value) ~= "string" then return "" end
	value = string.gsub(value, "^%s+", "")
	value = string.gsub(value, "%s+$", "")
	return value
end

local function GetMapInfo(mapID)
	if C_Map == nil or C_Map.GetMapInfo == nil or not ValidNumber(mapID) then return nil end
	local ok, info = pcall(C_Map.GetMapInfo, mapID)
	if ok and type(info) == "table" then return info end
	return nil
end

local function GetMapName(mapID)
	local info = GetMapInfo(mapID)
	local name = info ~= nil and info.name or nil
	if type(name) == "string" and name ~= "" then
		if WildMaps.TransName ~= nil then name = WildMaps:TransName(name) end
		return name, info
	end
	return nil, info
end

local function IsInstanceMapShown()
	return WildMaps.IsInstanceMapShown ~= nil and WildMaps:IsInstanceMapShown() == true
end

local function ShouldShow()
	if WorldMapFrame == nil or WorldMapFrame.IsShown == nil or not WorldMapFrame:IsShown() then return false end
	if not Enabled() then return false end
	if IsInstanceMapShown() then return false end
	return true
end

local function HideDropdown()
	if dropdown ~= nil and dropdown:IsShown() then dropdown:Hide() end
	selectedIndex = 0
end

local function UpdateHighlight()
	if rows == nil then return end
	for i = 1, MAX_RESULTS do
		local row = rows[i]
		if row ~= nil then row.sel:SetShown(i == selectedIndex) end
	end
end

local function GetAnchorContainer()
	if WorldMapFrame == nil then return nil end
	if WorldMapFrame.GetCanvasContainer ~= nil then
		local ok, container = pcall(WorldMapFrame.GetCanvasContainer, WorldMapFrame)
		if ok and container ~= nil then return container end
	end
	if WorldMapFrame.ScrollContainer ~= nil then return WorldMapFrame.ScrollContainer end
	return WorldMapFrame
end

local function Layout()
	if frame == nil then return end
	local container = GetAnchorContainer()
	if container == nil then return end
	if frame.anchor ~= container then
		frame.anchor = container
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", container, "TOPLEFT", 150, -8)
	end
	local level = (container:GetFrameLevel() or 1) + 1200
	if frame:GetFrameLevel() ~= level then frame:SetFrameLevel(level) end
	if dropdown ~= nil then dropdown:SetFrameLevel(level + 2) end
end

local function RefreshVisibility()
	if not Enabled() or WorldMapFrame == nil or not ShouldShow() then
		if frame ~= nil and frame:IsShown() then frame:Hide() end
		HideDropdown()
		return
	end
	if frame == nil then return end
	Layout()
	if not frame:IsShown() then frame:Show() end
end

local function CollectZoneMaps()
	local seen, list = {}, {}
	local function Add(mapID)
		if not ValidNumber(mapID) then return end
		mapID = math.floor(mapID)
		if seen[mapID] then return end
		seen[mapID] = true
		local name, info = GetMapName(mapID)
		if name ~= nil then
			list[#list + 1] = {mapID = mapID, name = name, mapType = info ~= nil and info.mapType or nil}
		end
	end
	local function AddTree(rootID)
		Add(rootID)
		if C_Map ~= nil and C_Map.GetMapChildrenInfo ~= nil then
			local ok, children = pcall(C_Map.GetMapChildrenInfo, rootID, nil, true)
			if ok and type(children) == "table" then
				for _, child in ipairs(children) do
					if type(child) == "table" and child.mapID ~= nil then Add(child.mapID) end
				end
			end
		end
	end
	AddTree(947)
	if C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		for _, rootID in ipairs({1945, 2521}) do
			local ok, info = pcall(C_Map.GetMapInfo, rootID)
			if ok and info ~= nil then AddTree(rootID) end
		end
	end
	if type(WildMaps.NPCSERVICES) == "table" then
		for mapID in pairs(WildMaps.NPCSERVICES) do Add(mapID) end
	end
	if type(WildMaps.QUESTGIVERS) == "table" then
		for mapID in pairs(WildMaps.QUESTGIVERS) do Add(mapID) end
	end
	return list, seen
end

local function BuildStaticIndex()
	local entries, seen = {}, {}
	local function AddEntry(kind, mapID, x, y, name, subtitle, keywords, extra)
		if type(name) ~= "string" or name == "" or subtitle == nil then return end
		local key = kind .. ":" .. tostring(mapID) .. ":" .. Lower(name) .. ":" .. tostring(subtitle)
		if seen[key] then return end
		seen[key] = true
		entries[#entries + 1] = {
			kind = kind,
			mapID = mapID,
			x = x,
			y = y,
			name = name,
			subtitle = subtitle,
			searchName = Lower(name),
			searchText = Lower(name .. "|" .. (keywords or "")),
			extra = extra,
		}
	end

	local zones, zoneSeen = CollectZoneMaps()
	local zoneEnum = Enum ~= nil and Enum.UIMapType or nil
	for _, zone in ipairs(zones) do
		local labelKey, labelFallback = "LID_MAPSEARCHZONE", "Zone"
		if zone.mapType == nil or zoneEnum == nil or zone.mapType ~= zoneEnum.Zone then
			labelKey, labelFallback = "LID_MAPSEARCHAREA", "Area"
		end
		AddEntry("zone", zone.mapID, nil, nil, zone.name, Translate(labelKey, labelFallback), nil)
	end

	local flightsFound = false
	if type(WildMaps.BuildPinList) == "function" then
		for _, zone in ipairs(zones) do
			local ok, list = pcall(WildMaps.BuildPinList, zone.mapID, false, true, true, false, false, false, false, true, false, false, false, false, false, false)
			if ok and type(list) == "table" then
				for _, entry in ipairs(list) do
					if type(entry) == "table" and ValidNumber(entry.x) and ValidNumber(entry.y) and entry.x >= 0 and entry.x <= 1 and entry.y >= 0 and entry.y <= 1 then
						if entry.kind == "dungeon" then
							local name = entry.name
							if type(name) == "string" and name ~= "" then
								local subtitle = Translate("LID_DUNGEONENTRANCE", "Dungeon entrance")
								if entry.entrance == "raid" then
									subtitle = Translate("LID_RAIDENTRANCE", "Raid entrance")
								elseif entry.entrance == "both" then
									subtitle = Translate("LID_DUNGEONRAIDENTRANCE", "Dungeon & raid entrance")
								elseif entry.entrance == "path" then
									subtitle = Translate("LID_DUNGEONPATH", "Path to dungeon")
								end
								local keywords = (type(entry.contains) == "table" and table.concat(entry.contains, "|") or nil)
								AddEntry("dungeon", zone.mapID, entry.x, entry.y, name, subtitle, keywords)
							end
						elseif entry.kind == "flight" then
							flightsFound = true
							if type(entry.name) == "string" and entry.name ~= "" then AddEntry("flight", zone.mapID, entry.x, entry.y, entry.name, Translate("LID_FLIGHTPOINT", "Flight point"), nil) end
						end
					end
				end
			end
		end
	end

	local services = type(WildMaps.NPCSERVICES) == "table" and WildMaps.NPCSERVICES or nil
	if services ~= nil then
		local myFaction = nil
		if UnitFactionGroup ~= nil then
			local ok, _, english = pcall(UnitFactionGroup, "player")
			if ok then
				if english == "Alliance" then
					myFaction = "A"
				elseif english == "Horde" then
					myFaction = "H"
				end
			end
		end
		for mapID, mapRows in pairs(services) do
			if type(mapRows) == "table" and (zoneSeen[mapID] or GetMapName(mapID) ~= nil) then
				for _, row in ipairs(mapRows) do
					if type(row) == "table" then
						local packed = row[4]
						local rowFaction = row[5]
						local factionOk = rowFaction == nil or rowFaction == "" or myFaction == nil or rowFaction == myFaction
						if factionOk and ValidNumber(packed) then
							local x = math.floor(packed / 1000) / 1000
							local y = (packed % 1000) / 1000
							if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
								local name = row[2]
								local subName = row[3]
								local subtitle = type(subName) == "string" and subName ~= "" and subName or Translate("LID_NPCSERVICES", "NPC Services")
								if type(name) ~= "string" or name == "" then name = subtitle end
								AddEntry("npc", mapID, x, y, name, subtitle, nil)
							end
						end
					end
				end
			end
		end
	end

	local givers = type(WildMaps.QUESTGIVERS) == "table" and WildMaps.QUESTGIVERS or nil
	local questInfo = type(WildMaps.QUESTINFO) == "table" and WildMaps.QUESTINFO or nil
	if givers ~= nil then
		local function AddQuestTitles(titles, list)
			if type(list) ~= "table" then return end
			for _, questID in ipairs(list) do
				local quest = questInfo ~= nil and questInfo[questID] or nil
				local title = type(quest) == "table" and quest[3] or nil
				if type(title) == "string" and title ~= "" then
					if WildMaps.TransName ~= nil then title = WildMaps:TransName(title) end
					titles[#titles + 1] = title
				end
			end
		end
		for mapID, list in pairs(givers) do
			if type(list) == "table" and (zoneSeen[mapID] or GetMapName(mapID) ~= nil) then
				for _, giver in ipairs(list) do
					local giverName = type(giver) == "table" and giver[1] or nil
					local coords = type(giver) == "table" and giver[2] or nil
					if type(giverName) == "string" and giverName ~= "" and type(coords) == "table" and #coords > 0 and ValidNumber(coords[1]) then
						local packed = coords[1]
						local x = math.floor(packed / 1000) / 1000
						local y = (packed % 1000) / 1000
						if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
							local name = giverName
							if WildMaps.TransName ~= nil then name = WildMaps:TransName(name) end
							local titles = {}
							AddQuestTitles(titles, giver[3])
							AddQuestTitles(titles, giver[5])
							local hasStart = type(giver[3]) == "table" and #giver[3] > 0
							local hasTurnIn = type(giver[5]) == "table" and #giver[5] > 0
							local subtitle = Translate("LID_MAPSEARCHQUESTGIVER", "Quest giver")
							if hasTurnIn and not hasStart then subtitle = Translate("LID_MAPSEARCHQUESTTURNIN", "Quest turn-in") end
							local keywords = #titles > 0 and table.concat(titles, "|") or nil
							AddEntry("giver", mapID, x, y, name, subtitle, keywords)
						end
					end
				end
			end
		end
	end

	local flightsReady = flightsFound or C_TaxiMap == nil or C_TaxiMap.GetTaxiNodesForMap == nil or type(WildMaps.BuildPinList) ~= "function"
	return {entries = entries, flightsReady = flightsReady}
end

local function EnsureIndex()
	local now = GetTime ~= nil and GetTime() or 0
	local retry = index ~= nil and index.flightsReady ~= true and (index.retries or 0) < 3 and now - (indexTime or 0) >= INDEX_RETRY
	if index == nil or retry then
		if indexBuilding then return end
		indexBuilding = true
		local ok, built = pcall(BuildStaticIndex)
		indexBuilding = false
		if ok and type(built) == "table" then
			built.retries = index ~= nil and (index.retries or 0) + 1 or 0
			index = built
			indexTime = now
			indexVersion = indexVersion + 1
		elseif index == nil then
			index = {entries = {}, flightsReady = true}
			indexTime = now
		end
	end
end

local function GetMarkerEntries()
	local list = {}
	local CM = WildMaps.CustomMarkers
	if CM ~= nil and type(CM.GetList) == "function" then
		local ok, markers = pcall(CM.GetList)
		if ok and type(markers) == "table" then
			for _, marker in ipairs(markers) do
				if type(marker) == "table" and ValidNumber(marker.mapID) then
					local name = marker.name
					if type(name) ~= "string" or name == "" then name = Translate("LID_CUSTOMMARKERDEFAULTNAME", "Marker") end
					local x, y = marker.x, marker.y
					if not ValidNumber(x) or x < 0 or x > 1 then x = nil end
					if not ValidNumber(y) or y < 0 or y > 1 then y = nil end
					list[#list + 1] = {
						kind = "marker",
						mapID = marker.mapID,
						x = x,
						y = y,
						name = name,
						subtitle = Translate("LID_MAPSEARCHMARKER", "Custom marker"),
						marker = marker,
						searchName = Lower(name),
						searchText = Lower(name),
					}
				end
			end
		end
	end
	return list
end

local function Consider(list, entry, query)
	local score = nil
	local searchName = entry.searchName or ""
	if searchName == query then
		score = 0
	elseif string.sub(searchName, 1, #query) == query then
		score = 1
	elseif string.find(searchName, query, 1, true) ~= nil then
		score = 2
	elseif entry.searchText ~= nil and entry.searchText ~= searchName and string.find(entry.searchText, query, 1, true) ~= nil then
		score = 3
	end
	if score ~= nil then
		list[#list + 1] = {entry = entry, score = score}
	end
end

local function Search(query)
	local queryText = Lower(Trim(query))
	if queryText == "" then return {}, 0 end
	EnsureIndex()
	local found = {}
	if index ~= nil and type(index.entries) == "table" then
		for i = 1, #index.entries do Consider(found, index.entries[i], queryText) end
	end
	local markers = GetMarkerEntries()
	for i = 1, #markers do Consider(found, markers[i], queryText) end
	table.sort(found, function(a, b)
		if a.score ~= b.score then return a.score < b.score end
		local ka = KIND_ORDER[a.entry.kind] or 99
		local kb = KIND_ORDER[b.entry.kind] or 99
		if ka ~= kb then return ka < kb end
		local na, nb = a.entry.searchName or "", b.entry.searchName or ""
		if na ~= nb then return na < nb end
		return (a.entry.mapID or 0) < (b.entry.mapID or 0)
	end)
	local out = {}
	local count = math.min(#found, MAX_RESULTS)
	for i = 1, count do out[i] = found[i].entry end
	return out, #found
end

local function JumpToMap(mapID)
	if not ValidNumber(mapID) or GetMapInfo(mapID) == nil then return false end
	if WorldMapFrame ~= nil and WorldMapFrame.GetMapID ~= nil then
		local ok, current = pcall(WorldMapFrame.GetMapID, WorldMapFrame)
		if ok and current == mapID then return true end
	end
	if WildMaps.SetWorldMapID ~= nil then
		local ok = pcall(WildMaps.SetWorldMapID, WildMaps, mapID)
		if ok then return true end
	end
	if WorldMapFrame ~= nil and WorldMapFrame.SetMapID ~= nil then
		local ok = pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapID)
		if ok then return true end
	end
	return false
end

local function PlayWaypointSound()
	if SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON ~= nil and PlaySound ~= nil then pcall(PlaySound, SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON) end
end

local function SetWaypoint(entry)
	if entry == nil or not ValidNumber(entry.mapID) then return end
	if entry.x == nil or entry.y == nil or not ValidNumber(entry.x) or not ValidNumber(entry.y) then return end
	if entry.x < 0 or entry.x > 1 or entry.y < 0 or entry.y > 1 then return end
	if WildMaps.HasWaypointSupport ~= nil and not WildMaps:HasWaypointSupport() then return end
	if WildMaps.SetTrackedWaypoint == nil then return end
	local ok, set = pcall(WildMaps.SetTrackedWaypoint, WildMaps, entry.mapID, entry.x, entry.y)
	if not ok or not set then return end
	if entry.kind == "marker" and entry.marker ~= nil and WildMaps.SetWaypointPinIcon ~= nil and WildMaps.CustomMarkers ~= nil and WildMaps.CustomMarkers.ResolveIcon ~= nil then
		local okIcon, icon = pcall(WildMaps.CustomMarkers.ResolveIcon, entry.marker.icon)
		if okIcon and icon ~= nil then pcall(WildMaps.SetWaypointPinIcon, WildMaps, {icon = icon, round = true}) end
	end
	PlayWaypointSound()
end

local RefreshResults

local function Choose(entry)
	if entry == nil then return end
	JumpToMap(entry.mapID)
	SetWaypoint(entry)
	HideDropdown()
	if box ~= nil then
		box:SetText("")
		if box.ClearFocus ~= nil then box:ClearFocus() end
	end
end

local function MoveSelection(delta)
	if dropdown == nil or not dropdown:IsShown() or results == nil or #results == 0 then return end
	local count = math.min(#results, MAX_RESULTS)
	local nextIndex = (selectedIndex or 1) + delta
	if nextIndex < 1 then nextIndex = count end
	if nextIndex > count then nextIndex = 1 end
	selectedIndex = nextIndex
	UpdateHighlight()
end

local function CreateUI()
	if frame ~= nil or WorldMapFrame == nil then return end
	frame = CreateFrame("Frame", "WildMapsMapSearchFrame", WorldMapFrame)
	frame:SetSize(SEARCH_WIDTH, 24)
	frame:EnableMouse(true)
	frame:Hide()
	frame.bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.bg:SetAllPoints(frame)
	frame.bg:SetColorTexture(0.05, 0.045, 0.035, 0.94)
	frame.borders = {}
	for i = 1, 4 do
		local edge = frame:CreateTexture(nil, "BORDER")
		edge:SetColorTexture(0.48, 0.41, 0.27, 0.9)
		frame.borders[i] = edge
	end
	frame.borders[1]:SetPoint("TOPLEFT", 0, 0)
	frame.borders[1]:SetPoint("TOPRIGHT", 0, 0)
	frame.borders[1]:SetHeight(1)
	frame.borders[2]:SetPoint("BOTTOMLEFT", 0, 0)
	frame.borders[2]:SetPoint("BOTTOMRIGHT", 0, 0)
	frame.borders[2]:SetHeight(1)
	frame.borders[3]:SetPoint("TOPLEFT", 0, 0)
	frame.borders[3]:SetPoint("BOTTOMLEFT", 0, 0)
	frame.borders[3]:SetWidth(1)
	frame.borders[4]:SetPoint("TOPRIGHT", 0, 0)
	frame.borders[4]:SetPoint("BOTTOMRIGHT", 0, 0)
	frame.borders[4]:SetWidth(1)

	box = CreateFrame("EditBox", "WildMapsMapSearchBox", frame, "InputBoxTemplate")
	box:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -2)
	box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -22, 2)
	box:SetAutoFocus(false)
	box:SetMaxLetters(60)
	box:SetTextColor(0.95, 0.93, 0.88)
	if box.SetTextInsets ~= nil then box:SetTextInsets(2, 2, 0, 0) end
	if box.GetRegions ~= nil then
		for _, region in ipairs({box:GetRegions()}) do
			if region ~= nil and region.SetAlpha ~= nil then region:SetAlpha(0) end
		end
	end

	box.hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	box.hint:SetPoint("LEFT", frame, "LEFT", 9, 0)
	box.hint:SetText(Translate("LID_MAPSEARCH", "Search the map..."))
	box.hint:SetTextColor(0.55, 0.52, 0.46)

	box.clear = CreateFrame("Button", nil, frame)
	box.clear:SetSize(16, 16)
	box.clear:SetPoint("RIGHT", frame, "RIGHT", -4, 0)
	box.clear.text = box.clear:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	box.clear.text:SetPoint("CENTER", 0, 0)
	box.clear.text:SetText("x")
	box.clear.text:SetTextColor(0.7, 0.7, 0.7)
	box.clear:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
	box.clear:SetScript("OnLeave", function(self) self.text:SetTextColor(0.7, 0.7, 0.7) end)
	box.clear:SetScript("OnClick", function()
		box:SetText("")
		if box.ClearFocus ~= nil then box:ClearFocus() end
		HideDropdown()
	end)
	box.clear:Hide()

	dropdown = CreateFrame("Frame", "WildMapsMapSearchResults", WorldMapFrame)
	dropdown:SetSize(SEARCH_WIDTH, MAX_RESULTS * ROW_HEIGHT + 4)
	dropdown:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -2)
	dropdown:EnableMouse(true)
	dropdown:Hide()
	dropdown.bg = dropdown:CreateTexture(nil, "BACKGROUND")
	dropdown.bg:SetAllPoints(dropdown)
	dropdown.bg:SetColorTexture(0.04, 0.035, 0.03, 0.96)
	dropdown.borders = {}
	for i = 1, 4 do
		local edge = dropdown:CreateTexture(nil, "BORDER")
		edge:SetColorTexture(0.48, 0.41, 0.27, 0.9)
		dropdown.borders[i] = edge
	end
	dropdown.borders[1]:SetPoint("TOPLEFT", 0, 0)
	dropdown.borders[1]:SetPoint("TOPRIGHT", 0, 0)
	dropdown.borders[1]:SetHeight(1)
	dropdown.borders[2]:SetPoint("BOTTOMLEFT", 0, 0)
	dropdown.borders[2]:SetPoint("BOTTOMRIGHT", 0, 0)
	dropdown.borders[2]:SetHeight(1)
	dropdown.borders[3]:SetPoint("TOPLEFT", 0, 0)
	dropdown.borders[3]:SetPoint("BOTTOMLEFT", 0, 0)
	dropdown.borders[3]:SetWidth(1)
	dropdown.borders[4]:SetPoint("TOPRIGHT", 0, 0)
	dropdown.borders[4]:SetPoint("BOTTOMRIGHT", 0, 0)
	dropdown.borders[4]:SetWidth(1)

	rows = {}
	for i = 1, MAX_RESULTS do
		local row = CreateFrame("Button", nil, dropdown)
		row:SetHeight(ROW_HEIGHT)
		row:SetPoint("TOPLEFT", dropdown, "TOPLEFT", 2, -2 - (i - 1) * ROW_HEIGHT)
		row:SetPoint("TOPRIGHT", dropdown, "TOPRIGHT", -2, -2 - (i - 1) * ROW_HEIGHT)
		row:RegisterForClicks("LeftButtonUp")
		row.sel = row:CreateTexture(nil, "BACKGROUND")
		row.sel:SetAllPoints(row)
		row.sel:SetColorTexture(1, 0.82, 0.25, 0.16)
		row.sel:Hide()
		row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
		row.highlight:SetAllPoints(row)
		row.highlight:SetColorTexture(1, 1, 1, 0.06)
		row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.name:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.name:SetWidth(150)
		row.name:SetJustifyH("LEFT")
		row.name:SetWordWrap(false)
		row.subtitle = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		row.subtitle:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.subtitle:SetWidth(110)
		row.subtitle:SetJustifyH("RIGHT")
		row.subtitle:SetWordWrap(false)
		row:SetScript("OnEnter", function()
			selectedIndex = i
			UpdateHighlight()
		end)
		row:SetScript("OnClick", function()
			Choose(results ~= nil and results[i] or nil)
		end)
		row:Hide()
		rows[i] = row
	end

	box:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		box.hint:SetShown(text == "")
		box.clear:SetShown(text ~= "")
		RefreshResults()
	end)
	box:SetScript("OnEnterPressed", function(self)
		if results ~= nil and selectedIndex ~= nil and selectedIndex >= 1 and results[selectedIndex] ~= nil then
			Choose(results[selectedIndex])
		elseif (self:GetText() or "") == "" and self.ClearFocus ~= nil then
			self:ClearFocus()
		end
	end)
	box:SetScript("OnEscapePressed", function(self)
		if (self:GetText() or "") ~= "" then
			self:SetText("")
		end
		HideDropdown()
		if self.ClearFocus ~= nil then self:ClearFocus() end
	end)
	box:SetScript("OnKeyDown", function(self, key)
		if key == "DOWN" then
			MoveSelection(1)
		elseif key == "UP" then
			MoveSelection(-1)
		end
	end)
	box:SetScript("OnEditFocusGained", function(self)
		if (self:GetText() or "") ~= "" then RefreshResults() end
	end)
	box:SetScript("OnEditFocusLost", function(self)
		if C_Timer == nil or C_Timer.After == nil then return end
		self.focusToken = (self.focusToken or 0) + 1
		local token = self.focusToken
		C_Timer.After(0.2, function()
			if box == nil or box.focusToken ~= token then return end
			if dropdown ~= nil and dropdown:IsShown() and not (dropdown:IsMouseOver() or frame:IsMouseOver()) then dropdown:Hide() end
		end)
	end)
end

RefreshResults = function()
	if box == nil or dropdown == nil then return end
	local text = box:GetText() or ""
	if Trim(text) == "" then
		results, totalResults, selectedIndex = {}, 0, 0
		HideDropdown()
		return
	end
	local list, total = Search(text)
	results, totalResults = list, total or #list
	selectedIndex = 0
	local count = math.min(#list, MAX_RESULTS)
	if count == 0 then
		HideDropdown()
		return
	end
	for i = 1, MAX_RESULTS do
		local row = rows[i]
		if row ~= nil then
			if i <= count then
				local entry = list[i]
				row.name:SetText(entry.name or "")
				row.subtitle:SetText(entry.subtitle or "")
				row:Show()
			else
				row:Hide()
			end
		end
	end
	selectedIndex = 1
	UpdateHighlight()
	dropdown:SetHeight(count * ROW_HEIGHT + 4)
	if not dropdown:IsShown() then dropdown:Show() end
end

function WildMaps:RefreshMapSearch()
	if WorldMapFrame == nil then return end
	if not Enabled() then
		if frame ~= nil and frame:IsShown() then frame:Hide() end
		HideDropdown()
		return
	end
	if frame == nil and ShouldShow() then CreateUI() end
	RefreshVisibility()
end

function WildMaps:RebuildMapSearchIndex()
	index = nil
	indexTime = nil
end

if WorldMapFrame ~= nil then
	WorldMapFrame:HookScript("OnShow", function()
		if WorldMapFrame ~= nil then
			if frame == nil and Enabled() and ShouldShow() then CreateUI() end
			RefreshVisibility()
		end
	end)
	WorldMapFrame:HookScript("OnHide", function()
		HideDropdown()
	end)
	WorldMapFrame:HookScript("OnSizeChanged", function()
		Layout()
	end)
	if WorldMapFrame.ScrollContainer ~= nil then
		WorldMapFrame.ScrollContainer:HookScript("OnSizeChanged", function()
			Layout()
		end)
	end
	if hooksecurefunc ~= nil then
		if WorldMapFrame.OnMapChanged ~= nil then
			hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
				HideDropdown()
				if box ~= nil then box:SetText("") end
				RefreshVisibility()
			end)
		end
		if WorldMapFrame.OnFrameSizeChanged ~= nil then
			hooksecurefunc(WorldMapFrame, "OnFrameSizeChanged", function()
				Layout()
			end)
		end
	end
end

local events = CreateFrame("Frame")
if events.RegisterEvent ~= nil then
	events:RegisterEvent("PLAYER_LOGIN")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("TAXIMAP_OPENED")
end
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
		if index ~= nil and index.flightsReady ~= true then index = nil end
		WildMaps:RefreshMapSearch()
	elseif event == "TAXIMAP_OPENED" then
		index = nil
	end
end)
