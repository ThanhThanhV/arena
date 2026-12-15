local CrosspvpCache = class("CrosspvpCache",UIBase)
CrosspvpCache.rival_list = {}
CrosspvpCache.list = {}
CrosspvpCache.BattleList = {}
CrosspvpCache.finalState = 0
CrosspvpCache.lastRank = 0
CrosspvpCache.battle_ids = {}
CrosspvpCache.playerAllRound = {}
CrosspvpCache.state = 0
function CrosspvpCache.initData(reader)
	CrosspvpCache.start_time = reader.start_time + g_init_zone_time
	CrosspvpCache.box_win = reader.box_win
	CrosspvpCache.rival_list = CrosspvpCache.updateRival(reader.rival_list)
	CrosspvpCache.rank = reader.rank
	CrosspvpCache.score = reader.score
	CrosspvpCache.fightpower = reader.fightpower
	CrosspvpCache.victory_count = reader.win_count
	CrosspvpCache.praise = reader.praise
	CrosspvpCache.challenge_count = reader.challenge_count
	CrosspvpCache.max_rank       = reader.max_rank
	CrosspvpCache.world_level       = reader.world_level
	CrosspvpCache.setheroNumAndcost()
	CrosspvpCache.checkLineupNum()
end

function CrosspvpCache.updateRival(rival_list)
local info = {}
	for i,v in ipairs(rival_list) do
		local data = {}
		data.playerid        = v.playerid        
		data.name		     = v.name		     
		data.headid  	     = v.headid  	     
		data.frameid         = v.frameid         
		data.level		     = v.level		     
		data.fightpower      = v.fightpower      
		data.modelid         = v.modelid         
		data.score           = v.score          
		data.praise          = v.praise 
		data.serverid        = v.serverid        
		data.server_title    = v.server_title    
		data.server_instance = v.server_instance 
		data.final_hide      = v.final_hide
		data.final_praise    = v.final_praise
		local playerinfo = {}
		playerinfo.playerid        = v.playerid 
		playerinfo.server_instance = v.server_instance 
		data.lineups         = CrosspvpCache.updateLineUp(v.lineups,playerinfo)
		data.final_lineups   = CrosspvpCache.updateLineUp(v.final_lineups,playerinfo,true)
		table.insert(info,data)
	end
	return info
end

function CrosspvpCache.updateLineUp(lineups,playerinfo,iskingWar)
	local info = {}
	for i,v in ipairs(lineups) do
		local data = {}
		data.index = v.index
		data.formationid = v.formationid
		data.heroes = {}
		local temp = 0
		for _i,_v in ipairs(v.heroes) do
			if _v.wtype == 1 or _v.wtype == 5 or iskingWar then
				local hero = {}
				hero.configid	= _v.configid	
				hero.level		= _v.level		
				hero.star		= _v.star		
				hero.fightpower	= _v.fightpower
				hero.wtype		= _v.wtype		
				hero.position	= _v.position	
				hero.primaryid  = _v.primaryid
				hero.playerid   = playerinfo.playerid
				hero.server_instance   = playerinfo.server_instance
				temp = temp + _v.fightpower
				table.insert(data.heroes,hero)
			end
		end
		data.fightpower = temp
		table.insert(info,data)
	end 
	return info
end

function CrosspvpCache.initLineup(reader)
	local isHaveLine = {}
	isHaveLine[31] = true
	isHaveLine[32] = true
	isHaveLine[34] = true
	for i,v in ipairs(reader.lineups) do
		if v.lineuptype == 31 or v.lineuptype == 32 or v.lineuptype == 34 then
			isHaveLine[v.lineuptype] = false
			local data = {}
			data.index = v.index
			data.lineuptype = v.lineuptype
			data.formationid = v.formationid
			data.weaponid = v.weaponid
			data.heartenid = v.heartenid
			data.relieferid = v.relieferid
			data.heroid = {}
			for k,m in ipairs(v.heroid) do
				table.insert(data.heroid,m)
			end
			data.cards = {}
			for i=1,4 do
				if v.cards[i] then
					table.insert(data.cards,v.cards[i])
				else
					table.insert(data.cards,0)
				end	
			end
			-- for k,m in ipairs(v.cards) do
			-- 	table.insert(data.cards,m)
			-- end
			g_player.lineups[v.lineuptype][v.index + 1] = data
		end
	end
	for i,v in pairs(isHaveLine) do
		if v then
			for m=1,3 do
				g_player.lineups[i][m] = PlayerCache.getEmptyLine() 
				g_player.lineups[i][m].lineuptype = i
				g_player.lineups[i][m].index = m - 1
			end
		end
	end
	CrosspvpCache.checkLineupNum()
