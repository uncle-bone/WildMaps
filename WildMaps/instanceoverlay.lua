local _, WildMaps = ...
local D4 = WildMaps

local UPDATE_INTERVAL = 0.05
local MIN_WIDTH, MIN_HEIGHT = 300, 220
local MAX_WIDTH, MAX_HEIGHT = 1600, 1200
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 480, 380
local HEADER_HEIGHT = 26
local ARROW_SIZE = 24
local OWNER_KEY = "WildMaps_Overlay"
local MEDIA_PATH = "Interface\\AddOns\\WildMaps\\media\\"
local ZOOM_MAX = 4
local ZOOM_STEP = 1.25

local frame, mapArea, art, ticker
local pinSet, posArrow, groupLayer
local shownLevels, shownIndex, shownInstance, shownInfo
local selected = {}
local wingCache = {}
local autoFloor = {}
local lastInstance
local lastPinKey
local view = { zoom = 1, x = 0, y = 0, baseW = 0, baseH = 0, drag = nil }
local layoutLock = false
local grip, sizing, worldMapButton

local worldFrame, worldArrow
local world = {
	active = false,
	key = nil,
	interiorKey = nil,
	needFit = nil,
	rects = {},
	textures = {},
	maskSlots = {},
	arrowX = nil,
	arrowY = nil,
	arrowFacing = nil,
	count = 0
}
local autoOpened = false
local routeTicker, routeDots, routeMarker, routeKey, routeLast
local MINIMAP_ROUTE_OWNER = "WildMaps_OverlayMinimapRoute"
local ROUTE_UPDATE_INTERVAL = 0.1
local ROUTE_DOT_SIZE = 5
local ROUTE_DOT_SPACING = 9
local ROUTE_MAX_DOTS = 160

local RefreshWorld, LayoutWorldArt, UpdateMinimapRoute, HideMinimapRoute, UpdateAutoOpen, HideOverlay
local SetRouteTickerRunning
local SelectLevel, Refresh, UpdatePins, UpdatePosition

local function IsSecret(v)
	return issecretvalue ~= nil and issecretvalue(v) == true
end

local function Translate(key, fallback)
	local text = WildMaps.Trans ~= nil and WildMaps:Trans(key) or nil
	if type(text) == "string" and text ~= "" and text ~= key then return text end
	return fallback or key
end

local function Enabled()
	if WildMaps.IsModuleEnabled ~= nil and not WildMaps:IsModuleEnabled("INSTANCEMAPS") then return false end
	return WildMaps.GetConfig == nil or WildMaps:GetConfig("INSTANCEOVERLAY", true) ~= false
end

local function PlayerPosEnabled()
	return WildMaps.GetConfig == nil or WildMaps:GetConfig("INSTANCEPLAYERPOS", true) ~= false
end

local function GroupPosEnabled()
	return WildMaps.GetConfig == nil or WildMaps:GetConfig("INSTANCEGROUPPOS", true) ~= false
end

local function IsOpenWanted()
	return type(MAUTTAB) == "table" and MAUTTAB["INSTANCEOVERLAYOPEN"] == true
end

local function SetOpenWanted(open)
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, "INSTANCEOVERLAYOPEN", open == true)
end

local function SaveBounds()
	if frame == nil then return end
	local left, top = frame:GetLeft(), frame:GetTop()
	local w, h = frame:GetWidth(), frame:GetHeight()
	if left == nil or top == nil or w == nil or h == nil then return end
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, "INSTANCEOVERLAYPOS", { x = left, y = top })
	WildMaps:SV(MAUTTAB, "INSTANCEOVERLAYSIZE", { w = w, h = h })
end

local function StopSizing()
	if sizing == nil or frame == nil then return end
	sizing = nil
	SaveBounds()
end

local function UpdateSizing()
	if sizing == nil or frame == nil then return end
	if not IsMouseButtonDown("LeftButton") then
		StopSizing()
		return
	end
	local mx, my = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	if mx == nil or my == nil or scale == nil or scale <= 0 then return end
	mx, my = mx / scale, my / scale
	local left, top = frame:GetLeft(), frame:GetTop()
	local maxW, maxH = MAX_WIDTH, MAX_HEIGHT
	if left ~= nil then maxW = math.min(maxW, (UIParent:GetWidth() or maxW) - left) end
	if top ~= nil then maxH = math.min(maxH, top) end
	maxW = math.max(MIN_WIDTH, maxW)
	maxH = math.max(MIN_HEIGHT, maxH)
	local w = math.min(maxW, math.max(MIN_WIDTH, sizing.w + mx - sizing.x))
	local h = math.min(maxH, math.max(MIN_HEIGHT, sizing.h + sizing.y - my))
	w, h = math.floor(w + 0.5), math.floor(h + 0.5)
	if w ~= sizing.lastW or h ~= sizing.lastH then
		sizing.lastW, sizing.lastH = w, h
		frame:SetSize(w, h)
	end
end

local function GetPlayerMapID()
	local mapID = nil
	if C_Map ~= nil and C_Map.GetBestMapForUnit ~= nil then mapID = C_Map.GetBestMapForUnit("player") end
	if (mapID == nil or mapID == 0 or IsSecret(mapID)) and MapUtil ~= nil and MapUtil.GetDisplayableMapForPlayer ~= nil then mapID = MapUtil.GetDisplayableMapForPlayer() end
	if mapID == nil or mapID == 0 or IsSecret(mapID) then return nil end
	return mapID
end

local function LevelGroup(level)
	return level.inst or level.instance
end

local function FilterWing(levels, instanceMapID)
	if levels == nil or #levels < 2 then return levels end
	local first = LevelGroup(levels[1])
	local multi = false
	for i = 2, #levels do
		if LevelGroup(levels[i]) ~= first then
			multi = true
			break
		end
	end
	if not multi then return levels end
	local cached = wingCache[instanceMapID]
	local wing = nil
	local playerMapID = GetPlayerMapID()
	if playerMapID ~= nil then
		local target = tostring(playerMapID)
		for _, level in ipairs(levels) do
			if tostring(level.key) == target then
				wing = LevelGroup(level)
				break
			end
		end
	end
	if wing == nil and D4.FindBestInstanceLevelForPosition ~= nil then
		local best = D4:FindBestInstanceLevelForPosition(levels, 0.02)
		if best ~= nil then wing = LevelGroup(best) end
	elseif wing == nil and D4.IsInstancePositionInArt ~= nil then
		for _, level in ipairs(levels) do
			if D4:IsInstancePositionInArt(level.file, 0.02) then
				wing = LevelGroup(level)
				break
			end
		end
	end
	if wing == nil then return cached ~= nil and cached.levels or levels end
	if cached ~= nil and cached.group == wing and cached.source == levels then return cached.levels end
	local out = {}
	for _, level in ipairs(levels) do
		if LevelGroup(level) == wing then tinsert(out, level) end
	end
	if cached ~= nil and cached.group ~= wing then
		selected[instanceMapID] = nil
		if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
	end
	wingCache[instanceMapID] = { ["group"] = wing, ["source"] = levels, ["levels"] = out }
	return out
end

local function InInstance()
	if GetInstanceInfo == nil then return false end
	local _, instanceType, _, _, _, _, _, instanceMapID = GetInstanceInfo()
	if instanceMapID ~= nil and instanceMapID ~= 0 then return true end
	return instanceType ~= nil and instanceType ~= "none"
end

local function GetInstanceArt()
	local _, _, _, _, _, _, _, instanceMapID = GetInstanceInfo()
	if instanceMapID == nil or instanceMapID == 0 then return nil, nil end
	local levels = WildMaps.GetInstanceOverlayLevels ~= nil and WildMaps:GetInstanceOverlayLevels(instanceMapID) or nil
	if levels == nil or #levels == 0 then return nil, instanceMapID end
	return FilterWing(levels, instanceMapID), instanceMapID
end

local function FindLevelIndex(levels, key)
	if key == nil then return nil end
	local keyStr = tostring(key)
	for index, level in ipairs(levels or {}) do
		if level.key == key or tostring(level.key) == keyStr then return index end
		if type(level.file) == "string" then
			local stem = strmatch(level.file, "([^/\\]+)$")
			if stem ~= nil and gsub(stem, "%.[^%.]+$", "") == keyStr then return index end
		end
	end
	return nil
end

local function BossName(row)
	return WildMaps.TransName ~= nil and WildMaps:TransName(row[5]) or tostring(row[5] or "")
end

local function OnPinEnter(pin)
	local row = pin.row
	if row == nil then return end
	GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
	local kind = row[1]
	if kind == "boss" then
		GameTooltip:SetText(BossName(row), 1, 0.82, 0)
		if type(row[6]) == "number" then
			GameTooltip:AddLine((row[6] >= 999 or row[6] <= 0) and format("%s ??", LEVEL or "Level") or format("%s %d", LEVEL or "Level", row[6]), 1, 1, 1)
		end
		if row.hint ~= nil and row.hint ~= "" then GameTooltip:AddLine(row.hint, 0.6, 0.9, 1, true) end
	elseif kind == "item" then
		if GameTooltip.SetItemByID ~= nil then
			GameTooltip:SetItemByID(row[4])
		else
			GameTooltip:SetHyperlink("item:" .. row[4])
		end
		if row.hint ~= nil and row.hint ~= "" then GameTooltip:AddLine(row.hint, 0.6, 0.9, 1, true) end
	elseif kind == "queststart" or kind == "questend" then
		GameTooltip:SetText(row[5] or "", 1, 0.82, 0)
		GameTooltip:AddLine(Translate(kind == "queststart" and "LID_MAPPINQUESTSTART" or "LID_MAPPINQUESTEND", kind == "queststart" and "Quest pickup" or "Quest turn-in"), 1, 0.82, 0)
	elseif kind == "level" then
		local levels = shownLevels
		local label = levels ~= nil and pin.level ~= nil and levels[pin.level] ~= nil and WildMaps.GetInstanceOverlayLevelLabel ~= nil and WildMaps:GetInstanceOverlayLevelLabel(levels, levels[pin.level]) or ""
		GameTooltip:SetText(label ~= "" and label or Translate("LID_MAPLEVELS", "Floors"))
		if pin.level ~= nil and pin.level ~= shownIndex then
			GameTooltip:AddLine(format("|cffffd100%s|r  %s", Translate("LID_LEFTCLICK", "Left-click"), Translate("LID_INSTANCEOVERLAYCHANGEFLOOR", "Show this floor")), 0.6, 0.6, 0.6)
		end
	elseif kind == "marker" or kind == "objective" then
		local label = row.label ~= nil and row.label ~= "" and row.label or (row.tip ~= nil and row.tip ~= "" and row.tip or "")
		GameTooltip:SetText(label ~= "" and label or " ", 1, 1, 1, true)
	else
		GameTooltip:SetText(Translate(row[4] == "raid" and "LID_RAIDENTRANCE" or "LID_DUNGEONENTRANCE", row[4] == "raid" and "Raid entrance" or "Dungeon entrance"))
	end
	GameTooltip:Show()
