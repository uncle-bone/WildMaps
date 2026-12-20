local _, WildMaps = ...

local EMBEDDED = WildMaps.Waybound
if EMBEDDED == nil then return end

local function GetDataset()
	local D = rawget(_G, "WBMT_DATA")
	if type(D) == "table" and type(D.rows) == "table" then
		local base = rawget(_G, "WBMT_IMG") or "Interface\\AddOns\\Waybound_Map\\"
		local ins = rawget(_G, "WBMT_INSEL")
		local offsets = {}
		for k, v in pairs(D.offsets or {}) do offsets[k] = v end
		local island = nil
		if type(ins) == "table" and type(ins.levels) == "table" then
			local tile = D.tile or 512
			local box = {146432, 2048, 173568, 31744}
			if type(ins.rect) == "table" then
				box = {ins.rect[1] * tile, ins.rect[2] * tile, ins.rect[3] * tile, ins.rect[4] * tile}
			end
			if ins.inst and type(ins.off) == "table" and offsets[ins.inst] == nil then offsets[ins.inst] = ins.off end
			island = {base = base .. "tiles_insel\\", box = box, levels = ins.levels}
		end
		return {
			TILE = D.tile or 512, TOP = D.top or 13, MINL = D.minL or 3, MAXL = D.maxL or 11,
			NX = D.nx, NY = D.ny, SIN55 = EMBEDDED.SIN55, COS55 = EMBEDDED.COS55, U0 = D.U0, V0 = D.V0,
			offsets = offsets, rows = D.rows, base = base .. "tiles\\", island = island,
		}
	end

	return EMBEDDED
end

local WB = EMBEDDED
local HALF = 32 * (1600 / 3)
local SEA = {33 / 255, 64 / 255, 101 / 255}
local MAX_TILES = 1024
local MINL = EMBEDDED.MINL or 4
local MAXL = EMBEDDED.MAXL or 11
local levelState = {}

local main = {frame = nil, pool = {}, used = 0, prev = 0, signature = nil}
local fallback = {frame = nil, pool = {}, used = 0, prev = 0, signature = nil}

local UI_2521 = {
	minX = 1247.9,
	minY = -1331.2,
	maxX = 4956.2,
	maxY = 4231.2,
}

local function WayboundLevel(scope, localK)
	local minL, maxL = WB.MINL or MINL, WB.MAXL or MAXL
	if type(localK) ~= "number" or localK <= 0 then return math.min(maxL, 8) end
	local raw = 10 + math.log(localK) / math.log(2)
	local level = math.floor(raw + 0.5)
	if level < minL then level = minL end
	if level > maxL then level = maxL end
	local prev = levelState[scope]
	if prev and prev >= minL and prev <= maxL and math.abs(raw - prev) < 0.62 then level = prev end
	levelState[scope] = level
	return level
end

local function WBResolve(level, i, j)
	local minL = WB.MINL or MINL
	local l, ii, jj = level, i, j
	while l >= minL do
		local rows = WB.rows[l]
		local row = rows and rows[jj + 1]
		if row ~= nil and row:sub(ii + 1, ii + 1) == "X" then
			return l, ii, jj, 2 ^ (level - l)
		end
		if l == minL then break end
		ii = math.floor(ii / 2)
		jj = math.floor(jj / 2)
		l = l - 1
	end
	return nil
end

local function WBIResolve(level, i, j)
	local isl = WB.island
	if not isl then return nil end
	local l, ii, jj = level, i, j
	while l >= 3 do
		local def = isl.levels[l]
		if def then
			local row = def.rows[jj - def.j0 + 1]
			local ci = ii - def.i0
			if row ~= nil and ci >= 0 and row:sub(ci + 1, ci + 1) == "X" then
				return l, ii, jj, 2 ^ (level - l)
			end
		end
		if l == 3 then break end
		ii = math.floor(ii / 2)
		jj = math.floor(jj / 2)
		l = l - 1
	end
	return nil
end

local function NewProject(p0, p1, p2, q0, q1, q2)
	local proj = {p0 = p0, p1 = p1, p2 = p2, q0 = q0, q1 = q1, q2 = q2}
	proj.project = function(cu, cv)
		return p0 + p1 * cu + p2 * cv, q0 + q1 * cu + q2 * cv
	end
	return proj