end

function CrosspvpCache.checkLineupNum()
	local lineup = table.clone(g_player.lineups[32])
	for i,v in ipairs(lineup) do
		local num = 0
		for _i,_v in ipairs(v.heroid) do
			if _v ~= 0 then
				num = num + 1
			end
		end
		if v.relieferid ~= 0 then
			num = num + 1
		end
		if CrosspvpCache.heroNum and num > CrosspvpCache.heroNum then
			g_player.lineups[32][i].heroid = {0,0,0,0,0,0,0,0,0}
			g_player.lineups[32][i].relieferid = 0
		end
	end
end

function CrosspvpCache.getLineupHeroNum()
	local lineup = table.clone(g_player.lineups[32])
	for i,v in ipairs(lineup) do
		local num = 0
		for _i,_v in ipairs(v.heroid) do
			if _v ~= 0 then
				num = num + 1
			end
		end
		if v.relieferid ~= 0 then
			num = num + 1
		end
		if num > CrosspvpCache.heroNum then
			return true
		end
	end
end

function CrosspvpCache.islinehasHero(type)
	local  ishasHreo = {}
	for i,v in ipairs(g_player.lineups[type]) do
		local isHero = false
		for _i,_v in ipairs(v.heroid) do
			if _v ~= 0 then
				isHero = true
			end
		end
		ishasHreo[i] = isHero
	end
	local count = 0 
	for i,v in ipairs(ishasHreo) do
		if v then
			count = count + 1
		end
	end
	return count >= #ishasHreo

end

function CrosspvpCache.updateVieo(list)
	local info = {}
	for i,v in ipairs(list) do
		local data = {}
		data.headid			= v.headid
		data.frameid        = v.frameid
		data.level			= v.level
		data.name			= v.name
		data.score			= v.score
		data.battle_result	= v.battle_result
		data.battle_time	= v.battle_time	 + g_init_zone_time
		data.battle_ids     = {}
		data.server_title   = v.server_title
		for _i,_v in ipairs(v.battle_ids) do
			table.insert(data.battle_ids,_v)
		end
		table.insert(info,data)
	end
	return info
end
--冠军赛
function CrosspvpCache.initFinalData(reader)
	CrosspvpCache.open_time = reader.open_time + g_init_zone_time
	CrosspvpCache.round           = reader.round
	CrosspvpCache.final_max_rank  = reader.final_max_rank
	CrosspvpCache.is_join         = reader.is_join
	CrosspvpCache.showFinallist       = CrosspvpCache.updateRival(reader.list)
end

function CrosspvpCache.initGuessData(reader)
	CrosspvpCache.GuessOpenTime    = reader.open_time
	CrosspvpCache.GuessRound       = reader.round
	CrosspvpCache.final_score = reader.final_score
	CrosspvpCache.GuessInfo        = CrosspvpCache.initGuessInfo(reader.guess)
end

function CrosspvpCache.initGuessInfo(reader)
	local data = {}
	data.guess_player_id = reader.guess_player_id
	data.guess_score     = reader.guess_score
	local match_info = reader.match_info
	-- if g_server_time < g_getAppointTimestamp(0, 30, 20) and g_server_time >= g_getAppointTimestamp(0, 0, 20) and g_server_time < CrosspvpCache.endTime then
	-- 	if CrosspvpCache.round == reader.match_info.round then
	-- 		match_info.win_player_id = 0
	-- 	end
	-- end
	data.MatchInfo       = CrosspvpCache.initmatchInfo(match_info)
	return data
