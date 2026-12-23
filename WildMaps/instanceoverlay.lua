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

local SelectLevel, Refresh, UpdatePins, UpdatePosition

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
	if MapUtil ~= nil and MapUtil.GetDisplayableMapForPlayer ~= nil then return MapUtil.GetDisplayableMapForPlayer() end
	if C_Map ~= nil and C_Map.GetBestMapForUnit ~= nil then return C_Map.GetBestMapForUnit("player") end
	return nil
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
	if mapArea == nil or art == nil or shownInfo == nil then return end
	local aw = view.baseW * view.zoom
	local ah = view.baseH * view.zoom
	local mw, mh = mapArea:GetWidth() or 0, mapArea:GetHeight() or 0
	local maxX = math.max(0, (aw - mw) / 2)
	local maxY = math.max(0, (ah - mh) / 2)
	view.x = math.min(maxX, math.max(-maxX, view.x))
	view.y = math.min(maxY, math.max(-maxY, view.y))
	art:SetSize(aw, ah)
	art:ClearAllPoints()
	art:SetPoint("CENTER", mapArea, "CENTER", view.x, view.y)
	D4:LayoutInstanceMapArt(art, aw)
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

UpdatePins = function()
	if pinSet == nil or shownInfo == nil or art == nil then return end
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
	local levels = shownLevels
	local instanceName = WildMaps.TransName ~= nil and WildMaps:TransName(shownInfo.instance) or tostring(shownInfo.instance or "")
	local label = WildMaps.GetInstanceOverlayLevelLabel ~= nil and WildMaps:GetInstanceOverlayLevelLabel(levels, shownInfo) or (shownInfo.name or "")
	local title = instanceName
	if label ~= "" and label ~= instanceName then
		title = instanceName .. " - " .. label
	end
	frame.title:SetText(title)
	local many = #levels > 1
	frame.floorLabel:SetShown(many)
	frame.floorPrev:SetShown(many)
	frame.floorNext:SetShown(many)
	if many then
		frame.floorLabel:SetText(string.format("%d/%d", shownIndex, #levels))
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

local function HideOverlay()
	view.drag = nil
	sizing = nil
	if frame ~= nil and frame:IsShown() then frame:Hide() end
	if pinSet ~= nil then pinSet:Hide() end
	if D4.HideInstancePosArrow ~= nil then D4:HideInstancePosArrow(posArrow, OWNER_KEY) end
	if D4.HideInstanceGroupPins ~= nil then D4:HideInstanceGroupPins(groupLayer) end
	shownLevels, shownIndex, shownInstance, shownInfo = nil, nil, nil, nil
	lastPinKey = nil
end

Refresh = function()
	if not Enabled() or not IsOpenWanted() then
		if frame ~= nil and frame:IsShown() then HideOverlay() end
		return
	end
	local levels, instanceMapID = GetInstanceArt()
	if levels == nil then
		if lastInstance ~= nil then
			lastInstance = nil
			if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
		end
		if frame ~= nil and frame:IsShown() then HideOverlay() end
		return
	end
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
			WildMaps:INFO(Translate("LID_INSTANCEOVERLAYNOINSTANCE", "The dungeon overlay map only shows inside a dungeon or raid."))
		else
			WildMaps:INFO(Translate("LID_INSTANCEOVERLAYNOART", "No own map for this instance."))
		end
		return
	end
	local open = not IsOpenWanted()
	SetOpenWanted(open)
	if open then
		Refresh()
		if frame ~= nil and frame:IsShown() then frame:Raise() end
	else
		HideOverlay()
	end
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
		return
	end
	lastPinKey = nil
	Refresh()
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
events:SetScript("OnEvent", function()
	if not IsOpenWanted() then return end
	lastPinKey = nil
	Refresh()
end)
