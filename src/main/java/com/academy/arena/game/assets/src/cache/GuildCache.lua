local GuildCache = {}

GuildCache.guildList = {}
GuildCache.myGuildData = {}
GuildCache.myGuildData.curLevel = 1
GuildCache.myRequestId = {}
GuildCache.myGuildData.id = 0
GuildCache.myGuildData.lv = 0
GuildCache.redPackData = {}
GuildCache.guildSkill = {}
GuildCache.activeData = {}
GuildCache.resetcount = {}
GuildCache.levelLog = {}
GuildCache.monday = 0
GuildCache.wboosplayer = {}
GuildCache.wboosinfo = {}
GuildCache.wboosState = 0
GuildCache.wboosdropbox = {}
GuildCache.wboostoldemage = 0
GuildCache.wbooscurdemage = 0
function GuildCache.initData(reader)
	GuildCache.guildList = {}
	GuildCache.myGuildData.curLevel = reader.levelid --当前副本进度  levelid 
	GuildCache.myGuildData.boxreward = reader.boxreward
	GuildCache.myGuildData.exitcount = reader.exitcount
	for i,faction in ipairs(reader.faction) do
		local data = {}
		data.id				= faction.id			  --帮会ID
		data.name			= faction.name		  --帮会名字	
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
	        data.name = g_name_decode(faction.name)
	    end
		data.lv				= faction.lv			  --帮会等级
		data.power			= faction.power		  --帮会战力
		data.grade			= faction.grade		  --帮会段位
		data.needlv			= faction.needlv		  --入帮等级
		data.icon			= faction.icon		  --入帮图标
		data.notice			= faction.notice		  --帮会公告
		data.enlist			= faction.enlist		  --帮会招募
		data.max_member		= faction.max_member	  --成员上限
		data.curr_member	= faction.curr_member  --当前成员数量
		data.chairmanid		= faction.chairmanid	  --帮主ID
		data.chairmanname	= faction.chairmanname  --帮主名字
		data.enliven		= faction.enliven  --公会活跃度
		data.verify			= faction.verify  --审核
		data.impeach_time	= faction.impeach_time  --弹劾时间
		data.exp 			= faction.exp --帮会经验
		data.buy_level 		= faction.buy_level --已购买帮会副本挑战次数
		data.score 			= faction.score -- 积分
		data.rank 			= faction.rank -- 排名
		data.enroll 		= faction.enroll -- 是否报名 0 没有 1 报名了
		data.enemyid 		= faction.enemyid -- 敌方帮会战id
		data.needpower 		= faction.needpower --需要战力
		data.donate 		= faction.donate --公会捐献
		table.insert(GuildCache.guildList,data)
	end

	table.sort( GuildCache.guildList,function (a,b)
		return a.lv > b.lv
	end)

	GuildCache.myRequestId = {}
	for i,v in ipairs(reader.requested) do
		table.insert(GuildCache.myRequestId,v)
	end
end

function GuildCache.initRedPackData(reader)
	GuildCache.redPackData = {}
	for i,v in ipairs(reader.envelope) do
		local data = {}
		data.id = v.id
		data.configid = v.configid
		data.maxNum = g_tab("TAB_GuildRedEnvelope",v.configid,"Issued")
		data.playerid = v.playerid
		data.playername = v.playername
	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
		    data.playername = g_name_decode(v.playername)
		end
		data.headframe = v.headframe
		data.headid = v.headid
		data.authority = v.authority
		data.create_time = v.create_time
		if g_tab("TAB_GuildRedEnvelope",v.configid,"CountDown") then
			data.endTime = v.create_time + g_tab("TAB_GuildRedEnvelope",v.configid,"CountDown")
		else
			data.endTime = v.create_time
		end
		data.member = {}
		data.isrob = false
		data.robSort = 0

		for k,m in ipairs(v.member) do
			local mem = {}
			mem.id = m.id
			mem.name = m.name
		    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
		        mem.name = g_name_decode(m.name)
		    end
			mem.authority = m.authority
			mem.headframe = m.headframe
			mem.headid = m.headid
			mem.num = m.num
			mem.create_time = m.create_time
			table.insert(data.member,mem)
			if m.id == g_player.id then
				data.isrob = true
				data.robSort = 1
			end
		end

		if #data.member == data.maxNum then
			data.robSort = 2
		end
		if data.endTime <= g_server_time then
		else
			table.insert(GuildCache.redPackData,data)
		end
	end
end