end

function CrosspvpCache.initmatchInfo(reader)
	local data = {}
	data.matchid    = reader.matchid
	data.round      = reader.round
	data.number     = reader.number
	data.win_player_id     = reader.win_player_id
	data.player1    = CrosspvpCache.updateRival({reader.player1})[1]
	data.player2    = CrosspvpCache.updateRival({reader.player2})[1]
	data.guess1     = CrosspvpCache.playerGuessInfo(reader.guess1)
	data.guess2     = CrosspvpCache.playerGuessInfo(reader.guess2)
	local battle_ids = {}
	for _i,_v in ipairs(reader.battle_ids) do
		table.insert(battle_ids,_v)
	end
	CrosspvpCache.battle_ids[reader.round] = CrosspvpCache.battle_ids[reader.round] or {}
	CrosspvpCache.battle_ids[reader.round][reader.win_player_id] = battle_ids
	data.battle_ids = battle_ids
	if data.player1.playerid == g_player.id or data.player2.playerid == g_player.id then
		CrosspvpCache.playerAllRound[g_player.id] = CrosspvpCache.playerAllRound[g_player.id] or {}
		table.insert(CrosspvpCache.playerAllRound[g_player.id],reader.round)
	end
	return data
end

function CrosspvpCache.playerGuessInfo(reader)
	local info = {}
	for i,v in ipairs(reader) do
		local data = {}
		data.name = v.name
		data.score = v.score
		table.insert(info,data)
	end
	return info
end


function CrosspvpCache.initAllmatch(reader)
	local data = {}
	for i,v in ipairs(reader.list) do
		-- if g_server_time < g_getAppointTimestamp(0, 30, 20) and g_server_time >= g_getAppointTimestamp(0, 0, 20) and g_server_time < CrosspvpCache.endTime then
		-- 	if CrosspvpCache.round == v.round then
		-- 		v.win_player_id = 0
		-- 	elseif CrosspvpCache.round < v.round  then
		-- 		v = {}
		-- 	end
		-- end
		if next(v) and v then
			data[v.round] =  data[v.round] or {} 
			local info = CrosspvpCache.initmatchInfo(v)
			table.insert(data[v.round],info) 
		end
	end
	return data
end

function CrosspvpCache.getPlayerMaxRound()
	if next(CrosspvpCache.playerAllRound) and CrosspvpCache.playerAllRound[g_player.id] then
		local MaxRound = 0
		for i,v in ipairs(CrosspvpCache.playerAllRound[g_player.id]) do
			if v > MaxRound then
				MaxRound = v
			end
		end
		if MaxRound == 0 then
			return 0,0
		end
		return #CrosspvpCache.fightInfo[MaxRound] * 2,MaxRound
	end
end

function CrosspvpCache.getCurRoundMatch(round,index)
	local group = { 4, 2, 4, 2, 1, 2, 1}
	if CrosspvpCache.getCurseasonfristRound() == 2 then
		group = { 4, 4, 2, 1, 1, 2, 1}
	end
	if index == 3 then
		group = { 4, 2, 4, 2, 4, 2, 1}
	end
	if not next( CrosspvpCache.fightInfo) then
		return
	end

	local data = {}
	if group[round] == 4 then
		table.insert(data,CrosspvpCache.getMathbyround(round,index))
	elseif group[round] == 2 then
		table.insert(data,CrosspvpCache.getMathbyround(round-1,index))
		table.insert(data,CrosspvpCache.getMathbyround(round,index))
	elseif group[round] == 1 then
		table.insert(data,CrosspvpCache.getMathbyround(round-2,index))
		table.insert(data,CrosspvpCache.getMathbyround(round-1,index))
		table.insert(data,CrosspvpCache.getMathbyround(round,index))
	end
	return data
end

