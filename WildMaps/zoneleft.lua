local _, WildMaps = ...
if WorldMapFrame == nil or C_Map == nil then return end

local PANEL_KEY = "ZONELEFTPANEL"
local WIDTH = 252
local PAD = 8
local ROW_HEIGHT = 18
local RIGHT_INSET = 14
local BOTTOM_INSET = 14
local MAX_TOOLTIP_NAMES = 24
local DONE_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local LEFT_ICON = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local EXPLORE_CATEGORIES = {14777, 14778}

-- Discovery areas per zone map from data/forever/discoveryareas.lua: "cellKey=areaID;..."
-- An area is explored when its cellKey is one of the explored map textures of the zone.
local DISCOVERY_KEYS = {
	[1411] = "244:0=1637;464:33=817;427:78=370;327:60=369;301:189=816;432:170=362;462:286=372;355:320=363;413:476=366;474:384=367;549:427=368",
	[1412] = "218:0=17045;339:71=398;416:50=819;496:119=225;250:131=1638;419:170=820;270:265=404;369:266=397;451:289=224;509:279=360;262:349=818;357:328=222;458:389=396;494:381=821;277:448=220",
	[1413] = "412:0=1703;456:0=382;555:0=381;317:29=383;384:115=386;419:63=384;492:63=1704;564:52=379;306:130=1702;431:118=380;498:119=1699;365:177=387;556:189=392;340:234=1700;481:211=388;581:247=391;442:298=1698;507:294=1697;527:307=385;365:350=378;355:402=390;335:462=1701;341:537=1717;431:479=359;407:553=1316",
	[1416] = "276:0=1682;462:77=284;196:131=1681;270:197=281;334:162=282;549:105=280;406:279=1357;626:253=1684;462:307=1678;0:207=279;317:372=1683;225:478=1677;399:380=1679;0:447=278;314:471=1680",
	[1417] = "87:138=1857;138:54=334;192:90=313;558:112=333;472:165=315;656:119=321;232:145=1858;370:186=320;419:293=336;531:276=314;108:287=324;286:310=335;559:333=317;171:424=327;432:362=316;355:412=880",
	[1418] = "389:7=1897;551:48=341;445:121=346;325:148=338;498:209=1898;0:148=340;159:199=1878;349:256=1877;611:110=339;17:310=337;148:384=1879;345:389=345;501:341=342;12:428=344",
	[1419] = "361:15=1437;472:9=1457;559:30=1438;310:133=1441;405:123=2517;501:140=1440;361:195=1439;453:259=72;212:178=73",
	[1420] = "689:104=459;746:125=161;335:139=157;497:145=164;584:139=162;757:205=812;4:198=16616;239:250=156;395:277=810;474:327=166;537:299=159;694:289=167;227:328=154;363:349=811;630:326=165;463:361=153;698:362=152",
	[1421] = "286:37=226;465:0=238;459:13=927;402:65=240;323:128=928;593:74=172;352:168=228;457:144=237;470:261=213;382:252=229;494:262=233;364:359=236;391:446=204;491:417=231;379:446=230",
	[1422] = "307:16=190;382:164=192;590:86=2620;566:198=198;300:311=199;381:265=200;520:250=201;137:293=813;451:323=202;504:343=2297;260:355=193;600:412=2298;355:462=197",
	[1423] = "18:0=2279;341:0=2276;485:0=2273;386:34=2275;544:62=2272;11:19=2627;125:28=2277;352:136=2624;508:160=2271;609:0=2270;0:112=2619;203:186=2258;534:247=2623;417:259=2264;331:299=2622;644:256=2268;86:221=2260;218:313=2263;678:202=16335;409:353=2621;542:366=2266;111:399=2261;213:405=2262",
	[1424] = "509:0=272;414:154=1056;198:155=286;605:75=275;2:192=285;398:196=271;175:275=288;541:236=289;208:368=295;108:482=896;637:294=290;524:339=294",
	[1425] = "509:19=356;158:149=1882;374:164=1884;13:245=348;237:185=350;512:232=351;408:260=1886;571:239=1917;171:306=1885;319:302=1883;693:303=307;240:387=353;373:365=355;505:333=354",
	[1426] = "166:184=133;281:167=211;347:163=802;397:163=1537;759:173=808;252:249=137;502:221=138;573:280=803;792:279=806;217:287=135;274:296=801;314:311=136;386:294=131;608:291=134;694:273=212;522:322=804;155:403=132;295:385=800",
	[1427] = "422:8=1959;85:30=1442;250:170=246;494:300=247;247:388=1444;77:366=1957;545:407=1958",
	[1428] = "36:109=255;334:114=252;173:101=254;513:99=250;707:168=249;377:285=253;722:46=2420;56:258=2421;589:279=2417;708:311=2418",
	[1429] = "0:0=1519;381:147=9;587:190=86;250:270=87;422:332=18;704:330=88;551:292=91;124:327=60;577:419=62;696:435=798;238:428=57;425:431=797",
	[1430] = "249:76=2697;426:299=2561;269:337=2562",
	[1431] = "89:31=799;19:132=1097;85:149=492;298:79=856;504:117=242;653:120=1098;102:302=94;631:162=42;55:342=536;243:348=93;539:369=241;690:353=121;390:382=245",
	[1432] = "339:11=146;125:12=838;229:11=149;542:48=143;217:203=144;352:87=556;309:310=936;482:321=142;546:199=147;109:370=924;215:348=923",
	[1433] = "202:0=996;50:0=95;548:0=1000;0:187=69;334:92=97;436:88=70;0:223=68;538:266=71;0:260=1002;118:324=1001;410:347=997",
	[1434] = "284:0=99;156:42=122;196:3=102;269:26=100;388:0=101;241:92=123;299:88=125;331:59=37;387:64=1740;152:90=104;260:132=117;311:131=129;371:129=127;432:94=105;364:231=128;235:189=1741;394:212=103;194:284=1739;306:301=477;345:276=310;211:359=1738;280:368=1737;350:335=311;203:433=35;314:493=297;229:422=43",
	[1435] = "492:0=76;0:140=116;171:145=657;286:110=1798;129:236=1780;279:237=75;565:218=74;724:120=1778;0:262=1777;746:0=300;552:378=1797",
	[1436] = "488:0=916;307:29=111;387:11=109;328:148=918;459:105=107;220:102=113;204:260=219;442:241=108;524:252=917;208:375=921;317:331=20;523:377=922;339:418=920;205:467=115",
	[1437] = "237:41=1023;349:115=309;401:21=205;92:82=1024;507:115=1016;89:142=1022;456:125=1025;628:176=1017;247:205=118;347:218=1036;13:314=150;77:245=1018;527:264=1020;470:371=1021;611:230=1037",
	[1438] = "272:127=264;491:153=188;377:93=266;101:247=1657;382:281=736;335:313=478;462:323=186;561:292=260;436:380=259;368:443=261;494:548=702",
	[1439] = "510:0=443;375:94=456;468:85=444;365:181=446;318:162=442;324:306=447;305:412=448;229:485=450;329:508=449",
	[1440] = "19:28=414;131:137=441;205:38=413;203:158=2301;463:141=419;856:151=438;392:218=424;104:259=416;272:251=415;520:238=426;597:258=428;694:225=430;796:311=437;189:324=417;260:373=418;356:347=421;713:344=434;547:426=422",
	[1441] = "0:0=480;205:70=485;31:155=482;259:131=2097;391:192=481;179:200=483;492:250=2303;357:264=484;610:300=439",
	[1442] = "247:0=467;390:145=464;210:234=465;389:320=460;553:197=461;475:433=2541;457:282=1076;668:515=2537;718:571=2538;572:561=2540;663:582=2539",
	[1443] = "241:6=2406;431:0=2404;554:0=608;598:10=603;311:61=2405;447:102=599;555:181=2407;607:215=609;212:215=607;387:244=596;167:389=2408;399:380=602;590:365=604;690:444=2198;293:426=606",
	[1444] = "305:0=1114;454:0=1111;319:75=1119;493:70=1113;690:141=1103;208:234=1120;623:167=1100;454:201=2577;689:233=1099;751:198=1137;404:256=1108;486:329=1105;618:298=1101;478:386=1106;540:320=2522;192:375=1121",
	[1445] = "230:0=496;422:0=502;660:21=2079;239:189=2302;534:224=513;257:313=509;367:381=511",
	[1446] = "254:0=978;533:104=1937;592:75=977;299:100=979;421:91=976;611:147=986;509:168=985;252:199=982;363:194=1939;473:234=1938;629:220=1336;325:289=983;561:256=2300;203:286=980;395:346=984;499:293=1940;323:359=992;449:372=981;291:434=990;445:511=987",
	[1447] = "366:0=1230;478:44=1219;644:40=2497;422:95=1225;499:119=1220;818:107=1229;84:229=1237;404:194=1228;681:153=1226;238:221=1221;77:331=1236;389:353=1231;35:422=1235;191:369=1233;479:201=1227;296:429=1234;552:499=1232;396:540=1256",
	[1448] = "483:0=1762;330:29=2618;420:54=1767;548:90=1998;307:123=1766;292:263=1765;271:331=1763;297:381=2481;405:429=2479;332:465=2480;496:509=2478;408:533=1761",
	[1449] = "160:6=538;582:67=1943;367:178=537;121:151=543;560:240=1942;158:368=539;367:380=540",
	[1450] = "244:89=493",
	[1451] = "103:23=2740;264:11=2742;343:196=2739;96:143=2743;499:64=2738;244:284=2744;115:412=2737",
	[1452] = "368:7=2241;555:27=2242;392:137=2253;222:172=2246;401:198=2251;509:107=2255;617:158=2244;229:243=2243;611:242=2247;493:258=2245;593:340=2250;523:376=2249;447:441=2256",
	[2482] = "379:79=16866;612:69=16849;0:197=16848;195:110=17145;138:213=16868;380:285=16867;42:363=17144;313:381=17050;488:328=16853",
	[2521] = "479:332=16638;250:22=16622;475:14=16833;494:122=16631;381:169=17676;248:192=16624;398:230=16625;415:289=16636;526:252=16629;652:222=16630;298:351=17674;457:339=17677;600:357=17675;350:372=16663;460:453=17684",
	[2548] = "493:0=16726;309:0=17780;633:52=16731;125:98=16685;371:215=16723;504:215=16743;625:266=16727;25:320=16737;292:291=16736;499:330=16729;292:407=16735;444:413=16725;544:427=16724",
	[2652] = "81:0=2657;583:0=16677;150:178=16678;495:255=16675;339:180=16651;570:323=16742;125:362=16676",
}

