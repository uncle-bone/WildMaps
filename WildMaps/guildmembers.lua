local _, WildMaps = ...
if WildMaps.CreateGuildMap == nil then return end

local SHARE_KEYS = {
	GUILD = {"GUILDMEMBERSHAREMODE", "GUILDMEMBERSHARE"},
	FRIEND = {"FRIENDMEMBERSHAREMODE", "FRIENDMEMBERSHARE"},
	COMMUNITY = {"COMMUNITYMEMBERSHAREMODE", "COMMUNITYMEMBERSHARE"},
}

function WildMaps:GetPositionShareMode(channel)
	local keys = SHARE_KEYS[channel]
	if keys == nil then return "OFF" end
	local db = type(MAUTTAB) == "table" and MAUTTAB or nil
	if db == nil then return "OFF" end
	local rawMode = db[keys[1]]
	if rawMode ~= nil then return WildMaps:NormalizePositionShareMode(rawMode) end

	return WildMaps:NormalizePositionShareMode(nil, db[keys[2]] == true)
end

function WildMaps:IsPositionShareEnabled(channel)
	return WildMaps:GetPositionShareMode(channel) ~= "OFF"
end

function WildMaps:CanSharePosition(channel)
	local mode = WildMaps:GetPositionShareMode(channel)
	if mode == "ALWAYS" then return true end
	if mode == "SAFE" then return WildMaps:IsSafePositionShareZone() end

	return false
end

function WildMaps:SetPositionShareMode(channel, mode, fromShared)
	local keys = SHARE_KEYS[channel]
	if keys == nil then return end
	local norm = WildMaps:NormalizePositionShareMode(mode)
	MAUTTAB = MAUTTAB or {}
	WildMaps:SV(MAUTTAB, keys[1], norm)
	WildMaps:SV(MAUTTAB, keys[2], norm ~= "OFF")
	if channel == "GUILD" and not fromShared and WildMaps.SetSharedSetting ~= nil then
		WildMaps:SetSharedSetting("GUILDMEMBERSHAREMODE", norm)
		WildMaps:SetSharedSetting("GUILDMEMBERSHARE", norm ~= "OFF")
	end

	if WildMaps.OnPositionShareChanged ~= nil then WildMaps:OnPositionShareChanged(channel, norm) end
	if channel == "GUILD" then
		if WildMaps.RefreshGuildMembers ~= nil then WildMaps:RefreshGuildMembers() end
	elseif channel == "FRIEND" then
		if WildMaps.RefreshFriendMembers ~= nil then WildMaps:RefreshFriendMembers() end
	elseif channel == "COMMUNITY" then
		if WildMaps.RefreshCommunityMembers ~= nil then WildMaps:RefreshCommunityMembers() end
	end
end

local function EnsureGuildPasswordTables()
	MAUTTAB = MAUTTAB or {}
	if type(MAUTTAB["GUILDPASSWORDS"]) ~= "table" then MAUTTAB["GUILDPASSWORDS"] = {} end
	if type(MAUTTAB["GUILDPASSWORDUSE"]) ~= "table" then MAUTTAB["GUILDPASSWORDUSE"] = {} end
	if type(MAUTTAB["GUILDPASSWORDACTIVE"]) ~= "table" then MAUTTAB["GUILDPASSWORDACTIVE"] = {} end

	return MAUTTAB["GUILDPASSWORDS"], MAUTTAB["GUILDPASSWORDUSE"], MAUTTAB["GUILDPASSWORDACTIVE"]
end

function WildMaps:GetGuildPasswordState(guildKey)
	guildKey = guildKey or WildMaps:GetGuildPasswordKey()
	local isGM = WildMaps:IsPlayerGuildMaster()
	if guildKey == nil then return "", false, nil, isGM, nil end
	local db = type(MAUTTAB) == "table" and MAUTTAB or nil
	local pwds = db ~= nil and type(db["GUILDPASSWORDS"]) == "table" and db["GUILDPASSWORDS"] or nil
	local uses = db ~= nil and type(db["GUILDPASSWORDUSE"]) == "table" and db["GUILDPASSWORDUSE"] or nil
	local actives = db ~= nil and type(db["GUILDPASSWORDACTIVE"]) == "table" and db["GUILDPASSWORDACTIVE"] or nil
	local pwd = pwds ~= nil and type(pwds[guildKey]) == "string" and pwds[guildKey] or ""
	local usePwd = uses ~= nil and uses[guildKey] == true or false
	local activeTag = nil
	if actives ~= nil then activeTag = actives[guildKey] end
	if isGM and pwd ~= "" then
		local gmTag = WildMaps:ComputeGuildPasswordTag(guildKey, pwd)
		if gmTag ~= nil then activeTag = gmTag end
	end

	return pwd, usePwd, activeTag, isGM, guildKey