function CrosspvpCache.getMathbyround(round,index)
	local group = { 4, 2, 4, 2, 1, 2, 1}
	if  CrosspvpCache.getCurseasonfristRound() == 2 then
		group = { 4, 4, 2, 1, 1, 2, 1}
	end
	if index == 3 then
		group = { 4, 2, 4, 2, 4, 2, 1}
	end
	local data = {}
	if not CrosspvpCache.fightInfo or  not CrosspvpCache.fightInfo[round] then
		if CrosspvpCache.finalState == 0 then
			if index == 1 then
				local maxRound = 32
				if round == 1 then
					maxRound = 128
				elseif round == 2 then
					maxRound = 64
				end
				for i=1,maxRound / 8 do
					table.insert(data,i)
				end
				return data
			end
		else
			return data
		end
	end
	for i,v in ipairs(CrosspvpCache.fightInfo[round]) do
		local index = math.floor((i - 1 ) / (group[round])) + 1
		data[index]  = data[index] or {}
		table.insert(data[index],v)
	end
	return data
end

function CrosspvpCache.getfinalRankbyid(id)
	for i,v in ipairs(CrosspvpCache.finalRank) do
		if v.playerid == id then
			return i,v
		end
	end
end

function CrosspvpCache.getGuessPlayerNum()
	if (#CrosspvpCache.GuessInfo.MatchInfo.guess1 + #CrosspvpCache.GuessInfo.MatchInfo.guess2) == 0 then
		return 0.50
	end
	return #CrosspvpCache.GuessInfo.MatchInfo.guess1 / (#CrosspvpCache.GuessInfo.MatchInfo.guess1 + #CrosspvpCache.GuessInfo.MatchInfo.guess2)
end

function CrosspvpCache.getCurseasonPlaynum()
	local max = 1
	if not CrosspvpCache.fightInfo then
		return max
	end
	for i,v in pairs(CrosspvpCache.fightInfo) do
		if i > max then
			max = i
			end
		end
	return max
end

function CrosspvpCache.getCurseasonfristRound()
	if not CrosspvpCache.fightInfo then
		return
	end
	local min = nil
	for i,v in pairs(CrosspvpCache.fightInfo) do
		if not min then
			min = i
		end
		if i < min then
			min = i
		end
	end
	return min
end

function CrosspvpCache.getLastRival()
	local  numStrong,lastRound = CrosspvpCache.getPlayerMaxRound()
	local data = CrosspvpCache.fightInfo[lastRound]
	for i,v in ipairs(data) do
		if v.player1.playerid == g_player.id then
			CrosspvpCache.lastRival = v.player1
		elseif v.player2.playerid == g_player.id then
			CrosspvpCache.lastRival = v.player2
		end
	end
	return CrosspvpCache.lastRival
end

function CrosspvpCache.isHaveMatch()
	local haveMatchRound = CrosspvpCache.getCurseasonfristRound() or 1
	local ishas = haveMatchRound > CrosspvpCache.round
	return ishas,haveMatchRound
end

function CrosspvpCache.isRivalHideLine(index)
	return g_isFinishByIndex(CrosspvpCache.rival.final_hide,index)
end

function CrosspvpCache.getHeroInfoBylines(lineuptype)
	local heros = {}
	for i,v in ipairs(g_player.lineups[lineuptype]) do
		heros[i] = heros[i] or {}
		heros[i].heroes = {}
		local fightpower = 0
		for j,m in ipairs(v.heroid) do
			if m ~= 0 then
				local hero = HeroCache.getHeroInfo(m)
				hero.wtype = 1
				hero.playerid = g_player.id
				hero.primaryid = hero.id
				fightpower = fightpower + hero.fight
				table.insert(heros[i].heroes,hero)
			end
		end
		if v.relieferid ~= 0 then
			local hero = HeroCache.getHeroInfo(v.relieferid)
			hero.wtype = 5
			hero.playerid = g_player.id
			hero.primaryid = hero.id
			fightpower = fightpower + hero.fight
			table.insert(heros[i].heroes,hero)
		end
		heros[i].fightpower = fightpower
	end
	local data = {}
	data.final_lineups = heros
	data.playerid = g_player.id
	return data
end

function CrosspvpCache.copyLines()
	if CrosspvpCache.islinehasHero(34) then
		return
	end
	local lineups = g_player.lineups[32]
    local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
	reader.lineuptype = 34
	for i,v in ipairs(lineups) do
		local lineups = reader.lineups:add()
		lineups.lineuptype = 34
		lineups.index = v.index
		lineups.formationid = v.formationid
		lineups.weaponid = v.weaponid
		lineups.heartenid = v.heartenid
		lineups.relieferid = v.relieferid
		for _i,_v in ipairs(v.heroid) do
			lineups.heroid:append(_v)
		end
		for _i,_v in ipairs(v.cards) do
			lineups.cards:append(_v)
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
end

function CrosspvpCache.saveLinebymyInfo()
	if  CrosspvpCache.myInfo.playerid == 0  then
		g_player.lineups[34][1] = PlayerCache.getEmptyLine()
		return
	end
	local lineups = {}
	local reliefer = {}
	for i,v in ipairs(CrosspvpCache.myInfo.final_lineups) do
		local index = v.index + 1
		lineups[index] = lineups[index] or PlayerCache.getEmptyLine()
		lineups[index].index = v.index
		lineups[index].lineuptype = 34
		lineups[index].formationid = v.formationid
		local lineup = {}
		for _i,_v in ipairs(v.heroes) do
			if _v.wtype == 1 then
				lineups[index].heroid[_v.position] = _v.primaryid
			elseif _v.wtype == 2 then
				lineups[index].weaponid = _v.configid
			elseif _v.wtype == 3 then
				lineups[index].heartenid = _v.configid
			elseif _v.wtype == 6 then
				lineups[index].cards = _v.skill_ids
			elseif _v.wtype == 5 then
				lineups[index].relieferid = _v.primaryid
			end
		end
	end
	g_player.lineups[34] = lineups
end

function CrosspvpCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CROSSPVP_INFO_RESP then
		CrosspvpCache.initData(reader)
	elseif msgId == msg_pb.MSGID_CROSSPVP_REFRESH_RESP then
		if reader.returncode == 0 then
			CrosspvpCache.rival_list = CrosspvpCache.updateRival(reader.rival_list)
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_LIST_RESP then
		if reader.returncode == 0 then
			CrosspvpCache.list = CrosspvpCache.updateRival(reader.list)
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_CHALLENGE_RESP then
		if reader.returncode == 0 then
			CrosspvpCache.rank = reader.rank
			-- CrosspvpCache.score = reader.score
			NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_INFO_REQ)
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_REFRESH_RESP and reader.returncode == 0 then
		CrosspvpCache.rival_list = CrosspvpCache.updateRival(reader.rival_list)
	elseif msgId == msg_pb.MSGID_CROSSPVP_VICTORY_AWARD_RESP and reader.returncode == 0 then
		CrosspvpCache.box_win = reader.box_win
	elseif msgId == msg_pb.MSGID_CROSSPVP_PRAISE_RESP and reader.returncode == 0 then
		CrosspvpCache.updatelist(reader.info)
		CrosspvpCache.praise = reader.praise
	elseif msgId == msg_pb.MSGID_CROSSPVP_RECORD_RESP and reader.returncode == 0 then
		CrosspvpCache.BattleList = CrosspvpCache.updateVieo(reader.list)
	elseif msgId == msg_pb.MSGID_LINEUP_SAVE_EXTEND_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_INFO_RESP and reader.returncode == 0 then
		if reader.returncode == 0 then
			CrosspvpCache.finalState = 1
			
		else
			CrosspvpCache.finalState = 0
		end
		CrosspvpCache.initFinalData(reader)
		CrosspvpCache.myInfo = CrosspvpCache.updateRival({reader.info})[1]
		CrosspvpCache.copyLines()
		CrosspvpCache.endTime = CrosspvpCache.open_time + 7 * 24 * 3600 - 1
		-- CrosspvpCache.saveLinebymyInfo()
		if g_server_time >= CrosspvpCache.endTime - 4 * 3600 and CrosspvpCache.state == 4 and next(CrosspvpCache.showFinallist) then
			local str = GameUserDefault.getString('kingwar_'..g_player.id..'_opentime')
			if str == "" then
				GameUserDefault.setString('kingwar_'..g_player.id..'_opentime',reader.open_time)
				g_openDlgWithName("UIKingWarWiner")
			else
				if tonumber(string.split(str,"_")[1]) ~= reader.open_time then
					GameUserDefault.setString('kingwar_'..g_player.id..'_opentime',reader.open_time)
					g_openDlgWithName("UIKingWarWiner")
				end
			end
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_MATCH_LIST_REQ)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_RESP and reader.returncode == 0 then
		CrosspvpCache.finalRank = CrosspvpCache.updateRival(reader.list)
		CrosspvpCache.praise_ids = reader.praise_ids
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_RESP and reader.returncode == 0 then
		CrosspvpCache.initGuessData(reader)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_LIST_RESP and reader.returncode == 0 then
		printLog(reader)
		CrosspvpCache.GuessList = {}
		for i,v in ipairs(reader.list) do
			table.insert(CrosspvpCache.GuessList,CrosspvpCache.initGuessInfo(v))
		end
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_STATE_RESP and reader.returncode == 0 then
		CrosspvpCache.state = reader.state
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_MATCH_LIST_RESP and reader.returncode == 0 then
		CrosspvpCache.playerAllRound = {}
		CrosspvpCache.fightInfo = CrosspvpCache.initAllmatch(reader)
		local  numStrong,lastRound = CrosspvpCache.getPlayerMaxRound()
		local round = 0
		local reader2 = crosspvp_pb.MSG_CROSSPVP_FINAL_RIVAL_REQ()
		if CrosspvpCache.round and lastRound and lastRound < CrosspvpCache.round then
			round = lastRound
		end
		reader2.round = round
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RIVAL_REQ,reader2)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_BET_RESP and reader.returncode == 0 then
		CrosspvpCache.final_score = reader.final_score
		-- CrosspvpCache.GuessInfo   = CrosspvpCache.initGuessInfo(reader.guess)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_RIVAL_RESP and reader.returncode == 0 then
		CrosspvpCache.rival = CrosspvpCache.updateRival({reader.rival})[1]
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_HIDE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_INFO_REQ)
	elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_PRAISE_RESP and reader.returncode == 0 then
		
	end