function GuildCache.updateRedPackData(reader)
	local v = reader.envelope
	local isUpdate = false
	for i,data in ipairs(GuildCache.redPackData) do
		if data.id == v.id then
			isUpdate = true
			data.id = v.id
			data.configid = v.configid
			data.maxNum = g_tab("TAB_GuildRedEnvelope",v.configid,"Issued")
			data.playerid = v.playerid
			data.playername = v.playername
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
		        data.playername = g_name_decode(v.playername)
		    end
			data.headframe = v.headframe
			data.headid = v.headid
			data.authority = v.authority
			data.create_time = v.create_time
			data.endTime = v.create_time + g_tab("TAB_GuildRedEnvelope",v.configid,"CountDown")
			data.member = {}
			data.isrob = false
			data.robSort = 0

			for k,m in ipairs(v.member) do
				local mem = {}
				mem.id = m.id
				mem.name = m.name
			    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
			        mem.name = g_name_decode(m.name)
			    end
				mem.authority = m.authority
				mem.headframe = m.headframe
				mem.headid = m.headid
				mem.num = m.num
				mem.create_time = m.create_time
				table.insert(data.member,mem)
				if m.id == g_player.id then
					data.isrob = true
					data.robSort = 1
				end
			end

			if #data.member == data.maxNum then
				data.robSort = 2
			end
		end
	end

	if not isUpdate then
		local data = {}
		data.id = v.id
		data.configid = v.configid
		data.maxNum = g_tab("TAB_GuildRedEnvelope",v.configid,"Issued")
		data.playerid = v.playerid
		data.playername = v.playername
	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
	        data.playername = g_name_decode(v.playername)
	    end
		data.headframe = v.headframe
		data.headid = v.headid
		data.authority = v.authority
		data.create_time = v.create_time
		data.endTime = v.create_time + g_tab("TAB_GuildRedEnvelope",v.configid,"CountDown")
		data.member = {}
		data.isrob = false
		data.robSort = 0

		for k,m in ipairs(v.member) do
			local mem = {}
			mem.id = m.id
			mem.name = m.name
		    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
		        mem.name = g_name_decode(m.name)
		    end
			mem.authority = m.authority
			mem.headframe = m.headframe
			mem.headid = m.headid
			mem.num = m.num
			mem.create_time = m.create_time
			table.insert(data.member,mem)
			if m.id == g_player.id then
				data.isrob = true
				data.robSort = 1
			end
		end
		if #data.member == data.maxNum then
			data.robSort = 2
		end
		if data.endTime <= g_server_time then
		else
			table.insert(GuildCache.redPackData,data)
		end
	end
	-- reader.envelope
end

function GuildCache.initGuildLevel(reader)
	GuildCache.myGuildData.GuildCopy = {} --init联盟副本数据
	GuildCache.myGuildData.buycount = reader.buycount --购买次数
	GuildCache.myGuildData.count = reader.count --剩余次数
	GuildCache.myGuildData.addcount = reader.addcount --攻击增加
	GuildCache.myGuildData.endtime = reader.endtime

 	for k,level in ipairs(reader.level) do
 		local levelData = {}
 		levelData.levelid = level.levelid
 		levelData.loglist = {}
 		for k_,log in ipairs(level.loglist) do
 			local logData = {}
			logData.battleid 		= log.battleid
			logData.factionid		= log.factionid
			logData.levelid 		= log.levelid
			logData.bossid 		= log.bossid
			logData.playerid 		= log.playerid
			logData.headid 		= log.headid
			logData.headframe 	= log.headframe
			logData.modelid 		= log.modelid
			logData.lv 			= log.lv
			logData.power 		= log.power
			logData.praise 		= log.praise
			logData.note 			= {}
			if level.note ~= nil then
				logData.note.id 		= log.note.id
				logData.note.configid 	= log.note.configid
				logData.note.hurt 		= log.note.hurt
				logData.note.cure 		= log.note.cure
				logData.note.star 		= log.note.star
				logData.note.advancelv 	= log.note.advancelv
				logData.note.position 	= log.note.position
				logData.note.skinid 	= log.note.skinid
				logData.note.atk 		= log.note.atk
				logData.note.wtype 		= log.note.wtype
				logData.note.lv 		= log.note.lv
			end
			logData.hurt 			= log.hurt
			logData.hurtsum 		= log.hurtsum
			table.insert(levelData.loglist, logData)
 		end
		table.insert(GuildCache.myGuildData.GuildCopy, levelData)
	end
end

function GuildCache.guildLevelLog(reader)
	for k,level in ipairs(reader.level) do
		GuildCache.levelLog[level.levelid] = level
	end
end

function GuildCache.initMember(reader)
	GuildCache.myGuildData.member = {}
	for k,member in ipairs(reader.member) do
		local memberData = {}
		memberData.playerid		= member.playerid	-- 玩家ID
		memberData.name			= member.name		-- 名字
	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
	        memberData.name = g_name_decode(member.name)
	    end
		memberData.lv			= member.lv		-- 等级
		memberData.authority	= member.authority-- 职位  1大众 2副会长 3会长
		memberData.configid		= member.configid-- 
		memberData.off_time		= member.off_time	-- 下线时间(0代表在线 非0不在线)
		memberData.enliven 		= member.enliven
		memberData.battle_power = member.battle_power
		memberData.headframe = member.headframe
		memberData.todaydonate = member.todaydonate
		memberData.alldonate = member.alldonate
		memberData.activelv = member.activelv
		table.insert(GuildCache.myGuildData.member,memberData)
	end
end

function GuildCache.initMyData(reader)
	GuildCache.myGuildData = GuildCache.myGuildData or {}
	local faction = reader.faction
	GuildCache.myGuildData.id				= faction.id			  --帮会ID
	GuildCache.myGuildData.name			= g_name_decode(faction.name) 		  --帮会名字	
	GuildCache.myGuildData.lv				= faction.lv			  --帮会等级
	GuildCache.myGuildData.power			= faction.power		  --帮会战力
	GuildCache.myGuildData.grade			= faction.grade		  --帮会段位
	GuildCache.myGuildData.needlv			= faction.needlv		  --入帮等级
	GuildCache.myGuildData.icon			= faction.icon		  --入帮图标
	GuildCache.myGuildData.notice			=g_decodeURI(faction.notice) 		  --帮会公告
	GuildCache.myGuildData.enlist			= faction.enlist		  --帮会招募
	GuildCache.myGuildData.max_member		= faction.max_member	  --成员上限
	GuildCache.myGuildData.curr_member	= faction.curr_member  --当前成员数量
	GuildCache.myGuildData.chairmanid		= faction.chairmanid	  --帮主ID
	GuildCache.myGuildData.chairmanname	= g_name_decode(faction.chairmanname)  --帮主名字
	GuildCache.myGuildData.enliven		= faction.enliven  --公会活跃度
	GuildCache.myGuildData.verify			= faction.verify  --审核
	GuildCache.myGuildData.impeach_time	= faction.impeach_time  --弹劾时间
	GuildCache.myGuildData.authority = GuildCache.myGuildData.authority -- 职务 1大众 2副会长 3会长
	GuildCache.myGuildData.buyLevel =faction.buy_level --//已购买帮会副本挑战次数
	GuildCache.myGuildData.exp = faction.exp
	GuildCache.myGuildData.score = faction.score -- 积分
	GuildCache.myGuildData.rank = faction.rank -- 排名
	GuildCache.myGuildData.enroll = faction.enroll -- 是否报名 0 没有 1 报名了
	GuildCache.myGuildData.enemyid = faction.enemyid -- 敌方id

	GuildCache.myGuildData.donate = faction.donate --公会捐献
	GuildCache.myGuildData.needpower = faction.needpower --需要战力
	