end

function WildMaps:IsGuildPasswordActive(guildKey)
	local _, _, activeTag = WildMaps:GetGuildPasswordState(guildKey)

	return type(activeTag) == "string" and activeTag ~= ""
end

function WildMaps:IsGuildPasswordOptionVisible(guildKey)
	local _, _, activeTag, isGM, key = WildMaps:GetGuildPasswordState(guildKey)
	if key == nil then return false end
	if isGM then return true end

	return type(activeTag) == "string" and activeTag ~= ""
end

function WildMaps:SaveGuildPassword(password, asGM, fromSync)
	local guildKey = WildMaps:GetGuildPasswordKey()
	if guildKey == nil then return false end
	local clean = strtrim(tostring(password or ""))
	if #clean > 32 then clean = clean:sub(1, 32) end
	local pwds, uses, actives = EnsureGuildPasswordTables()
	if clean ~= "" then
		pwds[guildKey] = clean
	else
		pwds[guildKey] = nil
	end

	local gmMode = asGM == true and WildMaps:IsPlayerGuildMaster()
	if gmMode then
		if clean ~= "" then
			actives[guildKey] = WildMaps:ComputeGuildPasswordTag(guildKey, clean)
			if uses[guildKey] == nil then uses[guildKey] = true end
		else
			actives[guildKey] = false
			uses[guildKey] = false
		end
	else
		if clean ~= "" then
			if uses[guildKey] == nil then uses[guildKey] = true end
		else
			uses[guildKey] = false
		end
	end

	if not fromSync and WildMaps.SyncGuildPassword ~= nil then
		WildMaps:SyncGuildPassword("WildMaps", guildKey, clean, uses[guildKey] == true, actives[guildKey], gmMode)
	end

	if WildMaps.RefreshGuildMembers ~= nil then WildMaps:RefreshGuildMembers() end
	if WildMaps.RefreshGuildPasswordUI ~= nil then WildMaps:RefreshGuildPasswordUI() end

	return true
end

function WildMaps:SetUseGuildPassword(enabled, fromSync)
	local guildKey = WildMaps:GetGuildPasswordKey()
	if guildKey == nil then return false end
	local pwds, uses, actives = EnsureGuildPasswordTables()
	local val = enabled == true
	uses[guildKey] = val
	if not fromSync and WildMaps.SyncGuildPassword ~= nil then
		WildMaps:SyncGuildPassword("WildMaps", guildKey, pwds[guildKey] or "", val, actives[guildKey], false)
	end

	if WildMaps.RefreshGuildMembers ~= nil then WildMaps:RefreshGuildMembers() end
	if WildMaps.RefreshGuildPasswordUI ~= nil then WildMaps:RefreshGuildPasswordUI() end

	return true
end

