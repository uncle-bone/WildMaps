local _, WildMaps = ...

-- World map overlay styles for WildMapsData packs.
-- The overlay frame shares the map container's coordinate space (world 947, 0..1).
local WS = {}
WildMaps.WorldStyles = WS

local DATA_PATH = "Interface\\AddOns\\WildMapsData\\"
local TERRAIN_PATH = DATA_PATH .. "Palimpsest\\Terrain\\"
local INTERIOR_PATH = DATA_PATH .. "Palimpsest\\Interiors\\"
local BASTIAN_PATH = DATA_PATH .. "Bastian\\"
local SEA = {33 / 255, 64 / 255, 101 / 255}
local PAPER_SEA = {0.68, 0.59, 0.45}
local GOLD_TINT = {1.00, 0.94, 0.82}
local TILE_YARDS = 1600 / 3
local OVERLAY_STYLES = {
	PALIMPSEST = true,
	TERRACARTA = true,
	BASTIANMODERN = true,
	BASTIANPENCIL = true,
	BASTIANPARCHMENT = true,
}
local BASTIAN_KEYS = {
	BASTIANMODERN = "Modern",
	BASTIANPENCIL = "Pencil",
	BASTIANPARCHMENT = "Parchment",
}
local pool = {[0] = {}, [1] = {}, [2] = {}}
local layer = {frame = nil, bg = nil, grain = nil, vig = nil, signature = nil, refW = 1002, refH = 668, clip = {0, 0, 1, 1}, style = nil}

local function Data()
	local data = rawget(_G, "WildMapsData")
	if type(data) == "table" then return data end
	return nil
end

function WS.DenoMapInstalled()
	if C_AddOns ~= nil and C_AddOns.DoesAddOnExist ~= nil then
		local ok, found = pcall(C_AddOns.DoesAddOnExist, "DenoMap")
		if ok then return found == true end
	end
	if GetAddOnMetadata ~= nil then
		local ok, version = pcall(GetAddOnMetadata, "DenoMap", "Version")
		if ok and version ~= nil then return true end
	end

	return false
end

function WS.IsOverlay(style)
	return OVERLAY_STYLES[style] == true
end

function WS.HasTerrain()
	local data = Data()
	return data ~= nil and type(data.palimpsestTerrain) == "table"
end

function WS.HasBastian(style)
	local data = Data()
	return data ~= nil and type(data.bastian) == "table" and BASTIAN_KEYS[style] ~= nil and type(data.bastian[BASTIAN_KEYS[style]]) == "table"
end

function WS.HasDenoMap()
	local data = Data()
	return data ~= nil and type(data.denomap) == "table" and WS.DenoMapInstalled()
end

function WS.Supports(style, mapID)
	if OVERLAY_STYLES[style] then
		if WS.HasTerrain() == false then return false end
		local ZD = WildMaps.ZoneDetail
		if ZD ~= nil and ZD.GetSpace ~= nil and mapID ~= nil and ZD.GetSpace(mapID) == nil then return false end
		if BASTIAN_KEYS[style] ~= nil and WS.HasBastian(style) == false then return false end
		return true
	end
	if style == "DENOMAP4K" then
		return WS.HasDenoMap()
	end

	return false
end

function WildMaps:IsDenoMapActive()
	if type(MAUTTAB) ~= "table" then return false end
	if MAUTTAB["MAPSTYLE"] ~= "DENOMAP4K" and MAUTTAB["CITYMAPSTYLE"] ~= "DENOMAP4K" then return false end
	return WS.HasDenoMap()
end

local function HideLayer()
	if layer.frame ~= nil and layer.frame:IsShown() then layer.frame:Hide() end
	layer.signature = nil
end

local function EnsureFrame(container)
	if layer.frame == nil then
		layer.frame = CreateFrame("FRAME", nil, container)
		layer.frame:EnableMouse(false)
		layer.frame:Hide()
		layer.bg = layer.frame:CreateTexture(nil, "BACKGROUND")
		layer.bg:SetAllPoints(layer.frame)
		layer.grain = layer.frame:CreateTexture(nil, "ARTWORK", nil, 5)
		layer.grain:SetTexture(DATA_PATH .. "Media\\Terracarta\\Grain", "REPEAT", "REPEAT")
		layer.grain:SetBlendMode("MOD")
		layer.grain:SetAllPoints(layer.frame)
		layer.grain:Hide()
		layer.vig = layer.frame:CreateTexture(nil, "ARTWORK", nil, 6)
		layer.vig:SetTexture(DATA_PATH .. "Media\\Terracarta\\Vignette")
		layer.vig:SetBlendMode("MOD")
		layer.vig:SetAllPoints(layer.frame)
		layer.vig:Hide()
	end

	return layer.frame