end

function GuildCache.initRequest(reader)
	GuildCache.myGuildData.request = {}
	for k,request in ipairs(reader.request) do
		local requestData = {}
		requestData.id			= request.id		
		requestData.applyerid	= request.applyerid
		requestData.name		= request.name	
	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
	        requestData.name = g_name_decode(request.name)
	    end
		requestData.lv			= request.lv	
		requestData.configid 	= request.configid
		requestData.enliven 	=  request.enliven
		requestData.power       =  request.power
		requestData.headframe = request.headframe
		table.insert(GuildCache.myGuildData.request,requestData)
	end
end

function GuildCache.initGuildLog(_log)
	GuildCache.myGuildData = GuildCache.myGuildData or {}
	GuildCache.myGuildData.log = {}
	for k,log in ipairs(_log) do
		local logData = {}
		logData.log			= log.log
		logData.create_time	= log.create_time
		logData.type = log.log_type  --日志类型
		table.insert(GuildCache.myGuildData.log,logData)
	end
end

function GuildCache.initActive(reader)
	GuildCache.activeData = GuildCache.activeData or {}
	GuildCache.activeData.totalactive = reader.totalactive  --个人活跃
	GuildCache.activeData.dayactive =   reader.dayactive 	--日活跃
	GuildCache.activeData.weekactive = reader.weekactive 	--周活跃
	GuildCache.activeData.activelv = reader.activelv        --活跃等级
	GuildCache.activeData.tasklist = {} --任务

	for i,v in ipairs(reader.tasklist) do
		local data = {}
		data.id = v.id
		data.progress = v.progress
		table.insert(GuildCache.activeData.tasklist,data)
	end
end

function GuildCache.updateMyData(reader)
	local faction = reader.faction
	GuildCache.myGuildData.id				= faction.id			  --帮会ID
	GuildCache.myGuildData.name			= faction.name		  --帮会名字	
	GuildCache.myGuildData.lv				= faction.lv			  --帮会等级
	GuildCache.myGuildData.power			= faction.power		  --帮会战力
	GuildCache.myGuildData.grade			= faction.grade		  --帮会段位
	GuildCache.myGuildData.needlv			= faction.needlv		  --入帮等级
	GuildCache.myGuildData.icon			= faction.icon		  --入帮图标
	GuildCache.myGuildData.notice			= faction.notice		  --帮会公告
	GuildCache.myGuildData.enlist			= faction.enlist		  --帮会招募
	GuildCache.myGuildData.max_member		= faction.max_member	  --成员上限
	GuildCache.myGuildData.curr_member	= faction.curr_member  --当前成员数量
	GuildCache.myGuildData.chairmanid		= faction.chairmanid	  --帮主ID
	GuildCache.myGuildData.chairmanname	= faction.chairmanname  --帮主名字
	GuildCache.myGuildData.enliven	= faction.enliven  --公会活跃度
	GuildCache.myGuildData.verify			= faction.verify  --审核
	GuildCache.myGuildData.impeach_time	= faction.impeach_time  --弹劾时间
	GuildCache.myGuildData.exp = faction.exp
	GuildCache.myGuildData.buyLevel =faction.buy_level --//已购买帮会副本挑战次数
	GuildCache.myGuildData.score = faction.score -- 积分
	GuildCache.myGuildData.rank = faction.rank -- 排名
	GuildCache.myGuildData.enroll = faction.enroll -- 是否报名 0 没有 1 报名了
	GuildCache.myGuildData.enemyid = faction.enemyid -- 敌方id

	GuildCache.myGuildData.donate = faction.donate --公会捐献
	GuildCache.myGuildData.needpower = faction.needpower --需要战力
	
	-- dump(GuildCache.myGuildData,"1")
end

function GuildCache.addMember(reader)
	GuildCache.myGuildData.member = GuildCache.myGuildData.member or {}
	for i,v in ipairs(GuildCache.myGuildData.member) do
		if v.playerid == reader.member.playerid then
			return
		end
	end
	local member = reader.member
	local memberData = {}
	memberData.playerid		= member.playerid	-- 玩家ID
	memberData.name			= member.name		-- 名字
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
        memberData.name = g_name_decode(member.name)
    end
	memberData.lv			= member.lv		-- 等级
	memberData.authority	= member.authority-- 职位
	memberData.configid		= member.configid-- 
	memberData.off_time		= member.off_time	-- 下线时间(0代表在线 非0不在线)
	memberData.enliven		= member.enliven
	memberData.battle_power = member.battle_power
	memberData.headframe = member.headframe
	memberData.todaydonate = member.todaydonate
	memberData.alldonate = member.alldonate
	memberData.activelv = member.activelv
	table.insert(GuildCache.myGuildData.member,memberData)
	-- dump(GuildCache.myGuildData,"2")
