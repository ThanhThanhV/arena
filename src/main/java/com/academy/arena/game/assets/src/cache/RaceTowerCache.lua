local RaceTowerCache = {}
RaceTowerCache.info = {}
function RaceTowerCache.initData(reader)
	RaceTowerCache.info = RaceTowerCache.info or {}
	printLog(reader)
	RaceTowerCache.info[reader.race_tower.race_type] = {}
	RaceTowerCache.info[reader.race_tower.race_type].id = reader.race_tower.id
	RaceTowerCache.info[reader.race_tower.race_type].player_id = reader.race_tower.player_id
	RaceTowerCache.info[reader.race_tower.race_type].player_name = reader.race_tower.player_name
	RaceTowerCache.info[reader.race_tower.race_type].race_type = reader.race_tower.race_type
	RaceTowerCache.info[reader.race_tower.race_type].current_layer = reader.race_tower.current_layer
	RaceTowerCache.info[reader.race_tower.race_type].today_challenge_count = reader.race_tower.today_challenge_count
	RaceTowerCache.info[reader.race_tower.race_type].create_time = reader.race_tower.create_time
	RaceTowerCache.info[reader.race_tower.race_type].update_time = reader.race_tower.update_time
end

function RaceTowerCache.getRaceInfo(race)
	return RaceTowerCache.info[race]
end

function RaceTowerCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_RACETOWER_INFO_RESP and reader.returncode == 0 then
		RaceTowerCache.initData(reader)
	elseif msgid == msg_pb.MSGID_RACETOWER_CHALLENGE_RESP	and reader.returncode == 0 then
		-- RaceTowerCache.info[g_raceTower.Type].current_layer 
		-- local reader = racetower_pb.MSG_RACETOWER_INFO_REQ()
		-- reader.race_type = g_raceTower.Type
		-- NetWorkManager.sendMsg(msg_pb.MSGID_RACETOWER_INFO_REQ,reader)
	end	
end

function RaceTowerCache.getRoddetByIndex(index)

	local count = RaceTowerCache.info[index+1].today_challenge_count
	local data = g_tab("TAB_RaceTowerOpen",index)
	local limitCount = data.LevelLimit
	local week = os.date("%w",g_server_time)
    -- if tonumber(week) == 0 then
    --     week = 7
    -- end    
    local datas = {}
    for i,v in ipairs(g_tabSrc("TAB_ClimbTower")) do
		if  v.Type == data.Race then
			table.insert(datas,v)
		end
	end
	local raceData = RaceTowerCache.getRaceInfo(data.Race)
	if #datas == raceData.current_layer then
		return
	end
    week = tonumber(week)
    if  not table.indexOf(data.u_Open,week) or  g_player.lv <data.OpenLv then
    	return false
    end	
	return limitCount - count > 0
end

function RaceTowerCache.setRaceRot()
	if  not g_tab("TAB_GlobleValue",10356,"Value") or  g_player.lv < g_tab("TAB_GlobleValue",10356,"Value") then
		return false
	end	
	for i=1,5 do
		if RaceTowerCache.getRoddetByIndex(i) then
			return true
		end	 
	end
end	

function RaceTowerCache.getRaceInfoByType(_type)
	if _type == GameConst.FIGHT_TYPE_2011 then
		return RaceTowerCache.info[2]
	elseif _type == GameConst.FIGHT_TYPE_2012 then
		return RaceTowerCache.info[3]
	elseif _type == GameConst.FIGHT_TYPE_2013 then
		return RaceTowerCache.info[4]
	elseif _type == GameConst.FIGHT_TYPE_2014 then
		return RaceTowerCache.info[5]
	elseif _type == GameConst.FIGHT_TYPE_2015 then
		return RaceTowerCache.info[6]
	end				
end

return RaceTowerCache