end

local function OnPinLeave(pin)
	if GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
end

local function OnPinMouseUp(pin, button)
	if pin == nil or not pin:IsMouseOver() then return end
	if button == "LeftButton" and pin.row ~= nil and pin.row[1] == "level" and pin.level ~= nil then
		OnPinLeave(pin)
		SelectLevel(pin.level)
	end
end

local function EnsurePinSet()
	if pinSet ~= nil then return pinSet end
	pinSet = WildMaps:CreateInstancePins(mapArea, {
		["media"] = MEDIA_PATH,
		["onEnter"] = OnPinEnter,
		["onLeave"] = OnPinLeave,
		["onMouseUp"] = OnPinMouseUp,
		["getLevel"] = function(row) return FindLevelIndex(shownLevels, row[4]) end,
		["isEnabled"] = function(kind) return WildMaps:GetConfig("INSTANCEPINS_" .. strupper(kind), true) ~= false end,
		["isPatrolEnabled"] = function() return WildMaps:GetConfig("INSTANCEPINS_PATROL", true) ~= false end,
		["isRouteEnabled"] = function() return WildMaps:GetConfig("INSTANCEPINS_ROUTE", true) ~= false end,
		["isRouteFullEnabled"] = function() return WildMaps:GetConfig("INSTANCEPINS_ROUTEFULL", false) == true end,
		["isQuestVisible"] = function(row) return WildMaps:IsDebug() or WildMaps:IsInstanceQuestPinVisible(row) end,
		["isItemVisible"] = function(row) return WildMaps:IsDebug() or WildMaps:IsInstanceItemPinVisible(row[4]) end,
		["isMarkerVisible"] = function(row) return WildMaps:IsDebug() or WildMaps:IsInstanceMarkerPinVisible(row) end,
		["getBossScale"] = function() return tonumber(WildMaps:GetConfig("INSTANCEPINS_BOSSSCALE", 1)) or 1 end,
		["getRouteBossName"] = function(npcID)
			local bosses = WildMaps.INSTANCEPININFO and WildMaps.INSTANCEPININFO.bosses
			local b = bosses and bosses[npcID]
			return b ~= nil and WildMaps:TransName(b[1]) or tostring(npcID)
		end,
	})
	return pinSet
end

local function ApplyView()
	if mapArea == nil or shownInfo == nil then return end
	local aw = view.baseW * view.zoom
	local ah = view.baseH * view.zoom
	local mw, mh = mapArea:GetWidth() or 0, mapArea:GetHeight() or 0
	local maxX = math.max(0, (aw - mw) / 2)
	local maxY = math.max(0, (ah - mh) / 2)
	view.x = math.min(maxX, math.max(-maxX, view.x))
	view.y = math.min(maxY, math.max(-maxY, view.y))
	if shownInfo.worldMode then
		world.aw, world.ah = aw, ah
		if worldFrame ~= nil then
			worldFrame:SetSize(aw, ah)
			worldFrame:ClearAllPoints()
			worldFrame:SetPoint("CENTER", mapArea, "CENTER", view.x, view.y)
			if LayoutWorldArt ~= nil then LayoutWorldArt(aw, ah) end
		end
		return
	end
	if art == nil then return end
	art:SetSize(aw, ah)
	art:ClearAllPoints()
	art:SetPoint("CENTER", mapArea, "CENTER", view.x, view.y)
	if D4.LayoutInstanceMapArt ~= nil then D4:LayoutInstanceMapArt(art, aw) end
	UpdatePins()
	UpdatePosition()
end

local function Layout()
	if mapArea == nil or shownInfo == nil or layoutLock then return end
	layoutLock = true
	local w, h = mapArea:GetWidth() or 0, mapArea:GetHeight() or 0
	if w > 1 and h > 1 then
		local ratio = (shownInfo.height or 1024) / (shownInfo.width or 1024)
		local bw = w
		local bh = w * ratio
		if bh > h then
			bh = h
			bw = h / ratio
		end
		view.baseW, view.baseH = bw, bh
		ApplyView()
	end
	layoutLock = false
end

local function CursorOffset()
	if mapArea == nil then return nil end
	local scale = mapArea:GetEffectiveScale()
	local cx, cy = mapArea:GetCenter()
	if scale == nil or scale <= 0 or cx == nil or cy == nil then return nil end
	local mx, my = GetCursorPosition()
	return mx / scale - cx, my / scale - cy
end

local function ZoomAt(delta)
	if shownInfo == nil or mapArea == nil then return end
	local zoom = math.min(ZOOM_MAX, math.max(1, view.zoom * ZOOM_STEP ^ delta))
	if zoom == view.zoom then return end
	local dx, dy = CursorOffset()
	if dx ~= nil then
		local factor = zoom / view.zoom
		view.x = dx - (dx - view.x) * factor
		view.y = dy - (dy - view.y) * factor
	end
	view.zoom = zoom
	if zoom <= 1 then
		view.zoom = 1
		view.x, view.y = 0, 0
	end
	ApplyView()
end

local function OnMapMouseDown(_, button)
	if button ~= "LeftButton" or view.zoom <= 1 then return end
	local dx, dy = CursorOffset()
	if dx == nil then return end
	view.drag = { dx, dy, view.x, view.y }
end

local function OnMapMouseUp(_, button)
	if button == "LeftButton" then view.drag = nil end
end

local function OnMapUpdate()
	local drag = view.drag
	if drag == nil then return end
	if not IsMouseButtonDown("LeftButton") then
		view.drag = nil
		return
	end
	local dx, dy = CursorOffset()
	if dx == nil then return end
	view.x = drag[3] + dx - drag[1]
	view.y = drag[4] + dy - drag[2]
	ApplyView()
end