end

function GuildCache.getMemberPos(playerid)
	GuildCache.myGuildData.member = GuildCache.myGuildData.member or {}
	for i,member in ipairs(GuildCache.myGuildData.member) do
		if member.playerid == playerid then
			return member.authority
		end
	end
end

function GuildCache.getMemberAuthorityNum(authority)
	local num = 0
	for i,member in ipairs(GuildCache.myGuildData.member) do
		if member.authority == authority then
			num = num + 1
		end
	end
	return num
end

function GuildCache.updateMember(reader)
	if not GuildCache.myGuildData.member then
		return
	end
	for i,member in ipairs(GuildCache.myGuildData.member) do
		if member.playerid == reader.member.playerid then
			member.name			= reader.member.name		-- 名字
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
		        member.name = g_name_decode(reader.member.name)
		    end
			member.lv			= reader.member.lv		-- 等级
			member.authority	= reader.member.authority-- 职位
			member.configid		= reader.member.configid-- 
			member.off_time		= reader.member.off_time	-- 下线时间(0代表在线 非0不在线)
			member.enliven		= reader.member.enliven
			member.battle_power = reader.member.battle_power
			member.headframe = reader.member.headframe
			member.todaydonate = reader.member.todaydonate
			member.alldonate = reader.member.alldonate
			member.activelv = reader.member.activelv
		end
	end
	-- dump(GuildCache.myGuildData,"3")
end

function GuildCache.deleteMember(id)
	if not GuildCache.myGuildData.member then
		return
	end
	for i,member in ipairs(GuildCache.myGuildData.member) do
		if member.playerid == id then
			table.remove(GuildCache.myGuildData.member,i)
		end
	end
	-- dump(GuildCache.myGuildData,"4")
end

function GuildCache.addRequest(reader)
	if not GuildCache.myGuildData.request then
		return
	end
	for i,v in ipairs(GuildCache.myGuildData.request) do
		if reader.request.id == v.id then
			return
		end
	end
	local request = reader.request
	local requestData = {}
	requestData.id			= request.id		
	requestData.applyerid	= request.applyerid
	requestData.name		= request.name
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "obt" then
        requestData.name = g_name_decode(request.name)
    end	
	requestData.lv			= request.lv	
	requestData.configid 	= request.configid
	requestData.enliven 	= request.enliven
	requestData.power       =  request.power
	requestData.headframe = request.headframe
	table.insert(GuildCache.myGuildData.request,requestData)
	-- dump(GuildCache.myGuildData,"5")
end

function GuildCache.deleteRequest(id)
	if not GuildCache.myGuildData.request then
		return
	end
	for i,request in ipairs(GuildCache.myGuildData.request) do
		if request.id == id then
			table.remove(GuildCache.myGuildData.request,i)
		end
	end
end

function GuildCache.deleteRequests(ids)
	for i,v in ipairs(ids) do
		GuildCache.deleteRequest(v)
	end
end

function GuildCache.getGuildCopyInfoByIndex(index)
	GuildCache.myGuildData.GuildCopy = GuildCache.myGuildData.GuildCopy or {}
	return GuildCache.myGuildData.GuildCopy[index]
end

function GuildCache.haveBuildCount()
	if g_player and g_player.buildcount and g_player.buildcount > 0 then
		return true
	end
end

function GuildCache.isCopyRewardFull( ... )
	local levelData = {}
	local index = 1
	local tbData = g_tabSrc("TAB_GuildLevel")
	for k,v in ipairs(tbData) do  
		local _data = v
		
		if _data.Difficulty == index then
			index = index + 1
			table.insert(levelData, {name =_data.s_Name, rewards =  _data.u_BloodReward, monster = _data.u_Monster})
		end
	end

	for k,v in pairs(levelData) do
		local index = k
		local _info = GuildCache.getGuildCopyInfoByIndex(index)
		if _info then

			local isShow = index >GuildCache.myGuildData.curLevel
			local _curPercent = 100*_info.progress/10000

			local percent1 = v.rewards[1][1][1]
			local percent2 = v.rewards[2][1][1]
			local percent3 = v.rewards[3][1][1]
			local isGet1 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3+1)
			local isGet2 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3 +2)
			local isGet3 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3 +3)

			if _curPercent>=percent1 then
				if not isGet1 then
					return false
				else
					
				end
			else
				return false
			end
			
			if _curPercent>=percent2 then
				if not isGet2 then
					return false
				else
					
				end
			else
				return false
			end
			
			if _curPercent>=percent3 then
				if not isGet3 then
					return false
				else
				end
			else
				return false
			end
		end
	end

	return true
end

function GuildCache.haveCopyReward( ... )
	local levelData = {}
	local index = 1
	local tbData = g_tabSrc("TAB_GuildLevel")
	for k,v in ipairs(tbData) do  
		local _data = v
		
		if _data.Difficulty == index then
			index = index + 1
			table.insert(levelData, {name =_data.s_Name, rewards =  _data.u_BloodReward, monster = _data.u_Monster})
		end
	end

	for k,v in pairs(levelData) do
		local index = k
		local _info = GuildCache.getGuildCopyInfoByIndex(index)
		if _info then

			local isShow = index >GuildCache.myGuildData.curLevel
			local _curPercent = 100*_info.progress/10000

			local percent1 = v.rewards[1][1][1]
			local percent2 = v.rewards[2][1][1]
			local percent3 = v.rewards[3][1][1]
			local isGet1 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3+1)
			local isGet2 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3 +2)
			local isGet3 = g_isFinishByIndex(g_player.faction_level_award, (k-1)*3 +3)

			if _curPercent>=percent1 then
				if not isGet1 then
					return true
				else
					
				end
			else

			end
			
			if _curPercent>=percent2 then
				if not isGet2 then
					return true
				else
					
				end
			else
				
			end
			
			if _curPercent>=percent3 then
				if not isGet3 then
					return true
				else
				end
			else
			end
		end
	end