local frame, editElement, updater
local rowPool = {}
local lastKey
local activeRows = 0
local achievementCache = {}
local achievementMapCache = {}
local achievementVersion

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

local function Translate(key, fallback)
	local text = WildMaps.Trans ~= nil and WildMaps:Trans(key) or nil
	if type(text) == "string" and text ~= "" and text ~= key then return text end
	return fallback or key
end

local function Enabled()
	if WildMaps.IsModuleEnabled ~= nil and not WildMaps:IsModuleEnabled("MAPWINDOW") then return false end
	return WildMaps.GetConfig == nil or WildMaps:GetConfig(PANEL_KEY, true) ~= false
end

local function GetZoneInfo()
	if WorldMapFrame.GetMapID == nil then return nil, nil end
	local mapID = WorldMapFrame:GetMapID()
	if type(mapID) ~= "number" or mapID <= 0 or IsSecret(mapID) then return nil, nil end
	if C_Map.GetMapInfo == nil then return nil, nil end
	local info = C_Map.GetMapInfo(mapID)
	if type(info) ~= "table" or info.mapType == nil then return nil, nil end
	local zoneType = Enum ~= nil and Enum.UIMapType ~= nil and Enum.UIMapType.Zone or 3
	if info.mapType ~= zoneType then return nil, nil end
	return mapID, info