local function UpdatePinStateKey()
	if shownInfo == nil or art == nil then return nil end
	local rows = WildMaps.GetDebugInstancePins ~= nil and WildMaps:GetDebugInstancePins(shownInfo) or nil
	if rows == nil then return "none" end
	local flags = {}
	for _, row in ipairs(rows) do
		local kind = row[1]
		if kind == "queststart" or kind == "questend" then
			flags[#flags + 1] = (WildMaps:IsInstanceQuestPinVisible(row) and "1" or "0")
		elseif kind == "npc" then
			local visible, iconKind, desat = D4:GetInstanceNpcPinState(row)
			flags[#flags + 1] = (visible and "1" or "0") .. (iconKind == "questend" and "E" or "S") .. (desat and "D" or "F")
		elseif kind == "item" then
			local visible = D4:IsInstanceItemPinVisible(row[4])
			local done = D4.IsInstanceItemQuestCompleted ~= nil and D4:IsInstanceItemQuestCompleted(row[4])
			local owned = D4.IsInstanceItemOwned ~= nil and D4:IsInstanceItemOwned(row[4])
			flags[#flags + 1] = (visible and "1" or "0") .. (done and "1" or "0") .. (owned and "1" or "0")
		elseif kind == "objective" or (kind == "marker" and row.quest ~= nil) then
			flags[#flags + 1] = (WildMaps:IsInstanceMarkerPinVisible(row) and "1" or "0")
		elseif kind == "boss" then
			flags[#flags + 1] = "b"
		end
	end
	local patrolKey = (WildMaps:GetConfig("INSTANCEPINS_PATROL", true) ~= false) and "1" or "0"
	local routeKey = (WildMaps:GetConfig("INSTANCEPINS_ROUTE", true) ~= false) and "1" or "0"
	return format("%s|%d|%d|%d|%s|%s|%s", shownInfo.key, art:GetWidth() or 0, art:GetHeight() or 0, #rows, table.concat(flags), patrolKey, routeKey)
end

local lastPinsCheck = 0
local lastPinArtW, lastPinArtH
UpdatePins = function(force)
	if pinSet == nil or shownInfo == nil or art == nil then return end
	local artW, artH = art:GetWidth() or 0, art:GetHeight() or 0
	local now = GetTime()
	local sizeChanged = artW ~= lastPinArtW or artH ~= lastPinArtH
	if not force and not sizeChanged and lastPinKey ~= nil and now - lastPinsCheck < 0.5 then return end
	lastPinsCheck = now
	lastPinArtW, lastPinArtH = artW, artH
	local key = UpdatePinStateKey()
	if key == lastPinKey then return end
	lastPinKey = key
	if key == "none" then
		pinSet:Hide()
		return
	end
	local rows = WildMaps:GetDebugInstancePins(shownInfo)
	if rows == nil then return end
	local artW, artH = art:GetWidth() or 0, art:GetHeight() or 0
	local baseW = view.baseW > 0 and view.baseW or artW
	local baseH = view.baseH > 0 and view.baseH or artH
	local artScale = D4.GetInstancePinArtScale ~= nil and D4:GetInstancePinArtScale(baseW, baseH) or 1
	local routeInst = type(shownInfo.inst) == "table" and shownInfo.inst.id or shownInfo.instanceID or shownInstance
	pinSet:Update(rows, art, 1, nil, artScale, { ["instanceID"] = routeInst, ["artID"] = shownInfo.key })
end

UpdatePosition = function()
	if shownInfo == nil or art == nil or mapArea == nil then return end
	if D4.UpdateInstancePosArrow ~= nil then
		if PlayerPosEnabled() then
			if posArrow == nil then posArrow = D4:CreateInstancePosArrow(mapArea, mapArea:GetFrameLevel() + 260, ARROW_SIZE) end
			D4:UpdateInstancePosArrow(posArrow, art, shownInfo.file, OWNER_KEY, true)
		else
			D4:HideInstancePosArrow(posArrow, OWNER_KEY)
		end
	end
	if D4.UpdateInstanceGroupPins ~= nil then
		if GroupPosEnabled() then
			if groupLayer == nil then
				if D4.SetInstanceGroupPosEnabled ~= nil then D4:SetInstanceGroupPosEnabled(true) end
				groupLayer = D4:CreateInstanceGroupLayer(mapArea, mapArea:GetFrameLevel() + 259)
			end
			groupLayer.level = mapArea:GetFrameLevel() + 259
			D4:UpdateInstanceGroupPins(groupLayer, art, shownInfo.file, true)
		else
			D4:HideInstanceGroupPins(groupLayer)
		end
	end
end

local function UpdateHeader()
	if frame == nil or shownLevels == nil or shownIndex == nil or shownInfo == nil then return end
	if shownInfo.worldMode then
		local worldTitle = tostring(shownInfo.title or shownInfo.instance or "")
		if frame.titleText ~= worldTitle then
			frame.titleText = worldTitle
			frame.title:SetText(worldTitle)
		end
		frame.floorLabel:SetShown(false)
		frame.floorPrev:SetShown(false)
		frame.floorNext:SetShown(false)
		return
	end
	local levels = shownLevels
	local instanceName = WildMaps.TransName ~= nil and WildMaps:TransName(shownInfo.instance) or tostring(shownInfo.instance or "")
	local label = WildMaps.GetInstanceOverlayLevelLabel ~= nil and WildMaps:GetInstanceOverlayLevelLabel(levels, shownInfo) or (shownInfo.name or "")
	local title = instanceName
	if label ~= "" and label ~= instanceName then
		title = instanceName .. " - " .. label
	end
	if frame.titleText ~= title then
		frame.titleText = title
		frame.title:SetText(title)
	end
	local many = #levels > 1
	frame.floorLabel:SetShown(many)
	frame.floorPrev:SetShown(many)
	frame.floorNext:SetShown(many)
	if many then
		local floorText = string.format("%d/%d", shownIndex, #levels)
		if frame.floorText ~= floorText then
			frame.floorText = floorText
			frame.floorLabel:SetText(floorText)
		end
	end
end

SelectLevel = function(index)
	if shownLevels == nil or shownLevels[index] == nil then return end
	if D4.MarkInstanceFloorManual ~= nil then D4:MarkInstanceFloorManual(autoFloor) end
	if shownInstance ~= nil then selected[shownInstance] = index end
	lastPinKey = nil
	Refresh()
end

local function CreateOverlay()
	if frame ~= nil then return end
	frame = CreateFrame("Frame", "WildMapsInstanceOverlay", UIParent)
	frame:SetFrameStrata("HIGH")
	frame:SetSize(DEFAULT_WIDTH, DEFAULT_HEIGHT)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:SetResizable(true)
	frame:EnableMouse(true)
	frame:SetToplevel(true)
	if frame.SetResizeBounds ~= nil then
		frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT)
	end
	local savedPos = WildMaps:GetConfig("INSTANCEOVERLAYPOS", nil)
	local savedSize = WildMaps:GetConfig("INSTANCEOVERLAYSIZE", nil)
	if type(savedSize) == "table" and type(savedSize.w) == "number" and type(savedSize.h) == "number" then
		frame:SetSize(math.max(MIN_WIDTH, math.min(MAX_WIDTH, savedSize.w)), math.max(MIN_HEIGHT, math.min(MAX_HEIGHT, savedSize.h)))
	end
	if type(savedPos) == "table" and type(savedPos.x) == "number" and type(savedPos.y) == "number" then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", savedPos.x, savedPos.y)
	else
		local uiW, uiH = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
		local left = math.max(0, math.min(uiW - DEFAULT_WIDTH, uiW / 2 + 80))
		local top = math.max(DEFAULT_HEIGHT, math.min(uiH, uiH / 2 + 210))
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end

	frame.bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.bg:SetAllPoints(frame)
	frame.bg:SetColorTexture(0.03, 0.03, 0.04, 0.9)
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

	local header = CreateFrame("Frame", nil, frame)
	header:SetPoint("TOPLEFT", 1, -1)
	header:SetPoint("TOPRIGHT", -1, -1)
	header:SetHeight(HEADER_HEIGHT)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function() frame:StartMoving() end)
	header:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		local left, top = frame:GetLeft(), frame:GetTop()
		if left ~= nil and top ~= nil then
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		SaveBounds()
	end)
	header.bg = header:CreateTexture(nil, "BACKGROUND")
	header.bg:SetAllPoints(header)
	header.bg:SetColorTexture(0.09, 0.08, 0.06, 0.92)
	header.text = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header.text:SetPoint("LEFT", 8, 0)
	header.text:SetJustifyH("LEFT")
	header.text:SetWordWrap(false)
	frame.title = header.text

	local function HeaderButton(text, tooltip)
		local button = CreateFrame("Button", nil, header)
		button:SetSize(20, 20)
		button:SetNormalFontObject("GameFontNormal")
		local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		label:SetPoint("CENTER", 0, 0)
		label:SetText(text)
		button.label = label
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(tooltip)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)
		return button
	end

	frame.close = HeaderButton("X", Translate("LID_INSTANCEOVERLAYCLOSE", "Close"))
	frame.close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -2, -3)
	frame.close:SetScript("OnClick", function()
		autoOpened = false
		SetOpenWanted(false)
		if WildMaps.StopInstanceOverlay ~= nil then WildMaps:StopInstanceOverlay() end
	end)
	frame.floorNext = HeaderButton(">", Translate("LID_INSTANCEOVERLAYCHANGEFLOOR", "Show this floor"))
	frame.floorNext:SetPoint("RIGHT", frame.close, "LEFT", -4, 0)
	frame.floorNext:SetScript("OnClick", function()
		if shownLevels ~= nil and shownIndex ~= nil and shownIndex < #shownLevels then SelectLevel(shownIndex + 1) end
	end)
	frame.floorLabel = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.floorLabel:SetPoint("RIGHT", frame.floorNext, "LEFT", -4, 0)
	frame.floorLabel:SetWidth(70)
	frame.floorLabel:SetJustifyH("RIGHT")
	frame.floorPrev = HeaderButton("<", Translate("LID_INSTANCEOVERLAYCHANGEFLOOR", "Show this floor"))
	frame.floorPrev:SetPoint("RIGHT", frame.floorLabel, "LEFT", -4, 0)
	frame.floorPrev:SetScript("OnClick", function()
		if shownLevels ~= nil and shownIndex ~= nil and shownIndex > 1 then SelectLevel(shownIndex - 1) end
	end)
	header.text:SetPoint("RIGHT", frame.floorPrev, "LEFT", -8, 0)

	mapArea = CreateFrame("Frame", nil, frame)
	mapArea:SetPoint("TOPLEFT", 1, -(HEADER_HEIGHT + 1))
	mapArea:SetPoint("BOTTOMRIGHT", -1, 1)
	mapArea:EnableMouse(true)
	mapArea:EnableMouseWheel(true)
	if mapArea.SetClipsChildren ~= nil then mapArea:SetClipsChildren(true) end
	mapArea.bg = mapArea:CreateTexture(nil, "BACKGROUND")
	mapArea.bg:SetAllPoints(mapArea)
	mapArea.bg:SetColorTexture(0, 0, 0, 1)
	art = mapArea:CreateTexture(nil, "ARTWORK")
	art:SetPoint("CENTER", mapArea, "CENTER", 0, 0)
	worldFrame = CreateFrame("Frame", nil, mapArea)
	worldFrame:SetFrameLevel((mapArea:GetFrameLevel() or 1) + 1)
	worldFrame:EnableMouse(false)
	worldFrame:SetSize(1, 1)
	worldFrame:Hide()
	worldFrame:SetScript("OnHide", function()
		if worldArrow ~= nil then worldArrow:Hide() end
	end)
	mapArea:SetScript("OnSizeChanged", function() Layout() end)
	mapArea:SetScript("OnMouseWheel", function(_, delta) ZoomAt(delta) end)
	mapArea:SetScript("OnMouseDown", OnMapMouseDown)
	mapArea:SetScript("OnMouseUp", OnMapMouseUp)
	mapArea:SetScript("OnUpdate", OnMapUpdate)

	grip = CreateFrame("Button", nil, frame)
	grip:SetSize(18, 18)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 300)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" or frame == nil then return end
		local mx, my = GetCursorPosition()
		local scale = UIParent:GetEffectiveScale()
		if mx == nil or my == nil or scale == nil or scale <= 0 then return end
		StopSizing()
		sizing = {
			x = mx / scale,
			y = my / scale,
			w = frame:GetWidth() or DEFAULT_WIDTH,
			h = frame:GetHeight() or DEFAULT_HEIGHT,
			lastW = frame:GetWidth() or DEFAULT_WIDTH,
			lastH = frame:GetHeight() or DEFAULT_HEIGHT,
		}
	end)
	grip:SetScript("OnUpdate", UpdateSizing)
	grip:SetScript("OnMouseUp", StopSizing)

	frame:HookScript("OnSizeChanged", function() Layout() end)
	frame:HookScript("OnShow", function()
		if ticker ~= nil then ticker.elapsed = 0 end
	end)
	frame:Hide()

	ticker = CreateFrame("Frame", nil, frame)
	ticker.elapsed = 0
	ticker:SetScript("OnUpdate", function(self, elapsed)
		self.elapsed = self.elapsed + elapsed
		if self.elapsed < UPDATE_INTERVAL then return end
		self.elapsed = 0
		Refresh()
	end)
end

-- Outdoor zone overlay ------------------------------------------------------

local WORLD_SPACES = {947, 1945, 2521}
local CONTINENT_IDS = {1414, 1415, 1945, 2521}
local INTERIOR_KINDS = {"cave", "building"}
local ZONE_MAP_TYPE = 3
local INTERIOR_ZONE_TILE_CAP = 300
local worldInfoCache = {}

local function AutoOpenEnabled()
	return WildMaps.GetConfig == nil or WildMaps:GetConfig("INSTANCEOVERLAYAUTOOPEN", true) ~= false
end

local function MinimapRouteEnabled()
	return WildMaps.GetConfig == nil or WildMaps:GetConfig("INSTANCEOVERLAYMINIMAPROUTE", true) ~= false
end

local function GetMinimapLayer()
	local ZD = WildMaps.ZoneDetail
	return type(ZD) == "table" and ZD.MinimapLayer or nil
end

local function ValidNumber(v)
	return type(v) == "number" and not IsSecret(v)
end

local function ValidMapPos(x, y)
	if not ValidNumber(x) or not ValidNumber(y) then return false end
	return x > 0 or y > 0
end

local function GetPlayerWorldPos()
	if UnitPosition == nil then return nil end
	local ok, wx, wy, _, instanceID = pcall(UnitPosition, "player")
	if not ok or not ValidNumber(wx) or not ValidNumber(wy) then return nil end
	if not ValidNumber(instanceID) then instanceID = nil end
	return wx, wy, instanceID
end

local function ResolveArtFile(fileID, mapID)
	local ZD = WildMaps.ZoneDetail
	if fileID ~= nil and type(ZD) == "table" and type(ZD.ResolveWorldArtFile) == "function" then
		local ok, resolved = pcall(ZD.ResolveWorldArtFile, fileID, mapID)
		if ok and resolved ~= nil then return resolved end
	end
	return fileID