end

function GuildCache.haveCopyChangeCount()
	if GuildCache.isCopyRewardFull() then
		return
	end

	if GuildCache.haveCopyReward() then
		return true
	end

	local needLv = g_tab("TAB_GlobleValue",277,"Value")
	GuildCache.myGuildData.lv = GuildCache.myGuildData.lv or 0
	if needLv > GuildCache.myGuildData.lv then
		return
	end
	if g_player and g_player.factionlevel_count then
		local curTime = g_player.factionlevel_count 
		return curTime > 0
	end
end

function  GuildCache.initGuildSkill(reader)
	if  GuildCache.myGuildData.skill then
		return
	end
	GuildCache.myGuildData.skill = GuildCache.myGuildData.skill or {}
	GuildCache.myGuildData.pveSkill = GuildCache.myGuildData.pveSkill or {}
	local count = 0
	for i,v in ipairs(reader.tricklist) do
		count = count + 1
		local data = {}
		data.pos = v.pos
		data.lv = v.lv
		data.resetcount = v.resetcount
		data.skilltype = v.skilltype
		data.profession = v.profession
		if data.skilltype == 0 then
			GuildCache.myGuildData.skill[data.profession] = GuildCache.myGuildData.skill[data.profession] or {}
			table.insert( GuildCache.myGuildData.skill[data.profession], data )
			table.insert( GuildCache.guildSkill, v )
		end
		if data.skilltype == 1 then
			GuildCache.myGuildData.pveSkill[data.profession] = GuildCache.myGuildData.pveSkill[data.profession] or {}
			table.insert( GuildCache.myGuildData.pveSkill[data.profession], data )
			table.insert( GuildCache.guildSkill, v )
		end
	end	
	
end

function  GuildCache.updateGuildSkill(reader)
	if GuildCache.myGuildData.skill then
		for i,v in ipairs(GuildCache.myGuildData.skill[reader.profession]) do
			if v.pos == reader.pos then
				v.pos = reader.pos
				v.lv = reader.lv
			end
		end
	end
end

function GuildCache.initWorldBossPlayer(reader)
	GuildCache.wboosplayer = {}
	for i,v in ipairs(reader.list) do
		local info = {}
		info.srvinfo = v.srvinfo
		info.id = v.id
		info.name = v.name
		if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
	        info.name = g_name_decode(v.name)
	    end	
		info.headid = v.headid
		info.frameid = v.frameid
		info.modelid = v.modelid
		info.guildid = v.guildid
		info.total_damage = v.total_damage
		info.max_damage = v.max_damage
		info.refresh_time = v.refresh_time
		table.insert(GuildCache.wboosplayer, info)
	end
	local info = {}
	local v = reader.player
	info.srvinfo = v.srvinfo
	info.id = v.id
	info.name = v.name
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        info.name = g_name_decode(v.name)
    end	
	info.headid = v.headid
	info.frameid = v.frameid
	info.modelid = v.modelid
	info.guildid = v.guildid
	info.total_damage = v.total_damage
	info.max_damage = v.max_damage
	info.refresh_time = v.refresh_time
	GuildCache.wboosme = info
end

function GuildCache.initWorldBoss(reader)
	GuildCache.wboosinfo = {}
	GuildCache.wboosinfo.world_level = reader.world_level
	GuildCache.wboosinfo.total_damage = reader.total_damage
	GuildCache.wboosinfo.max_damage = reader.max_damage
	GuildCache.wboosinfo.challenge_count = reader.challenge_count
	GuildCache.wboosinfo.guild_total_damage = reader.guild_total_damage
	GuildCache.wboosinfo.award_ids = reader.award_ids
	GuildCache.wboosinfo.lineups = {}
	for i,v in ipairs(reader.lineups) do
		local line = {}
		line.index = v.index
		line.formationid = v.formationid
		line.weaponid = v.weaponid
		line.heartenid = v.heartenid
		line.heroid = v.heroid
		line.relieferid = v.relieferid
		line.cards = v.cards
		table.insert(GuildCache.wboosinfo.lineups, line)
	end
end

function GuildCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_INFO_RESP then
		-- printLog(reader)
		GuildCache.initMyData(reader)
		if g_is_enter_guild then
			g_is_enter_guild = nil
			g_openDlgWithName("UIGuildHall",DlgManager._view)
		end
		if g_tab("TAB_GlobleValue", 10331, 'Value') and reader.faction.lv >= g_tab("TAB_GlobleValue", 10331, 'Value') then
			NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_INFO_REQ)
			NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GUILD_PlAYER_LIST_REQ)
		end
	elseif msgId == msg_pb.MSGID_FACTION_MEMBER_RESP then
		GuildCache.initMember(reader)
	elseif msgId == msg_pb.MSGID_FACTION_LEVEL_LIST_RESP then
		GuildCache.initGuildLevel(reader)
		GuildCache.guildLevelLog(reader)
	elseif msgId == msg_pb.MSGID_FACTION_LINEUP_RESP then
		-- GuildCache.initLineUp(reader)
	elseif msgId == msg_pb.MSGID_FACTION_REQUEST_LIST_RESP then
		GuildCache.initRequest(reader)
	elseif msgId == msg_pb.MSGID_FACTION_CREATE_RESP then
		-- printLog(reader)
		-- if reader.returncode == 0 then
		-- 	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
		-- end
	elseif msgId == msg_pb.MSGID_FACTION_DESTORY_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			GuildCache.myGuildData = {}
			GuildCache.myGuildData.id = 0
			GuildCache.myGuildData.authority = 0
			g_showTipsById(918)
		end
	elseif msgId == msg_pb.MSGID_FACTION_LIST_RESP then
		GuildCache.initData(reader)
	elseif msgId == msg_pb.MSGID_FACTION_CHANGED_RESP then
		-- printLog(reader)
	elseif msgId == msg_pb.MSGID_FACTION_DONE_RESP then
	
	elseif msgId == msg_pb.MSGID_FACTION_DELETE_MEMBER_RESP then
		GuildCache.deleteMember(reader.memberid)
	elseif msgId == msg_pb.MSGID_FACTION_UPDATE_MEMBER_RESP then
		GuildCache.updateMember(reader)
	elseif msgId == msg_pb.MSGID_FACTION_CREATE_MEMBER_RESP then
		GuildCache.addMember(reader)
	elseif msgId == msg_pb.MSGID_FACTION_UPATE_BASE_RESP then
		GuildCache.updateMyData(reader)
	elseif msgId == msg_pb.MSGID_FACTION_CREATE_REQUEST_RESP then
		GuildCache.addRequest(reader)
	elseif msgId == msg_pb.MSGID_FACTION_DELETE_REQUEST_RESP then
		GuildCache.deleteRequests(reader.requestid)
	elseif msgId == msg_pb.MSGID_FACTION_EXIT_RESP then
		if reader.returncode == 0 then
			GuildCache.myGuildData = {}
			GuildCache.myGuildData.id = 0
			GuildCache.myGuildData.authority = 0
			g_openDlgWithName("UIGuildCreate",DlgManager._ui)
		end
	elseif msgId == msg_pb.MSGID_FACTION_LOG_RESP then
		if reader.returncode == 0 then
			GuildCache.initGuildLog(reader.log)
		end
	elseif msgId == msg_pb.MSGID_FACTION_IMPEACH_RESP then

	
	elseif 	msgId == msg_pb.MSGID_FACTION_LEVEL_UPDATE_RESP then --更新副本进度
		if reader.returncode == 0 then
			if GuildCache.myGuildData.curLevel < reader.levelid then
				GuildCache.myGuildData.killed = true
			else
				GuildCache.myGuildData.killed = false
			end
			GuildCache.myGuildData.curLevel = reader.levelid
			GuildCache.guildLevelLog({level = {reader.curlevel}})
		end
	elseif msgId == msg_pb.MSGID_FACTION_UPDATE_LINEUP_RESP then
		GuildCache.updateLineUp(reader)
	elseif msgId == msg_pb.MSGID_FACTION_LOOK_RESP then
		GuildCache.initMyCraftInfo(reader)
	elseif msgId == msg_pb.MSGID_FACTION_LOOK_ENEMY_RESP then
		GuildCache.initOtherCraftInfo(reader)
	elseif msgId == msg_pb.MSGID_FACTION_WORLD_RANK_RESP then
		GuildCache.initWorldRank(reader)
	elseif msgId == msg_pb.MSGID_FACTION_RANK_RESP then
		GuildCache.initFactionScoreRank(reader)
	elseif msgId == msg_pb.MSGID_FACTION_BATTLE_START_RESP then
		GuildCache.myGuildData.enemyid = reader.enemyid
			-- MSGID_FACTION_WORLD_RANK_REQ = 10138;
	-- MSGID_FACTION_WORLD_RANK_RESP = 20138;

	-- // 取帮会积分排行列表
	-- MSGID_FACTION_RANK_REQ = 10139;
	-- MSGID_FACTION_RANK_RESP = 20139;
	elseif msgId == msg_pb.MSGID_FACTION_REDENVELOPE_LIST_RESP then
		if reader.returncode == 0 then
			GuildCache.initRedPackData(reader)
		end
	elseif msgId == msg_pb.MSGID_FACTION_REDENVELOPE_RESP then
		GuildCache.updateRedPackData(reader)
	elseif msgId == msg_pb.MSGID_PLAYER_TRICKINFO_RESP then
		if reader.returncode == 0 then
			-- printLog(reader)
			-- print("_________________")
			GuildCache.initGuildSkill(reader)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_TRICK_RESP then
		if reader.returncode == 0 then
			GuildCache.updateGuildSkill(reader)
		end
	elseif msgId == msg_pb.MSGID_FACTIONWAR_OPEN_RESP and reader.returncode == 0 then --公会战主UI
		GuildCache.warOpenReader = reader
	elseif msgId == msg_pb.MSGID_FACTIONWAR_BOX_RESP and reader.returncode == 0 then --公会战宝箱
		GuildCache.warBoxReader = reader
	elseif msgId == msg_pb.MSGID_FACTIONWAR_ACHIEVEMENT_RESP and reader.returncode == 0 then --公会战成就
		GuildCache.warAchiveReader = reader
	elseif msgId == msg_pb.MSGID_FACTION_CLICK_RESP and reader.returncode == 0 then --踢人
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_MEMBER_REQ)
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_INFO_RESP and reader.returncode == 0 then
		GuildCache.initWorldBoss(reader)
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_GUILD_PlAYER_LIST_RESP and reader.returncode == 0 then
		GuildCache.initWorldBossPlayer(reader)
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_SAVE_DAMAGE_RESP and reader.returncode == 0 then
		GuildCache.wboosinfo.total_damage = reader.total_damage
		GuildCache.wboosinfo.max_damage = reader.max_damage
		GuildCache.wboosinfo.challenge_count = reader.challenge_count
		GuildCache.wboosinfo.guild_total_damage = reader.guild_total_damage
		GuildCache.wboosinfo.award_ids = reader.award_ids
		g_award(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)	
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		GuildCache.wboosinfo.total_damage = reader.total_damage
		GuildCache.wboosinfo.challenge_count = reader.challenge_count
		GuildCache.wboosinfo.guild_total_damage = reader.guild_total_damage
		-- g_award(reader)
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_CHALLENGE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GUILD_PlAYER_LIST_REQ)
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_RESP and reader.returncode == 0 then	
		GuildCache.wboosState = reader.status
	elseif msgId == msg_pb.MSGID_GUILDWORLDBOSS_RESERVE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_PLAYER_INFO_REQ)	
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)	
	
	end
	
