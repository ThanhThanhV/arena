local AdventureCache = {}

AdventureCache.openData 		= {}
AdventureCache.openData.ctype 	= 0
AdventureCache.challengeData 	= {}
AdventureCache.leasereader 		= {}
AdventureCache.setleaseid 		= 0
AdventureCache.trialSkill 		= {}
AdventureCache.AdventureList = {}
AdventureCache.time = {}
AdventureCache.sendTag = {}
AdventureCache.bosslist = {}
AdventureCache.refreshcount = 0
function AdventureCache.oninit()
	local reader = nfriend_pb.MSG_NFRIEND_LEASELIST_REQ()
	reader.playertype = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_LEASELIST_REQ, reader)
end

function AdventureCache.onMessage(msgId,reader) 
	AdventureCache.onTrialMessage(msgId,reader)
	AdventureCache.onRisksMessage(msgId,reader)
end

function AdventureCache.onTrialMessage(msgId,reader)
	if msgId == msg_pb.MSGID_INFINITETRIAL_OPEN_RESP  then  --获取试炼状态   （上线获取）
		if reader.returncode == 0 then
			AdventureCache.openData.infinitelist = reader.infinitelist
			AdventureCache.openData.ctype = reader.ctype
			AdventureCache.openData.over = reader.over
			AdventureCache.openData.award = reader.award
			AdventureCache.openData.data = reader.data
			AdventureCache.openData.maxhp = reader.maxhp
			AdventureCache.openData.curhp = reader.curhp
			AdventureCache.openData.play = reader.play
			AdventureCache.openData.skillids = reader.skillids
			AdventureCache.openData.nexttype = reader.nexttype
			AdventureCache.openData.nexttypetime = reader.nexttypetime
			-- print('-=-=-=-==========-=-=-=-=-=-=--=-=-=-AdventureCache.openData.skillids')
			-- print(#AdventureCache.openData.skillids)
			AdventureCache.openData.Types = {}
			for i,v in ipairs(AdventureCache.openData.infinitelist) do
				table.insert(AdventureCache.openData.Types, v.ctype)
			end
			AdventureCache.trialSkill.skill = {}
			-- print('')
			for i,v in ipairs(reader.skillids) do
				table.insert(AdventureCache.trialSkill.skill, v)
			end
			-- print('-=-=-=-=maxhp-=-=-=-=-=-=')
			-- for i,v in ipairs(reader.maxhp) do
			-- 	print(i,v)
			-- end
			-- print('-=-=-=-=curhp-=-=-=-=-=-=-=-')
			-- for i,v in ipairs(reader.curhp) do
			-- 	print(i,v)
			-- end
			-- for i,v in ipairs(AdventureCache.openData.infinitelist) do
				-- print('curchapterid, maxchapterid, rewardchapterid, initchapterid, first, over, skillids')
				-- print(v.curchapterid, v.maxchapterid, v.rewardchapterid, v.initchapterid, v.first, reader.over, #reader.skillids)
			-- end
			-- print('-=--=-=-OPEN_RESP-=-=-=ctype:', reader.ctype)
			-- print('')
		end
	elseif msgId == msg_pb.MSGID_INFINITETRIAL_CHALLENGE_RESP   then  --连续请求战斗
		if reader.returncode == 0 then
			AdventureCache.openData.ctype = reader.ctype
			AdventureCache.openData.data = reader.data
			AdventureCache.openData.over = reader.over
			AdventureCache.openData.award = reader.award
			AdventureCache.openData.maxhp = reader.maxhp
			AdventureCache.openData.curhp = reader.curhp
			-- print('')
			for i,v in ipairs(AdventureCache.openData.infinitelist) do
				v.first = 0
				if v.ctype == reader.ctype then
					v.curchapterid = reader.chapterid
					v.maxchapterid = reader.maxchapterid
					v.rewardchapterid = reader.rewardchapterid
					-- break
				end
				-- print('curchapterid, maxchapterid, rewardchapterid, initchapterid, first')
				-- print(v.curchapterid, v.maxchapterid, v.rewardchapterid, v.initchapterid, v.first)
			end
			-- print('-=-=-=-=maxhp-=-=-=-=')
			-- for i,v in ipairs(reader.maxhp) do
			-- 	print(i,v)
			-- end
			-- print('-=-=-=-=curhp-=-=-=-=-=')
			-- for i,v in ipairs(reader.curhp) do
			-- 	print(i,v)
			-- end
			-- print('-=--=-=-OPEN_RESP-=-=-=ctype:', reader.ctype)
			-- print('')
		end
		
	elseif msgId == msg_pb.MSGID_INFINITETRIAL_CANCElCHALLENGE_RESP   then  --取消战斗 
		if reader.returncode == 0 then
			for i,v in ipairs(AdventureCache.openData.infinitelist) do
				if v.ctype == reader.ctype then
					v.rewardchapterid = reader.rewardchapterid
					v.curchapterid = reader.chapterid
				end
				v.first = 0
			end
			for i,v in ipairs(AdventureCache.openData.maxhp) do
				AdventureCache.openData.curhp[i] = AdventureCache.openData.maxhp[i]
			end
			AdventureCache.openData.over = 1
			AdventureCache.openData.ctype = 0
		end

	elseif msgId == msg_pb.MSG_INFINITETRIAL_RESETCHALLENGE_RESP   then  --重新挑战 
		if reader.returncode == 0 then
			for i,v in ipairs(AdventureCache.openData.infinitelist) do
				if v.ctype == reader.ctype then
					v.curchapterid = reader.chapterid
					break
				end
			end
			AdventureCache.openData.ctype = reader.ctype
			AdventureCache.openData.data = reader.data
			AdventureCache.openData.over = reader.over
			AdventureCache.openData.award = reader.award
		end

	elseif msgId == msg_pb.MSGID_NFRIEND_LEASELIST_RESP and reader.returncode == 0 then --好友援助
		AdventureCache.leasereader = reader
		local leasehero = nil
		for i,v in ipairs(reader.leaselist) do
			if v.used == 1 then
				leasehero = {}
				leasehero.id = v.heroid
				leasehero.configid = v.configid
				leasehero.lv = v.level
				leasehero.fight = v.power
				leasehero.star = v.star
				leasehero.skinid = v.skinid
				leasehero.lease = true --好友援助经理上阵标识
				break
			end
		end
		AdventureCache.leasehero = leasehero
	elseif msgId == msg_pb.MSGID_TEMPLE_OPEN_RESP and reader.returncode == 0 then --勇者圣殿位置
		AdventureCache.bosslist = reader.bosslist
	end
end

function AdventureCache.lineupHaveAliveHeros()
	local alivenum = 0
	for i,v in ipairs(g_player.lineups[5][1].heroid) do
		if v > 0 and HeroCache.getHeroInfo(v) then
			alivenum = alivenum + 1
		end
	end
	if alivenum > 0 then
		return true
	end
end

function AdventureCache.getCurchapterData()
	for i,v in ipairs(AdventureCache.openData.infinitelist) do
		if v.ctype == AdventureCache.openData.ctype then
			return v.ctype, v.curchapterid, v.maxchapterid, AdventureCache.openData.over, v.initchapterid, v.first, v.rewardchapterid
		end
	end
	return AdventureCache.getTypchapterData(AdventureCache.openData.Types[1])
end

function AdventureCache.getTypchapterData(typ)
	for i,v in ipairs(AdventureCache.openData.infinitelist) do
		if typ == v.ctype then
			return v.ctype, v.curchapterid, v.maxchapterid, AdventureCache.openData.over, v.initchapterid, v.first, v.rewardchapterid
		end
	end
end

function AdventureCache.getCurchapterHp()
	return AdventureCache.openData.curhp, AdventureCache.openData.maxhp
end

function AdventureCache.getcmaxchapterid(_type)
	-- print('')
	-- print('-=-=-maxchapterid=-=-=-=-=_type:', _type)
	if _type == nil then
		_type = AdventureCache.openData.ctype
	end

	if not LocalData.endlessLevelData[_type] then
		return 0
	end
	-- print('-=-=-=maxchapterid-=-=-=-=_type:', _type)
	-- print('')
	return #LocalData.endlessLevelData[_type]
end

function AdventureCache.setTrialSkills()
	local tabChoose = g_tab('TAB_EndlessChose', 1)
	local skills = (function()
		local skils = {}
		local randoms = {}
		math.randomseed(os.time())
		for i=1,tabChoose.ChoseNum do
			local isseed = false
			repeat
				local seed = math.random(#tabChoose.u_Skillid)
				local issame = false
				for i=1,#randoms do
					if randoms[i] == seed then
						issame = true
						break
					end
				end
				if not issame then
					table.insert(randoms, seed)
					table.insert(skils, tabChoose.u_Skillid[seed])
					isseed = true
				end
			until(isseed)
		end
		return skils
	end)()

	AdventureCache.trialSkill.skill = skills
end

function AdventureCache.onRisksMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ADVENTURE_LIST_RESP then--请求冒险列表
		if reader.returncode == 0 then
			-- printLog(reader)
			AdventureCache.AdventureList = {}
			for i,v in ipairs(reader.adventure) do
				local data = {}
				data.id	= v.id
				data.configid	= v.configid
				local taskData = g_tab("TAB_AdventureMission",data.configid)
				data.Quality = taskData.Quality
				data.starttime	= v.starttime
				data.reward =  v.reward
				data.complete = v.complete
				data.heroId = {}
				for k,p in ipairs(v.heroid) do
					table.insert( data.heroId,p )
				end
				table.insert(AdventureCache.AdventureList, data)
				AdventureCache.refreshcount = reader.refreshcount
			end
		end
	elseif msgId == msg_pb.MSGID_ADVENTURE_RENOVAT_RESP then  --钻石刷新
		
		if reader.returncode == 0 then
			AdventureCache.AdventureList = {}
			for i,v in ipairs(reader.adventure) do
				local data = {}
				data.id	= v.id
				data.configid	= v.configid
				local taskData = g_tab("TAB_AdventureMission",data.configid)
				data.Quality = taskData.Quality
				data.starttime	= v.starttime
				data.reward =  v.reward
				data.complete = v.complete
				data.heroId = {}
				for k,p in ipairs(v.heroid) do
					table.insert( data.heroId,p )
				end
				-- for j,da in ipairs(AdventureCache.AdventureList) do
				-- 	if da.index == data.index  then
				-- 		AdventureCache.AdventureList[j] = data
				-- 	end
				-- end
				table.insert(AdventureCache.AdventureList, data)

			end
		end
	elseif msgId == msg_pb.MSGID_ADVENTURE_AWARD_RESP then--领取冒险奖励
		if reader.returncode == 0 then
			printLog(reader)
			-- HistoryCache.checkAward(reader.award)
			for i,v in ipairs(AdventureCache.AdventureList) do
				if reader.id == v.id then
					
					table.remove( AdventureCache.AdventureList, i )
				end
			end
			-- NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_LIST_REQ)
		end
	elseif  msgId == msg_pb.MSGID_ADVENTURE_SPEEDUP_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			for i,v in ipairs(AdventureCache.AdventureList ) do

				if reader.id == v.id then
					
					v.complete = 1
					v.heroId = {}
				end
			end
		end	
	elseif msgId == msg_pb.MSGID_ADVENTURE_START_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(AdventureCache.AdventureList ) do
				if reader.id == v.id then
					v.starttime = reader.starttime
				end
			end
		end
	end
end

--试炼红点
function AdventureCache.reddotRisks()
	for i,v in ipairs(AdventureCache.AdventureList) do
		if v.complete == 1 then
			return true
		end
	end
end

function AdventureCache.reddotRisksStage(pushtype, id)
	for i,v in ipairs(AdventureCache.AdventureList) do
		if v.id == id and v.complete == 1 then
			return true
		end
	end
end

--冒险主界面红点
function AdventureCache.reddotMainHome()
	if g_player.lv >= g_tab('TAB_Adventure', 1, 'OpenLv') and InstanceCache.reddotAdvDaily() then
		-- print('InstanceCache.reddotAdvDaily()')
		return true
	end
	if g_player.lv >= g_tab('TAB_Adventure', 2, 'OpenLv') and AdventureCache.reddotAdvTrial() then
		-- print('InstanceCache.reddotAdvTrial()')
		return true
	end
	-- if MazeCache.reddotIsland() then
	-- 	return true
	-- end
	if MazeCache.reddotMaze() then
		return true
	end
	if MazeCache.reddotChaos() then
		return true
	end
	if MazeCache.reddotReverse() then
		return true
    end
    if ChessCache.reddotcheck() then
        return true
    end
	if TreasureCache.reddotTreasureMain() then
		return true
	end
	if g_player.lv >= g_tab('TAB_Adventure', 3, 'OpenLv') and ConquerCache.reddotAdvChampion(3, nil, 'UIAdventure', 'Panel_Tran_3', '') then --
		-- print('-=-=-=----------=-=-----------------------=-=-InstanceCache.reddotAdvChampion()-=-=-')
		return true
	end
	if g_player.lv >= g_tab('TAB_Adventure', 4, 'OpenLv') and AdventureCache.reddotAdvTemple(2, nil, 'UIAdventure', 'Panel_Tran_4', '') then
		-- print('InstanceCache.reddotAdvTemple()')
		return true
	end
end

--界限
function AdventureCache.reddotAdvTrial()
	if AdventureCache.reddotAdvTrialReward() then
		return true
	end
	if FightCache.battleData[GameConst.FIGHT_TYPE_3001] then
		return false
	end
	if AdventureCache.reddotAdvTrialChallenge() then
		return true
	end
	if AdventureCache.reddotAdvTrialHelp() then
		return true
	end
end

function AdventureCache.reddotAdvTrialReward()
	if AdventureCache.openData.Types then
		local ctype = 0
		if AdventureCache.openData.ctype == 0 then
			ctype = AdventureCache.openData.Types[1]
		else
			ctype = AdventureCache.openData.ctype
		end
		-- print('----------AdventureCache.reddotAdvTrialReward------------')
		if ctype > 0 then
			-- dump(g_player.planlist)
			if g_player and g_player.planlist then
				local plan = g_player.planlist[ctype + 2]
				local v = LocalData.getStageClearData(ctype + 2, plan.rewardindex + 1)
				if v and plan.val > v.Param then
					return true
				end
			end	
		end
	end
end

--当天点击一次不提示
function AdventureCache.reddotAdvTrialChallenge()
	local reddotalive = GameUserDefault.getString('UIAdventureTrial'..'_'..'Button_again'..''..'_'..g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[1]) ~= tonumber(os.date("%j",g_now_time()))
	if enters then
		if AdventureCache.openData.infinitelist then
			if AdventureCache.openData.ctype == 0 then
				local ctype, curchapterid, maxchapterid, over, initchapterid = AdventureCache.getTypchapterData(AdventureCache.openData.Types[1])	
				if initchapterid == curchapterid then
					return true
				end
			end
		end
	end
end

function AdventureCache.reddotAdvTrialHelp()
	return AdventureCache.leasereader.leaseheroid and AdventureCache.leasereader.leaseheroid == 0
end

--圣殿
function AdventureCache.reddotAdvTemple(...)
	local args = {...}
	-- 玩家首次达成三大勇者的挑战条件（格斗道场前30名/20名/10名）时，显示如下红点
	if ArenaCache.myRank <= 10 then
		if GameUserDefault.getString(args[3]..'_'..args[4]..'4_10'..'_'..g_player.id) == '' then
			return true
		end
	elseif ArenaCache.myRank <= 20 then
		if GameUserDefault.getString(args[3]..'_'..args[4]..'4_20'..'_'..g_player.id) == '' then
			return true
		end
	elseif ArenaCache.myRank <= 50 then
		if GameUserDefault.getString(args[3]..'_'..args[4]..'4_50'..'_'..g_player.id) == '' then
			return true
		end
	end
	for i,v in ipairs(AdventureCache.bosslist) do --仅对不占有勇者圣殿位置的玩家生效
		if v.info.id == g_player.id then
			return
		end
	end
	-- 每次上线，在勇者圣殿功能入口增加红点，点进界面一次后消失
	local reddotalive = GameUserDefault.getString(args[3]..'_'..args[4]..'4'..'_'..g_player.id)
	local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
	if enters then
		return true
	end
end

return AdventureCache