end

local function GetUndergroundArt(mapID)
	local ZD = WildMaps.ZoneDetail
	if mapID == nil or type(ZD) ~= "table" or type(ZD.GetUndergroundArt) ~= "function" then return nil end
	local ok, file, north, west = pcall(ZD.GetUndergroundArt, mapID)
	if ok and type(file) == "string" and ValidNumber(north) and ValidNumber(west) then return { file = file, north = north, west = west } end
	return nil
end

local function GetWorldTransform(ctx, ML)
	if ML == nil or ctx == nil or ctx.continentID == nil or type(ML.GetSources) ~= "function" or type(ML.GetTransform) ~= "function" then return nil, nil end
	local list = ML.GetSources(ctx.continentID)
	local source = type(list) == "table" and list[1] or nil
	if source == nil then return nil, nil end
	local ok, transform = pcall(ML.GetTransform, source)
	if not ok or transform == nil then return nil, nil end
	return transform, source
end

local function HasTerrainData(entry)
	if entry == nil or entry.continentID == nil then return false end
	local ML = GetMinimapLayer()
	if ML == nil or type(ML.instances) ~= "table" or type(ML.GetTiles) ~= "function" then return false end
	local instID = ML.instances[entry.continentID]
	if instID == nil then return false end
	local tiles = ML.GetTiles(instID)
	return type(tiles) == "table" and next(tiles) ~= nil
end

local function FindZoneRect(mapID)
	if C_Map == nil or C_Map.GetMapRectOnMap == nil then return nil end
	for _, space in ipairs(WORLD_SPACES) do
		local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, mapID, space)
		if ok and type(left) == "number" and type(right) == "number" and type(top) == "number" and type(bottom) == "number" and not IsSecret(left) and right > left and bottom > top then
			return {left, right, top, bottom}, space
		end
	end
	local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, mapID, mapID)
	if ok and type(left) == "number" and type(right) == "number" and type(top) == "number" and type(bottom) == "number" and not IsSecret(left) and right > left and bottom > top then
		return {left, right, top, bottom}, mapID
	end
	return nil
end

local function IsUnderContinent(mapID, continentID)
	if mapID == continentID then return true end
	if WildMaps.IsMapInside ~= nil then return WildMaps.IsMapInside(mapID, continentID) end
	if C_Map == nil or C_Map.GetMapInfo == nil then return false end
	local id = mapID
	for _ = 1, 10 do
		local info = C_Map.GetMapInfo(id)
		if type(info) ~= "table" or info.parentMapID == nil or info.parentMapID == 0 then return false end
		if info.parentMapID == continentID then return true end
		id = info.parentMapID
	end
	return false
end

local function GetWorldAppearance(mapID)
	local cached = worldInfoCache[mapID]
	if cached ~= nil then return cached or nil end
	worldInfoCache[mapID] = false
	if C_Map == nil or C_Map.GetMapInfo == nil then return nil end
	local info = C_Map.GetMapInfo(mapID)
	if type(info) ~= "table" then return nil end
	local layer, files = nil, nil
	local layers = C_Map.GetMapArtLayers ~= nil and C_Map.GetMapArtLayers(mapID) or nil
	if type(layers) == "table" then layer = layers[1] end
	if layer ~= nil and layer.layerWidth and layer.layerHeight and layer.tileWidth and layer.tileHeight and layer.layerWidth > 0 and layer.layerHeight > 0 and layer.tileWidth > 0 and layer.tileHeight > 0 and C_Map.GetMapArtLayerTextures ~= nil then
		local textures = C_Map.GetMapArtLayerTextures(mapID, 1)
		if type(textures) == "table" then
			for i = 1, #textures do
				local fid = textures[i]
				if fid ~= nil and fid ~= 0 and not IsSecret(fid) then
					files = textures
					break
				end
			end
		end
	end
	local rect, spaceID = FindZoneRect(mapID)
	local continentID = nil
	for _, continent in ipairs(CONTINENT_IDS) do
		if IsUnderContinent(mapID, continent) then
			continentID = continent
			break
		end
	end
	local detail = GetUndergroundArt(mapID)
	local entry = {
		mapID = mapID,
		name = type(info.name) == "string" and info.name or tostring(mapID),
		mapType = info.mapType,
		parent = info.parentMapID,
		layer = layer,
		files = files,
		hasPainted = files ~= nil,
		detail = detail,
		hasDetail = detail ~= nil,
		rect = rect,
		spaceID = spaceID,
		continentID = continentID
	}
	worldInfoCache[mapID] = entry
	return entry
end

local function GetZoneMapID(best)
	if best == nil then return nil end
	local id = best
	for _ = 1, 10 do
		local info = C_Map ~= nil and C_Map.GetMapInfo ~= nil and C_Map.GetMapInfo(id) or nil
		if type(info) ~= "table" then return id end
		local mapType = info.mapType
		if not ValidNumber(mapType) or mapType <= ZONE_MAP_TYPE then return id end
		local parent = info.parentMapID
		if parent == nil or parent == id or parent <= 0 then return id end
		id = parent
	end
	return id
end

local function GetPlayerZonePos(mapID)
	if mapID == nil or C_Map == nil then return nil end
	if WildMaps.GetPlayerMapPos ~= nil then
		local ok, x, y = pcall(WildMaps.GetPlayerMapPos, mapID)
		if ok and ValidMapPos(x, y) then return x, y end
	end
	if C_Map.GetPlayerMapPosition ~= nil then
		local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
		if ok and pos ~= nil and pos.GetXY ~= nil then
			local okXY, x, y = pcall(pos.GetXY, pos)
			if okXY and ValidMapPos(x, y) then return x, y end
		end
	end
	local wx, wy, instanceID = GetPlayerWorldPos()
	if wx == nil then return nil end
	if instanceID ~= nil and C_Map.GetMapPosFromWorldPos ~= nil and CreateVector2D ~= nil then
		local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, instanceID, CreateVector2D(wx, wy), mapID)
		if ok and pos ~= nil and pos.GetXY ~= nil then
			local okXY, x, y = pcall(pos.GetXY, pos)
			if okXY and ValidMapPos(x, y) then return x, y end
		end
	end
	return nil
end

local function FindPlayerInterior(ML, instID, yardX, yardY)
	if ML == nil or instID == nil or yardX == nil or yardY == nil then return nil end
	if type(ML.interiorLayers) ~= "table" or type(ML.GetInteriors) ~= "function" or type(ML.GetInteriorTemplates) ~= "function" then return nil end
	local bestKind, bestPlace, bestTiles, bestArea = nil, nil, nil, nil
	for _, kind in ipairs(INTERIOR_KINDS) do
		local spec = ML.interiorLayers[kind]
		local list = spec ~= nil and ML.GetInteriors(spec, instID) or nil
		local templates = spec ~= nil and ML.GetInteriorTemplates(spec) or nil
		if type(list) == "table" and type(templates) == "table" then
			for _, c in ipairs(list) do
				local tiles = templates[c[1]]
				if tiles ~= nil and yardX >= c[6] and yardX <= c[7] and yardY >= c[8] and yardY <= c[9] then
					local area = (c[7] - c[6]) * (c[9] - c[8])
					if bestPlace == nil or area < bestArea then
						bestKind, bestPlace, bestTiles, bestArea = kind, c, tiles, area
					end
				end
			end
		end
	end
	if bestPlace == nil then return nil end
	return bestKind, bestPlace, bestTiles
end

local function WorldEntryKind(entry)
	if entry == nil then return nil end
	if entry.hasPainted and entry.rect ~= nil then return "painted" end
	if entry.hasDetail and entry.rect ~= nil and entry.spaceID ~= nil and entry.spaceID ~= entry.mapID then return "detail" end
	if entry.rect ~= nil and entry.continentID ~= nil and entry.spaceID ~= nil and HasTerrainData(entry) then return "terrain" end
	return nil
end

local function ResolveWorldContext()
	if InInstance() then return nil end
	local best = GetPlayerMapID()
	if best == nil then return nil end
	local chain = {}
	local id = best
	for _ = 1, 10 do
		if id == nil or id == 0 then break end
		tinsert(chain, id)
		local info = C_Map ~= nil and C_Map.GetMapInfo ~= nil and C_Map.GetMapInfo(id) or nil
		local parent = type(info) == "table" and info.parentMapID or nil
		if parent == nil or parent == id or parent <= 0 then break end
		id = parent
	end
	local chosen, artKind = nil, nil
	for _, mapID in ipairs(chain) do
		local entry = GetWorldAppearance(mapID)
		local kind = WorldEntryKind(entry)
		if kind ~= nil then
			chosen, artKind = entry, kind
			break
		end
	end
	if chosen == nil then return nil end
	local px, py = GetPlayerZonePos(chosen.mapID)
	local ctx = {
		mapID = chosen.mapID,
		name = chosen.name,
		artKind = artKind,
		entry = chosen,
		rect = chosen.rect,
		spaceID = chosen.spaceID,
		continentID = chosen.continentID,
		px = px,
		py = py
	}
	local ML = GetMinimapLayer()
	if ML ~= nil and ctx.rect ~= nil and artKind == "detail" and chosen.detail ~= nil and type(ML.ToWorld) == "function" then
		local transform = GetWorldTransform(ctx, ML)
		if transform ~= nil then
			local u1, v1 = ML.ToWorld(transform, chosen.detail.north, chosen.detail.west)
			local u2, v2 = ML.ToWorld(transform, chosen.detail.north - 1024, chosen.detail.west - 1024)
			if ValidNumber(u1) and ValidNumber(v1) and ValidNumber(u2) and ValidNumber(v2) then
				local left, right, top, bottom = ctx.rect[1], ctx.rect[2], ctx.rect[3], ctx.rect[4]
				ctx.detailRect = {
					(math.min(u1, u2) - left) / (right - left),
					(math.min(v1, v2) - top) / (bottom - top),
					(math.max(u1, u2) - left) / (right - left),
					(math.max(v1, v2) - top) / (bottom - top)
				}
			end
		end
		if ctx.detailRect == nil then ctx.detailRect = {0, 0, 1, 1} end
	end
	local zoneMapID = GetZoneMapID(best)
	if ML ~= nil and chosen.continentID ~= nil and zoneMapID ~= nil and chosen.mapID == zoneMapID then
		local instID = type(ML.instances) == "table" and ML.instances[chosen.continentID] or nil
		local yardX, yardY, playerInst = GetPlayerWorldPos()
		if instID ~= nil and yardX ~= nil and (playerInst == nil or playerInst == instID) then
			local kind, place, tiles = FindPlayerInterior(ML, instID, yardX, yardY)
			if place ~= nil then
				ctx.interiorKind, ctx.interiorPlace, ctx.interiorTiles = kind, place, tiles
				ctx.interiorKey = kind .. ":" .. tostring(place[10]) .. ":" .. tostring(place[1])
			end
			ctx.interiorAllowed = true
		end
	end
	return ctx
