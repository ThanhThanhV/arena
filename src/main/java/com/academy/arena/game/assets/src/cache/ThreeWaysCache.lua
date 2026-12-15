local ThreeWaysCache = {}

ThreeWaysCache.starTime = 0
ThreeWaysCache.endTime = 0
ThreeWaysCache.isLastThreeDay = false
ThreeWaysCache.info = {}
ThreeWaysCache.allLevelInfo = {}
ThreeWaysCache.rank = {}
ThreeWaysCache.selectSkill = {}
ThreeWaysCache.allMouldselectSkill = {}
ThreeWaysCache.isreshAlldata = false
--当前战斗关卡的数据
ThreeWaysCache.battleData = {}
function ThreeWaysCache.init(reader)
	ThreeWaysCache.info = {}
	ThreeWaysCache.info.id = reader.info.id
	ThreeWaysCache.info.playerid = reader.info.playerid
	ThreeWaysCache.info.mould = reader.info.mould
	ThreeWaysCache.info.road = reader.info.road
	ThreeWaysCache.info.level = reader.info.level
	ThreeWaysCache.info.difficulty = reader.info.difficulty
	ThreeWaysCache.info.challenge_num = reader.info.challenge_num
	ThreeWaysCache.info.boss_star_count = reader.info.boss_star_count
	ThreeWaysCache.info.create_time = reader.info.create_time
	ThreeWaysCache.info.update_time = reader.info.update_time
	ThreeWaysCache.info.max_mould = reader.info.max_mould


	ThreeWaysCache.getEndTime()
end

function ThreeWaysCache.setEmptyData()
	ThreeWaysCache.starTime = 0
	ThreeWaysCache.endTime = 0
	ThreeWaysCache.isLastThreeDay = false
	ThreeWaysCache.info = {}
	ThreeWaysCache.allLevelInfo = {}
	ThreeWaysCache.rank = {}
	ThreeWaysCache.selectSkill = {}
	ThreeWaysCache.allMouldselectSkill = {}
	ThreeWaysCache.isreshAlldata = false
end

function ThreeWaysCache.initAllLevel( reader )
	-- ThreeWaysCache.allLevelInfo = {}
	if not reader.record_list[1] then
		-- ThreeWaysCache.allLevelInfo[ThreeWaysCache.info.mould] = {}
		if ThreeWaysCache.info.mould - 1 <= 0 then
			-- ThreeWaysCache.allLevelInfo[ThreeWaysCache.info.mould] = {}
			return
		end		
		print("=============",ThreeWaysCache.info.mould)
		local reader2 = stone_pb.MSG_STONE_OCEAN_CHALLENGE_RECORD_REQ()
		reader2.mould = ThreeWaysCache.info.mould - 1
		NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ,reader2)
		return
	end	
	ThreeWaysCache.allLevelInfo[reader.record_list[1].mould] = ThreeWaysCache.allLevelInfo[reader.record_list[1].mould] or {}
	local list = {}
	for i,v in ipairs(reader.record_list) do
		local data = {}
		data.playerid = v.playerid
		data.mould = v.mould
		data.road = v.road
		data.level = v.level
		data.is_boss = v.is_boss
		data.boss_star = v.boss_star
		data.boss_id = v.boss_id
		data.create_time = v.create_time
		data.boss_skill = {}
		for i__,v__ in ipairs(v.boss_skill) do
			local skill = {}
			skill[1] = i__
			skill[2] = v__.skillId
			skill[3] = v__.attType
			table.insert(data.boss_skill,skill)
		end
		table.insert(list,data)
	end
	table.sort( list,function ( a,b )
		return a.create_time < b.create_time
	end)
	ThreeWaysCache.allLevelInfo[reader.record_list[1].mould] = list
	ThreeWaysCache.getStar()
	-- ThreeWaysCache.getEmptylist()
end

function ThreeWaysCache.getEmptylist()
	local maxModul = #ThreeWaysCache.allLevelInfo
	local mould = 0
	dump(maxModul)
	dump(ThreeWaysCache.getBossMaxStar(maxModul))
	if maxModul > ThreeWaysCache.info.mould and ThreeWaysCache.getBossMaxStar(maxModul) ~= 0 and ThreeWaysCache.getBossMaxStar(maxModul).boss_id ~= 0 then
		mould = math.min(maxModul+1,ThreeWaysCache.getMaxModul(ThreeWaysCache.info.difficulty).Module)
	else
		return
	end
	local data = {}
	data.boss_id     = 0
	data.boss_skill = {
	}
	data.boss_star   = 0
	data.create_time = 0
	data.is_boss     = 0
	data.level       = 0
	data.mould       = mould
	data.playerid    = g_player.id
	data.road        = 0
	ThreeWaysCache.allLevelInfo[mould] = {data}
end

