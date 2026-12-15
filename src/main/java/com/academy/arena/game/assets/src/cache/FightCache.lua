local FightCache = {}

FightCache.battleData = {}
FightCache.autoSave = false
FightCache.raceFightGround = {
		GameConst.FIGHT_TYPE_2011,
		GameConst.FIGHT_TYPE_2012,
		GameConst.FIGHT_TYPE_2013,
		GameConst.FIGHT_TYPE_2014,
		GameConst.FIGHT_TYPE_2015,
	}

function FightCache.setBattleData(data,roundIndex,fireIndex,datalist,dataIndex)
	if not data then
		return
	end
	if FightCache.battleData[data.fighttype] then
		FightCache.battleData[data.fighttype].changeTime = os.time()
		FightCache.battleData[data.fighttype].lastoutRoundIndex = roundIndex
		FightCache.battleData[data.fighttype].lastoutFireIndex = fireIndex
		FightCache.battleData[data.fighttype].datalist = datalist
		FightCache.battleData[data.fighttype].dataIndex = dataIndex
		print('Fcache更新缓存---fighttype=', 'data.fighttype:'..data.fighttype, 'roundIndex:'..roundIndex, 'fireIndex:'..fireIndex)
	end

end

function FightCache.calFightTimes(data,_type,fight_des,leftName,rightName,award,otherData,datalist,dataIndex)
	if data.goundid and data.goundid > 0 then
		local allTimes = 0
		local playSpeedScale = {1,1.2,1.5}
		local playSpeed = 1
		if GameUserDefault.getString(g_player.id.."fight_speed") == "" then
			playSpeed = 1
		else
			playSpeed = tonumber(GameUserDefault.getString(g_player.id.."fight_speed")) 
		end
		for roundIndex,round in ipairs(data.round) do
			for fireIndex,action in pairs(round.action) do
				if action.atype == 1 then
					allTimes = allTimes + g_tab("TAB_GlobleValue", 10127, 'Value') / playSpeedScale[playSpeed] / 1000
				elseif action.atype == 2 then
					allTimes = allTimes + g_tab("TAB_GlobleValue", 10126, 'Value') / playSpeedScale[playSpeed] / 1000
				end
				action.runTime = allTimes	
			end
		end
		if data.fighttype == GameConst.FIGHT_TYPE_1001 or data.fighttype == GameConst.FIGHT_TYPE_2000 then
			allTimes = allTimes + g_tab("TAB_GlobleValue",1005,'Value')
		end


		print("Fcache新增缓存--------data.fighttype:", data.fighttype, 'endTime:', os.time() + allTimes, 'allTimes:', allTimes)
		FightCache.battleData[data.fighttype] = data
		FightCache.battleData[data.fighttype].endTime = os.time() + allTimes
		FightCache.battleData[data.fighttype]._type = _type
		FightCache.battleData[data.fighttype].fight_des = fight_des
		FightCache.battleData[data.fighttype].leftName = leftName
		FightCache.battleData[data.fighttype].rightName = rightName
		FightCache.battleData[data.fighttype].award = award
		FightCache.battleData[data.fighttype].otherData = otherData
		FightCache.battleData[data.fighttype].datalist = datalist
		FightCache.battleData[data.fighttype].dataIndex = dataIndex
		if g_is_ios_check then
			return
		end
		if g_manager:find('UICity') then

			g_manager:find('UICity'):drawEffBattleIn()
		end
	end
end

function FightCache.removeBattleData(fighttype)
	print('[Fcache]移除缓存-=-=-=-=-=-=fighttype-=-=-=-=-=-', fighttype)
	FightCache.battleData[fighttype] = nil
	if g_manager:find('UICity') then
		g_manager:find('UICity'):drawEffBattleIn()
	end
end

