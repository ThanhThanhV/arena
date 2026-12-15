local TeamCache = {}

TeamCache.TeamList = {}
TeamCache.InviteList = {}
TeamCache.RequestList = {}
TeamCache.ranklist = {}
TeamCache.myTeamInfo = {}
TeamCache.myTeamInfo.id = 0
TeamCache.myTeamInfo.score = 0
TeamCache.myTeamInfo.trusteeship = 0
TeamCache.myTeamInfo.championid = 0
TeamCache.myTeamInfo.ackcount = 0
TeamCache.myTeamInfo.fightcount = 0
TeamCache.rank = 0
TeamCache.myTeamInfo.member = {}
TeamCache.myTeamInfo.name = ""
g_team_can_ready = true
function TeamCache.teamReader(v)
	local data = {}
	data.id = v.id
	data.name = v.name
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        data.name = g_name_decode(v.name)
    end	
	data.verify = v.verify 
	data.needlv = v.needlv
	data.needpower = v.needpower
	data.restoretime = v.restoretime
	data.fightcount = v.fightcount
	data.trusteeship = v.trusteeship
	data.championid = v.championid
	data.signup = v.signup
	data.ackcount = v.ackcount
	data.line = {}
	data.line.hideid = v.line.hideid
	data.line.playerid = {}
	for k,m in ipairs(v.line.playerid) do
		table.insert(data.line.playerid,m)
	end
	
	data.member = {}
	for k,m in ipairs(v.member) do
		local t = {}
		t.actor = TeamCache.memberReader(m.actor)
		t.linepos = m.linepos
			
		t.hero = {}
		for i,p in ipairs(m.hero) do
			table.insert(t.hero,HeroCache.copyReaderData(p))
		end
		t.item = {}
		for i,p in ipairs(m.item) do
			table.insert(t.item,ItemCache.newReaderData(p))
		end
		if m.reliefer and m.reliefer.configid > 0 then
			t.reliefer = HeroCache.copyReaderData(m.reliefer)
		end
		t.lineup = m.lineup
		t.artifact = m.artifact
		t.status = m.status
		t.beating = m.beating
		t.ftype = m.ftype


	-- 	optional Actor     actor    = 1;

	-- optional uint32    linepos  = 2;

	-- repeated hero.Hero	hero	= 3;

	-- repeated item.Item	item	= 4;

	-- optional lineup.Lineup lineup       = 5;

	-- optional artifact.Artifact artifact = 6;
		table.insert(data.member,t)
	end
	-- dump(data)
	return data
end

function TeamCache.memberReader(m)
	local t = {}
	t.playerid = m.playerid
	t.name = m.name
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        t.name = g_name_decode(m.name)
    end	
	t.lv = m.lv
	t.power = m.power
	t.headid = m.headid
	t.frameid = m.frameid
	t.modelid = m.modelid
	t.title = m.title
	t.hidden = m.hidden
	return t
end

function TeamCache.initInviteList(reader)
	TeamCache.InviteList = {}
	for i,v in ipairs(reader.invite) do
		local data = {}
		data.team = TeamCache.teamReader(v.team)
		data.id = v.id 
		table.insert(TeamCache.InviteList,data)
	end
end


function TeamCache.initTeamList(reader)
	TeamCache.TeamList = {}
	for i,v in ipairs(reader.team) do
		local data = TeamCache.teamReader(v)
		table.insert(TeamCache.TeamList,data)
	end
end

function TeamCache.initMyTeamInfo(reader)
	local team =  TeamCache.teamReader(reader.team)
	TeamCache.myTeamInfo = team
end

function TeamCache.updateMyTeamInfo(reader)
	local team =  TeamCache.teamReader(reader.team)
	local score = TeamCache.myTeamInfo.score or 0
	TeamCache.myTeamInfo = team
	TeamCache.myTeamInfo.score = score
end


function TeamCache.deleteMyTeamInfo()
	TeamCache.myTeamInfo.id = 0
	TeamCache.myTeamInfo.member = {}
	TeamCache.myTeamInfo.championid = 0
	TeamCache.myTeamInfo.signup = 0
end

function TeamCache.initRankInfo(reader)
	TeamCache.ranklist = {}
	for i,v in ipairs(reader.ranklist) do
		local data = {}
		data.rank = v.rank
		data.score = v.score
		data.serverid = v.serverid
		data.servername = v.servername
		data.teamname = v.teamname
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
	        data.teamname = g_name_decode(v.teamname)
	    end	
		data.power = v.power
		data.captainid = v.captainid
		data.teamid = v.teamid
		data.instance = v.instance
		data.servernick = v.servernick
		data.teamlist = {}

		for k,m in ipairs(v.teamlist) do
			local t = {}
			t.actor = TeamCache.memberReader(m.actor)
			t.linepos = m.linepos
			-- repeated hero.Hero	hero	= 3;

			-- repeated item.Item	item	= 4;
			table.insert(data.teamlist,t)
			if g_player.id == t.actor.playerid then
				TeamCache.myTeamInfo.score = v.score
			end
		end
		table.insert(TeamCache.ranklist,data)
	end