end

local function TransformProject(transform)
	local ox, oy = transform[1], transform[2]
	local ta, tb, tc, td = transform[3], transform[4], transform[5], transform[6]
	-- Old canvas: cu = HALF - worldY, cv = HALF - worldX.
	return NewProject(
		ox + (ta + tb) * HALF, -tb, -ta,
		oy + (tc + td) * HALF, -td, -tc
	)
end

local function InvertView(proj, u1, v1, u2, v2)
	local det = proj.p1 * proj.q2 - proj.p2 * proj.q1
	if math.abs(det) < 1e-12 then return nil end
	local minCU, maxCU, minCV, maxCV
	for _, point in ipairs({{u1, v1}, {u2, v1}, {u1, v2}, {u2, v2}}) do
		local du, dv = point[1] - proj.p0, point[2] - proj.q0
		local cu = (proj.q2 * du - proj.p2 * dv) / det
		local cv = (-proj.q1 * du + proj.p1 * dv) / det
		minCU, maxCU = math.min(minCU or cu, cu), math.max(maxCU or cu, cu)
		minCV, maxCV = math.min(minCV or cv, cv), math.max(maxCV or cv, cv)
	end
	return minCU, minCV, maxCU, maxCV
end

local function CreateLayerFrame(parent)
	local frame = CreateFrame("FRAME", nil, parent)
	frame:EnableMouse(false)
	frame:Hide()
	frame.bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.bg:SetAllPoints(frame)
	frame.bg:SetColorTexture(SEA[1], SEA[2], SEA[3], 1)
	return frame
end

local function BeginFrame(ctx, frame, width, height)
	ctx.used = 0
	ctx.frame = frame
	ctx.w = width
	ctx.h = height
end

local function EndFrame(ctx)
	for i = ctx.used + 1, ctx.prev or 0 do
		local texture = ctx.pool[i]
		if texture ~= nil then texture:Hide() end
	end
	ctx.prev = ctx.used
end

local function AcquireTexture(ctx)
	ctx.used = ctx.used + 1
	local texture = ctx.pool[ctx.used]
	if texture == nil then
		texture = ctx.frame:CreateTexture(nil, "ARTWORK")
		texture:SetDrawLayer("ARTWORK", 1)
		ctx.pool[ctx.used] = texture
	end
	return texture
end

local function DrawTile(ctx, texture, path, a1, b1, a2, b2, s1, s2, t1, t2, clip)
	local c1 = math.max(a1, clip[1])
	local d1 = math.max(b1, clip[2])
	local c2 = math.min(a2, clip[3])
	local d2 = math.min(b2, clip[4])
	if c2 <= c1 or d2 <= d1 then return false end
	local dx, dy = a2 - a1, b2 - b1
	if dx == 0 or dy == 0 then return false end
	local fx1 = (c1 - a1) / dx
	local fx2 = (c2 - a1) / dx
	local fy1 = (d1 - b1) / dy
	local fy2 = (d2 - b1) / dy
	if texture._wbPath ~= path then
		texture:SetTexture(path)
		texture._wbPath = path
	end
	texture:SetTexCoord(s1 + (s2 - s1) * fx1, s1 + (s2 - s1) * fx2, t1 + (t2 - t1) * fy1, t1 + (t2 - t1) * fy2)
	texture:SetSize((c2 - c1) * ctx.w + 0.5, (d2 - d1) * ctx.h + 0.5)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", ctx.frame, "TOPLEFT", c1 * ctx.w, -d1 * ctx.h)
	texture:Show()
	return true
end