function FightCache.updateTime()
	local scheduler = cc.Director:getInstance():getScheduler()
	if fightcachescheduler then
		scheduler:unscheduleScriptEntry(fightcachescheduler)
	end
	local speedNum = 1
	if GameUserDefault.getString("UISpaceSetUp_speed_"..g_player.id) ~= "" then
		speedNum = 0.5 
	end
	fightcachescheduler = scheduler:scheduleScriptFunc(FightCache.scheduleCall,speedNum,false)
end

function FightCache.scheduleCall()
	-- print('FightCache.battleData = #', FightCache.battleData)
	-- for i,v in pairs(FightCache.battleData) do
	-- 	print(i,os.time(),v.endTime)
	-- end
	if g_init_time_go and g_init_zone_time then
		if not g_speedNumStart then
			g_speedNumStart = socket.gettime()
		end
		local offset = math.floor(socket.gettime() - g_speedNumStart)
		if offset ~= 0 then
			g_speedNumStart = socket.gettime()
		end
		g_init_time_go = g_init_time_go + offset
		g_server_time =  g_init_servertime + g_init_zone_time + g_init_time_go
	end
	for k,v in pairs(FightCache.battleData) do
		-- print('k, os.time() , v.endTime', k, os.time() , v.endTime)
		-- print(v.endTime ~= nil and os.time() >= v.endTime)
		if v.endTime ~= nil and os.time() >= v.endTime then
			-- print(v._type)
			if FightCache.checkFightTypeState(v) then --后台不结束，持续跑
				FightCache.fightTypeHandler(v)
			elseif k == GameConst.FIGHT_TYPE_7001 then
				if v.dataIndex ~= #v.datalist then -- 没有跑完
					FightCache.calFightTimes(v.datalist[v.dataIndex+1],v._type,v.fight_des,v.leftName,v.rightName,v.award,v.otherData,v.datalist,v.dataIndex + 1)
				else
					FightCache.openFightResult(v)
				end
			elseif k == GameConst.FIGHT_TYPE_12000 then
				if v.datalist and v.dataIndex ~= #v.datalist then -- 没有跑完
					FightCache.calFightTimes(v.datalist[v.dataIndex+1],v._type,v.fight_des,v.leftName,v.rightName,v.award,v.otherData,v.datalist,v.dataIndex + 1)
				else
					FightCache.openFightResult(v)
				end
			elseif k == GameConst.FIGHT_TYPE_17000 then
				if v.datalist and v.dataIndex ~= #v.datalist then -- 没有跑完
					FightCache.calFightTimes(v.datalist[v.dataIndex+1],v._type,v.fight_des,v.leftName,v.rightName,v.award,v.otherData,v.datalist,v.dataIndex + 1)
				else
					FightCache.openFightResult(v)
				end
			elseif k == GameConst.FIGHT_TYPE_5004 or k == GameConst.FIGHT_TYPE_5006 then
				if v.datalist and v.dataIndex ~= #v.datalist then -- 没有跑完
					FightCache.calFightTimes(v.datalist[v.dataIndex+1],v._type,v.fight_des,v.leftName,v.rightName,v.award,v.otherData,v.datalist,v.dataIndex + 1)
					FightCache.setBattleData(v.datalist[v.dataIndex+1],1,1,v.datalist,v.dataIndex+1)
				else
					FightCache.openFightResult(v)
				end
			elseif k == GameConst.FIGHT_TYPE_2004 then
				if v.datalist and v.dataIndex ~= #v.datalist then -- 没有跑完
					FightCache.calFightTimes(v.datalist[v.dataIndex+1],v._type,v.fight_des,v.leftName,v.rightName,v.award,v.otherData,v.datalist,v.dataIndex + 1)
					FightCache.setBattleData(v.datalist[v.dataIndex+1],1,1,v.datalist,v.dataIndex+1)
				else
					FightCache.openFightResult(v)
				end
			else
				FightCache.openFightResult(v)
			end
		end
	end





end