end

local function FindExploreAchievement(mapID, zoneName)
	local cached = achievementMapCache[mapID]
	if cached ~= nil then return cached or nil end
	if type(zoneName) ~= "string" or zoneName == "" or IsSecret(zoneName) then return nil end
	if GetCategoryNumAchievements == nil or GetAchievementInfo == nil then return nil end
	for _, categoryID in ipairs(EXPLORE_CATEGORIES) do
		local okCount, count = pcall(GetCategoryNumAchievements, categoryID)
		if okCount and type(count) == "number" and not IsSecret(count) then
			for index = 1, count do
				local ok, achievementID, name = pcall(GetAchievementInfo, categoryID, index)
				if ok and achievementID ~= nil and type(name) == "string" and not IsSecret(name) and name:find(zoneName, 1, true) then
					achievementMapCache[mapID] = achievementID
					return achievementID
				end
			end
		end
	end
	achievementMapCache[mapID] = false
	return nil
end

local function SyncAchievementVersion()
	local version = WildMaps.GetLegacyProgressVersion ~= nil and WildMaps:GetLegacyProgressVersion() or 0
	if version ~= achievementVersion then
		achievementVersion = version
		wipe(achievementCache)
	end
end

local function GetExploreProgress(mapID, zoneName)
	if GetAchievementNumCriteria == nil or GetAchievementCriteriaInfo == nil then return nil end
	SyncAchievementVersion()
	local cached = achievementCache[mapID]
	if cached ~= nil then return cached end
	local achievementID = FindExploreAchievement(mapID, zoneName)
	if achievementID == nil then return nil end
	local okInfo, id, _, _, completed, _, _, _, _, _, _, _, _, earned = pcall(GetAchievementInfo, achievementID)
	if not okInfo or id == nil then return nil end
	local okTotal, total = pcall(GetAchievementNumCriteria, achievementID)
	if not okTotal or type(total) ~= "number" or IsSecret(total) or total <= 0 then return nil end
	local allDone = (completed == true or completed == 1) and earned ~= false
	local done = 0
	local leftNames = {}
	for index = 1, total do
		local ok, name, _, criteriaDone = pcall(GetAchievementCriteriaInfo, achievementID, index)
		if ok then
			if allDone or criteriaDone == true or criteriaDone == 1 then
				done = done + 1
			elseif type(name) == "string" and name ~= "" and not IsSecret(name) then
				tinsert(leftNames, name)
			else
				tinsert(leftNames, "?")
			end
		end
	end
	local progress = {done = done, total = total, leftNames = leftNames}
	achievementCache[mapID] = progress
	return progress