local Guild = WildMaps:CreateGuildMap({
	owner = "WildMaps",
	priority = 10,
	isHidden = function(mapID, kind)
		if WildMaps.IsInstanceMapShown ~= nil and WildMaps:IsInstanceMapShown() then return true end
		if kind == "friend" then return not WildMaps:IsPinCategoryEnabled("FRIENDMEMBERPINS") or not WildMaps:GetPinScopeShown("FRIENDMEMBERPINS", true, WildMaps:IsPinScopeAzeroth(mapID)) end
		if kind == "community" then return not WildMaps:IsPinCategoryEnabled("COMMUNITYMEMBERPINS") or not WildMaps:GetPinScopeShown("COMMUNITYMEMBERPINS", true, WildMaps:IsPinScopeAzeroth(mapID)) end
		if not WildMaps:IsPinCategoryEnabled("GUILDMEMBERPINS") then return true end

		return not WildMaps:GetGuildPinScopeShown(WildMaps:IsPinScopeAzeroth(mapID))
	end,
	getShareMode = function() return WildMaps:GetPositionShareMode("GUILD") end,
	getGuildPasswordConfig = function(guildKey)
		local pwd, usePwd, activeTag = WildMaps:GetGuildPasswordState(guildKey)

		return pwd, usePwd, activeTag
	end,
	onGuildPasswordState = function(guildKey, activeTag)
		local _, uses, actives = EnsureGuildPasswordTables()
		local prev = actives[guildKey]
		actives[guildKey] = activeTag
		if activeTag == false and not WildMaps:IsPlayerGuildMaster() then uses[guildKey] = false end
		if prev ~= activeTag and WildMaps.RefreshGuildPasswordUI ~= nil then WildMaps:RefreshGuildPasswordUI() end
	end,
	onGuildPasswordSync = function(guildKey, password, usePassword, activeTag)
		local pwds, uses, actives = EnsureGuildPasswordTables()
		pwds[guildKey] = (type(password) == "string" and password ~= "") and password or nil
		uses[guildKey] = usePassword == true
		if activeTag ~= nil then actives[guildKey] = activeTag end
		if WildMaps.RefreshGuildMembers ~= nil then WildMaps:RefreshGuildMembers() end
		if WildMaps.RefreshGuildPasswordUI ~= nil then WildMaps:RefreshGuildPasswordUI() end
	end,
	getClip = function(mapID)
		if WildMaps.IsOneMap ~= nil and WildMaps.IsZoneDetailMap ~= nil and WildMaps:IsOneMap() and WildMaps:IsZoneDetailMap(mapID) then return -50, 51 end

		return 0, 1
	end,
	getZoneSpace = function(mapID)
		if WildMaps.IsZoneDetailMap ~= nil and WildMaps.GetZoneDetailSpace ~= nil and WildMaps:IsZoneDetailMap(mapID) then return WildMaps:GetZoneDetailSpace(mapID) end
	end,
	setPinScale = function(pin, scale) if WildMaps.SetCanvasPinScale ~= nil then WildMaps:SetCanvasPinScale(pin, scale) end end,
	getPinSizeFactor = function(kind) return WildMaps:GetPinSizeFactor(kind == "friend" and "FRIENDMEMBERPINS" or (kind == "community" and "COMMUNITYMEMBERPINS" or "GUILDMEMBERPINS")) end,
	getFriends = function() return WildMaps.FriendMembers ~= nil and WildMaps.FriendMembers.members or nil end,
	isFriend = function(name) return WildMaps.FriendMembers ~= nil and WildMaps.FriendMembers.online[name] ~= nil end,
	friendLabel = function() return WildMaps:Trans("LID_FRIEND") end,
	getCommunities = function() return WildMaps.CommunityMembers ~= nil and WildMaps.CommunityMembers.members or nil end,
	getCommunityZones = function() return WildMaps.CommunityMembers ~= nil and WildMaps.CommunityMembers.IsZoneShown() and WildMaps.CommunityMembers.rosterZones or nil end,
	isCommunity = function(name) return WildMaps.CommunityMembers ~= nil and WildMaps.CommunityMembers.clubNames[name] or false end,
	communityLabel = function() return WildMaps:Trans("LID_COMMUNITY") end,
	attach = function(guild)
		if WildMaps.CanvasPinLists ~= nil then tinsert(WildMaps.CanvasPinLists, guild.pins) end
		if WildMaps.RegisterRenderLayer ~= nil then WildMaps:RegisterRenderLayer("Guild pins", function() return guild.pins end) end
		if WildMaps.CanvasPinUpdaters ~= nil then
			tinsert(WildMaps.CanvasPinUpdaters, function()
				if guild.IsActive == nil or guild.IsActive() then
					guild.UpdatePins()
				else
					guild.HidePins()
				end
			end)
		end
	end
})

if Guild == nil then return end
local baseSend = Guild.Send
Guild.Send = function(message)
	if WildMaps.Comm ~= nil and WildMaps.Comm.IsMuted ~= nil and WildMaps.Comm.IsMuted("mapmu") then return false end

	return baseSend(message)
end
WildMaps.GuildMembers = Guild
function WildMaps:RefreshGuildMembers()
	Guild.Refresh()
end

function WildMaps:GetGuildPinScopeShown(azeroth)
	if WildMaps:ArePinsHidden() then return false end

	return WildMaps:GetGuildPinScopeSetting(azeroth)
end

function WildMaps:GetGuildPinScopeSetting(azeroth)
	if WildMaps:GetConfig("GUILDMEMBERPINS", true) ~= true then return false end
	local db = type(MAUTTAB) == "table" and MAUTTAB or nil
	local zone = db == nil or db["GUILDMEMBERPINS_ZONE"] ~= false
	if not azeroth then return zone end
	if db == nil or db["GUILDMEMBERPINS_AZEROTH"] == nil then return WildMaps:GetPinAzerothDefault("GUILDMEMBERPINS", zone) end

	return db["GUILDMEMBERPINS_AZEROTH"] == true
end

function WildMaps:SetGuildPinScopeShown(azeroth, value)
	if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
	local zone, az = WildMaps:GetGuildPinScopeSetting(false), WildMaps:GetGuildPinScopeSetting(true)
	if azeroth then
		az = value == true
	else
		zone = value == true
	end

	WildMaps:SV(MAUTTAB, "GUILDMEMBERPINS_ZONE", zone)
	WildMaps:SV(MAUTTAB, "GUILDMEMBERPINS_AZEROTH", az)
	WildMaps:SetGuildOption("GUILDMEMBERPINS", zone or az)
end