function FightCache.onMessage(msgId,reader) 
	if msgId == msg_pb.MSGID_INFINITETRIAL_OPEN_RESP and reader.returncode == 0 then  --无尽试炼挑战 （上线获取）
		if AdventureCache.openData.play == 1 then
			local fight_des = nil
			for i,v in ipairs(reader.infinitelist) do
				if v.ctype == reader.ctype then
					if LocalData.getEndlessLevelData(v.ctype, v.curchapterid) then
						fight_des = LocalData.getEndlessLevelData(v.ctype, v.curchapterid).s_Name
					end
				end
			end
			if fight_des ~= nil then
				local battleData = UILine:getBattleData(reader)
				FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_3001, fight_des, g_player.name, fight_des, reader.award, {})
				FightCache.setBattleData(battleData,1,1)
			else
				print('无尽试炼战斗缓存关卡不存在 ctype='..reader.ctype)
			end
		end
	elseif msgId == msg_pb.MSGID_INFINITETRIAL_CHALLENGE_RESP then
		if reader.returncode == 0 then --无尽试炼连续请求战斗 ||  重新战斗
			local ctype, curchapterid, maxchapterid, over = AdventureCache.getCurchapterData()
			if curchapterid <= AdventureCache.getcmaxchapterid() then
				if LocalData.getEndlessLevelData(ctype, curchapterid) then
					local fight_des = LocalData.getEndlessLevelData(ctype, curchapterid).s_Name
					local battleData = UILine:getBattleData(reader)
					FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_3001, fight_des, g_player.name, fight_des, reader.award, {})
					FightCache.setBattleData(battleData,1,1)
				end
			end
		else
			local reader = infinitetrial_pb.MSG_INFINITETRIAL_CANCElCHALLENGE_REQ()
			reader.ctype = AdventureCache.openData.ctype
			NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CANCElCHALLENGE_REQ,reader)

			local v = FightCache.battleData[GameConst.FIGHT_TYPE_3001]
			FightCache.openFightResult(v)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
		if g_fighttype_10002_report == 1 then
			local v = FightCache.battleData[GameConst.FIGHT_TYPE_10002]
			if reader.returncode == 0 then
				local battledata = UILine:getBattleData(reader)
				v.datalist[v.dataIndex + 1] = battledata
				FightCache.calFightTimes(battledata,v._type,v.fight_des,v.leftName,v.rightName,v.award,v.otherData,v.datalist,v.dataIndex + 1)
			else
				FightCache.openFightResult(v)
			end
			g_fighttype_10002_report = nil
		end
	end
end

--类持续挂机需求
function FightCache.checkFightTypeState(cache)
	local _type = cache._type
	if _type == GameConst.FIGHT_TYPE_3001 then
		-- dump(AdventureCache.lineupHaveAliveHeros())
		if AdventureCache.lineupHaveAliveHeros() then
			local ctype, curchapterid, maxchapterid, over = AdventureCache.getCurchapterData()
			if over == 1 then
				return false
			end
			if curchapterid < AdventureCache.getcmaxchapterid() then
				return true
			end
			return false
		else
			local reader = infinitetrial_pb.MSG_INFINITETRIAL_CANCElCHALLENGE_REQ()
			reader.ctype = AdventureCache.openData.ctype
			NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CANCElCHALLENGE_REQ,reader)
			return false
		end
	elseif _type == GameConst.FIGHT_TYPE_10002 then
		local v = FightCache.battleData[GameConst.FIGHT_TYPE_10002]
		if v.datalist and v.dataIndex ~= #v.datalist then -- 没有跑完
			return true
		end
	elseif _type == GameConst.FIGHT_TYPE_17000 then
		local v = FightCache.battleData[GameConst.FIGHT_TYPE_17000]
		if v.datalist and v.dataIndex ~= #v.datalist then -- 没有跑完
			return true
		end
	end
	return false
end