end

local function GetDiscoveryProgress(mapID)
	local data = DISCOVERY_KEYS[mapID]
	if type(data) ~= "string" or data == "" then return nil end
	if C_MapExplorationInfo == nil or C_MapExplorationInfo.GetExploredMapTextures == nil then return nil end
	local okTextures, textures = pcall(C_MapExplorationInfo.GetExploredMapTextures, mapID)
	if not okTextures or type(textures) ~= "table" then return nil end
	local explored = {}
	for _, info in ipairs(textures) do
		if type(info) == "table" and info.offsetX ~= nil and info.offsetY ~= nil and not IsSecret(info.offsetX) and not IsSecret(info.offsetY) then
			explored[tostring(info.offsetX) .. ":" .. tostring(info.offsetY)] = true
		end
	end
	local total, done = 0, 0
	local leftNames = {}
	for key, areaID in string.gmatch(data, "([^=;]+)=(%d+)") do
		total = total + 1
		if explored[key] then
			done = done + 1
		else
			local name
			if C_Map.GetAreaInfo ~= nil then
				local ok, areaName = pcall(C_Map.GetAreaInfo, tonumber(areaID))
				if ok and type(areaName) == "string" and areaName ~= "" and not IsSecret(areaName) then name = areaName end
			end
			tinsert(leftNames, name or ("#" .. areaID))
		end
	end
	if total <= 0 then return nil end
	return {done = done, total = total, leftNames = leftNames}
end

local function IsReadyForTurnIn(questID)
	if C_QuestLog ~= nil and C_QuestLog.ReadyForTurnIn ~= nil then
		local ok, ready = pcall(C_QuestLog.ReadyForTurnIn, questID)
		if ok and not IsSecret(ready) and ready == true then return true end
	end
	if C_QuestLog ~= nil and C_QuestLog.IsComplete ~= nil then
		local ok, done = pcall(C_QuestLog.IsComplete, questID)
		if ok and not IsSecret(done) and done == true then return true end
	end
	return false
end

local function GetLogQuests()
	local list, byID = {}, {}
	local logOK = false
	if C_QuestLog ~= nil and C_QuestLog.GetNumQuestLogEntries ~= nil and C_QuestLog.GetInfo ~= nil then
		local okCount, count = pcall(C_QuestLog.GetNumQuestLogEntries)
		if okCount and type(count) == "number" and not IsSecret(count) then
			logOK = true
			for index = 1, count do
				local ok, info = pcall(C_QuestLog.GetInfo, index)
				if ok and type(info) == "table" and not info.isHeader then
					local questID = info.questID
					if type(questID) == "number" and questID > 0 and not IsSecret(questID) and byID[questID] == nil then
						local title = info.title
						if type(title) ~= "string" or title == "" or IsSecret(title) then title = nil end
						local entry = {questID = questID, title = title, ready = IsReadyForTurnIn(questID)}
						byID[questID] = entry
						tinsert(list, entry)
					end
				end
			end
		end
	elseif GetNumQuestLogEntries ~= nil and GetQuestLogTitle ~= nil then
		local okCount, count = pcall(GetNumQuestLogEntries)
		if okCount and type(count) == "number" and not IsSecret(count) then
			logOK = true
			for index = 1, count do
				local ok, rawTitle, _, _, isHeader, _, isComplete, _, questID = pcall(GetQuestLogTitle, index)
				if ok and not isHeader and type(questID) == "number" and questID > 0 and not IsSecret(questID) and byID[questID] == nil then
					local title = rawTitle
					if type(title) ~= "string" or title == "" or IsSecret(title) then title = nil end
					local entry = {questID = questID, title = title, ready = isComplete == 1 or isComplete == true or IsReadyForTurnIn(questID)}
					byID[questID] = entry
					tinsert(list, entry)
				end
			end
		end
	end
	return list, byID, logOK
end

local function IsQuestInLog(questID, logByID, logOK)
	if logByID[questID] ~= nil then return true end
	if C_QuestLog ~= nil and C_QuestLog.IsOnQuest ~= nil then
		local ok, onQuest = pcall(C_QuestLog.IsOnQuest, questID)
		if ok and not IsSecret(onQuest) then return onQuest == true end
	end
	return not logOK
end

local function GetZoneMaps(mapID)
	local maps, seen = {mapID}, {[mapID] = true}
	if C_Map.GetMapChildrenInfo == nil then return maps end
	local ok, children = pcall(C_Map.GetMapChildrenInfo, mapID, nil, true)
	if not ok or type(children) ~= "table" then return maps end
	for _, child in ipairs(children) do
		local id = type(child) == "table" and child.mapID or nil
		if type(id) == "number" and id > 0 and not IsSecret(id) and not seen[id] and (child.mapType == nil or child.mapType >= 3) then
			seen[id] = true
			tinsert(maps, id)
		end
	end
	return maps
