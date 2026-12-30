local _, WildMaps = ...
if WildMaps.CreateGuildMap == nil then return end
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