end

function GuildCache.reddotMainHome()
	if GuildCache.myGuildData.id == nil or GuildCache.myGuildData.id == 0 then
		return 
	end
	if GuildCache.reddotHall() then
		return true
	end
	if GuildCache.reddotCopies() then
		return true
	end
	if GuildCache.reddotDonate() then
		return true
	end
	if GuildCache.reddotSkill() then
		return true
	end
	if GuildCache.reddotActive() then
		return true
	end
	if GuildCache.reddotApplyList() then
		return true
	end
	if GuildCache.reddotWarMain() then
		return true
	end
	if GuildCache.reddotRedbag() then
		return true
	end
	if GuildCache.reddotGuildBossFightNum() then
		return true
	end
	if GuildCache.shopReddot() then
		return true
	end	
end

function GuildCache.bossAndAuction( ... )
	if g_server_time < g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10328, 'Value') and GuildCache.wboosState == 0 then
		return true
	end	
	if   GuildCache.wboosState == 2 then
		return true
	end
end

function GuildCache.reddotGuildBossFightNum()
	if GuildCache.bossAndAuction() and  g_tab("TAB_GlobleValue",10331,"Value") <= GuildCache.myGuildData.lv then
		return true
	end	
	if g_server_time >= g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10347, 'Value') then  --大于8:30
		return
	end
	if g_server_time <= g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10328, 'Value') then  --小于6:00
		return
	end
	if GuildCache.wboosinfo.challenge_count and g_tab("TAB_GlobleValue", 10330, 'Value') - GuildCache.wboosinfo.challenge_count > 0 and g_server_time < g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10329, 'Value') then
		return true
	end

	if GuildCache.reddotBossShop() then
		return true
	end
end