end

local function ProjectPosition(sourceID, targetID, x, y)
	if C_Map.GetMapRectOnMap == nil or C_Map.GetMapInfo == nil then return nil end
	local guard = 0
	while sourceID ~= targetID and guard < 10 do
		guard = guard + 1
		local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(sourceID, targetID)
		if minX ~= nil and maxX ~= nil and minY ~= nil and maxY ~= nil and not IsSecret(minX) and minX < maxX and minY < maxY then
			return minX + x * (maxX - minX), minY + y * (maxY - minY)
		end
		local info = C_Map.GetMapInfo(sourceID)
		local parentID = type(info) == "table" and info.parentMapID or nil
		if parentID == nil or parentID == 0 or parentID == sourceID or IsSecret(parentID) then return nil end
		minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(sourceID, parentID)
		if minX == nil or maxX == nil or minY == nil or maxY == nil or IsSecret(minX) or IsSecret(minY) or minX >= maxX or minY >= maxY then return nil end
		x, y = minX + x * (maxX - minX), minY + y * (maxY - minY)
		sourceID = parentID
	end
	if sourceID == targetID then return x, y end
	return nil
end

local function GetQuestKind(questID)
	if WildMaps.GetQuestInstanceKind == nil then return nil end
	local ok, kind = pcall(WildMaps.GetQuestInstanceKind, WildMaps, questID, nil, true)
	if ok and not IsSecret(kind) then return kind end
	return nil
end

local function GetQuestInstanceName(questID)
	if WildMaps.GetQuestInstanceName == nil then return nil end
	local ok, name = pcall(WildMaps.GetQuestInstanceName, WildMaps, questID, nil)
	if ok and type(name) == "string" and name ~= "" and not IsSecret(name) then return name end
	return nil
end