function ThreeWaysCache.getEndTime()
	local nowTime = g_now_time()
	local time = ArenaHighCache.FormatUnixTime2Date(nowTime)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    local timeStr = os.date("%d", nowTime) --这个月的第几天

    local year = os.date("%Y", nowTime) 
	local month = os.date("%m", nowTime) + 1
	local dayAmount = os.date("%d", os.time({year = year, month = month, day = 0})) -- 这个月有多少天

	-- 这个月的 0点0分0秒
	ThreeWaysCache.starTime = nowTime - time.hour*60*60 - newMin*60 - newSecond  - (timeStr-1)*60*60*24
	-- 这个月的最后一天59分59秒
	ThreeWaysCache.endTime = ThreeWaysCache.starTime + dayAmount*60*60*24 -1

	if dayAmount - timeStr <= 3 then
		--是否是最后几天无限次数挑战
		ThreeWaysCache.isLastThreeDay = true 
	end	
end

function ThreeWaysCache.getLevelData(mould)
	-- for i,v in ipairs(ThreeWaysCache.allLevelInfo) do
	-- 	if v.mould == mould then
	-- 		return v
	-- 	end	
	-- end
	return ThreeWaysCache.allLevelInfo[mould]
end

function ThreeWaysCache.getMaxLevel()
	local data = table.clone(ThreeWaysCache.allLevelInfo)
	-- table.sort()
	local sort = {}
	for k,v in pairs(data) do
		for i_,v_ in ipairs(v) do
			table.insert(sort,v_)
		end
	end

	table.sort(sort,function ( a,b )
		if a.mould ~= b.mould then
			return a.mould > b.mould
		end
		if a.level ~= b.level then
			return a.level >b.level
		end		
	end)

	return sort[1]
end

function ThreeWaysCache.getBossMaxStar(mod)
	local data = table.clone(ThreeWaysCache.allLevelInfo[mod])
	-- table.sort()
	local sort = {}
    for k, v in pairs(data) do
        if v.is_boss == 1 then
            table.insert(sort, v)
        end
    end
	if next(sort) then
		table.sort(sort,function ( a,b )
			if a.boss_star ~= b.boss_star then
				return a.boss_star > b.boss_star
			end		
		end)

		return sort[1]
	else
		return 0
	end		
end

function ThreeWaysCache.getModLast(mould)
	if true then
		return ThreeWaysCache.info
	end
	local data = table.clone(ThreeWaysCache.allLevelInfo[mould])
	if not data or not next(data) then
		return ThreeWaysCache.info
	end	
	local sort = {}
	if not data or not next(data) then
		return ThreeWaysCache.info
	end	
	for k,v in pairs(data) do
		if v.is_boss == 0 then
			table.insert(sort,v)
		end	
	end

	table.sort(sort,function ( a,b )
		return a.create_time > b.create_time
	end)

	return sort[1]
end

function ThreeWaysCache.getPlayerPos(mould)
	if mould > #ThreeWaysCache.allLevelInfo then
		return 0,0
	end
	local data = table.clone(ThreeWaysCache.allLevelInfo[mould])
	if not next(data) then
		return 0,0
	end
	local maxLevel = {}
	for i=1,3 do
		maxLevel[i] = 0
		for p,q in ipairs(data) do
			if i == q.road and maxLevel[i] < q.level then
				maxLevel[i] = q.level
			end
		end
	end
	local level = 999
	local road = 0
	for i,v in ipairs(maxLevel) do
		if v < level then
			level = v
			road = i
		end
	end
	if level == 0 then
		road = 0
	end
	if maxLevel[1] == 4 and maxLevel[3] == 4 then
		road = 2
		level = maxLevel[2]
	end 
	if maxLevel[2] ~= 0 and maxLevel[2] ~= 4 then
		road = 2
		level = maxLevel[2]
	end 
	return road,level
end

function ThreeWaysCache.getStar(  )
	local boss = {}
	for k_,v_ in pairs(ThreeWaysCache.allLevelInfo) do
		for i,v in ipairs(v_) do
			if v.is_boss and v.is_boss == 1 then
				boss[v.boss_id] = boss[v.boss_id] or {}
				if  not boss[v.boss_id].boss_star then
					boss[v.boss_id] = v
				else	
					if boss[v.boss_id].boss_star < v.boss_star then
						boss[v.boss_id] = v
					end	
				end	
			end	
		end
		
	end
	local star = 0
	for k,v in pairs(boss) do
		star = star + v.boss_star
	end
	return star
end

function ThreeWaysCache.getCurr(mould,road,level,isboss)
	if not ThreeWaysCache.allLevelInfo[mould] then
		return nil
	end	
	local boss = {}
	for i,v in ipairs(ThreeWaysCache.allLevelInfo[mould]) do
		if isboss then
			if  v.is_boss == 1 then
				-- return v
				table.insert(boss,v)
			end	
		else	
			if  v.road == road and v.level == level then
				return v
			end
		end		
	end
	if next(boss) and isboss then
		table.sort(boss,function ( a,b )
			return a.boss_star > b.boss_star
		end)
		return boss[1]
	end	