end

local function WorldFileSize(pixels)
	local size = 16
	while size < pixels do
		size = size * 2
	end
	return size
end

local function WorldTilePixels(total, tile, index, count)
	if index < count then return tile end
	local pixels = total % tile
	if pixels == 0 then pixels = tile end
	return pixels
end

local function AddPaintedWorldTiles(out, entry)
	local layer, files = entry.layer, entry.files
	if layer == nil or files == nil then return end
	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	local rows = math.ceil(layer.layerHeight / layer.tileHeight)
	for row = 1, rows do
		local ph = WorldTilePixels(layer.layerHeight, layer.tileHeight, row, rows)
		local fh = WorldFileSize(ph)
		for col = 1, cols do
			local fid = files[(row - 1) * cols + col]
			if fid ~= nil and fid ~= 0 and not IsSecret(fid) then
				local pw = WorldTilePixels(layer.layerWidth, layer.tileWidth, col, cols)
				local fw = WorldFileSize(pw)
				local x0 = layer.tileWidth * (col - 1) / layer.layerWidth
				local y0 = layer.tileHeight * (row - 1) / layer.layerHeight
				tinsert(out, {
					fileID = ResolveArtFile(fid, entry.mapID),
					x0 = x0,
					y0 = y0,
					x1 = (layer.tileWidth * (col - 1) + pw) / layer.layerWidth,
					y1 = (layer.tileHeight * (row - 1) + ph) / layer.layerHeight,
					u0 = 0,
					v0 = 0,
					u1 = pw / fw,
					v1 = ph / fh
				})
			end
		end
	end
end

local function AddTerrainWorldTiles(out, ctx, ML)
	if ctx.rect == nil or type(ML.ToYards) ~= "function" or type(ML.ToWorld) ~= "function" then return end
	local transform, source = GetWorldTransform(ctx, ML)
	if transform == nil then return end
	local tiles = type(ML.GetTiles) == "function" and ML.GetTiles(source.instance) or nil
	local tile = ML.tile
	if type(tiles) ~= "table" or type(tile) ~= "number" or tile <= 0 then return end
	local left, right, top, bottom = ctx.rect[1], ctx.rect[2], ctx.rect[3], ctx.rect[4]
	local yx1, yy1 = ML.ToYards(transform, left, top)
	local yx2, yy2 = ML.ToYards(transform, right, bottom)
	if yx1 == nil or yx2 == nil then return end
	local minX, maxX = math.min(yx1, yx2), math.max(yx1, yx2)
	local minY, maxY = math.min(yy1, yy2), math.max(yy1, yy2)
	local x0 = math.max(0, math.floor(32 - maxY / tile))
	local x1 = math.min(63, math.floor(32 - minY / tile))
	local y0 = math.max(0, math.floor(32 - maxX / tile))
	local y1 = math.min(63, math.floor(32 - minX / tile))
	if x1 < x0 or y1 < y0 or (x1 - x0 + 1) * (y1 - y0 + 1) > 256 then return end
	local function ToCanvas(u, v)
		return (u - left) / (right - left), (v - top) / (bottom - top)
	end
	local zoneMask = nil
	local ZD = WildMaps.ZoneDetail
	if type(ZD) == "table" and type(ZD.GetZoneShape) == "function" then
		local ok, file, zx, zy, zw, zh = pcall(ZD.GetZoneShape, ctx.mapID, ctx.spaceID)
		if ok and type(file) == "string" and ValidNumber(zx) and ValidNumber(zy) and ValidNumber(zw) and ValidNumber(zh) and zw > 0 and zh > 0 then
			local ax, ay = ToCanvas(zx, zy)
			local bx, by = ToCanvas(zx + zw, zy + zh)
			if bx > ax and by > ay then
				zoneMask = { file = file, wrap = "CLAMPTOBLACKADDITIVE", u0 = ax, v0 = ay, u1 = bx, v1 = by }
			end
		end
	end
	local lod = type(ML.GetLOD) == "function" and ML.GetLOD(source.instance) or nil
	if type(lod) ~= "table" or type(lod.masks) ~= "table" or type(lod.group) ~= "number" or lod.group <= 0 or type(ML.lodPath) ~= "string" then lod = nil end
	for tileX = x0, x1 do
		for tileY = y0, y1 do
			local fileID = tiles[tileX * 64 + tileY]
			if fileID ~= nil and fileID ~= 0 and not IsSecret(fileID) then
				local northX, westY = (32 - tileY) * tile, (32 - tileX) * tile
				local u1, v1 = ML.ToWorld(transform, northX, westY)
				local u2, v2 = ML.ToWorld(transform, northX - tile, westY - tile)
				if u1 ~= nil and u2 ~= nil then
					local ax, ay = ToCanvas(math.min(u1, u2), math.min(v1, v2))
					local bx, by = ToCanvas(math.max(u1, u2), math.max(v1, v2))
					local waterMask = nil
					if lod ~= nil then
						local col, row = math.floor(tileX / lod.group), math.floor(tileY / lod.group)
						local name = lod.masks[col * 64 + row]
						if type(name) == "string" then
							local size = lod.group * tile
							local mnx, mwy = (32 - row * lod.group) * tile, (32 - col * lod.group) * tile
							local mu1, mv1 = ML.ToWorld(transform, mnx, mwy)
							local mu2, mv2 = ML.ToWorld(transform, mnx - size, mwy - size)
							if mu1 ~= nil and mu2 ~= nil then
								local mx0, my0 = ToCanvas(math.min(mu1, mu2), math.min(mv1, mv2))
								local mx1, my1 = ToCanvas(math.max(mu1, mu2), math.max(mv1, mv2))
								if mx1 > mx0 and my1 > my0 then
									waterMask = { file = ML.lodPath .. name, wrap = "CLAMP", u0 = mx0, v0 = my0, u1 = mx1, v1 = my1 }
								end
							end
						end
					end
					tinsert(out, {
						fileID = fileID,
						x0 = ax,
						y0 = ay,
						x1 = bx,
						y1 = by,
						u0 = 0,
						v0 = 0,
						u1 = 1,
						v1 = 1,
						masks = { zoneMask, waterMask }
					})
				end
			end
		end
	end
end

local function AddInteriorTiles(out, ctx, ML, transform, c, tiles)
	local ox, oy, cs, sn = c[2], c[3], c[4], c[5]
	local left, right, top, bottom = ctx.rect[1], ctx.rect[2], ctx.rect[3], ctx.rect[4]
	local function ToCanvas(wx, wy)
		local u, v = ML.ToWorld(transform, wx, wy)
		return (u - left) / (right - left), (v - top) / (bottom - top)
	end
	local minX, minY, maxX, maxY, added = nil, nil, nil, nil, 0
	for _, t in ipairs(tiles) do
		local lx0, ly0, w, h = t[2], t[3], t[4], t[5]
		if lx0 ~= nil and ly0 ~= nil and w ~= nil and h ~= nil and w > 0 and h > 0 and t[1] ~= nil then
			local lx1, ly1 = lx0 + w, ly0 + h
			local x00, y00 = ToCanvas(ox - (cs * lx0 - sn * ly1), oy - (sn * lx0 + cs * ly1))
			local x10, y10 = ToCanvas(ox - (cs * lx1 - sn * ly1), oy - (sn * lx1 + cs * ly1))
			local x01, y01 = ToCanvas(ox - (cs * lx0 - sn * ly0), oy - (sn * lx0 + cs * ly0))
			local x11, y11 = x10 + x01 - x00, y10 + y01 - y00
			local au, av = x10 - x00, x01 - x00
			local bu, bv = y10 - y00, y01 - y00
			local det = au * bv - av * bu
			if math.abs(det) > 1e-12 then
				local l = math.min(x00, x10, x01, x11)
				local r = math.max(x00, x10, x01, x11)
				local tp = math.min(y00, y10, y01, y11)
				local bt = math.max(y00, y10, y01, y11)
				if r > l and bt > tp then
					local ulx, uly = (bv * (l - x00) - av * (tp - y00)) / det, (-bu * (l - x00) + au * (tp - y00)) / det
					local llx, lly = (bv * (l - x00) - av * (bt - y00)) / det, (-bu * (l - x00) + au * (bt - y00)) / det
					local urx, ury = (bv * (r - x00) - av * (tp - y00)) / det, (-bu * (r - x00) + au * (tp - y00)) / det
					local lrx, lry = (bv * (r - x00) - av * (bt - y00)) / det, (-bu * (r - x00) + au * (bt - y00)) / det
					tinsert(out, {
						fileID = t[1],
						x0 = l,
						y0 = tp,
						x1 = r,
						y1 = bt,
						quad = {ulx, uly, llx, lly, urx, ury, lrx, lry},
						interior = true
					})
					added = added + 1
					if minX == nil or l < minX then minX = l end
					if maxX == nil or r > maxX then maxX = r end
					if minY == nil or tp < minY then minY = tp end
					if maxY == nil or bt > maxY then maxY = bt end
				end
			end
		end
	end
	return added, (minX ~= nil and {minX, minY, maxX, maxY} or nil)
end

local function AddInteriorWorldTiles(out, ctx, ML)
	local c, tiles = ctx.interiorPlace, ctx.interiorTiles
	if c == nil or tiles == nil or ctx.rect == nil or type(ML.ToWorld) ~= "function" then return end
	local transform = GetWorldTransform(ctx, ML)
	if transform == nil then return end
	local _, rect = AddInteriorTiles(out, ctx, ML, transform, c, tiles)
	if rect ~= nil then ctx.interiorRect = rect end
end

local function IsInteriorLayerEnabled(kind)
	if kind == "cave" and WildMaps.IsMinimapCavesEnabled ~= nil then return WildMaps:IsMinimapCavesEnabled() end
	if kind == "building" and WildMaps.IsMinimapBuildingsEnabled ~= nil then return WildMaps:IsMinimapBuildingsEnabled() end
	return true
end

