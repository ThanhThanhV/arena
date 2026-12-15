local RebirthCache = {}
RebirthCache.bossInfo = {}
RebirthCache.rank = {}
RebirthCache.challenge_num = 0
RebirthCache.recovery_time = 0
function RebirthCache.initBossInfo(reader)
	RebirthCache.bossInfo = {}
	for i,v in ipairs(reader) do
		-- RebirthCache.bossInfo[reader.boss_id] = RebirthCache.bossInfo[reader.boss_id] or {}
		-- RebirthCache.bossInfo[reader.boss_id].server_id				= reader.server_id
		-- RebirthCache.bossInfo[reader.boss_id].boss_id				= reader.boss_id
		-- RebirthCache.bossInfo[reader.boss_id].sort 					= g_tab("TAB_RebornBoss",reader.boss_id,"Sort")
		-- RebirthCache.bossInfo[reader.boss_id].current_hp			= reader.current_hp
		-- RebirthCache.bossInfo[reader.boss_id].die_time				= reader.die_time
		-- RebirthCache.bossInfo[reader.boss_id].create_time			= reader.create_time
		-- RebirthCache.bossInfo[reader.boss_id].update_time			= reader.update_time
		-- RebirthCache.bossInfo[reader.boss_id].resurrection_time		= reader.resurrection_time
		-- RebirthCache.bossInfo[reader.boss_id].hp					= reader.hp
		-- RebirthCache.bossInfo[reader.boss_id].last_challenge_time	= reader.last_challenge_time
		-- RebirthCache.bossInfo[reader.boss_id].rank 					= reader.rank
		-- RebirthCache.bossInfo[reader.boss_id].total_hurt			= reader.total_hurt
		RebirthCache.updateBossInfo(v)
	end

end

function RebirthCache.updateBossInfo(reader)
	RebirthCache.bossInfo[reader.boss_id] = RebirthCache.bossInfo[reader.boss_id] or {}
	RebirthCache.bossInfo[reader.boss_id].server_id				= reader.server_id
	RebirthCache.bossInfo[reader.boss_id].boss_id				= reader.boss_id
	-- local bossData = g_tab("TAB_RebornBoss",reader.boss_id)
	-- RebirthCache.bossInfo[reader.boss_id].sort 					= bossData.Sort
	-- RebirthCache.bossInfo[reader.boss_id].monsterLv				= g_tab("TAB_Monster",bossData.u_Monster[1][1],"Level")
	RebirthCache.bossInfo[reader.boss_id].current_hp			= reader.current_hp
	RebirthCache.bossInfo[reader.boss_id].die_time				= reader.die_time
	RebirthCache.bossInfo[reader.boss_id].create_time			= reader.create_time
	RebirthCache.bossInfo[reader.boss_id].update_time			= reader.update_time
	RebirthCache.bossInfo[reader.boss_id].resurrection_time		= reader.resurrection_time
	RebirthCache.bossInfo[reader.boss_id].hp					= reader.hp
	RebirthCache.bossInfo[reader.boss_id].last_challenge_time	= reader.last_challenge_time
	RebirthCache.bossInfo[reader.boss_id].rank 					= reader.rank
	RebirthCache.bossInfo[reader.boss_id].total_hurt			= reader.total_hurt

end

function RebirthCache.initRank( reader )
	RebirthCache.rank = {}
	for i,v in ipairs(reader) do
		local data = {}
		data.id									= v.id
		data.server_id							= v.server_id
		data.boss_id							= v.boss_id
		data.playerid							= v.playerid
		data.total_hurt							= v.total_hurt
		data.rank								= v.rank
		data.create_time						= v.create_time
		data.update_time						= v.update_time
		data.name								= v.name
		data.lv									= v.lv
		data.configid							= v.configid
		data.headframe							= v.headframe
		data.modelid							= v.modelid
		data.titelid							= v.titelid
		table.insert(RebirthCache.rank,data)
	end
end

function RebirthCache.sortTable( )
	local tempTable = {}
	for k,v in pairs(RebirthCache.bossInfo) do
		table.insert(tempTable,v)
	end
	dump(tempTable)
	table.sort(tempTable,function ( a,b )
		return a.boss_id > b.boss_id
	end)
	-- dump(tempTable)
	-- local bossTable = {}
	-- for i,v in ipairs(tempTable) do
	-- 	bossTable[v.boss_id] = bossTable[v.boss_id] or {}
	-- 	bossTable[v.boss_id] = v
	-- end
	return tempTable
end

function RebirthCache.getBossDatabyBossid(bossid)
	for i,v in ipairs(RebirthCache.bossInfo) do
		if v.boss_id == bossid then
			return v
		end
	end
end

function RebirthCache.onMessage(msgid,reader )
	if msgid == msg_pb.MSGID_REBORNBOSS_INFO_RESP and reader.returncode == 0 then
		-- print("11111111111111")
		-- printLog(reader)
		RebirthCache.recovery_time = reader.recovery_time
		RebirthCache.challenge_num = reader.challenge_num
		RebirthCache.initBossInfo(reader.infoList)
		-- dump(RebirthCache.bossInfo)
		-- RebirthCache.bossInfo = RebirthCache.sortTable(RebirthCache.bossInfo)	
		-- dump(RebirthCache.bossInfo)
		if g_manager:find("UIMainHomeTitle") then
			g_manager:find("UIMainHomeTitle"):rebirthUpdate()
		end	
	elseif msgid == msg_pb.MSGID_REBORNBOSS_BOSSINFO_RESP and reader.returncode == 0 then
		RebirthCache.updateBossInfo(reader.info)
		
	elseif msgid == msg_pb.MSGID_REBORNBOSS_RANK_RESP and reader.returncode == 0 then
		-- printLog(reader)
		RebirthCache.initRank(reader.infoList)
	elseif msgid == msg_pb.MSGID_REBORNBOSS_CHALLENGE_RESP then
		
		g_delayTrigger(1.2,function ()
			NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
		end)	
	end	
end

function RebirthCache.getRank( boosid )
	for i,v in ipairs(RebirthCache.bossInfo) do
		if v.boss_id == boosid then
			return v.rank
		end	
	end
	return 0
end

function RebirthCache.rebirthReddot()
	if g_player.lv < g_tab("TAB_Island",2,"OpenLv") then
		return false
	end
	local times = g_tab("TAB_GlobleValue",10360,"Value")
	for k,v in pairs(RebirthCache.bossInfo) do
		local boss = g_tab("TAB_RebornBoss",v.boss_id)
		if v.current_hp >0 and times - RebirthCache.challenge_num >0 and g_server_time >boss.ChallengeCD + v.last_challenge_time then
			return true
		end	
	end
end

return RebirthCache