end


function CrosspvpCache.updatelist(player)
	local  list = table.clone(CrosspvpCache.list)
	for i,v in ipairs(list) do
		if v.playerid == player.playerid then
			CrosspvpCache.list[i].praise = player.praise
		end
	end
end

function CrosspvpCache.setheroNumAndcost()
	for i,v in ipairs(g_tabSrc("TAB_CrossPvpHeros")) do
		if CrosspvpCache.world_level and v.u_Level[1] <= CrosspvpCache.world_level and v.u_Level[2] >= CrosspvpCache.world_level  then
			CrosspvpCache.cost = v.u_Cost
			CrosspvpCache.heroNum = v.Hero
			break
		else
			if i == 1 then
				CrosspvpCache.cost = v.u_Cost
				CrosspvpCache.heroNum = v.Hero
			end
		end
	end
	-- CrosspvpCache.heroNum = 3
end

function CrosspvpCache.synLineups()
	if not CrosspvpCache.islinehasHero(32) then
		g_showTipsById(2846)
		return
	end
	local lineups = g_player.lineups[32]
    local reader = lineup_pb.MSG_LINEUP_SAVE_EXTEND_REQ()
	reader.lineuptype = 34
	for i,v in ipairs(lineups) do
		local lineups = reader.lineups:add()
		lineups.lineuptype = 34
		lineups.index = v.index
		lineups.formationid = v.formationid
		lineups.weaponid = v.weaponid
		lineups.heartenid = v.heartenid
		lineups.relieferid = v.relieferid
		for _i,_v in ipairs(v.heroid) do
			lineups.heroid:append(_v)
		end
		for _i,_v in ipairs(v.cards) do
			lineups.cards:append(_v)
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_EXTEND_REQ,reader)
end