local function AddZoneInteriorTiles(out, ctx, ML)
	if ctx.rect == nil or ctx.continentID == nil or ctx.spaceID == nil then return end
	if type(ML.interiorLayers) ~= "table" or type(ML.GetInteriors) ~= "function" or type(ML.GetInteriorTemplates) ~= "function" or type(ML.ToWorld) ~= "function" or type(ML.ToYards) ~= "function" then return end
	local instID = type(ML.instances) == "table" and ML.instances[ctx.continentID] or nil
	if instID == nil then return end
	local transform = GetWorldTransform(ctx, ML)
	if transform == nil then return end
	local left, right, top, bottom = ctx.rect[1], ctx.rect[2], ctx.rect[3], ctx.rect[4]
	local ax, ay = ML.ToYards(transform, left, top)
	local bx, by = ML.ToYards(transform, right, bottom)
	if ax == nil or ay == nil or bx == nil or by == nil then return end
	local minX, maxX = math.min(ax, bx), math.max(ax, bx)
	local minY, maxY = math.min(ay, by), math.max(ay, by)
	local added = 0
	for _, kind in ipairs(INTERIOR_KINDS) do
		local spec = ML.interiorLayers[kind]
		if spec ~= nil and IsInteriorLayerEnabled(kind) then
			local list = ML.GetInteriors(spec, instID)
			local templates = ML.GetInteriorTemplates(spec)
			if type(list) == "table" and type(templates) == "table" then
				for _, c in ipairs(list) do
					if c[7] >= minX and c[6] <= maxX and c[9] >= minY and c[8] <= maxY then
						local key = kind .. ":" .. tostring(c[10]) .. ":" .. tostring(c[1])
						local tiles = templates[c[1]]
						if tiles ~= nil and key ~= ctx.interiorKey then
							added = added + AddInteriorTiles(out, ctx, ML, transform, c, tiles)
							if added >= INTERIOR_ZONE_TILE_CAP then return end
						end
					end
				end
			end
		end
	end
end

local function AddDetailWorldTile(out, ctx)
	local detail = ctx.entry ~= nil and ctx.entry.detail or nil
	local r = ctx.detailRect
	if detail == nil or r == nil then return end
	tinsert(out, {
		fileID = detail.file,
		x0 = r[1],
		y0 = r[2],
		x1 = r[3],
		y1 = r[4],
		u0 = 0,
		v0 = 0,
		u1 = 1,
		v1 = 1
	})
end

local function WorldTerrainWanted(mapID)
	local ZD = WildMaps.ZoneDetail
	if type(ZD) == "table" and type(ZD.GetStyle) == "function" then
		local ok, style = pcall(ZD.GetStyle, mapID)
		if ok and style == "MAP" then return false end
	end
	return true
end

local function SyncWorldMasks(tex, index, defs)
	local slots = world.maskSlots[index]
	if slots == nil then
		slots = {}
		world.maskSlots[index] = slots
	end
	for s = 1, 2 do
		local def = defs ~= nil and defs[s] or nil
		local slot = slots[s]
		if def == nil then
			if slot ~= nil then
				slot.def = nil
				if slot.attached then
					slot.attached = false
					if tex.RemoveMaskTexture ~= nil then tex:RemoveMaskTexture(slot.tex) end
				end
			end
		else
			if slot == nil then
				slot = { tex = worldFrame:CreateMaskTexture(), attached = false }
				slots[s] = slot
			end
			slot.def = def
			if slot.file ~= def.file or slot.wrap ~= def.wrap then
				slot.file, slot.wrap = def.file, def.wrap
				slot.tex:SetTexture(def.file, def.wrap, def.wrap)
			end
			if not slot.attached and tex.AddMaskTexture ~= nil then
				slot.attached = true
				tex:AddMaskTexture(slot.tex)
			end
		end
	end
end

local function BuildWorldTiles(ctx)
	local out = {}
	local ML = GetMinimapLayer()
	if ctx.artKind == "painted" then
		AddPaintedWorldTiles(out, ctx.entry)
		if ML ~= nil and WorldTerrainWanted(ctx.mapID) then AddTerrainWorldTiles(out, ctx, ML) end
	elseif ctx.artKind == "detail" then
		AddDetailWorldTile(out, ctx)
	elseif ML ~= nil then
		AddTerrainWorldTiles(out, ctx, ML)
	end
	if ctx.interiorPlace ~= nil and ML ~= nil then AddInteriorWorldTiles(out, ctx, ML) end
	if ctx.interiorAllowed and ML ~= nil then AddZoneInteriorTiles(out, ctx, ML) end
	world.rects = out
	world.count = #out
	for i = 1, #out do
		local tile = out[i]
		local tex = world.textures[i]
		if tex == nil then
			tex = worldFrame:CreateTexture(nil, "ARTWORK")
			world.textures[i] = tex
		end
		if tile.interior then
			tex:SetTexture(tile.fileID, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "LINEAR")
			tex:SetTexCoord(tile.quad[1], tile.quad[2], tile.quad[3], tile.quad[4], tile.quad[5], tile.quad[6], tile.quad[7], tile.quad[8])
		else
			tex:SetTexture(tile.fileID, "CLAMP", "CLAMP", "LINEAR")
			tex:SetTexCoord(tile.u0 or 0, tile.u1 or 1, tile.v0 or 0, tile.v1 or 1)
		end
		SyncWorldMasks(tex, i, tile.masks)
		tex:Show()
	end
	for i = #out + 1, #world.textures do
		world.textures[i]:Hide()
	end
end

local function EnsureWorldArrow()
	if worldArrow == nil and worldFrame ~= nil then
		worldArrow = CreateFrame("Frame", nil, worldFrame)
		worldArrow:SetSize(ARROW_SIZE, ARROW_SIZE)
		worldArrow:SetFrameLevel((worldFrame:GetFrameLevel() or 1) + 2)
		worldArrow:EnableMouse(false)
		worldArrow.tex = worldArrow:CreateTexture(nil, "OVERLAY")
		worldArrow.tex:SetAllPoints(worldArrow)
		worldArrow.tex:SetTexture("Interface\\AddOns\\WildMaps\\shared\\InstanceMap\\player_pointer")
		if worldArrow.tex.SetTexCoord ~= nil then worldArrow.tex:SetTexCoord(16 / 64, 48 / 64, 0, 25 / 64) end
		if worldArrow.tex.SetVertexColor ~= nil then worldArrow.tex:SetVertexColor(1, 0.86, 0.35) end
		worldArrow:Hide()
	end
	return worldArrow
end

local function UpdateWorldArrow(aw, ah)
	local arrow = EnsureWorldArrow()
	if arrow == nil or worldFrame == nil or not worldFrame:IsShown() then return end
	local px, py = world.px, world.py
	if px == nil or py == nil or px < -0.05 or px > 1.05 or py < -0.05 or py > 1.05 then
		if arrow:IsShown() then arrow:Hide() end
		world.arrowX, world.arrowY = nil, nil
		return
	end
	local ax, ay = px * aw, -py * ah
	if world.arrowX == nil or math.abs(ax - world.arrowX) > 0.05 or math.abs(ay - world.arrowY) > 0.05 then
		world.arrowX, world.arrowY = ax, ay
		arrow:ClearAllPoints()
		arrow:SetPoint("CENTER", worldFrame, "TOPLEFT", ax, ay)
	end
	local facing = nil
	if GetPlayerFacing ~= nil then
		local f = GetPlayerFacing()
		if type(f) == "number" and not IsSecret(f) then facing = f end
	end
	if facing ~= nil and (world.arrowFacing == nil or math.abs(facing - world.arrowFacing) > 0.005) then
		world.arrowFacing = facing
		if arrow.tex ~= nil and arrow.tex.SetRotation ~= nil then arrow.tex:SetRotation(facing) end
	end
	if not arrow:IsShown() then arrow:Show() end
end

LayoutWorldArt = function(aw, ah)
	if worldFrame == nil then return end
	for i = 1, #world.rects do
		local tile = world.rects[i]
		local tex = world.textures[i]
		if tex ~= nil then
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", worldFrame, "TOPLEFT", tile.x0 * aw, -tile.y0 * ah)
			tex:SetSize(math.max(1, (tile.x1 - tile.x0) * aw), math.max(1, (tile.y1 - tile.y0) * ah))
		end
		local slots = world.maskSlots[i]
		if slots ~= nil then
			for s = 1, 2 do
				local slot = slots[s]
				local def = slot ~= nil and slot.def or nil
				if def ~= nil then
					local mask = slot.tex
					mask:ClearAllPoints()
					mask:SetPoint("TOPLEFT", worldFrame, "TOPLEFT", def.u0 * aw, -def.v0 * ah)
					mask:SetSize(math.max(1, (def.u1 - def.u0) * aw), math.max(1, (def.v1 - def.v0) * ah))
				end
			end
		end
	end
	UpdateWorldArrow(aw, ah)
end

local function ApplyWorldFit(rect)
	if rect == nil or mapArea == nil then return end
	local mw, mh = mapArea:GetWidth() or 0, mapArea:GetHeight() or 0
	local bw, bh = view.baseW, view.baseH
	if mw <= 1 or mh <= 1 or bw <= 1 or bh <= 1 then return end
	local rw, rh = rect[3] - rect[1], rect[4] - rect[2]
	if rw <= 0 or rh <= 0 then return end
	local zoom = math.min(mw / (bw * rw), mh / (bh * rh)) * 0.92
	zoom = math.min(ZOOM_MAX, math.max(1, zoom))
	view.zoom = zoom
	local aw, ah = bw * zoom, bh * zoom
	local cx, cy = (rect[1] + rect[3]) * 0.5, (rect[2] + rect[4]) * 0.5
	view.x = aw * (0.5 - cx)
	view.y = ah * (cy - 0.5)
	ApplyView()
end

local function WorldTitle(ctx)
	local name = ctx.name or ""
	if ctx.interiorPlace ~= nil and GetMinimapZoneText ~= nil then
		local ok, text = pcall(GetMinimapZoneText)
		if ok and type(text) == "string" and text ~= "" and not IsSecret(text) and text ~= name then return name .. " - " .. text end
	end
	return name
end

local function HideWorldVisuals()
	world.active = false
	world.key = nil
	world.fullRefreshAt = nil
	world.mapID = nil
	world.interiorKey = nil
	world.count = 0
	world.arrowX, world.arrowY, world.arrowFacing = nil, nil, nil
	world.aw, world.ah = nil, nil
	if worldArrow ~= nil and worldArrow:IsShown() then worldArrow:Hide() end
	if worldFrame ~= nil and worldFrame:IsShown() then worldFrame:Hide() end
	for i = 1, #world.textures do world.textures[i]:Hide() end
	world.rects = {}
end

local WORLD_CONTEXT_INTERVAL = 0.2