end

function ThreeWaysCache.initRank(reader)
	ThreeWaysCache.rank = {}
	-- optional uint64		headframe			= 5;
	-- optional uint64		modelid				= 6;
	-- optional uint64		titelid				= 7;
	-- optional uint64		configid			= 8;
	-- optional uint64		lv					= 9;
	for i,v in ipairs(reader.rank_list) do
		local data = {}
		data.id = v.id
		data.playerid = v.playerid
		data.mould = v.mould
		data.road = v.road
		data.level = v.level
		data.difficulty = v.difficulty
		data.challenge_num = v.challenge_num
		data.boss_star_count = v.boss_star_count
		data.create_time = v.create_time
		data.update_time = v.update_time
		data.rank = i
		data.headframe = v.headframe
		data.modelid = v.modelid
		data.titelid = v.titelid
		data.configid = v.configid
		data.lv = v.lv
		data.name = v.name
		table.insert(ThreeWaysCache.rank,data)
	end
end

function ThreeWaysCache.onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_STONE_OCEAN_INFO_RESP then

		if reader.returncode == 0 then
			ThreeWaysCache.init(reader)
			local day = tonumber( g_tab("TAB_GlobleValue",10411,"Value"))
			local maxModul = tonumber( ThreeWaysCache.getMaxModul(ThreeWaysCache.info.difficulty).Module)
			if ThreeWaysCache.endTime - g_server_time - day * 24 * 3600 <= 0 and ThreeWaysCache.info.max_mould < maxModul and not ThreeWaysCache.HasOpen then
				local keys = GameUserDefault.getString('UIGo_notice_' .. g_player.id)
	            if keys == '' or tonumber(string.split(keys, '~')[2]) ~= tonumber(os.date("%j", g_server_time)) or string.split(keys, '~')[1] ~= 'true' then
	                g_openDlgWithName('UIGo')
	                ThreeWaysCache.HasOpen = true
	            end
	        end
			if not ThreeWaysCache.isreshAlldata then
				for i=1,10 do
					local reader2 = stone_pb.MSG_STONE_OCEAN_CHALLENGE_RECORD_REQ()
					reader2.mould = i
					NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ,reader2)
				end
			else
				ThreeWaysCache.isreshAlldata = false
				local reader2 = stone_pb.MSG_STONE_OCEAN_CHALLENGE_RECORD_REQ()
				reader2.mould = reader.info.mould
				NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ,reader2)
			end
		end	
	elseif 	msgid == msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RESP then
			NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_INFO_REQ)
			-- NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ)
	elseif msgid == msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_RESP	then
		if reader.returncode == 0 then
			ThreeWaysCache.initAllLevel(reader)
		end
	elseif msgid == msg_pb.MSGID_STONE_OCEAN_NEXT_MOULD_RESP then	
		ThreeWaysCache.isreshAlldata = true
		NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_INFO_REQ)
		if ThreeWaysCache.battleData.SupportID then
			ThreeWaysCache.selectSkill = {}
		end
		-- NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RECORD_REQ)
	elseif msgid == msg_pb.MSGID_STONE_OCEAN_RANK_RESP then
		if reader.returncode == 0 then
			ThreeWaysCache.initRank(reader)
		end		
	end	
end

function ThreeWaysCache.getMaxModul(diff)
	local maxData = nil
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanBoss")) do
		if v.Difficulty == diff then
			maxData = v
		end
	end
	return maxData
end

function ThreeWaysCache.reddota( )
    -- if ThreeWaysCache.isLastThreeDay then
    if not ThreeWaysCache.info.difficulty then
    	return
    end
    local maxModul = tonumber( ThreeWaysCache.getMaxModul(ThreeWaysCache.info.difficulty).Module)
    if next(ThreeWaysCache.info) and ThreeWaysCache.info.challenge_num > 0 and ThreeWaysCache.info.max_mould < maxModul then
		-- local reddotalive = GameUserDefault.getString('UIIsland'..'_'..'Panel_island_3'..'_'..g_player.id)
		-- local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
		-- if enters then
        --     return true
        -- else
        --     return false
		-- end
        return true
    end
    if ThreeWaysCache.reddotaShop() then
    	return true
    end
	-- else
	-- 	-- return ThreeWaysCache.info.challenge_num > 0
	-- end	
end

function ThreeWaysCache.reddotaShop()
	local reddotalive = GameUserDefault.getString('UIThreeWays'..'_'..'Button_shop'..'_'..g_player.id)
	local enters = reddotalive == '' or tonumber(os.date("%m",tonumber(string.split(reddotalive, '~')[3]))) ~= tonumber(os.date("%m",g_server_time))
	return enters
end

return ThreeWaysCache