function CrosspvpCache.allredpot()
	if CrosspvpCache.supremacyredpot() then
		return true
	end
	if CrosspvpCache.redpotchanllgeVideo() then
		return true
	end

	if CrosspvpCache.shopReddot() then
		return true
	end	
	if CrosspvpCache.boxReddot() then
		return true
	end
end

function CrosspvpCache.boxReddot()
	local  num = CrosspvpCache.victory_count or 0
	for i,v in ipairs(g_tabSrc("TAB_CrossPvpWinReward")) do
		
		if v.WinTimes <= num then
			if CrosspvpCache.box_win >= v.WinTimes then
				
			else
				return true
			end
		end
		
	end
end
function CrosspvpCache.finalRedpot()
	if CrosspvpCache.praiseidsRedpot() then
		return true
	end
	if CrosspvpCache.guessRedpot() then
		return true
	end
end

function CrosspvpCache.praiseidsRedpot()
	if CrosspvpCache.finalRank and  #CrosspvpCache.finalRank > 0 and CrosspvpCache.praise_ids and #CrosspvpCache.praise_ids < g_tab("TAB_GlobleValue",10405,"Value") then
		return true
	end
end

function CrosspvpCache.guessRedpot()
	if g_server_time >= g_getAppointTimestamp(0, 0, 12) and g_server_time < g_getAppointTimestamp(0, 0, 20) and CrosspvpCache.endTime and g_server_time <= CrosspvpCache.endTime and CrosspvpCache.GuessInfo and CrosspvpCache.GuessInfo.MatchInfo.player1.playerid ~= 0 and  CrosspvpCache.GuessInfo.guess_player_id == 0 then
		if CrosspvpCache.getCurseasonfristRound() <= CrosspvpCache.round and CrosspvpCache.round <= 7 then
			return true
		end
	end