RefreshWorld = function()
	if InInstance() then return end
	if world.active and world.fullRefreshAt ~= nil and GetTime() - world.fullRefreshAt < WORLD_CONTEXT_INTERVAL then
		if world.mapID ~= nil then
			local px, py = GetPlayerZonePos(world.mapID)
			if px ~= nil and py ~= nil then world.px, world.py = px, py end
		end
		UpdateWorldArrow(world.aw or view.baseW, world.ah or view.baseH)
		return
	end
	world.fullRefreshAt = GetTime()
	local ctx = ResolveWorldContext()
	if ctx == nil then
		if world.active or (frame ~= nil and frame:IsShown()) then HideOverlay() end
		return
	end
	if frame == nil then CreateOverlay() end
	local stateKey = table.concat({
		tostring(ctx.mapID),
		tostring(ctx.artKind),
		tostring(ctx.spaceID),
		tostring(ctx.rect and ctx.rect[1]),
		tostring(ctx.rect and ctx.rect[2]),
		tostring(ctx.rect and ctx.rect[3]),
		tostring(ctx.rect and ctx.rect[4]),
		tostring(ctx.interiorKey)
	}, "|")
	local previousInterior = world.interiorKey
	local changed = not world.active or world.key ~= stateKey
	local sameMap = world.mapID == ctx.mapID
	local prevPx, prevPy = world.px, world.py
	world.px, world.py = ctx.px, ctx.py
	if ctx.px == nil and sameMap then world.px, world.py = prevPx, prevPy end
	if changed then
		world.key = stateKey
		world.interiorKey = ctx.interiorKey
		world.mapID = ctx.mapID
		local width, height
		if ctx.artKind == "painted" then
			width, height = ctx.entry.layer.layerWidth, ctx.entry.layer.layerHeight
		else
			width = (ctx.rect[2] - ctx.rect[1]) * 1002
			height = (ctx.rect[4] - ctx.rect[3]) * 668
		end
		shownInstance = "world:" .. tostring(ctx.mapID)
		shownIndex = 1
		shownInfo = {
			key = shownInstance,
			instanceID = ctx.mapID,
			instance = ctx.name,
			title = WorldTitle(ctx),
			worldMode = true,
			width = math.max(1, width),
			height = math.max(1, height)
		}
		shownLevels = {shownInfo}
		world.active = true
		lastPinKey = nil
		if pinSet ~= nil then pinSet:Hide() end
		if art ~= nil then
			if art:IsShown() then art:Hide() end
			if art._d4TileLayer ~= nil and art._d4TileLayer:IsShown() then art._d4TileLayer:Hide() end
		end
		if D4.HideInstancePosArrow ~= nil then D4:HideInstancePosArrow(posArrow, OWNER_KEY) end
		if D4.HideInstanceGroupPins ~= nil then D4:HideInstanceGroupPins(groupLayer) end
		if lastInstance ~= nil then
			lastInstance = nil
			if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
		end
		view.zoom, view.x, view.y = 1, 0, 0
		view.drag = nil
		if not frame:IsShown() then
			frame:Show()
			frame:Raise()
		end
		if not worldFrame:IsShown() then worldFrame:Show() end
		BuildWorldTiles(ctx)
		local fit = nil
		if ctx.interiorRect ~= nil and previousInterior ~= ctx.interiorKey then fit = ctx.interiorRect end
		UpdateHeader()
		Layout()
		if fit ~= nil then ApplyWorldFit(fit) end
		UpdateWorldArrow(world.aw or view.baseW, world.ah or view.baseH)
	else
		UpdateWorldArrow(world.aw or view.baseW, world.ah or view.baseH)
	end
	if worldFrame ~= nil and not worldFrame:IsShown() then worldFrame:Show() end
	if frame ~= nil and not frame:IsShown() then
		frame:Show()
		frame:Raise()
	end
end

-- Minimap route --------------------------------------------------------------

local function EnsureRouteDot(index)
	if routeDots == nil then routeDots = {} end
	local dot = routeDots[index]
	if dot == nil then
		dot = CreateFrame("Frame", nil, Minimap)
		dot:SetSize(ROUTE_DOT_SIZE, ROUTE_DOT_SIZE)
		dot:SetFrameLevel(10)
		dot:EnableMouse(false)
		dot.tex = dot:CreateTexture(nil, "OVERLAY")
		dot.tex:SetAllPoints(dot)
		dot.tex:SetColorTexture(1, 1, 1, 1)
		dot:Hide()
		routeDots[index] = dot
	end
	return dot
end

local function EnsureRouteMarker()
	if routeMarker == nil and Minimap ~= nil then
		routeMarker = CreateFrame("Frame", nil, Minimap)
		routeMarker:SetSize(9, 9)
		routeMarker:SetFrameLevel(11)
		routeMarker:EnableMouse(false)
		routeMarker.tex = routeMarker:CreateTexture(nil, "OVERLAY")
		routeMarker.tex:SetAllPoints(routeMarker)
		routeMarker.tex:SetColorTexture(1, 0.9, 0.35, 1)
		if routeMarker.tex.SetRotation ~= nil then routeMarker.tex:SetRotation(math.pi / 4) end
		routeMarker:Hide()
	end
	return routeMarker
end

local function ReleaseRoutePosition()
	if D4.HideInstancePosArrow ~= nil then D4:HideInstancePosArrow(nil, MINIMAP_ROUTE_OWNER) end
	if D4.ReleaseInstancePosition ~= nil then D4:ReleaseInstancePosition(MINIMAP_ROUTE_OWNER) end
end

HideMinimapRoute = function(keepTicker)
	if not keepTicker then SetRouteTickerRunning(false) end
	if routeDots ~= nil then
		for i = 1, #routeDots do
			if routeDots[i]:IsShown() then routeDots[i]:Hide() end
		end
	end
	if routeMarker ~= nil and routeMarker:IsShown() then routeMarker:Hide() end
	if routeKey ~= nil then
		routeKey = nil
		routeLast = nil
		ReleaseRoutePosition()
	end
end

local function BuildMinimapRouteState(info, routeInst)
	if D4.InstanceRoute == nil or D4.InstanceRoute.GetRoutes == nil then return nil end
	local routes = D4.InstanceRoute:GetRoutes(routeInst)
	if type(routes) ~= "table" or #routes == 0 then return nil end
	local route = D4.InstanceRoute.GetActiveRoute ~= nil and D4.InstanceRoute:GetActiveRoute(routeInst, nil) or routes[1]
	if route == nil then return nil end
	local artID = D4.ResolveInstanceArtID ~= nil and D4:ResolveInstanceArtID(info.key) or tonumber(info.key)
	if artID == nil or D4.InstanceRoute.BuildViewState == nil then return nil end
	local showFull = WildMaps.GetConfig ~= nil and WildMaps:GetConfig("INSTANCEPINS_ROUTEFULL", false) == true
	local state = D4.InstanceRoute:BuildViewState(route, artID, nil, showFull, false)
	if type(state) ~= "table" or type(state.segments) ~= "table" or #state.segments == 0 then return nil end
	return state
end

UpdateMinimapRoute = function()
	if not Enabled() or not MinimapRouteEnabled() or not InInstance() or Minimap == nil or (WildMaps.IsInstanceOverlayShown ~= nil and WildMaps:IsInstanceOverlayShown())
		or (WildMaps.GetConfig ~= nil and WildMaps:GetConfig("INSTANCEPINS_ROUTE", true) == false) then
		HideMinimapRoute()
		return
	end
	SetRouteTickerRunning(true)
	local levels, instanceMapID = GetInstanceArt()
	if levels == nil then
		HideMinimapRoute(true)
		return
	end
	local index = selected[instanceMapID] or (D4.GetDefaultInstanceFloorIndex ~= nil and D4:GetDefaultInstanceFloorIndex(levels) or 1)
	if levels[index] == nil then index = 1 end
	local nextIndex = D4.UpdateInstanceAutoFloor ~= nil and D4.UpdateInstanceAutoFloor(autoFloor, levels, index, MINIMAP_ROUTE_OWNER, PlayerPosEnabled()) or nil
	if nextIndex ~= nil and levels[nextIndex] ~= nil then index = nextIndex end
	local info = levels[index]
	if info == nil then
		HideMinimapRoute(true)
		return
	end
	local routeInst = type(info.inst) == "table" and info.inst.id or info.instanceID or instanceMapID
	local state = BuildMinimapRouteState(info, routeInst)
	if state == nil then
		HideMinimapRoute(true)
		return
	end
	local bounds = WildMaps.GetInstanceArtBounds ~= nil and WildMaps:GetInstanceArtBounds(info.file or info.key) or nil
	if bounds == nil then
		HideMinimapRoute(true)
		return
	end
	local instID = bounds[1] or routeInst
	local wx, wy = nil, nil
	if WildMaps.GetLiveInstancePosition ~= nil then wx, wy = WildMaps:GetLiveInstancePosition(MINIMAP_ROUTE_OWNER, instID, true) end
	if wx == nil or wy == nil then
		HideMinimapRoute(true)
		return
	end
	routeKey = tostring(instanceMapID) .. ":" .. tostring(info.key)
	local width = Minimap:GetWidth() or 0
	local yards = WildMaps.GetMinimapYards ~= nil and WildMaps:GetMinimapYards() or nil
	if width <= 0 or yards == nil or yards <= 0 then
		HideMinimapRoute(true)
		return
	end
	local scale = width / yards
	local radius = width * 0.5
	local facing = 0
	if WildMaps.GetCVar ~= nil and WildMaps:GetCVar("rotateMinimap") == "1" and GetPlayerFacing ~= nil then
		local f = GetPlayerFacing()
		if type(f) == "number" and not IsSecret(f) then facing = f end
	end
	local cosF, sinF = math.cos(facing), math.sin(facing)
	local function ToMinimap(u, v)
		if D4.InstanceArtWorld == nil then return nil, nil end
		local tx, ty = D4:InstanceArtWorld(bounds, u, v)
		if tx == nil or ty == nil then return nil, nil end
		local dx, dy = tx - wx, ty - wy
		return -(dy * cosF - dx * sinF) * scale, (dx * cosF + dy * sinF) * scale
	end
	local segments = state.segments
	local total, dots = #segments, 0
	for si = 1, total do
		local seg = segments[si]
		if seg.x1 ~= nil and seg.y1 ~= nil and seg.x2 ~= nil and seg.y2 ~= nil then
			local ax, ay = ToMinimap(seg.x1, seg.y1)
			local bx, by = ToMinimap(seg.x2, seg.y2)
			if ax ~= nil and bx ~= nil then
				local pxLen = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
				local steps = math.max(1, math.ceil(pxLen / ROUTE_DOT_SPACING))
				local r, g, b, a = 1, 0.82, 0.15, 0.95
				if seg.status == "done" then r, g, b, a = 0.4, 0.75, 0.4, 0.8 elseif seg.status == "future" then r, g, b, a = 0.85, 0.75, 0.45, 0.55 end
				for step = 0, steps - 1 do
					if dots >= ROUTE_MAX_DOTS then break end
					local t = step / steps
					local sx = ax + (bx - ax) * t
					local sy = ay + (by - ay) * t
					if sx * sx + sy * sy <= (radius - 2) * (radius - 2) then
						dots = dots + 1
						local dot = EnsureRouteDot(dots)
						dot:ClearAllPoints()
						dot:SetPoint("CENTER", Minimap, "CENTER", sx, sy)
						dot.tex:SetVertexColor(r, g, b, a)
						if not dot:IsShown() then dot:Show() end
					end
				end
			end
		end
	end
	if routeDots ~= nil then
		for i = dots + 1, #routeDots do
			if routeDots[i]:IsShown() then routeDots[i]:Hide() end
		end
	end
	local markerSeg = nil
	for si = 1, total do
		if segments[si].status == "active" then markerSeg = segments[si] end
	end
	if markerSeg == nil then markerSeg = segments[total] end
	local marker = EnsureRouteMarker()
	if marker ~= nil and markerSeg ~= nil and markerSeg.x2 ~= nil and markerSeg.y2 ~= nil then
		local mx, my = ToMinimap(markerSeg.x2, markerSeg.y2)
		if mx ~= nil and mx * mx + my * my <= (radius - 3) * (radius - 3) then
			marker:ClearAllPoints()
			marker:SetPoint("CENTER", Minimap, "CENTER", mx, my)
			if not marker:IsShown() then marker:Show() end
		elseif marker:IsShown() then
			marker:Hide()
		end
	elseif marker ~= nil and marker:IsShown() then
		marker:Hide()
	end