end

local function BeginPool()
	for order = 0, 2 do pool[order].used = 0 end
end

local function Acquire(order)
	local list = pool[order]
	list.used = list.used + 1
	local texture = list[list.used]
	if texture == nil then
		texture = layer.frame:CreateTexture(nil, "ARTWORK", nil, order)
		list[list.used] = texture
	end

	return texture
end

local function EndPool()
	for order = 0, 2 do
		local list = pool[order]
		for i = list.used + 1, list.prev or 0 do
			if list[i] ~= nil then list[i]:Hide() end
		end
		list.prev = list.used
	end
end

local function ApplyLook(texture, style)
	if style == "TERRACARTA" then
		if texture.SetDesaturation ~= nil then texture:SetDesaturation(0.22) end
		texture:SetVertexColor(GOLD_TINT[1], GOLD_TINT[2], GOLD_TINT[3], 1)
	else
		if texture.SetDesaturation ~= nil then texture:SetDesaturation(0) end
		texture:SetVertexColor(1, 1, 1, 1)
	end

	texture:SetAlpha(1)
	texture:SetBlendMode("BLEND")
end

local function TilePixels(pack, level, tileset, pxPerNative)
	local L = pack.levels[level]
	local grid = L and L.grids[tileset]
	local tiles = L and L.tilesets[tileset]
	if grid == nil or tiles == nil or grid.w <= 0 then return nil end

	return pack.tileSize * (tiles.w / grid.w) * pxPerNative
end

local function ChooseLevel(pack, maxLevel, tileset, pxPerNative, wanted)
	local level = 0
	while level < maxLevel and pack.levels[level + 1] ~= nil and (TilePixels(pack, level, tileset, pxPerNative) or 9999) < wanted do
		level = level + 1
	end

	return level
end

local function DrawRegion(base, pack, level, tileset, srcX, srcY, srcW, srcH, du, dv, dw, dh, order, style)
	local L = pack.levels[level]
	local grid = L and L.grids[tileset]
	local tiles = L and L.tilesets[tileset]
	if grid == nil or tiles == nil or srcW <= 0 or srcH <= 0 or dw <= 0 or dh <= 0 then return end
	local k = grid.w / tiles.w
	local rx0, ry0, rw, rh = srcX * k, srcY * k, srcW * k, srcH * k
	local T = pack.tileSize
	local col0 = math.max(0, math.floor(rx0 / T))
	local col1 = math.min(grid.cols - 1, math.floor((rx0 + rw - 1e-6) / T))
	local row0 = math.max(0, math.floor(ry0 / T))
	local row1 = math.min(grid.rows - 1, math.floor((ry0 + rh - 1e-6) / T))
	local empty = L.empty and L.empty[tileset]
	local clip = layer.clip
	local W, H = layer.refW, layer.refH
	for row = row0, row1 do
		for col = col0, col1 do
			if not (empty ~= nil and empty[row * 100000 + col] == true) then
				local tx1, ty1 = col * T, row * T
				local ix1, ix2 = math.max(rx0, tx1), math.min(rx0 + rw, tx1 + T)
				local iy1, iy2 = math.max(ry0, ty1), math.min(ry0 + rh, ty1 + T)
				if ix2 > ix1 and iy2 > iy1 then
					local fu1 = du + dw * (ix1 - rx0) / rw
					local fv1 = dv + dh * (iy1 - ry0) / rh
					local fu2 = du + dw * (ix2 - rx0) / rw
					local fv2 = dv + dh * (iy2 - ry0) / rh
					if fu2 >= clip[1] and fu1 <= clip[3] and fv2 >= clip[2] and fv1 <= clip[4] then
						local texture = Acquire(order)
						local path = base .. level .. "\\tiles\\" .. tileset .. "\\tile_" .. row .. "_" .. col
						if texture._wsPath ~= path then
							texture:SetTexture(path, nil, nil, "TRILINEAR")
							texture._wsPath = path
						end

						texture:SetTexCoord((ix1 - tx1) / T, (ix2 - tx1) / T, (iy1 - ty1) / T, (iy2 - ty1) / T)
						texture:ClearAllPoints()
						texture:SetPoint("TOPLEFT", layer.frame, "TOPLEFT", fu1 * W, -fv1 * H)
						texture:SetSize((fu2 - fu1) * W + 0.5, (fv2 - fv1) * H + 0.5)
						ApplyLook(texture, style)
						texture:Show()
					end
				end
			end
		end
	end