end


function CrosspvpCache.supremacyredpot(pushType,index)
	-- dump(index)
	-- if index ~= 0 then
	-- 	local isShoww = false
	-- 	if g_isFinishByIndex(CrosspvpCache.praise, 4 - index) then
	-- 		isShoww =  false
	-- 	else
	-- 		isShoww = true
	-- 	end
	-- 	return isShoww
	-- else

	if CrosspvpCache.praise and CrosspvpCache.list and #CrosspvpCache.list > 0 then
		for i=1,3 do
			if not g_isFinishByIndex(CrosspvpCache.praise, 4 - i) then
				return true
			end
		end
	end
end

function CrosspvpCache.redpotchanllgeVideo()
	local oldid = GameUserDefault.getString("supremacy_chanllgeVideo_"..g_player.id)
	local newid = 0
	local newtime = 0
	for i,v in ipairs(CrosspvpCache.BattleList) do
		if newtime < v.battle_time and not g_isFinishByIndex(v.battle_result,2) then
			newid = v.battle_ids[1]
			newtime = v.battle_time
		end
	end
	if oldid == "" and newid ~= 0 then
		CrosspvpCache.oldvideoredid = newid
		GameUserDefault.setString("supremacy_chanllgeVideo_"..g_player.id,newid)
	end
	if tonumber(oldid) and tonumber(oldid) ~= newid and newid ~= 0  then
		CrosspvpCache.oldvideoredid = newid
		return true
	end
end

function CrosspvpCache.shopReddot()
	if g_tab("TAB_GlobleValue",10367,"Value") > g_player.lv and g_player.svropenday < g_tab("TAB_GlobleValue",10366,"Value") then
		return
	end
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UISupremacy'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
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

return CrosspvpCache