end


function TeamCache.initRequestList(reader)
	TeamCache.RequestList = {}
	for i,v in ipairs(reader.request) do
		local data = {}
		data.actor = TeamCache.memberReader(v.actor.actor)
		data.linepos = v.linepos
			
		data.hero = {}
		for o,p in ipairs(v.actor.hero) do
			table.insert(data.hero,HeroCache.copyReaderData(p))
		end
		data.item = {}
		for o,p in ipairs(v.actor.item) do
			table.insert(data.item,ItemCache.newReaderData(p))
		end
		if v.actor.reliefer and v.actor.reliefer.configid > 0 then
			data.reliefer = HeroCache.copyReaderData(v.actor.reliefer)
		end
		data.id = v.id 
		table.insert(TeamCache.RequestList,data)
	end
end

function TeamCache.addRequestList(reader)
	local v = reader.request
	local data = {}
	data.actor = TeamCache.memberReader(v.actor.actor)
	data.linepos = v.linepos
		
	data.hero = {}
	for o,p in ipairs(v.actor.hero) do
		table.insert(data.hero,HeroCache.copyReaderData(p))
	end
	data.item = {}
	for o,p in ipairs(v.actor.item) do
		table.insert(data.item,ItemCache.newReaderData(p))
	end
	if v.actor.reliefer and v.actor.reliefer.configid > 0 then
		data.reliefer = HeroCache.copyReaderData(v.actor.reliefer)
	end
	data.id = v.id 

	table.insert(TeamCache.RequestList,data)
end

function TeamCache.removeRequestList(reader)
	local index = 0
	for i,v in ipairs(TeamCache.RequestList) do
		if reader.requestid == v.id then
			index = i
		end
	end
	if index ~= 0 then
		table.remove(TeamCache.RequestList,index)
	end
end

function TeamCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TEAM_LIST_RESP then
		TeamCache.initTeamList(reader)
	elseif msgId == msg_pb.MSGID_TEAM_INVITE_LIST_RESP then
		TeamCache.initInviteList(reader)
	elseif msgId == msg_pb.MSGID_TEAM_REQUEST_LIST_RESP then
		if reader.teamid ~= 0 then
			TeamCache.initRequestList(reader)
		end
	elseif msgId == msg_pb.MSGID_TEAM_CREATE_INVITE_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_INVITE_LIST_REQ)
	elseif msgId == msg_pb.MSGID_TEAM_CREATE_REQUEST_RESP then
		local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
 		reader.teamid = 0
  		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)

  		local reader = team_pb.MSG_TEAM_REQUEST_LIST_REQ()
 		reader.teamid = 1
  		NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_REQUEST_LIST_REQ,reader)
	elseif msgId == msg_pb.MSGID_TEAM_DELETE_REQUEST_RESP then
		TeamCache.removeRequestList(reader)
	elseif msgId == msg_pb.MSGID_TEAM_ENTER_RESP then
		TeamCache.initMyTeamInfo(reader)
	elseif msgId == msg_pb.MSGID_TEAM_EXIT_RESP then
		TeamCache.deleteMyTeamInfo()
	elseif msgId == msg_pb.MSGID_TEAM_UPDATE_RESP then
		TeamCache.updateMyTeamInfo(reader)
	elseif msgId == msg_pb.MSGID_TEAM_CREATE_RESP then
		TeamCache.initMyTeamInfo(reader)
	elseif msgId == msg_pb.MSGID_TEAM_OPEN_RESP then
		if reader.returncode == 0 then
			TeamCache.initMyTeamInfo(reader)
			TeamCache.initRankInfo(reader)
			-- TeamCache.fightcount = reader.fightcount -- 领箱子
			TeamCache.rewardmark = reader.rewardmark
			TeamCache.rank = reader.rank
			TeamCache.lastCheerBoxReceive = reader.lastCheerBoxReceive
		end
	elseif msgId == msg_pb.MSGID_TEAM_QUIT_RESP then
		TeamCache.deleteMyTeamInfo()
	elseif msgId == msg_pb.MSGID_TEAM_SCOREUPDATE_RESP then
		TeamCache.myTeamInfo.score = reader.score
		TeamCache.rank = reader.rank
	end
end


function TeamCache.allPush()
	if g_player.lv < g_tab("TAB_GlobleValue",10166,"Value") then
		return
	end

	if g_player.svropenday > g_tab("TAB_GlobleValue",10167,"Value") then
	else
		return
	end
	
	if TeamCache.teamDatingPush() then
		return true
	end

	if TeamCache.reportPush() then
		return true
	end
	if TeamCache.haveRewardPush() then
		return true
	end
	if TeamCache.canFightPush() then
		return true
	end
