local ContestCache = {}
ContestCache.meetings = {}
ContestCache.info = {}
ContestCache.info.self_way_num = {}
ContestCache.info.opp_way_num = {}
ContestCache.info.opp_serverid = 0
function ContestCache.initMeetingInfo(reader)
	ContestCache.meetings = {}
	for i,v in ipairs(reader.adventure) do
		local data = {}
		data.adventureid = v.adventureid
		data.happentime = v.happentime + g_init_zone_time
		data.awarded = v.awarded
		data.awardedtime = v.awardedtime + g_init_zone_time
		table.insert(ContestCache.meetings,data)
	end
end

function ContestCache.addMeetingInfo(reader)
	ContestCache.meetings = ContestCache.meetings or {}
	for i,v in ipairs(reader.adventure) do
		local data = {}
		data.adventureid = v.adventureid
		data.happentime = v.happentime + g_init_zone_time
		data.awarded = v.awarded 
		data.awardedtime = v.awardedtime + g_init_zone_time
		table.insert(ContestCache.meetings,data)
	end
end

function ContestCache.initInfo(reader)
	ContestCache.info.self_way_num =  {}
	ContestCache.info.opp_way_num  =  {}
	ContestCache.info.opp_serverid = reader.opp_serverid
	ContestCache.info.opp_servernick = reader.opp_servernick
	ContestCache.info.self_way 	   = reader.self_way
	ContestCache.info.stage 	   = reader.stage
	ContestCache.info.section 	   = reader.section
	ContestCache.info.enrolled     = reader.enrolled
	ContestCache.info.state     = reader.state -- 0 开在打 1 结束
	ContestCache.info.round        = reader.round
	ContestCache.info.sectiontime        = reader.sectiontime + g_init_zone_time
	ContestCache.info.guessmoney        = reader.guessmoney
	ContestCache.info.serverinstance         = reader.serverinstance 
	ContestCache.info.mynum         = reader.mynum 
	
	
	for i,v in ipairs(reader.self_way_num) do
		local num = v
		table.insert(ContestCache.info.self_way_num,num)
	end

	for i,v in ipairs(reader.opp_way_num) do
		local num = v
		table.insert(ContestCache.info.opp_way_num,num)
	end
end

function ContestCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_ADVENTURE_LIST_RESP then
		ContestCache.initMeetingInfo(reader)
	elseif msgId == msg_pb.MSGID_COMPET_ADVENTURE_AWARD_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(ContestCache.meetings) do
				v.awarded = 1
				v.awardedtime = g_server_time
			end
		end
	elseif msgId == msg_pb.MSGID_COMPET_INIT_RESP then
		if reader.returncode ~= 0 then
			ContestCache.isNotOpen = true
		end
		ContestCache.initInfo(reader)
	elseif msgId == msg_pb.MSG_COMPET_UPDATE_STAGE_RESP then
		ContestCache.info.stage = reader.stage
		dump(ContestCache.info)
	elseif msgId == msg_pb.MSGID_COMPET_SELECT_ROUND_RESP then
		if reader.returncode == 0 then
			ContestCache.info.self_way = reader.round
		end
	elseif msgId == msg_pb.MSGID_COMPET_ADVENTURE_RESP then
		ContestCache.addMeetingInfo(reader)
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_AWARD_RESP then
		if reader.returncode == 0 then
			ContestCache.info.guessmoney = reader.guessmoney
		end
	elseif msgId == msg_pb.MSGID_COMPET_UPDATE_SECTION_RESP then
		if ContestCache.info.round ~= reader.round then
			if g_manager:find("UIContestFight") then
				g_manager:find("UIContestFight"):reGetNetInfo()
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_INIT_REQ)
			g_need_guess_push = true

			local ui = g_manager:find("UIContestFightGuess")
			if ui and ui.guessInfo then
				ui.guessInfo.guessed = 0
				ui.guessInfo.guessid = 0
			end
			
			g_manager:showReddot("")
		end
		
		ContestCache.info.round = reader.round
		ContestCache.info.section = reader.section
		ContestCache.info.sectiontime = reader.sectime + g_init_zone_time
		if ContestCache.info.section ~= 1 then
			g_need_guess_push = false
		end
		local needLv = g_tab("TAB_GlobleValue",10215,"Value")
		local openDay = g_tab("TAB_GlobleValue",10216,"Value")
		if g_player.lv >= needLv and g_player.svropenday >= openDay and ContestCache.info.section == 1 and not g_manager:find("UIContest") and ContestCache.info.opp_serverid ~= 0 then
			g_openDlgWithName("UIContestTip",DlgManager._tips)
		end
		
	elseif msgId == msg_pb.MSGID_COMPET_GUESS_RESP then
		if reader.returncode == 0 then
			ContestCache.info.guessmoney = reader.guessmoney
		end
	elseif msgId == msg_pb.MSGID_COMPET_CLOSED_RESP then
		ContestCache.info.state = 1
	end
end