local function WBDrawLayer(ctx, worldID, level, lu1, lv1, lu2, lv2, proj, clip, island, vShift)
	local off = WB.offsets[worldID]
	if off == nil then return end
	local o1, o2 = off[1] or 0, off[2] or 0
	local tw = WB.TILE * (2 ^ (WB.TOP - level))
	local uw = tw / 8
	local vh = tw / (8 * WB.SIN55)
	local uStart = WB.U0 / 8 + HALF + o2
	local vStart = WB.V0 / (8 * WB.SIN55) + HALF + o1
	local step = 2 ^ (WB.TOP - level)
	local shift = vShift or 0
	local i1, i2, j1, j2
	if island then
		local box = WB.island.box
		local gx1 = math.max(box[1], (lu1 - uStart) * 8)
		local gx2 = math.min(box[3], (lu2 - uStart) * 8)
		local gy1 = math.max(box[2], (lv1 - shift - vStart) * 8 * WB.SIN55)
		local gy2 = math.min(box[4], (lv2 - shift - vStart) * 8 * WB.SIN55)
		if gx2 <= gx1 or gy2 <= gy1 then return end
		i1 = math.floor(gx1 / tw)
		i2 = math.floor(gx2 / tw)
		j1 = math.floor(gy1 / tw)
		j2 = math.floor(gy2 / tw)
	else
		local cols = math.ceil(WB.NX / step)
		local rowsN = math.ceil(WB.NY / step)
		i1 = math.max(0, math.floor((lu1 - uStart) / uw))
		i2 = math.min(cols - 1, math.floor((lu2 - uStart) / uw))
		j1 = math.max(0, math.floor((lv1 - vStart) / vh))
		j2 = math.min(rowsN - 1, math.floor((lv2 - vStart) / vh))
	end
	if i2 < i1 or j2 < j1 then return end
	local base = island and WB.island.base or WB.base
	local project = proj.project
	for j = j1, j2 do
		for i = i1, i2 do
			local pl, pi, pj, scale
			if island then
				pl, pi, pj, scale = WBIResolve(level, i, j)
			else
				local skip = false
				if level >= 7 and WB.island then
					local box = WB.island.box
					if i * tw < box[3] and (i + 1) * tw > box[1] and j * tw < box[4] and (j + 1) * tw > box[2] and WBIResolve(level, i, j) ~= nil then
						skip = true
					end
				end
				if not skip then pl, pi, pj, scale = WBResolve(level, i, j) end
			end
			if pl ~= nil then
				if ctx.used >= MAX_TILES then return end
				local a1 = uStart + i * uw
				local b1 = vStart + j * vh + shift
				local a2, b2 = a1 + uw, b1 + vh
				local pA1, pB1 = project(a1, b1)
				local pA2, pB2 = project(a2, b2)
				if pA2 > clip[1] and pA1 < clip[3] and pB2 > clip[2] and pB1 < clip[4] then
					local fx = (i - pi * scale) / scale
					local fy = (j - pj * scale) / scale
					local path = base .. pl .. "\\" .. pi .. "_" .. pj
					local texture = AcquireTexture(ctx)
					if not DrawTile(ctx, texture, path, pA1, pB1, pA2, pB2, fx, fx + 1 / scale, fy, fy + 1 / scale, clip) then
						texture:Hide()
					end
				end
			end
		end
	end
end

local function Hide(ctx)
	if ctx.frame ~= nil and ctx.frame:IsShown() then ctx.frame:Hide() end
	ctx.signature = nil
end

local function ProjectScale(proj, refWidth, refHeight, scale)
	local horizontal = math.abs(proj.p1) + math.abs(proj.p2)
	local vertical = math.abs(proj.q1) + math.abs(proj.q2)
	return 0.5 * (refWidth * horizontal + refHeight * vertical) * (scale or 1)
end

local function IntersectClip(clip, mapID)
	if C_Map == nil or C_Map.GetMapRectOnMap == nil then return nil end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, 947)
	if left == nil or right == nil or top == nil or bottom == nil then return nil end
	local c1, c2 = math.max(clip[1], left), math.max(clip[2], top)
	local c3, c4 = math.min(clip[3], right), math.min(clip[4], bottom)
	if c3 <= c1 or c4 <= c2 then return nil end

	return {c1, c2, c3, c4}
end