end

function TeamCache.canTeamTogether()
	local week = tonumber(os.date("%w",g_server_time))
	if TeamCache.myTeamInfo.id == 0 and (week >= 5 or week ==0 ) then
		return true
	end
end

function TeamCache.requestPush()
	if TeamCache.myTeamInfo.id ~= 0 and TeamCache.myTeamInfo.member and #TeamCache.myTeamInfo.member < 3 and TeamCache.RequestList and #TeamCache.RequestList > 0 and TeamCache.myTeamInfo.championid == g_player.id then
		return true
	end
end

function TeamCache.invitePush()
	if TeamCache.myTeamInfo.id == 0 and TeamCache.myTeamInfo.signup and TeamCache.myTeamInfo.signup == 0 and TeamCache.InviteList and #TeamCache.InviteList > 0 and TeamCache.canTeamTogether() then
		for i,v in ipairs(TeamCache.InviteList ) do
			if #v.team.member < 3 then
				return true
			end
		end
	end
end

function TeamCache.reportPush()
	if TeamCache.myTeamInfo.signup and TeamCache.myTeamInfo.signup == 1 and TeamCache.myTeamInfo.member then
		for i,v in ipairs(TeamCache.myTeamInfo.member) do
			if v.actor.playerid == g_player.id then
				if v.beating == 1 then
					return true
				end
			end
		end
	end
end

function TeamCache.haveRewardPush()
	if not TeamCache.rewardmark then
		return
	end
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_GroupReward")) do
		if v.Type == 1 then
			table.insert(data,v)
		end
	end
	
	for i,v in ipairs(data) do
		if TeamCache.myTeamInfo.ackcount >= v.u_Param[1] and not g_isFinishByIndex(TeamCache.rewardmark,i) then
			return true
		end
	end
end

function TeamCache.canFightPush()
	if TeamCache.myTeamInfo.id == 0 then
		return
	end
	if not TeamCache.myTeamInfo.fightcount then
		return 
	end
	if TeamCache.myTeamInfo.signup == 0 then
		return
	end


	local closeTimeSec = g_tab("TAB_GlobleValue",10193,"Value")*60

	-- self.openTimeDay = g_tab("TAB_GlobleValue",10194,"Value")
	local openTimeSec = g_tab("TAB_GlobleValue",10195,"Value")*60*60 + (g_tab("TAB_GlobleValue",10194,"Value") - 1)*24*60*60

	-- local fightTimeDay = g_tab("TAB_GlobleValue",10196,"Value")
	local fightTimeSec = g_tab("TAB_GlobleValue",10197,"Value")*60*60 + (g_tab("TAB_GlobleValue",10196,"Value") -1)*24*60*60

	-- local rewardTimeDay = g_tab("TAB_GlobleValue",10198,"Value")
	local rewardTimeSec = g_tab("TAB_GlobleValue",10199,"Value")*60*60 + (g_tab("TAB_GlobleValue",10198,"Value")-1)*24*60*60

	local week = tonumber(os.date("%w",g_server_time))
	if week == 0 then
		week = 7
	end

	local second = tonumber(os.date("%S",g_server_time))
    local hour = tonumber(os.date("%H",g_server_time))
    local minute = tonumber(os.date("%M",g_server_time))
    
	local s = second + hour*60*60 + minute*60 + (week-1)*24*60*60

 	local state = 0
	if s >= closeTimeSec and s < openTimeSec then -- 休战期
		state = 1
	elseif s >= openTimeSec and s < fightTimeSec then -- 组队
		state = 2
	elseif s >= fightTimeSec and s < rewardTimeSec then -- 战斗
		state = 3
	else -- 结算
		state = 4 
		
	end

	if state ~= 3 then
		return
	end

	if TeamCache.myTeamInfo.championid == g_player.id or TeamCache.myTeamInfo.trusteeship == 1 then
		local leavecount = g_tab("TAB_GlobleValue",10190,"Value") - TeamCache.myTeamInfo.fightcount
		if leavecount > 0 then
			return true
		end
	end
end

function TeamCache.teamDatingPush()
	if g_player.lv < g_tab("TAB_GlobleValue",10166,"Value") then
		return
	end

	if g_player.svropenday > g_tab("TAB_GlobleValue",10167,"Value") then
	else
		return
	end

	if TeamCache.requestPush() then
		return true
	end
	if TeamCache.invitePush() then
		return true
	end
	if TeamCache.canTeamTogether() then
		return true
	end

	-- if TeamCache.shopReddot() then
	-- 	return true
	-- end	
end

function TeamCache.shopReddot()
	-- 每周五上线红点
	local isShow = true
	local reddotalive = GameUserDefault.getString('UIHeroRaceMain'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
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
return TeamCache