local function CollectQuests(mapID)
	local zoneMaps = GetZoneMaps(mapID)
	local logList, logByID, logOK = GetLogQuests()
	local byID, quests, dungeonQuests = {}, {}, {}
	local seenDungeon = {}

	local function ResolveTitle(questID, title)
		if type(title) == "string" and title ~= "" and not IsSecret(title) then return title end
		local logEntry = logByID[questID]
		if logEntry ~= nil and logEntry.title ~= nil then return logEntry.title end
		if C_QuestLog ~= nil and C_QuestLog.GetTitleForQuestID ~= nil then
			local ok, result = pcall(C_QuestLog.GetTitleForQuestID, questID)
			if ok and type(result) == "string" and result ~= "" and not IsSecret(result) then return result end
		end
		local info = type(WildMaps.QUESTINFO) == "table" and WildMaps.QUESTINFO[questID] or nil
		if type(info) == "table" and type(info[3]) == "string" and info[3] ~= "" and not IsSecret(info[3]) then return info[3] end
		return "#" .. tostring(questID)
	end

	local function AddQuest(questID, x, y)
		if type(questID) ~= "number" or questID <= 0 or IsSecret(questID) then return nil end
		if not IsQuestInLog(questID, logByID, logOK) then return nil end
		local entry = byID[questID]
		if entry == nil then
			local logEntry = logByID[questID]
			entry = {
				questID = questID,
				title = ResolveTitle(questID),
				ready = logEntry ~= nil and logEntry.ready == true or IsReadyForTurnIn(questID)
			}
			byID[questID] = entry
			tinsert(quests, entry)
		end
		if entry.x == nil and type(x) == "number" and type(y) == "number" and not IsSecret(x) and not IsSecret(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
			entry.x, entry.y = x, y
		end
		return entry
	end

	local havePOI = C_QuestLog ~= nil and C_QuestLog.GetQuestsOnMap ~= nil
	if havePOI then
		for _, sourceID in ipairs(zoneMaps) do
			local ok, pois = pcall(C_QuestLog.GetQuestsOnMap, sourceID)
			if ok and type(pois) == "table" then
				for _, poi in ipairs(pois) do
					if type(poi) == "table" then
						local px, py = poi.x, poi.y
						if type(px) == "number" and type(py) == "number" and not IsSecret(px) and not IsSecret(py) then
							local zx, zy = ProjectPosition(sourceID, mapID, px, py)
							AddQuest(poi.questID, zx, zy)
						else
							AddQuest(poi.questID)
						end
					end
				end
			end
		end
	end

	local zoneQuestSet = {}
	if type(WildMaps.QUESTGIVERS) == "table" then
		for _, sourceID in ipairs(zoneMaps) do
			local givers = WildMaps.QUESTGIVERS[sourceID]
			if type(givers) == "table" then
				for _, giver in ipairs(givers) do
					if type(giver) == "table" then
						for _, list in ipairs({giver[3], giver[5]}) do
							if type(list) == "table" then
								for _, questID in ipairs(list) do
									if type(questID) == "number" then zoneQuestSet[questID] = true end
								end
							end
						end
					end
				end
			end
		end
	end

	local function AddDungeon(entry)
		if entry == nil or seenDungeon[entry.questID] then return end
		local kind = GetQuestKind(entry.questID)
		if kind == 1 or kind == 2 then
			seenDungeon[entry.questID] = true
			entry.dungeonKind = kind
			tinsert(dungeonQuests, entry)
		end
	end
	for _, entry in ipairs(quests) do AddDungeon(entry) end
	if logOK then
		for _, logEntry in ipairs(logList) do
			if zoneQuestSet[logEntry.questID] and byID[logEntry.questID] == nil then
				local entry = {
					questID = logEntry.questID,
					title = ResolveTitle(logEntry.questID, logEntry.title),
					ready = logEntry.ready == true or IsReadyForTurnIn(logEntry.questID)
				}
				byID[logEntry.questID] = entry
				tinsert(quests, entry)
				AddDungeon(entry)
			end
		end
	end

	local function SortQuests(a, b)
		if a.ready ~= b.ready then return a.ready end
		return a.title < b.title
	end
	table.sort(quests, SortQuests)
	table.sort(dungeonQuests, SortQuests)

	return quests, dungeonQuests, havePOI or logOK
end

local function BuildContent(mapID, info)
	local name = info.name
	if type(name) ~= "string" or name == "" or IsSecret(name) then name = tostring(mapID) end
	local content = {name = name, rows = {}}

	local explore = GetExploreProgress(mapID, name)
	if explore ~= nil then
		local remaining = explore.total - explore.done
		tinsert(content.rows, {
			done = remaining <= 0,
			text = format(Translate("LID_ZONELEFTPANELAREAS", "Areas explored: %d/%d"), explore.done, explore.total),
			names = explore.leftNames
		})
	end

	local discovery = GetDiscoveryProgress(mapID)
	if discovery ~= nil then
		local remaining = discovery.total - discovery.done
		tinsert(content.rows, {
			done = remaining <= 0,
			text = format(Translate("LID_ZONELEFTPANELDISCOVERY", "Discovery areas: %d/%d"), discovery.done, discovery.total),
			names = discovery.leftNames
		})
	end

	if C_QuestLog ~= nil then
		local quests, dungeonQuests, hasQuestData = CollectQuests(mapID)
		if hasQuestData then
			local names = {}
			local waypoint
			for _, entry in ipairs(quests) do
				local label = entry.title
				if entry.ready then label = label .. " |cff20ff20(" .. Translate("LID_ZONELEFTPANELREADY", "ready to turn in") .. ")|r" end
				tinsert(names, label)
				if waypoint == nil and entry.x ~= nil and entry.y ~= nil then waypoint = {mapID = mapID, x = entry.x, y = entry.y} end
			end
			tinsert(content.rows, {
				done = #quests == 0,
				text = format(Translate("LID_ZONELEFTPANELQUESTS", "Unfinished quests: %d"), #quests),
				names = names,
				waypoint = waypoint
			})

			local dungeonNames = {}
			local dungeonWaypoint
			for _, entry in ipairs(dungeonQuests) do
				local label = entry.title
				local instanceName = GetQuestInstanceName(entry.questID)
				if instanceName ~= nil then label = label .. " |cff9fbfff(" .. instanceName .. ")|r" end
				if entry.ready then label = label .. " |cff20ff20(" .. Translate("LID_ZONELEFTPANELREADY", "ready to turn in") .. ")|r" end
				tinsert(dungeonNames, label)
				if dungeonWaypoint == nil and entry.x ~= nil and entry.y ~= nil then dungeonWaypoint = {mapID = mapID, x = entry.x, y = entry.y} end
			end
			tinsert(content.rows, {
				done = #dungeonQuests == 0,
				text = format(Translate("LID_ZONELEFTPANELDUNGEONS", "Dungeon quests: %d"), #dungeonQuests),
				names = dungeonNames,
				waypoint = dungeonWaypoint
			})
		end
	end

	return content
end

local function SetWaypoint(target)
	if target == nil or WildMaps.SetTrackedWaypoint == nil then return end
	local ok, wasSet = pcall(WildMaps.SetTrackedWaypoint, WildMaps, target.mapID, target.x, target.y)
	if ok and wasSet and SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON ~= nil and PlaySound ~= nil then
		pcall(PlaySound, SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON)
	end
end

local function HideRowTooltip(row)
	if GameTooltip ~= nil and GameTooltip.IsOwned ~= nil and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function ShowRowTooltip(row)
	local info = row ~= nil and row.info or nil
	if info == nil or GameTooltip == nil then return end
	GameTooltip:SetOwner(row, "ANCHOR_LEFT")
	GameTooltip:SetText(info.text, 1, 0.82, 0)
	if info.done then
		GameTooltip:AddLine(Translate("LID_ZONELEFTPANELCOMPLETE", "Complete"), 0.3, 0.9, 0.4)
	else
		local names = info.names or {}
		local shown = math.min(#names, MAX_TOOLTIP_NAMES)
		for index = 1, shown do
			GameTooltip:AddLine(names[index], 1, 1, 1, true)
		end
		if #names > shown then
			GameTooltip:AddLine(format(Translate("LID_ZONELEFTPANELMORE", "... and %d more"), #names - shown), 0.7, 0.7, 0.7)
		end
		if info.waypoint ~= nil then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(format("|cffffd100%s|r  %s", Translate("LID_LEFTCLICK", "Left-click"), Translate("LID_SETWAYPOINT", "Set waypoint")), 0.85, 0.85, 0.85)
		end
	end
	GameTooltip:Show()
end

local function CreateBorder(frame)
	local borders = {}
	local color = {0.48, 0.41, 0.27, 0.9}
	for i = 1, 4 do
		local edge = frame:CreateTexture(nil, "BORDER")
		edge:SetColorTexture(color[1], color[2], color[3], color[4])
		borders[i] = edge
	end
	borders[1]:SetPoint("TOPLEFT", 0, 0)
	borders[1]:SetPoint("TOPRIGHT", 0, 0)
	borders[1]:SetHeight(1)
	borders[2]:SetPoint("BOTTOMLEFT", 0, 0)
	borders[2]:SetPoint("BOTTOMRIGHT", 0, 0)
	borders[2]:SetHeight(1)
	borders[3]:SetPoint("TOPLEFT", 0, 0)
	borders[3]:SetPoint("BOTTOMLEFT", 0, 0)
	borders[3]:SetWidth(1)
	borders[4]:SetPoint("TOPRIGHT", 0, 0)
	borders[4]:SetPoint("BOTTOMRIGHT", 0, 0)
	borders[4]:SetWidth(1)
	return borders
end

local function AcquireRow(index)
	local row = rowPool[index]
	if row == nil then
		row = CreateFrame("Button", nil, frame)
		row:SetSize(WIDTH - PAD * 2, ROW_HEIGHT)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(12, 12)
		row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
		row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.text:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row:SetScript("OnEnter", function(self) ShowRowTooltip(self) end)
		row:SetScript("OnLeave", function(self) HideRowTooltip(self) end)
		row:SetScript("OnClick", function(self)
			if self.info ~= nil and self.info.waypoint ~= nil then SetWaypoint(self.info.waypoint) end
		end)
		rowPool[index] = row
	end
	return row
end

local Refresh

local function EnsureFrame()
	if frame ~= nil then return frame end
	local container = WorldMapFrame.ScrollContainer
	if container == nil then return nil end
	local f = CreateFrame("Frame", "WildMapsZoneLeftPanel", WorldMapFrame)
	f:Hide()
	f:EnableMouse(true)
	f:SetSize(WIDTH, 10)
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints(f)
	f.bg:SetColorTexture(0.03, 0.03, 0.04, 0.86)
	f.borders = CreateBorder(f)
	f.header = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.header:SetPoint("TOPLEFT", PAD, -PAD)
	f.header:SetText(Translate("LID_ZONELEFTPANEL", "What's left here?"))
	f.header:SetTextColor(0.78, 0.74, 0.62, 1)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.title:SetPoint("TOPLEFT", f.header, "BOTTOMLEFT", 0, -3)
	f.title:SetWidth(WIDTH - PAD * 2)
	f.title:SetJustifyH("LEFT")
	f.title:SetWordWrap(false)
	f.title:SetTextColor(1, 0.82, 0)
	frame = f
	editElement = {
		key = PANEL_KEY,
		title = "LID_ZONELEFTPANEL",
		frame = f,
		defaultPoint = {"BOTTOMRIGHT", -RIGHT_INSET, BOTTOM_INSET},
		defaultAlign = "RIGHT",
		options = {scale = true},
		OnLayout = function() Refresh() end,
		OnEditMode = function() Refresh() end
	}
	if WildMaps.RegisterMapEditElement ~= nil then
		WildMaps:RegisterMapEditElement(editElement)
	else
		f:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -RIGHT_INSET, BOTTOM_INSET)
	end
	return f
end

local function ContentKey(mapID)
	local questCount = 0
	if C_QuestLog ~= nil and C_QuestLog.GetNumQuestLogEntries ~= nil then
		local ok, count = pcall(C_QuestLog.GetNumQuestLogEntries)
		if ok and type(count) == "number" and not IsSecret(count) then questCount = count end
	end
	local exploredCount = 0
	if C_MapExplorationInfo ~= nil and C_MapExplorationInfo.GetExploredMapTextures ~= nil then
		local ok, list = pcall(C_MapExplorationInfo.GetExploredMapTextures, mapID)
		if ok and type(list) == "table" then exploredCount = #list end
	end
	local legacy = WildMaps.GetLegacyProgressVersion ~= nil and WildMaps:GetLegacyProgressVersion() or 0
	return format("%s|%d|%d|%s", tostring(mapID), questCount, exploredCount, tostring(legacy))
end

local function HidePanel()
	if frame ~= nil and frame:IsShown() then frame:Hide() end
	lastKey = nil
end

local function UpdateLevel()
	if frame == nil then return end
	local canvas = WorldMapFrame.GetCanvas ~= nil and WorldMapFrame:GetCanvas() or nil
	local baseLevel = canvas ~= nil and canvas:GetFrameLevel() or nil
	if baseLevel == nil or IsSecret(baseLevel) then
		local container = WorldMapFrame.ScrollContainer
		baseLevel = container ~= nil and container:GetFrameLevel() or 1
	end
	local level = baseLevel + 2700
	if not IsSecret(level) and frame:GetFrameLevel() ~= level then frame:SetFrameLevel(level) end
end

local function Render(content, mapID)
	local f = EnsureFrame()
	if f == nil then return end
	UpdateLevel()
	f.title:SetText(content.name)
	local rowsTop = PAD + 13 + 16 + 4
	local count = math.min(#content.rows, 12)
	for index = 1, count do
		local info = content.rows[index]
		local row = AcquireRow(index)
		row.info = info
		row.text:SetText(info.text)
		if info.done then
			row.icon:SetTexture(DONE_ICON)
			row.text:SetTextColor(0.35, 1, 0.45)
			row:SetScript("OnEnter", function(self) ShowRowTooltip(self) end)
		else
			row.icon:SetTexture(LEFT_ICON)
			row.text:SetTextColor(1, 1, 1)
		end
		row.icon:Show()
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(rowsTop + (index - 1) * ROW_HEIGHT))
		row:Show()
	end
	for index = count + 1, activeRows do
		if rowPool[index] ~= nil then rowPool[index]:Hide() end
	end
	activeRows = count
	f:SetHeight(rowsTop + count * ROW_HEIGHT + PAD)
	if not f:IsShown() then
		f:Show()
	end
end

Refresh = function()
	if not Enabled() or not WorldMapFrame:IsShown() or (WildMaps.IsInstanceMapShown ~= nil and WildMaps:IsInstanceMapShown()) then
		HidePanel()
		return
	end
	local mapID, info = GetZoneInfo()
	if mapID == nil then
		HidePanel()
		return
	end
	if editElement ~= nil and WildMaps.IsMapEditElementVisible ~= nil and not WildMaps:IsMapEditElementVisible(editElement) then
		HidePanel()
		return
	end
	local f = EnsureFrame()
	if f == nil then
		HidePanel()
		return
	end
	local key = ContentKey(mapID)
	if f:IsShown() and key == lastKey then return end
	lastKey = key
	local content = BuildContent(mapID, info)
	if #content.rows == 0 then
		HidePanel()
		return
	end
	Render(content, mapID)
end

function WildMaps:RefreshZoneLeftPanel()
	lastKey = nil
	achievementVersion = nil
	Refresh()
end

if WildMaps.RegisterEvent ~= nil and WorldMapFrame ~= nil then
	updater = CreateFrame("Frame", nil, WorldMapFrame)
	updater:Hide()
	updater.elapsed = 0
	for _, event in ipairs({"QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "MAP_EXPLORATION_UPDATED", "ACHIEVEMENT_EARNED", "CRITERIA_UPDATE", "PLAYER_ENTERING_WORLD"}) do
		pcall(updater.RegisterEvent, updater, event)
	end
	updater:SetScript("OnEvent", function(_, event)
		if event == "ACHIEVEMENT_EARNED" or event == "CRITERIA_UPDATE" then
			wipe(achievementCache)
		end
		lastKey = nil
		if WorldMapFrame:IsShown() then Refresh() end
	end)
	updater:SetScript("OnUpdate", function(self, elapsed)
		if not WorldMapFrame:IsShown() then return end
		self.elapsed = self.elapsed + elapsed
		if self.elapsed < 0.5 then return end
		self.elapsed = 0
		Refresh()
	end)
end

if WorldMapFrame.OnMapChanged ~= nil and hooksecurefunc ~= nil then
	hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
		lastKey = nil
		Refresh()
	end)
end

WorldMapFrame:HookScript("OnShow", function()
	lastKey = nil
	achievementVersion = nil
	if updater ~= nil then updater:Show() end
	Refresh()
end)

WorldMapFrame:HookScript("OnHide", function()
	if updater ~= nil then updater:Hide() end
end)

if WorldMapFrame.ScrollContainer ~= nil and WorldMapFrame.ScrollContainer.HookScript ~= nil then
	WorldMapFrame.ScrollContainer:HookScript("OnSizeChanged", function()
		if WorldMapFrame:IsShown() then Refresh() end
	end)
end