local function UpdateMain(host, style)
	local ZD = WildMaps.ZoneDetail
	local container = ZD and ZD.GetContainer and ZD.GetContainer()
	if style ~= "WAYBOUND" or container == nil or not container:IsShown() or container.built == nil or container.space ~= 947 or ZD.GetSpace(host) ~= 947 then
		Hide(main)
		return false
	end
	if not WorldMapFrame:IsShown() then
		Hide(main)
		return false
	end
	local scroll = WorldMapFrame.ScrollContainer
	local child = scroll and scroll.Child
	if child == nil then
		Hide(main)
		return false
	end
	local scale = WildMaps:GetCanvasScale(scroll)
	local cx, cy = WildMaps:GetCanvasScroll(scroll)
	local cw, ch = child:GetWidth(), child:GetHeight()
	local refW, refH = container.refWidth, container.refHeight
	if not (scale and scale > 0 and cx ~= nil and cy ~= nil and cw and cw > 0 and ch and ch > 0 and refW and refW > 0 and refH and refH > 0) then
		Hide(main)
		return true
	end
	local hostLeft, hostRight, hostTop, hostBottom = ZD.RawSpaceRect(host)
	if hostLeft == nil then
		Hide(main)
		return false
	end
	local spaceWidth, spaceHeight = hostRight - hostLeft, hostBottom - hostTop
	if spaceWidth <= 0 or spaceHeight <= 0 then
		Hide(main)
		return false
	end
	local centerU = (cx - hostLeft) / spaceWidth
	local centerV = (cy - hostTop) / spaceHeight
	local halfU = (scroll:GetWidth() / (2 * scale * cw)) / spaceWidth
	local halfV = (scroll:GetHeight() / (2 * scale * ch)) / spaceHeight
	local marginU, marginV = 64 / refW, 64 / refH
	local clip = {
		math.max(0, centerU - halfU - marginU),
		math.max(0, centerV - halfV - marginV),
		math.min(1, centerU + halfU + marginU),
		math.min(1, centerV + halfV + marginV),
	}
	if clip[3] <= clip[1] or clip[4] <= clip[2] then
		Hide(main)
		return true
	end
	local ML = ZD.MinimapLayer
	local sourcesEK, sourcesK = ML.GetSources(1415), ML.GetSources(1414)
	local transformEK = sourcesEK and sourcesEK[1] and ML.GetTransform(sourcesEK[1])
	local transformK = sourcesK and sourcesK[1] and ML.GetTransform(sourcesK[1])
	if transformEK == nil and transformK == nil then
		Hide(main)
		return true
	end
	if main.frame == nil then
		main.frame = CreateLayerFrame(container)
		main.frame:SetAllPoints(container)
	end
	local level = math.floor(container:GetFrameLevel() or 0)
	local signature = table.concat({host, tostring(container.built), tostring(level), string.format("%.5f:%.5f:%.5f:%.2f:%.2f:%d:%d", cx, cy, scale, cw, ch, refW, refH)}, ":")
	if main.signature == signature and main.frame:IsShown() then return true end
	main.signature = signature
	main.frame:SetAllPoints(container)
	main.frame:SetFrameLevel(level + 8)
	BeginFrame(main, main.frame, refW, refH)
	local effective = container:GetEffectiveScale() or 1
	local screenScale = effective * (scale or 1)
	local projEK = transformEK and TransformProject(transformEK) or nil
	local projK = transformK and TransformProject(transformK) or nil
	local clipEK = IntersectClip(clip, 1415)
	local clipK = IntersectClip(clip, 1414)
	if projEK ~= nil then
		local levelEK = WayboundLevel("wb:0:947", ProjectScale(projEK, refW, refH, screenScale))
		if WB.island ~= nil then
			local viewAll = {InvertView(projEK, clip[1], clip[2], clip[3], clip[4])}
			if viewAll[1] ~= nil then
				local levelIsland = WayboundLevel("wb:2991:947", ProjectScale(projEK, refW, refH, screenScale))
				WBDrawLayer(main, 0, levelIsland, viewAll[1], viewAll[2], viewAll[3], viewAll[4], projEK, clip, true, 0)
			end
		end
		if clipEK ~= nil then
			local viewEK = {InvertView(projEK, clipEK[1], clipEK[2], clipEK[3], clipEK[4])}
			if viewEK[1] ~= nil then
				WBDrawLayer(main, 0, levelEK, viewEK[1], viewEK[2], viewEK[3], viewEK[4], projEK, clipEK, false, 0)
			end
		end
	end
	if projK ~= nil and clipK ~= nil then
		local viewK = {InvertView(projK, clipK[1], clipK[2], clipK[3], clipK[4])}
		if viewK[1] ~= nil then
			local levelK = WayboundLevel("wb:1:947", ProjectScale(projK, refW, refH, screenScale))
			WBDrawLayer(main, 1, levelK, viewK[1], viewK[2], viewK[3], viewK[4], projK, clipK, false, 0)
		end
	end
	EndFrame(main)
	main.frame:Show()
	return true
