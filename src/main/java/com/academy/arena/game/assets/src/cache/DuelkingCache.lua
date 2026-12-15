local DuelkingCache = {}
DuelkingCache.helpHero = {}


function DuelkingCache.initduelking(reader)
	DuelkingCache.duelking = {}
	DuelkingCache.helpHero = {}
	-- printLog(reader)
	for i,v in ipairs(reader.duelking) do
		local data = {}
		data.floorid = v.floorid
		data.levelid = v.levelid
		data.hole = {}
		for _i,_v in ipairs(v.hole) do
			table.insert(data.hole,_v)
		end
		data.complete = v.complete
		data.reward = v.reward
		data.maxscore = v.maxscore
		data.grade = v.grade
		data.defskill = v.defskill
		data.reliefer = v.reliefer
		data.randskill = {}
		data.levelsocre = {}
		for _i,_v in ipairs(v.levelsocre) do
			table.insert(data.levelsocre,_v)
		end
		for _i,_v in ipairs(v.randskill) do
			table.insert(data.randskill,_v)
		end
		data.rollskill = {}
		for _i,_v in ipairs(v.rollskill) do
			table.insert(data.rollskill,_v)
		end
		DuelkingCache.duelking[v.floorid] = data
		DuelkingCache.getrelieferinfo(v.floorid)
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_GETLINELIST_REQ)
end

function DuelkingCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_DUELKING_LIST_RESP and reader.returncode == 0 then
		DuelkingCache.initduelking(reader)
		CrosspvpCache.autolevel = reader.autolevel
	elseif msgId == msg_pb.MSGID_DUELKING_CHALLENGE_RESP and reader.returncode == 0 then
		-- NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_GETLINELIST_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_DUELKING_LIST_REQ)
		DuelkingCache.fightendinfo = {}
		DuelkingCache.fightendinfo.award = reader.award
		DuelkingCache.fightendinfo.score = reader.score
		DuelkingCache.fightendinfo.result = reader.result
		DuelkingCache.fightendinfo.death  = reader.death
		DuelkingCache.fightendinfo.round = reader.round
		DuelkingCache.fightendinfo.complete = reader.complete
		if #DuelkingCache.duelking[DuelkingCache.curLevel].hole ~= 4 and DuelkingCache.fightendinfo.result == 1 then
			GameUserDefault.setString('kingdomwin_card'..g_player.id.."_"..DuelkingCache.curLevel,DuelkingCache.curLevel..'_'..DuelkingCache.curIndex..'_'..reader.result)
		end
	elseif msgId == msg_pb.MSGID_DUELKING_GETLINELIST_RESP and reader.returncode == 0 then
		DuelkingCache.initLineup(reader)
	elseif msgId == msg_pb.MSGID_WORLDRANK_DUELKING_LIST_RESP and reader.returncode == 0 then
		DuelkingCache.initRank(reader)
	elseif msgId == msg_pb.MSGID_DUELKING_SELECTCARD_LIST_RESP and reader.returncode == 0 then
		DuelkingCache.initDuelcard(reader)
	elseif msgId == msg_pb.MSGID_DUELKING_SAVELINE_RESP and reader.returncode == 0 then
		DuelkingCache.initLineup(reader)
	elseif msgId == msg_pb.MSGID_DUELKING_RANK_UPDATE then
		DuelkingCache.settlement = {}
		DuelkingCache.settlement.playerid = reader.playerid
		DuelkingCache.settlement.rankid = reader.rankid
		DuelkingCache.settlement.floorid = reader.floorid
	elseif msgId == msg_pb.MSGID_DUELKING_AUTO_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
	end
end