--类持续挂机操作
function FightCache.fightTypeHandler(cache)
	local _type = cache._type
	if _type == GameConst.FIGHT_TYPE_3001 then  --界限挑战
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3001) then --战斗进行中，cache不用重复跑
			return
		end 
		
		local ctype, curchapterid, maxchapterid, over, initchapterid, first, rewardchapterid = AdventureCache.getCurchapterData()
		-- print('FightCache.fightTypeHandler  -----  ctype, curchapterid, maxchapterid, over', ctype, curchapterid, maxchapterid, over)
		local ChoseCd = g_tab('TAB_EndlessChose', 1, 'ChoseCd')
		if ((curchapterid - initchapterid) % ChoseCd) == 0 then  --无尽试炼buff
			if AdventureCache.trialSkill.choosecooltime and AdventureCache.trialSkill.choosecooltime - g_now_time() > 0 then  --选择后冷却10s
				--选择后冷却
			else
				if AdventureCache.trialSkill.advnoticetime == nil then
					if g_manager:find('UIAdventureTrialSelect') then
					else
						GameUserDefault.setString('adv_chooseskill'..g_player.id, 'true')
						local UICity = g_manager:find("UICity")
						if UICity then
							UICity:noticeAdvbuff()
						end
					end
				elseif AdventureCache.trialSkill.advnoticetime <= g_now_time() then
					if not g_manager:find("UICity") then
						AdventureCache.trialSkill.choosecooltime = g_now_time() + 10
						AdventureCache.trialSkill.advnoticetime = nil
						AdventureCache.setTrialSkills()
						local skills = AdventureCache.trialSkill.skill
						local skillid
						if #skills == 1 then
							skillid = skills[1]
						else
							skillid = skills[math.random(#skills)]
						end
						AdventureCache.openData.skillids = {}
						table.insert(AdventureCache.openData.skillids, skillid)

						local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHOSESKILL_REQ()
						reader.skillids:append(skillid)
						NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHOSESKILL_REQ,reader)
						GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')

						local reader_ = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
						reader_.reset = 0
						reader_.ctype = AdventureCache.openData.ctype
						NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,reader_)

						AdventureCache.trialSkill.skill = nil
					end
				end
			end
		else
			if cache.returncode == 1 then
				local reader = infinitetrial_pb.MSG_INFINITETRIAL_CHALLENGE_REQ()
				reader.reset = 0
				reader.ctype = ctype
				NetWorkManager.sendMsg(msg_pb.MSGID_INFINITETRIAL_CHALLENGE_REQ,reader)	
			else
				if cache.award and #cache.award > 0 then
					g_openDlgWithName("UIAdventureTrialEnd", nil, {notes = cache.notes, award = cache.award})
				end
				FightCache.removeBattleData(cache.fighttype)
			end
		end
	elseif _type == GameConst.FIGHT_TYPE_10002 then --全名竞技赛
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_10002) then --战斗进行中，cache不用重复跑
			return
		end
		if not g_fighttype_10002_report then
			g_fighttype_10002_report = 1
			local v = FightCache.battleData[GameConst.FIGHT_TYPE_10002]
			g_fightVideo(v.datalist[v.dataIndex+1])
		end
	end
end