end

local function EnsureRouteTicker()
	if routeTicker ~= nil then return routeTicker end
	routeTicker = CreateFrame("Frame")
	routeTicker.elapsed = 0
	routeTicker:Hide()
	routeTicker:SetScript("OnUpdate", function(self, elapsed)
		self.elapsed = self.elapsed + elapsed
		if self.elapsed < ROUTE_UPDATE_INTERVAL then return end
		self.elapsed = 0
		if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
	end)
	return routeTicker
end

SetRouteTickerRunning = function(running)
	local ticker = EnsureRouteTicker()
	if ticker == nil then return end
	if running then
		if not ticker:IsShown() then
			ticker.elapsed = 0
			ticker:Show()
		end
	elseif ticker:IsShown() then
		ticker:Hide()
	end
end

function WildMaps:RefreshInstanceOverlayMinimapRoute()
	HideMinimapRoute()
	if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
end

UpdateAutoOpen = function()
	if not Enabled() then return end
	if InInstance() then
		if GetInstanceArt() == nil then return end
		if AutoOpenEnabled() and not IsOpenWanted() then
			SetOpenWanted(true)
			autoOpened = true
		end
	elseif autoOpened then
		autoOpened = false
		if IsOpenWanted() then
			SetOpenWanted(false)
			HideOverlay()
		end
	end
end

HideOverlay = function()
	view.drag = nil
	sizing = nil
	if frame ~= nil and frame:IsShown() then frame:Hide() end
	if pinSet ~= nil then pinSet:Hide() end
	if D4.HideInstancePosArrow ~= nil then D4:HideInstancePosArrow(posArrow, OWNER_KEY) end
	if D4.HideInstanceGroupPins ~= nil then D4:HideInstanceGroupPins(groupLayer) end
	if world.active or (worldFrame ~= nil and worldFrame:IsShown()) then HideWorldVisuals() end
	shownLevels, shownIndex, shownInstance, shownInfo = nil, nil, nil, nil
	lastPinKey = nil
	if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
end

Refresh = function()
	if not Enabled() or not IsOpenWanted() then
		if frame ~= nil and frame:IsShown() then HideOverlay() end
		return
	end
	local levels, instanceMapID = GetInstanceArt()
	if levels == nil then
		if instanceMapID == nil then
			RefreshWorld()
			return
		end
		if world.active then HideWorldVisuals() end
		if lastInstance ~= nil then
			lastInstance = nil
			if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
		end
		if frame ~= nil and frame:IsShown() then HideOverlay() end
		return
	end
	if world.active then HideWorldVisuals() end
	if lastInstance ~= instanceMapID then
		lastInstance = instanceMapID
		if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
	end
	if frame == nil then CreateOverlay() end
	EnsurePinSet()
	local index = selected[instanceMapID] or (D4.GetDefaultInstanceFloorIndex ~= nil and D4:GetDefaultInstanceFloorIndex(levels) or 1)
	if levels[index] == nil then index = 1 end
	local nextIndex = D4.UpdateInstanceAutoFloor ~= nil and D4:UpdateInstanceAutoFloor(autoFloor, levels, index, OWNER_KEY, PlayerPosEnabled()) or nil
	if nextIndex ~= nil and levels[nextIndex] ~= nil then index = nextIndex end
	selected[instanceMapID] = index
	local info = levels[index]
	local changed = shownInstance ~= instanceMapID or shownInfo ~= info
	shownLevels, shownIndex, shownInstance, shownInfo = levels, index, instanceMapID, info
	if changed then
		view.zoom, view.x, view.y = 1, 0, 0
		view.drag = nil
		lastPinKey = nil
		WildMaps.activeInstanceArtKey = info.key
		WildMaps.activeInstanceID = info.instanceID
		WildMaps.activeInstanceName = info.instance
		D4:ApplyInstanceMapArt(mapArea, art, info)
		UpdateHeader()
		Layout()
		UpdatePins()
		UpdatePosition()
	else
		UpdateHeader()
		UpdatePins()
		UpdatePosition()
	end
	if not frame:IsShown() then
		frame:Show()
		frame:Raise()
	end
end

local function ToggleOverlay()
	if not Enabled() then
		WildMaps:INFO(Translate("LID_INSTANCEOVERLAYDISABLED", "The dungeon overlay map is turned off in the settings."))
		return
	end
	local levels, instanceMapID = GetInstanceArt()
	if levels == nil then
		if instanceMapID == nil then
			if ResolveWorldContext() == nil then
				WildMaps:INFO(Translate("LID_INSTANCEOVERLAYNOZONEMAP", "No map available for this area."))
				return
			end
		else
			WildMaps:INFO(Translate("LID_INSTANCEOVERLAYNOART", "No own map for this instance."))
			return
		end
	end
	local open = not IsOpenWanted()
	if InInstance() then autoOpened = false end
	SetOpenWanted(open)
	if open then
		Refresh()
		if frame ~= nil and frame:IsShown() then frame:Raise() end
	else
		HideOverlay()
	end
	if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
end

function WildMaps:IsInstanceOverlayShown()
	return frame ~= nil and frame:IsShown() and shownInfo ~= nil
end

function WildMaps:ToggleInstanceOverlay()
	ToggleOverlay()
end

function WildMaps:StopInstanceOverlay()
	HideOverlay()
end

local function UpdateWorldMapButton()
	if worldMapButton == nil then return end
	if Enabled() then worldMapButton:Show() else worldMapButton:Hide() end
end

local function CreateWorldMapButton()
	if worldMapButton ~= nil or WorldMapFrame == nil then return end
	local container = nil
	if WorldMapFrame.GetCanvasContainer ~= nil then container = WorldMapFrame:GetCanvasContainer() end
	container = container or WorldMapFrame.ScrollContainer or WorldMapFrame
	if container == nil then return end
	local button = CreateFrame("Button", "WildMapsOverlayMapButton", container)
	button:SetSize(32, 32)
	button:SetFrameStrata("DIALOG")
	button:SetFrameLevel((WorldMapFrame:GetFrameLevel() or 1) + 100)
	button:SetPoint("TOPRIGHT", container, "TOPRIGHT", -38, -2)
	local border = button:CreateTexture(nil, "BACKGROUND")
	border:SetAllPoints(button)
	border:SetColorTexture(0.48, 0.41, 0.27, 0.95)
	local bg = button:CreateTexture(nil, "BACKGROUND", nil, 1)
	bg:SetPoint("TOPLEFT", 1, -1)
	bg:SetPoint("BOTTOMRIGHT", -1, 1)
	bg:SetColorTexture(0.055, 0.05, 0.04, 0.95)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\AddOns\\WildMaps\\Media\\Logo")
	icon:SetPoint("TOPLEFT", 3, -3)
	icon:SetPoint("BOTTOMRIGHT", -3, 3)
	icon:SetTexCoord(0.02, 0.98, 0.02, 0.98)
	button.icon = icon
	local glow = button:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints(button)
	glow:SetColorTexture(1, 0.92, 0.65, 0.18)
	button:SetHighlightTexture(glow)
	button:SetScript("OnClick", function() ToggleOverlay() end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(Translate("LID_INSTANCEOVERLAY", "Dungeon overlay map"), 1, 0.82, 0)
		GameTooltip:AddLine(Translate("LID_INSTANCEOVERLAYDESC", "Shows the dungeon map in a small movable window."), 1, 1, 1, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function(self)
		if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
	end)
	worldMapButton = button
	UpdateWorldMapButton()
end

if WorldMapFrame ~= nil then
	WorldMapFrame:HookScript("OnShow", function()
		CreateWorldMapButton()
		UpdateWorldMapButton()
	end)
end

function WildMaps:RefreshInstanceOverlay()
	UpdateWorldMapButton()
	if not Enabled() then
		if frame ~= nil and frame:IsShown() then HideOverlay() end
		if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
		return
	end
	lastPinKey = nil
	Refresh()
	if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
end

if _G["BINDING_HEADER_WILDMAPS"] == nil then
	_G["BINDING_HEADER_WILDMAPS"] = "WildMaps"
end
if _G["BINDING_NAME_WILDMAPS_INSTANCEOVERLAY"] == nil then
	_G["BINDING_NAME_WILDMAPS_INSTANCEOVERLAY"] = Translate("LID_INSTANCEOVERLAY", "Dungeon overlay map")
end

function WildMaps_ToggleInstanceOverlay()
	if WildMaps ~= nil and WildMaps.ToggleInstanceOverlay ~= nil then WildMaps:ToggleInstanceOverlay() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
		if UpdateAutoOpen ~= nil then UpdateAutoOpen() end
	end
	if IsOpenWanted() then
		lastPinKey = nil
		Refresh()
	end
	if UpdateMinimapRoute ~= nil then UpdateMinimapRoute() end
end)

if EnsureRouteTicker ~= nil then EnsureRouteTicker() end