function GuildCache.reddotBossShop()
	-- 10328   6
	-- 10329   8
	-- 10347   8:30
	if g_server_time >= g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10329, 'Value') and g_server_time < g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10347, 'Value') then
		local reddotalive = GameUserDefault.getString('UIGuildBoss'..'_'..'Button_auction'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
		local enters = reddotalive == ''  
		if not enters and g_checkOneDay then
			enters = not g_checkOneDay(tonumber(string.split(reddotalive, '~')[3])) 
		end	
		return enters
	end
end

-- 公会战
function GuildCache.reddotWarMain()
	if GuildCache.reddotWarFightCount() then
		return true
	end
	if GuildCache.reddotWarBoxReward() then
		return true
	end
	if GuildCache.reddotWarAchieve() then
		return true
	end
	if GuildCache.shopReddot() then
		return true
	end	
end

-- 公会战可挑战
function GuildCache.reddotWarFightCount()
	if GuildCache.warOpenReader and g_tab('TAB_GlobleValue', 10064, 'Value') - GuildCache.warOpenReader.fightcount > 0 and GuildCache.warOpenReader.status == 1 then
		local canChallenge = nil
		for i,v in ipairs(GuildCache.warOpenReader.mine) do
			if v.id == g_player.id then
				canChallenge = true --是否有自己据点，没有据点不可挑战
				break
			end
		end
		if not canChallenge then
			return
		end
		local timeend = g_tab('TAB_GlobleValue', 10063, 'Value')
		local timestart = g_tab('TAB_GlobleValue', 10062, 'Value')
		local ostime = string.split(os.date("%w %H",g_now_time()), ' ')  --%w [0 - 6 = 星期天 - 星期六]  --%H [00 - 23]
		if tonumber(ostime[2]) >= timestart and tonumber(ostime[2]) < timeend then
			return true
		end
	end
end

-- 公会战战果宝箱
function GuildCache.reddotWarBoxReward()
	if GuildCache.warOpenReader and GuildCache.warBoxReader then
		local canChallenge = nil
		for i,v in ipairs(GuildCache.warOpenReader.mine) do
			if v.id == g_player.id then
				canChallenge = true --是否有自己据点，没有据点不可领取箱子
				break
			end
		end
		if not canChallenge then
			return
		end
		local selfOpen = false
		local canOpen = false
		for i,v in ipairs(GuildCache.warBoxReader.boxlist) do
			if v.opendid == g_player.id then
				selfOpen = true
			end
			if v.opendid == 0 then
				canOpen = true
			end
		end
		if canOpen and not selfOpen then
			return true
		end
	end
end

-- 公会战成就
function GuildCache.reddotWarAchieve()
	if GuildCache.warAchiveReader then
		local achTypes = {}
		for i,v in ipairs(g_tabSrc('TAB_GuildWarAdv')) do
			if not table.indexOf(achTypes, v.Type) then
				table.insert(achTypes, v.Type)
			end
		end
		for i,v in ipairs(achTypes) do
			if GuildCache.reddotWarAchieveType(1, v) then
				return true
			end
		end
	end
end

function GuildCache.reddotWarAchieveType(pushType, Type)
	if GuildCache.warAchiveReader then
		local wincount = GuildCache.warAchiveReader.wincount
		local factionwincount = GuildCache.warAchiveReader.factionwincount
		local localdata = {}
		for i,v in ipairs(g_tabSrc("TAB_GuildWarAdv")) do
			localdata[v.Type] 					= localdata[v.Type] or {}
			localdata[v.Type][v.RewardIndex] 	= v
		end
		for i,v in ipairs(GuildCache.warAchiveReader.achievelist) do
			local IsDone = false
			local item = localdata[v.atype][v.rewardid]
			if wincount >= item.Param then
				IsDone = true
			end
			if v.atype == 2 then
				IsDone = false
				if factionwincount >= item.Param then
					IsDone = true
				end
			end
			if v.atype == Type and v.status == 0 and IsDone then
				return true
			end
		end
	end
end

function GuildCache.reddotApplyList( ... )
	if GuildCache.myGuildData.request and #GuildCache.myGuildData.request > 0 then
		return true
	end
end

function GuildCache.reddotHall()
	if GuildCache.myGuildData.request then
		return GuildCache.myGuildData.authority > 1 and #GuildCache.myGuildData.request > 0
	end
end

function GuildCache.reddotCopies()
	if GuildCache.myGuildData.count then
		return GuildCache.myGuildData.count > 0
	end
end

function GuildCache.reddotDonate()
	if GuildCache.myGuildData.donate and GuildCache.myGuildData.boxreward then
		for i,v in ipairs(g_tabSrc("TAB_GuildContribute")) do
			if GuildCache.myGuildData.donate >= v.TotalExp and not g_isFinishByIndex(GuildCache.myGuildData.boxreward, i) then
				return true
			end
		end
	end
	if g_player.buildcount > 0 then
		return true
	end
end

function GuildCache.reddotSkill(sender)  --星期一就会显示红点  点击一次就无直到下个星期一
    local ostimes = string.split(os.date("%w %H", g_server_time), ' ') --%w [0 - 6 = 星期天 - 星期六]  --%H [00 - 23]
    local reddotSkillShow = GameUserDefault.getString("reddotSkillShow"..g_serverid.."_"..g_player.id) or 0
    local lv = g_player.lv 
    GuildCache.monday = reddotSkillShow
    if ostimes[1] == "1" then
       if reddotSkillShow ~= "1" and lv < 200 then
           return true
       end
    end
end

function GuildCache.reddotRedbag()
	for i,v in ipairs(GuildCache.redPackData) do
		if g_server_time < v.endTime then
			if v.isrob or v.maxNum - #v.member == 0 then
			else
				return true
			end
		end
	end
end

-- 技能
function GuildCache.reddotSkillType(pushtype, args)
	if not GuildCache.myGuildData.skill then
		return
	end
	local skilltype = args.skilltype
	local selectPage = args.selectPage
	local skillTypeData = {}
	local gidSkillData = g_tabSrc("TAB_GuildSkill")
	for i,v in ipairs(gidSkillData) do
		if selectPage == v.Profession then
			skillTypeData[v.Sequence] = skillTypeData[v.Sequence] or{}
			table.insert(skillTypeData[v.Sequence],v )
		end
	end
	local skillData = {}
	for i,v in ipairs(GuildCache.myGuildData.skill[selectPage]) do
		if v.skilltype == 0 then
			table.insert( skillData,v )
		end
	end
	local pos = 1
	for i=1,5 do
		if skillData[i].lv ~= skillData[i+1].lv then
			pos = skillData[i+1].pos
			break
		end
	end
	local cureData = {}
	local nextData = {}
	for i,v in ipairs(skillTypeData[pos]) do
		if skillData[pos].profession == v.Profession and v.Sequence == pos then
			if skillData[pos].lv + 1  == v.Lv then
				cureData = v
				break
			end
		end
	end

	if UIGuildSkill:checkLevelUp(skilltype, cureData.NeedOtherEmp, {}, selectPage) then
		if ItemCache.getItemCount(cureData.u_NeedItem[1][1])< cureData.u_NeedItem[1][2] then
			return 
		end
		if ItemCache.getItemCount(cureData.u_NeedItem[2][1])< cureData.u_NeedItem[2][2] then
			return 
		end
		return true
	end
end

function GuildCache.reddotActive()
	if GuildCache.activeData.totalactive and g_tab("TAB_GuildMembersLv",GuildCache.activeData.activelv + 1) then
		return GuildCache.activeData.totalactive >= g_tab("TAB_GuildMembersLv",GuildCache.activeData.activelv + 1,"LvActive")
	end
end

function GuildCache.shopReddot()
	local ostime = string.split(os.date("%w %H",g_server_time), ' ')
	if (tonumber(ostime[1]) % 2) == 1 then
		local timeend = g_tab('TAB_GlobleValue', 10063, 'Value')
		local timestart = g_tab('TAB_GlobleValue', 10062, 'Value')
		if tonumber(ostime[2]) < timestart then
		else
			return
		end
	end
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UIGuildWar'..'_'..'Button_shop_show'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
 --    local enters = reddotalive == '' or  g_player.entertimes == 1
 --    local week = os.date("%w",g_server_time)
 --    if  enters and tonumber(week) == 1  then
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
	if  tonumber(week) ~= 1  then
	    isShow = false
	end

	return isShow
end

return GuildCache