end

local function DrawTerrain(style, screenScale)
	local pack = Data() and Data().palimpsestTerrain
	local worldZone = pack and pack.levels[0] and pack.levels[0].zones[947]
	if worldZone == nil then return end
	for _, part in ipairs(worldZone.parts or {}) do
		local L0 = pack.levels[0]
		local t = L0.tilesets[part.tileset]
		if t ~= nil then
			local sw, sh = part.w or t.w, part.h or t.h
			local pxNative = (part.uiW * layer.refW * screenScale) / sw
			local level = ChooseLevel(pack, 4, part.tileset, pxNative, 110)
			DrawRegion(TERRAIN_PATH, pack, level, part.tileset, part.x or 0, part.y or 0, sw, sh, part.uiX, part.uiY, part.uiW, part.uiH, 0, style)
		end
	end
end

local function DrawInteriors(host, style, screenScale)
	if host == nil or host == 947 then return end
	local data = Data()
	local pack = data and data.palimpsestInteriors
	local zone = pack and pack.levels[0] and pack.levels[0].zones[host]
	if zone == nil or C_Map == nil or C_Map.GetMapRectOnMap == nil then return end
	local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, host, 947)
	if not ok or left == nil or right == nil or top == nil or bottom == nil or right <= left or bottom <= top then return end
	local clip = layer.clip
	for _, part in ipairs(zone.parts or {}) do
		local ts, x, y, w, h = part[1], part[2] or 0, part[3] or 0, part[4], part[5]
		local uiX, uiY, uiW, uiH = part[6], part[7], part[8], part[9]
		if w ~= nil and h ~= nil and w > 0 and h > 0 and uiW ~= nil and uiH ~= nil and uiW > 0 and uiH > 0 then
			local wu, wv = left + uiX * (right - left), top + uiY * (bottom - top)
			local ww, wh = uiW * (right - left), uiH * (bottom - top)
			if wu + ww >= clip[1] and wu <= clip[3] and wv + wh >= clip[2] and wv <= clip[4] then
				local pxNative = (ww * layer.refW * screenScale) / w
				local level = ChooseLevel(pack, 2, ts, pxNative, 90)
				if pack.levels[level] == nil or pack.levels[level].grids[ts] == nil then level = 0 end
				DrawRegion(INTERIOR_PATH, pack, level, ts, x, y, w, h, wu, wv, ww, wh, 1, style)
			end
		end
	end
end

local function DrawBastian(style, clip)
	local data = Data()
	local key = BASTIAN_KEYS[style]
	local catalog = data and data.bastian and key and data.bastian[key]
	if catalog == nil then return end
	local ZD = WildMaps.ZoneDetail
	local ML = ZD and ZD.MinimapLayer
	if ML == nil or ML.GetSources == nil or ML.GetTransform == nil or ML.ToWorld == nil then return end
	local sourcesEK, sourcesK = ML.GetSources(1415), ML.GetSources(1414)
	local trEK = sourcesEK and sourcesEK[1] and ML.GetTransform(sourcesEK[1])
	local trK = sourcesK and sourcesK[1] and ML.GetTransform(sourcesK[1])
	local maps = {
		{id = 0, tr = trEK},
		{id = 1, tr = trK},
	}
	local drawNear = (clip[3] - clip[1]) < 0.55
	local function DrawSet(partName, span, order)
		local grid = 64 / span
		for _, map in ipairs(maps) do
			local keys = catalog[partName] and catalog[partName][map.id]
			if keys ~= nil and map.tr ~= nil then
				for _, cellKey in ipairs(keys) do
					local cx = math.floor(cellKey / grid)
					local cy = cellKey % grid
					local wx1 = (32 - (cy + 1) * span) * TILE_YARDS
					local wx2 = (32 - cy * span) * TILE_YARDS
					local wy1 = (32 - (cx + 1) * span) * TILE_YARDS
					local wy2 = (32 - cx * span) * TILE_YARDS
					local u1, v1 = ML.ToWorld(map.tr, wx2, wy2)
					local u2, v2 = ML.ToWorld(map.tr, wx1, wy1)
					if u1 ~= nil and u2 ~= nil then
						if u2 < u1 then u1, u2 = u2, u1 end
						if v2 < v1 then v1, v2 = v2, v1 end
						if u2 >= clip[1] and u1 <= clip[3] and v2 >= clip[2] and v1 <= clip[4] then
							local texture = Acquire(order)
							local path = BASTIAN_PATH .. key .. "\\" .. partName .. "\\" .. map.id .. "_" .. cx .. "_" .. cy
							if texture._wsPath ~= path then
								texture:SetTexture(path, nil, nil, "TRILINEAR")
								texture._wsPath = path
							end

							texture:SetTexCoord(0, 1, 0, 1)
							texture:ClearAllPoints()
							texture:SetPoint("TOPLEFT", layer.frame, "TOPLEFT", u1 * layer.refW, -v1 * layer.refH)
							texture:SetSize((u2 - u1) * layer.refW + 0.5, (v2 - v1) * layer.refH + 0.5)
							ApplyLook(texture, style)
							texture:Show()
						end
					end
				end
			end
		end
	end
	DrawSet("far", 8, 0)
	if drawNear then DrawSet("near", 4, 1) end