--战斗结果
function FightCache.openFightResult(cache)
	if not cache then
		return
	end
	if g_manager:findMore("UILine",cache._type) then --战斗进行中
		return
	end 
	if g_is_ios_check then
		FightCache.removeBattleData(cache.fighttype)
		return
	end
	local _type = cache._type
	if _type == GameConst.FIGHT_TYPE_3001 then  --无尽试炼结束
		FightCache.removeBattleData(cache.fighttype)
		if cache.award and #cache.award > 0 then
			g_openDlgWithName("UIAdventureTrialEnd", nil, {notes = cache.notes, award = cache.award})
		end
	elseif _type == GameConst.FIGHT_TYPE_5000 then  --竞技场
		local fighttype = cache.fighttype
		g_openDlgWithName("UIArenaEnd",nil,{
			fight_type = cache._type,
			battleData = cache,
			award = cache.award,
			fight_des = cache.fight_des,
			leftName = g_player.name,
			rightName = cache.rightName
		})
		
		FightCache.removeBattleData(cache.fighttype)
		g_closeMoreDlgWithName("UILine",fighttype)
	elseif _type == GameConst.FIGHT_TYPE_5002 then  --跨服排位
		local fighttype = cache.fighttype
		g_openDlgWithName("UIMartialArtsWin",nil,{
			fight_type = cache._type,
			battleData = cache,
			award = cache.award,
			fight_des = cache.fight_des,
			leftName = g_player.name,
			rightName = cache.rightName,
			fightdata = cache.fightdata
		})
		FightCache.removeBattleData(cache.fighttype)
		g_closeMoreDlgWithName("UILine",fighttype)

	elseif _type == GameConst.FIGHT_TYPE_13001 then  --至尊段位赛
		local fighttype = cache.fighttype
		g_openDlgWithName("UISupremeFightWin",nil,{
			fight_type = cache._type,
			battleData = cache,
			award = cache.award,
			fight_des = cache.fight_des,
			leftName = g_player.name,
			rightName = cache.rightName,
			fightdata = cache.fightdata
		})
		FightCache.removeBattleData(cache.fighttype)
		g_closeMoreDlgWithName("UILine",fighttype)		
	elseif _type == GameConst.FIGHT_TYPE_13002 then  --至尊段位赛
		local fighttype = cache.fighttype
		g_openDlgWithName("UISupremeHeatsWin",nil,{
			fight_type = cache._type,
			battleData = cache,
			award = cache.award,
			fight_des = cache.fight_des,
			leftName = g_player.name,
			rightName = cache.rightName,
			rivaldata = cache.otherData.changeRivaldata,
			fightdata = cache.fightdata
		})
		FightCache.removeBattleData(cache.fighttype)
		g_closeMoreDlgWithName("UILine",fighttype)	
	elseif _type == GameConst.FIGHT_TYPE_4000 then 	--公会副本
		FightCache.removeBattleData(cache.fighttype)
		g_openDlgWithName("UIGuildCopiesEnd", nil, {
			battleData = cache, 
			notes = cache.notes, 
			award = cache.award, 
			leveleid = cache.otherData.guildleveleid
		})
	elseif _type == GameConst.FIGHT_TYPE_2000 then 	--无限之塔
		FightCache.removeBattleData(cache.fighttype)
		if cache.returncode == 1 then
			g_openDlgWithName("UITowerEnd", nil, {
				_type = cache._type,
				battleData = cache,
				award = cache.award,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName
			})
		else
            g_openDlgWithName("UILose", nil, { fight_des = cache.fight_des })
		end
	elseif table.indexOf(FightCache.raceFightGround,_type) then
		FightCache.removeBattleData(cache.fighttype)
		if cache.returncode == 1 then
			g_openDlgWithName("UIRaceTowerEnd", nil, {
				_type = cache._type,
				battleData = cache,
				award = cache.award,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName,
				layer = cache.otherdata.id,
				raceTower = table.clone(cache.otherdata)
			})
		else
			g_openDlgWithName("UILose",nil, {
				_type = cache._type,
				battleData = cache,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName,
				layer = cache.otherdata.id,
				raceTower = table.clone(cache.otherdata)
			})
		end
	elseif _type == GameConst.FIGHT_TYPE_6002 then 	--次元逆袭
		FightCache.removeBattleData(cache.fighttype)
		g_openDlgWithName("UIReverseEnd", nil, {
			award = cache.award,
			leftName = g_player.name,
			notes = cache.notes,
			rank = cache.otherData.bossrank,
			curhurt = cache.otherData.bosscurhurt,
			sumhurt = cache.otherData.bosssumhurt,
			rightName = cache.def.name,
			battledata = cache
		})
	elseif _type == GameConst.FIGHT_TYPE_19000 then
		FightCache.removeBattleData(cache.fighttype)
		if cache.returncode == 1 then
			-- self.award = reader.award
			-- self.star_award = reader.star_award
			-- self.boss_star = reader.boss_star
			-- self.battleData = self:getBattleData(reader)
			-- self.otherData = self.otherData or {}
			-- self.otherData.award = self.award
			-- self.otherData.boss_star = self.boss_star
			-- self.otherData.star_award = self.star_award
			-- self.battleData.otherdata = self.otherData 
			g_openDlgWithName("UIThreeWaysWin", nil, {
				_type = cache._type,
				battleData = cache,
				award = cache.award,
				boss_star = cache.otherdata.boss_star,
				leftName = g_player.name,
				rightName = ThreeWaysCache.battleData.s_Name

			})
		else
			g_openDlgWithName("UILose",nil, {
				_type = cache._type,
				battleData = cache,
				fight_des = ThreeWaysCache.battleData.s_Name,
				leftName = g_player.name,
				rightName =ThreeWaysCache.battleData.s_Name,
			})
		end	
	elseif _type == GameConst.FIGHT_TYPE_5006 then 	--艾恩葛朗特
		FightCache.removeBattleData(cache.fighttype)
		if cache.returncode == 1 then
			g_openDlgWithName("UIMagicWishFightWin", nil, {
				fight_type = cache._type,
				battleData = cache,
				award = cache.award,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName,
				datalist = cache.datalist,
				otherdata = cache.otherData,
			})	
		else
			g_openDlgWithName("UIMagicWishFightLose", nil, {
				fight_type = cache._type,
				battleData = cache,
				award = cache.award,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName,
				datalist = cache.datalist,
				otherdata = cache.otherData,
			})	
		end	
	elseif _type == GameConst.FIGHT_TYPE_10000 then 	--跨服试炼
		FightCache.removeBattleData(cache.fighttype)
		g_openDlgWithName("UIActivityTitleFightEnd", nil, cache.otherData)
	elseif _type == GameConst.FIGHT_TYPE_10002 then 	--全名竞技	
		FightCache.removeBattleData(cache.fighttype)
		g_openDlgWithName("UIAllHeroWin", nil, {
			fight_type = cache._type, 
			battleData = CompetitionCache.battleData, 
			award = cache.award
		})
	elseif _type == GameConst.FIGHT_TYPE_10001 then 	--神器活动	
		FightCache.removeBattleData(cache.fighttype)
		g_openDlgWithName("UIReward",DlgManager._window,cache.award)
	elseif cache.otherData and cache.otherData.isMaze then
	elseif _type == GameConst.FIGHT_TYPE_7001 then --组队赛
		FightCache.removeBattleData(cache.fighttype)
		g_openDlgWithName("UIHeroRaceEnd",nil,{fightlog = g_team_fightlog})
	elseif _type == GameConst.FIGHT_TYPE_12000 then --岐山之战
		FightCache.removeBattleData(cache.fighttype)
		local level
		for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
			if v.Stage == cache.otherData.stage and v.Level == cache.otherData.level then
				level = v
				break
			end
		end
		if #cache.datalist > 1 then
			if cache.datalist[2].returncode == 1 then
				g_openDlgWithName("UIWarEnd", nil, cache.otherData)
			else
				g_openDlgWithNameMore("UILose",DlgManager._tips,{
					fight_type = cache._type,
					battleData = cache,
					award = cache.award,
					fight_des = cache.fight_des,
					leftName = g_player.name,
					rightName = cache.rightName,
					datalist = cache.datalist,
					otherdata = cache.otherData,
					level = level
				})
			end
		else
			if cache.datalist[1].returncode == 1 then
				g_openDlgWithName("UIWarEnd", nil, cache.otherData)
			else
				g_openDlgWithNameMore("UILose",DlgManager._tips,{
					fight_type = cache._type,
					battleData = cache,
					award = cache.award,
					fight_des = cache.fight_des,
					leftName = g_player.name,
					rightName = cache.rightName,
					datalist = cache.datalist,
					otherdata = cache.otherData,
					level = level
				})
			end
		end
	elseif _type == GameConst.FIGHT_TYPE_14001 then --远征
		if cache.returncode == 1 then
			g_openDlgWithNameMore("UIExpedWin",DlgManager._tips,{
				battleData = cache,
				leftName = g_player.name,
				rightName = cache.rightName
			})
		else
			g_openDlgWithNameMore("UILose",DlgManager._tips,{
				fight_type = cache._type,
				battleData = cache,
				award = cache.award,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName
			})
		end
		FightCache.removeBattleData(cache.fighttype)
	elseif _type == GameConst.FIGHT_TYPE_4003 then --公会boss
		-- if cache.returncode == 1 then
			g_openDlgWithNameMore("UIGuildBossWin",DlgManager._tips,{
				battledata = cache,
				notes = cache.notes,
				leftName = g_player.name,
				facbosshurt = cache.otherData.facbosshurt,
				rightName = cache.rightName
			})
		-- else
		-- 	g_openDlgWithNameMore("UILose",DlgManager._tips,{
		-- 		fight_type = cache._type,
		-- 		battleData = cache,
		-- 		award = cache.award,
		-- 		fight_des = cache.fight_des,
		-- 		leftName = g_player.name,
		-- 		rightName = cache.rightName
		-- 	})
		-- end
		FightCache.removeBattleData(cache.fighttype)
	elseif _type == GameConst.FIGHT_TYPE_3004 then	
		g_openDlgWithName("UIAdventureRebirthWin", nil, {
			leftName = g_player.name,
			notes = cache.notes,
			facbosshurt = cache.otherData.facbosshurt,
			rightName = cache.rightName,
			battledata = cache,
			award = cache.award,
			challenge_award = cache.otherData.challenge_award,
			boss_id = cache.otherdata.bossid
		})		
		FightCache.removeBattleData(cache.fighttype)
	elseif _type == GameConst.FIGHT_TYPE_17000 then
		if DuelkingCache.fightendinfo.result == 1 then
			if DuelkingCache.fightendinfo.complete == 1 then
				g_openDlgWithName("UIDuelKingdomWin", nil, {
				fight_type = cache._type,
				battleData = cache,
				win = cache.returncode,
				award = cache.award,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = cache.def.name
			})
			else
				g_openDlgWithName("UIDuelKingWin", nil, {
				fight_type = cache._type,
				battleData = cache,
				win = cache.returncode,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = cache.def.name
			})
			end
		else
			g_openDlgWithName("UIDuelKingLose", nil, {
				fight_type = cache._type,
				battleData = cache,
				win = cache.returncode,
				award = cache.award,
				fight_des = fight_des,
				leftName = g_player.name,
				rightName = cache.def.name
			})
		end
		FightCache.removeBattleData(cache.fighttype)
	elseif _type == GameConst.FIGHT_TYPE_5004 then
		if cache.otherData.islookVideo then
			return
		end
		g_openDlgWithName("UISupremacyFight", nil, {
			fight_type = cache._type,
			battleData = cache.datalist,
			win = cache.returncode,
			award = cache.award,
			fight_des = fight_des,
			leftName = g_player.name,
			rightName = cache.def.name,
			heroData = cache.otherData.heroData,
		})	
		FightCache.removeBattleData(cache.fighttype)
	else
		local fighttype = cache.fighttype
		if cache.returncode == 1 then
			g_openDlgWithNameMore("UIWin",DlgManager._tips,{
				fight_type = cache._type,
				battleData = cache,
				award = cache.award,
				fight_des = cache.fight_des,
				leftName = g_player.name,
				rightName = cache.rightName
				})
		else
			if g_manager:find("UIWeakGuide") or g_manager:find("UIGuide") then
			else
				g_openDlgWithNameMore("UILose",DlgManager._tips,{
					fight_type = cache._type,
					battleData = cache,
					award = cache.award,
					fight_des = cache.fight_des,
					leftName = g_player.name,
					rightName = cache.rightName
					})
			end
		end
		FightCache.removeBattleData(cache.fighttype)
		g_closeMoreDlgWithName("UILine",fighttype)
	end
end

return FightCache