function DuelkingCache.initRank(reader)
	-- printLog(reader)
	if reader.floorid == 0 then
		DuelkingCache.PalyerList = {}
		DuelkingCache.myInfo = {}
	    for i,v in ipairs(reader.list) do
	    	local info = {}
	    	info.playerid = v.playerid
	    	info.name     = v.name
    	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
		        info.name = g_name_decode(v.name)
		    end
	    	info.headid   = v.headid
	    	info.frameid  = v.frameid
	    	info.lv       = v.lv
	    	info.power    = v.power
	    	info.toprank  = v.toprank
	    	info.modelid  = v.modelid
	    	info.score    = v.score
	    	info.floorid  = v.floorid
	    	info.topfloor = v.topfloor
	    	info.srvinfo = {}
	    	info.srvinfo.serverid = v.srvinfo.serverid
	    	info.srvinfo.name = v.srvinfo.name
	    	info.srvinfo.flag = v.srvinfo.flag
	    	info.srvinfo.instance = v.srvinfo.instance
	    	-- if g_player.id == v.playerid then
	    	-- 	DuelkingCache.myInfo.score = v.score
			   --  DuelkingCache.myInfo.floorid = v.floorid
	    	-- end
	        table.insert(DuelkingCache.PalyerList,info)
	    end
	    DuelkingCache.myInfo = {}
	    DuelkingCache.myInfo.score = reader.player.score
	    DuelkingCache.myInfo.floorid = reader.player.floorid
	    DuelkingCache.myInfo.topfloor = reader.player.topfloor
	else
		DuelkingCache.floorrank = {}
		DuelkingCache.myfloorrank = {}
		for i,v in ipairs(reader.list) do
	    	local info = {}
	    	info.playerid = v.playerid
	    	info.name     = v.name
    	    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
		        info.name = g_name_decode(v.name)
		    end
	    	info.headid   = v.headid
	    	info.frameid  = v.frameid
	    	info.lv       = v.lv
	    	info.power    = v.power
	    	info.toprank  = v.toprank
	    	info.modelid  = v.modelid
	    	info.score    = v.score
	    	info.floorid  = v.floorid
	    	info.topfloor = v.topfloor
	    	info.srvinfo = {}
	    	info.heroid = {}
	    	for _i,_v in ipairs(v.heroid) do
	    		table.insert(info.heroid,_v)
	    	end
	    	info.skillid = {}
	    	for _i,_v in ipairs(v.skillid) do
	    		table.insert(info.skillid,_v)
	    	end
	    	info.star = {}
	    	for _i,_v in ipairs(v.star) do
	    		table.insert(info.star,_v)
	    	end
	    	info.srvinfo.serverid = v.srvinfo.serverid
	    	info.srvinfo.name = v.srvinfo.name
	    	info.srvinfo.flag = v.srvinfo.flag
	    	info.srvinfo.instance = v.srvinfo.instance
	        table.insert(DuelkingCache.floorrank,info)
	    end
	    DuelkingCache.myfloorrank.score = reader.player.score
	    DuelkingCache.myfloorrank.floorid = reader.player.floorid
	end
    -- dump(DuelkingCache.myInfo )
    -- DuelkingCache.myInfo.playerid = reader.player.playerid
    -- DuelkingCache.myInfo.name = reader.player.name
    -- DuelkingCache.myInfo.headid = reader.player.headid
    -- DuelkingCache.myInfo.playerid = reader.player.playerid
    -- DuelkingCache.myInfo.playerid = reader.player.playerid
    -- DuelkingCache.myInfo.playerid = reader.player.playerid
    -- DuelkingCache.index = reader.index

end

function DuelkingCache.getCurfloorRankid()
	for i,v in ipairs(DuelkingCache.floorrank) do
		if v.playerid == g_player.id then
			return i
		end
	end

end


function DuelkingCache.initDuelcard(reader)
	DuelkingCache.cardid = {}
	for i,v in ipairs(reader.cardid) do
		table.insert(DuelkingCache.cardid,v)
	end
end