function ContestCache.getcurState()
	local time = g_server_time 
	local week = tonumber(os.date("%w",time))
	if week == 0 then
		week = 7
	end

	local nowStateData = {}
	local second = tonumber(os.date("%S",time))
    local hour = tonumber(os.date("%H",time))
    local minute = tonumber(os.date("%M",time))

    local nowSecond = second + hour*60*60 + minute*60 + (week-1)*24*60*60

    local datas = g_tabSrc("TAB_UnrealDistance")
    table.sort( datas, function (a,b)
    	return a.id < b.id
    end)
    local leaves = 0
    local allTime5 = 0
    local leaveTime5 = 0
	for i,v in ipairs(datas) do
		local StartTime = v.StartTime
		local week = math.floor(StartTime/10000) - 1
		local h = math.floor(StartTime/100) %100
		local m = StartTime%100
		local nowStartS = week*24*60*60 + h*60*60 + m*60
		local nextStartS = 0
		if datas[i+1] then
			local sweek = math.floor(datas[i+1].StartTime/10000) - 1
			local sh = math.floor(datas[i+1].StartTime/100) %100
			local sm = datas[i+1].StartTime%100
			nextStartS = sweek*24*60*60 + sh*60*60 + sm*60
		else
			nextStartS = 7*24*60*60
		end
		if nowSecond >= nowStartS and nowSecond <= nextStartS then
			nowStateData = v
		end

	end
	return nowStateData
end

--奇遇
function ContestCache.haveReward()
	local nowStateData = ContestCache.getcurState()
	if ContestCache.info.enrolled == 1 and (nowStateData.id == 5 or nowStateData.id == 6)  then
		for i,v in ipairs(ContestCache.meetings) do
			if v.awarded == 0 then
				return true
			end
		end
	end
end

function ContestCache.allPush()
	if ContestCache.haveReward() then
		return true
	end
	if ContestCache.signPush() then
		return true
	end
	if ContestCache.setTeamPush() then
		return true
	end
	if ContestCache.achievePush() then
		return true
	end
	if ContestCache.guessPush() then
		return true
	end

	if ContestCache.shopReddot() then
		return true
	end	
end

--报名
function ContestCache.signPush( ... )
	if not ContestCache.info.stage then
		return
	end
	if g_player.lv >= g_tab("TAB_GlobleValue",10215,"Value") and g_player.svropenday > g_tab("TAB_GlobleValue",10216,"Value") then	
		if ContestCache.info.enrolled == 0 and ContestCache.info.stage == 2 then
			return true
		end		
	end
end
--准备 排出队伍
function ContestCache.setTeamPush( ... )
	if not ContestCache.info.stage then
		return
	end
	if not ContestCache.info.enrolled or ContestCache.info.enrolled == 0 or ContestCache.info.opp_serverid == 0 then
		return
	end
	if g_player.lv >= g_tab("TAB_GlobleValue",10215,"Value") and g_player.svropenday > g_tab("TAB_GlobleValue",10216,"Value") then	
		if ContestCache.info.stage == 4 and ContestCache.info.self_way == 0 then
			return true
		end
	end
end
--成就
function ContestCache.achievePush( ... )
	if not MissionCache.contest then
		return
	end
	for i,v in ipairs(MissionCache.contest) do
		local taskData = g_tab("TAB_UnrealAchievement",v.configid)
		if v.progress >= taskData.Progress and v.status == 0 then
			return true
		end
	end
end

-- 成就 个人
function ContestCache.personPush( ... )
	for i,v in ipairs(MissionCache.contest) do
		local taskData = g_tab("TAB_UnrealAchievement",v.configid)
		if taskData.GroupiD == 1 then
			if v.progress >= taskData.Progress and v.status == 0 then
				return true
			end
		end
	end
end

-- 成就 团队
function ContestCache.teamPush( ... )
	for i,v in ipairs(MissionCache.contest) do
		local taskData = g_tab("TAB_UnrealAchievement",v.configid)
		if taskData.GroupiD == 2 then
			if v.progress >= taskData.Progress and v.status == 0 then
				return true
			end
		end
	end
end

function ContestCache.guessPush()
	if ContestCache.info and ContestCache.info.section == 1 and g_need_guess_push and ContestCache.info.opp_serverid ~= 0 then
		return true
	end
end

function ContestCache.shopReddot()
	-- 每周五上线红点
	local isShow = true
	local reddotalive = GameUserDefault.getString('UIContest'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
	-- local enters = reddotalive == '' or  g_player.entertimes == 1
 --    local week = os.date("%w",g_server_time)
 --    if  enters and tonumber(week) == 5  then
	--     return true
	-- end
	local enters = reddotalive == ''  
	if not enters and g_checkOneDay then
		enters = g_checkOneDay(tonumber(string.split(reddotalive, '~')[3])) 
		if enters then
			return false
		end	
	end	
	local week = os.date("%w",g_server_time)
	if enters then
		isShow = true
	end
	if  tonumber(week) ~= 5  then
	    isShow = false
	end

	return isShow
end

return ContestCache