end

local function GetClip(container, host)
	local ZD = WildMaps.ZoneDetail
	local scroll = WorldMapFrame and WorldMapFrame.ScrollContainer
	local child = scroll and scroll.Child
	if ZD == nil or ZD.RawSpaceRect == nil or child == nil then return {0, 0, 1, 1} end
	local scale = WildMaps:GetCanvasScale(scroll) or 0
	local cx, cy = WildMaps:GetCanvasScroll(scroll)
	local cw, ch = child:GetWidth(), child:GetHeight()
	local hl, hr, ht, hb = ZD.RawSpaceRect(host)
	if hl == nil or hr <= hl or hb <= ht or scale <= 0 or cx == nil or cy == nil or cw <= 0 or ch <= 0 then return {0, 0, 1, 1} end
	local sw, sh = hr - hl, hb - ht
	local centerU, centerV = (cx - hl) / sw, (cy - ht) / sh
	local halfU = (scroll:GetWidth() / (2 * scale * cw)) / sw
	local halfV = (scroll:GetHeight() / (2 * scale * ch)) / sh
	local marginU, marginV = 64 / container.refWidth, 64 / container.refHeight
	return {
		math.max(0, centerU - halfU - marginU),
		math.max(0, centerV - halfV - marginV),
		math.min(1, centerU + halfU + marginU),
		math.min(1, centerV + halfV + marginV),
	}
end

function WS.Update()
	if WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil then return end
	local ZD = WildMaps.ZoneDetail
	local container = ZD and ZD.GetContainer and ZD.GetContainer()
	local host = WorldMapFrame:GetMapID()
	local style = host and ZD and ZD.GetStyle and ZD.GetStyle(host)
	local active = WorldMapFrame:IsShown() and container ~= nil and container:IsShown() and container.refWidth ~= nil and container.refHeight ~= nil
		and style ~= nil and OVERLAY_STYLES[style] == true and WS.Supports(style, host)
	if not active then
		HideLayer()
		return
	end
	local frame = EnsureFrame(container)
	frame:SetAllPoints(container)
	frame:SetFrameLevel((container:GetFrameLevel() or 0) + 8)
	local clip = GetClip(container, host)
	if clip[3] <= clip[1] or clip[4] <= clip[2] then
		HideLayer()
		return
	end
	local scroll = WorldMapFrame.ScrollContainer
	local scale = WildMaps:GetCanvasScale(scroll) or 1
	local screenScale = (frame:GetEffectiveScale() or 1) * scale
	local sig = table.concat({
		tostring(style), tostring(host), tostring(container.refWidth), tostring(container.refHeight),
		string.format("%.5f:%.5f:%.5f:%.5f:%.4f", clip[1], clip[2], clip[3], clip[4], screenScale),
	}, ":")
	if layer.signature == sig and frame:IsShown() then return end
	layer.signature = sig
	layer.refW, layer.refH, layer.clip, layer.style = container.refWidth, container.refHeight, clip, style
	if style == "TERRACARTA" then
		layer.bg:SetColorTexture(PAPER_SEA[1], PAPER_SEA[2], PAPER_SEA[3], 1)
	else
		layer.bg:SetColorTexture(SEA[1], SEA[2], SEA[3], 1)
	end
	BeginPool()
	if BASTIAN_KEYS[style] ~= nil then
		DrawBastian(style, clip)
	else
		DrawTerrain(style, screenScale)
		DrawInteriors(host, style, screenScale)
	end
	EndPool()
	if style == "TERRACARTA" then
		layer.grain:SetTexCoord(0, layer.refW / 256, 0, layer.refH / 256)
		layer.grain:Show()
		layer.vig:Show()
	else
		layer.grain:Hide()
		layer.vig:Hide()
	end
	frame:Show()
end

function WildMaps:UpdateWorldStyles()
	WS.Update()
end