function DuelkingCache.getpalyerRank(isallrank)
	if isallrank then
		for i,v in ipairs(DuelkingCache.PalyerList) do
			if v.playerid == g_player.id then
				return i
			end
		end
	else
		for i,v in ipairs(DuelkingCache.floorrank) do
			if v.playerid == g_player.id then
				return i
			end
		end
	end
end

function DuelkingCache.getrelieferinfo(index)
	if DuelkingCache.duelking[index].reliefer and DuelkingCache.duelking[index].reliefer ~= 0 then
		for i,v in ipairs(g_tabSrc("TAB_DuelAssistance")) do
			if  v.Floorid ==  index and DuelkingCache.duelking[index].reliefer == v.Heroid then
				local data = table.clone(v)
				data.id = v.Heroid * 10000
				data.configid = v.Heroid
				data.star = v.HeroStar
				data.lv = v.HeroLv
				data.fight = v.HeroLv
				data.star = v.HeroStar
				data.breaklv = v.HeroBreak
				data.skinid = 0
				data.herofight = v.HeroFight
				data.attribute = {}
				data.reliefer = 1
				DuelkingCache.helpHero[index] = data
	        	return DuelkingCache.helpHero[index]
	        end
		end
	end
end

function DuelkingCache.getlevelscore(index)
	local sum = 0
	for i,v in ipairs(DuelkingCache.duelking[index].levelsocre) do
		if i%2 == 0 then 
			sum = sum + v
		end
	end
	return sum
end

function DuelkingCache.initLineup(reader)
	for i,v in ipairs(reader.lines) do
		local data = {}
		data.formationid = v.formationid
		data.index = v.index
		data.lineuptype = 23
		data.linetype = v.linetype
		data.power = v.power
		data.heroid = {}
		data.reliefer = v.reliefer
		data.relieferpos = v.relieferpos
		for _i,_v in ipairs(v.heroid) do
			local id = DuelkingCache.getidbyconfigid(_v,data.reliefer,_i)
			table.insert(data.heroid,id)
		end
		if #data.heroid == 0 then
			data.heroid = {0,0,0,0,0,0,0,0,0}
		end
		g_player.lineups[23][i] = data
	end
	if #g_player.lineups[23] < 3 then
		for i = #g_player.lineups[23],3 do
			local lines = {}
	    	lines.index = i - 1
	    	lines.lineuptype = 23
	    	lines.formationid = 1
	    	lines.reliefer = 0
	    	lines.power = 0
	    	lines.heroid = {0,0,0,0,0,0,0,0,0}
	    	g_player.lineups[23][i] = lines
		end
	end
end

function DuelkingCache.isHeroLine(lines)
	local isHero = {}
	for i,v in ipairs(lines) do
		if i <= DuelkingCache.getduiwu() then
			for _i,_v in ipairs(v.heroid) do
				if _v ~= 0 then
					isHero[i] = true
					break
				end
			end
		end
	end
	return #isHero == DuelkingCache.getduiwu()
end

function DuelkingCache.chagelineup(reader)
	local data = {}
	data.formationid = reader.lines.formationid
	data.index = reader.lines.index
	data.lineuptype = 23
	data.linetype = reader.lines.linetype
	data.power = reader.lines.power
	data.heroid = {}
	data.reliefer = reader.lines.reliefer
	data.relieferpos = reader.lines.relieferpos
	for _i,_v in ipairs(reader.lines.heroid) do
		local id = DuelkingCache.getidbyconfigid(_v,data.reliefer,_i)
		table.insert(data.heroid,id)
	end
	if #data.heroid == 0 then
		data.heroid = {0,0,0,0,0,0,0,0,0}
	end
	g_player.lineups[23][reader.lines.index+1] = data


end