end

local function UpdateFallback(host, style)
	if WB.island == nil or style ~= "WAYBOUND" or (host ~= 2521 and host ~= 2991) or not WorldMapFrame:IsShown() then
		Hide(fallback)
		return false
	end
	local scroll = WorldMapFrame.ScrollContainer
	local child = scroll and scroll.Child
	if child == nil then
		Hide(fallback)
		return false
	end
	local scale = WildMaps:GetCanvasScale(scroll) or child:GetScale() or 1
	local cx, cy = WildMaps:GetCanvasScroll(scroll)
	local cw, ch = child:GetWidth(), child:GetHeight()
	if cx == nil or cy == nil or scale <= 0 or cw <= 0 or ch <= 0 then
		Hide(fallback)
		return false
	end
	local halfX = scroll:GetWidth() / (2 * scale * cw)
	local halfY = scroll:GetHeight() / (2 * scale * ch)
	local margin = 0.03
	local clip = {
		math.max(0, cx - halfX - margin),
		math.max(0, cy - halfY - margin),
		math.min(1, cx + halfX + margin),
		math.min(1, cy + halfY + margin),
	}
	if clip[3] <= clip[1] or clip[4] <= clip[2] then
		Hide(fallback)
		return false
	end
	if fallback.frame == nil then
		fallback.frame = CreateLayerFrame(child)
		fallback.frame:SetAllPoints(child)
	end
	local level = math.floor(child:GetFrameLevel() or 0)
	local signature = table.concat({host, tostring(level), string.format("%.5f:%.5f:%.5f:%.2f:%.2f", cx, cy, scale, cw, ch)}, ":")
	if fallback.signature == signature and fallback.frame:IsShown() then return true end
	fallback.signature = signature
	fallback.frame:SetAllPoints(child)
	fallback.frame:SetFrameLevel(level + 6)
	local minX, minY, maxX, maxY = UI_2521.minX, UI_2521.minY, UI_2521.maxX, UI_2521.maxY
	local proj = NewProject(
		-(HALF - maxY) / (maxY - minY), 1 / (maxY - minY), 0,
		-(HALF - maxX) / (maxX - minX), 0, 1 / (maxX - minX)
	)
	BeginFrame(fallback, fallback.frame, cw, ch)
	local effective = fallback.frame:GetEffectiveScale() or 1
	local localK = ProjectScale(proj, cw, ch, effective * (scale or 1))
	local levelIndex = WayboundLevel("wb:2991:ui", localK)
	local view = {InvertView(proj, clip[1], clip[2], clip[3], clip[4])}
	if view[1] ~= nil then
		WBDrawLayer(fallback, 2991, levelIndex, view[1], view[2], view[3], view[4], proj, clip, true, -930)
	end
	EndFrame(fallback)
	fallback.frame:Show()
	return true
end

function WildMaps:UpdateWaybound()
	if WildMaps.UpdateWorldStyles ~= nil then WildMaps:UpdateWorldStyles() end
	if WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil then return end
	local ZD = WildMaps.ZoneDetail
	local host = WorldMapFrame:GetMapID()
	if ZD == nil or host == nil or not WorldMapFrame:IsShown() then
		Hide(main)
		Hide(fallback)
		return
	end
	WB = GetDataset()
	MINL, MAXL = WB.MINL or 3, WB.MAXL or 11
	local style = ZD.GetStyle(host)
	if UpdateMain(host, style) then
		Hide(fallback)
	else
		UpdateFallback(host, style)
	end
end