function DuelkingCache.getidbyconfigid(configid,reliefer,index)
	local data = nil
	local fight = 0
	if reliefer ~= 0 and configid == reliefer then
		for _i,_v in pairs(DuelkingCache.helpHero) do
			if DuelkingCache.duelking[_i].reliefer and configid == _v.configid then
				data = _v.id
				return data 
			end
		end
	end
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.configid == configid and v.fight > fight then
			if DuelkingCache.isHasthisConfigHero(v.configid) then
			else
				data = v.id
				fight = v.fight
			end
		elseif configid == 0 then
			return 0
		end
	end
	return data
end

function DuelkingCache.isHasthisConfigHero(configid)
	for i,v in ipairs(g_player.lineups[23]) do
		for _i,_v in ipairs(v.heroid) do
			if _v ~= 0 then
				if _v == configid then
					return true
				end
			end
		end
	end
end

function DuelkingCache.getpalyeraward()
	for i,v in ipairs(g_tabSrc("TAB_DuelPrice")) do
		if i <= 3 then
			if rank == i then
				return v.PriceDropID
			end
		elseif v.u_Rank[1] <= rank and v.u_Rank[2] >= rank then
			return v.PriceDropID
		end
	end
end

function DuelkingCache.ispasslevel(level)
	local ispass = true
	for i,v in ipairs(DuelkingCache.alllevel) do
		if not g_isFinishByIndex(DuelkingCache.duelking[level].levelid,i) then
			ispass = false
			break
		end
	end
	return ispass
end

function DuelkingCache.gettemplineup(curLevel)
	local lineups = {}
	for i,v in ipairs(g_player.lineups[23]) do
		if i <= DuelkingCache.getduiwu() then
			local data = table.clone(v)
			for _i,_v in ipairs(v.heroid) do
				if  not HeroCache.getHeroInfo(_v) then
					if _v / 10000 ~= DuelkingCache.duelking[curLevel].reliefer then
						data.heroid[_i] = 0
					end
				end
			end
			table.insert(lineups,data)
		end
	end
	return lineups
end

function DuelkingCache.getduiwu()
	for i,v in ipairs(DuelkingCache.alllevel) do
		if DuelkingCache.curIndex == i then
			return #v.u_Monster
		end
	end
end

function DuelkingCache.getminstar(star)
	for i,v in ipairs(DuelkingCache.alllevel) do
		if DuelkingCache.curIndex == i then
			return math.min(v.u_Star[DuelkingCache.lineindex] or v.u_Star[1] ,star)
		end
	end

end

function DuelkingCache.getHero(id)
	DuelkingCache.ishelpHero = false
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.id == id then
			return v.configid
		elseif id == 0 then
			return 0
		elseif DuelkingCache.helpHero[DuelkingCache.curLevel] and id == DuelkingCache.helpHero[DuelkingCache.curLevel].id then
			DuelkingCache.ishelpHero = true
			return DuelkingCache.helpHero[DuelkingCache.curLevel].configid
		end
	end
	return 0

end

function DuelkingCache.reddotFirstClick()
	if g_player.lv >= g_tab("TAB_GlobleValue",10302,"Value") then
		local reddotalive = GameUserDefault.getString('UIIsland'..'_'..'Panel_island_1'..''..'_'..g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
		local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[1]) ~= tonumber(os.date("%j",g_now_time()))
		local duelking = GameUserDefault.getString('dueIkingAddR'..g_serverid.."_"..g_player.id) or 0
		if enters and duelking == 0 then
			return true
		end
		if ActivityCache.reddotKingDomFund() then  --决斗王国战令
			return true
		end

		if DuelkingCache.shopReddot() then  --商店红点
			return true
		end	
	end
end

function DuelkingCache.shopReddot()
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UIDuelKingdom'..'_'..'Button_reward'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
 --    local enters = reddotalive == '' or  g_player.entertimes == 1
 --    local week = os.date("%w",g_server_time)
 --    if  enters and tonumber(week) == 1  then
	--     return true
	-- end
 --    -- if isShow and  tonumber(week) == 1 then
 --    -- 	return true
 --    -- end	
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

return DuelkingCache