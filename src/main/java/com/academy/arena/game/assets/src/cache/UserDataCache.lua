local UserDataCache = {}

function UserDataCache.initData()
	UserDataCache.playinfo = GameUserDefault.getLocalData("UserDataCacheInfo") or {}
	UserDataCache.playinfo.learnTaskId = UserDataCache.playinfo.learnTaskId or 1 -- 教学id
	UserDataCache.playinfo.towers = UserDataCache.playinfo.towers or {
		{id = 0,lv = 1,pos = 1},
		{id = 0,lv = 1,pos = 2},
		{id = 0,lv = 1,pos = 3},
		{id = 0,lv = 1,pos = 4},
		{id = 0,lv = 1,pos = 5},
		{id = 0,lv = 1,pos = 6},
		{id = 0,lv = 1,pos = 7},
		{id = 0,lv = 1,pos = 8},
		{id = 0,lv = 1,pos = 9},
		{id = 0,lv = 1,pos = 10},
		{id = 0,lv = 1,pos = 11},
		{id = 0,lv = 1,pos = 12},
		{id = 0,lv = 1,pos = 13},
		{id = 0,lv = 1,pos = 14},
	}
	UserDataCache.playinfo.downtowers = UserDataCache.playinfo.downtowers or {
		{id = 0,lv = 1,pos = 1},
		{id = 0,lv = 1,pos = 2},
		{id = 0,lv = 1,pos = 3},
		{id = 0,lv = 1,pos = 4},
		{id = 0,lv = 1,pos = 5},
		{id = 0,lv = 1,pos = 6},
		{id = 0,lv = 1,pos = 7},
		{id = 0,lv = 1,pos = 8},
		{id = 0,lv = 1,pos = 9},
		{id = 0,lv = 1,pos = 10},
		{id = 0,lv = 1,pos = 11},
		{id = 0,lv = 1,pos = 12},
		{id = 0,lv = 1,pos = 13},
		{id = 0,lv = 1,pos = 14},
	}
	UserDataCache.playinfo.fightResult = UserDataCache.playinfo.fightResult or "win"
	UserDataCache.playinfo.myGold = UserDataCache.playinfo.myGold or g_tab("TAB_GlobleValue",39,"f_Value")
	UserDataCache.playinfo.myGem = UserDataCache.playinfo.myGem or 0
	UserDataCache.playinfo.honr = UserDataCache.getItemCount(3) or 0
	UserDataCache.playinfo.buyGemCount = UserDataCache.playinfo.buyGemCount or g_tab("TAB_GlobleValue",8,"f_Value")
	UserDataCache.playinfo.lastBuyGemTime = UserDataCache.playinfo.lastBuyGemTime or 0
	local nowDay = math.floor(os.time()/(60*60*24))
	UserDataCache.playinfo.nowDay = UserDataCache.playinfo.nowDay or nowDay

	UserDataCache.playinfo.bigSkillProcess = UserDataCache.playinfo.bigSkillProcess or 0

	UserDataCache.playinfo.bestHeroBuyFreeCount = UserDataCache.playinfo.bestHeroBuyFreeCount or 1
	UserDataCache.playinfo.bestHeroBuyFreeCountLastTime = UserDataCache.playinfo.bestHeroBuyFreeCountLastTime or 0
	UserDataCache.playinfo.mylevelId = UserDataCache.playinfo.mylevelId or 1
	UserDataCache.playinfo.myMaxlevelId =UserDataCache.playinfo.myMaxlevelId or 1 -- 最大关卡
	UserDataCache.playinfo.totalCompurseTowerConunt = UserDataCache.playinfo.totalCompurseTowerConunt or 0 --累计合成炮塔次数
	UserDataCache.playinfo.totalKillNormalMonsterCount = UserDataCache.playinfo.totalKillNormalMonsterCount or 0 --累计消灭小兵数量

	UserDataCache.playinfo.towerBaseLv = UserDataCache.playinfo.towerBaseLv or 1 -- 造塔器

	UserDataCache.playinfo.heroBaseLv = UserDataCache.playinfo.heroBaseLv or 1 -- 合成的格子
	UserDataCache.playinfo.bestNormalCount = UserDataCache.playinfo.bestNormalCount or g_tab("TAB_ShopBox",1,"FreeTime")
	UserDataCache.playinfo.normalBuyLastTime = UserDataCache.playinfo.normalBuyLastTime or 0
	UserDataCache.playinfo.firstBuyHeros = UserDataCache.playinfo.firstBuyHeros or {0,0,0}
	UserDataCache.playinfo.lookDoubleAttackCount = UserDataCache.playinfo.lookDoubleAttackCount or 0
	UserDataCache.playinfo.lookDoubleGoldCount = UserDataCache.playinfo.lookDoubleGoldCount or 0

	UserDataCache.playinfo.slugShopLastUpdateTime = UserDataCache.playinfo.slugShopLastUpdateTime or 0

	UserDataCache.playinfo.materialsShopDatas = UserDataCache.playinfo.materialsShopDatas or UserDataCache.getMaterialsShopData()
	UserDataCache.playinfo.slugShopDatas = UserDataCache.playinfo.slugShopDatas or UserDataCache.getSlugShopData()	
	UserDataCache.playinfo.canGetShopOtherRewardCount = UserDataCache.playinfo.canGetShopOtherRewardCount or g_tab("TAB_GlobleValue",17,"f_Value")
	UserDataCache.playinfo.doubleAttack = UserDataCache.playinfo.doubleAttack or false
	UserDataCache.playinfo.doubleGold = UserDataCache.playinfo.doubleGold or false
	UserDataCache.playinfo.autoCompose = UserDataCache.playinfo.autoCompose or false
	UserDataCache.playinfo.doubleAttackEndTime = UserDataCache.playinfo.doubleAttackEndTime or 0
	UserDataCache.playinfo.doubleGoldEndTime = UserDataCache.playinfo.doubleGoldEndTime or 0
	UserDataCache.playinfo.autoComposeEndTime = UserDataCache.playinfo.autoComposeEndTime or 0
	UserDataCache.playinfo.magic = UserDataCache.playinfo.magic or {
		 --奇术  等级，进度，使用次数，是否选择
		{lv = 1,proess = 0,times = 0,isSelect = true,isLock = false},
		{lv = 1,proess = 0,times = 0,isSelect = false,isLock = false},
		{lv = 1,proess = 0,times = 0,isSelect = false,isLock = false},
	}
	g_needPlayLevelEff = false
	--章节 关卡  每日免费次数  每日看视频次数 奖励是否领取
	UserDataCache.playinfo.plotMap = {
		2,3,0,0,false
	}

	UserDataCache.playinfo.plotMapRedPoint = UserDataCache.playinfo.plotMapRedPoint or false

	UserDataCache.playinfo.nowDayKillBossCount = UserDataCache.playinfo.nowDayKillBossCount or 0 -- 每日消灭boss
	if nowDay > UserDataCache.playinfo.nowDay then
		UserDataCache.playinfo.nowDay = nowDay
		UserDataCache.playinfo.buyGemCount = g_tab("TAB_GlobleValue",8,"f_Value")
		UserDataCache.playinfo.bestNormalCount = g_tab("TAB_ShopBox",1,"FreeTime")
		UserDataCache.playinfo.canGetShopOtherRewardCount = g_tab("TAB_GlobleValue",17,"f_Value")
		UserDataCache.playinfo.materialsShopDatas = UserDataCache.getMaterialsShopData()
		UserDataCache.playinfo.nowDayKillBossCount = 0
		UserDataCache.playinfo.plotMap[3] = 0
		UserDataCache.playinfo.plotMap[4] = 0
		UserDataCache.playinfo.plotMapRedPoint = false
	end

	UserDataCache.playinfo.heroTechnology = UserDataCache.playinfo.heroTechnology or {
        -- {id = 2011,type = 2,pos = 2},
        -- {id = 3041,type = 3,pos = 1},
        -- {id = 4011,type = 4,pos = 1},
    }

	--卡片目前星级

	UserDataCache.playinfo.heroStar =  UserDataCache.playinfo.heroStar or{
		{
			{star = 1,Type = 1,class =1,isselect = true},
			{star = 0,Type = 1,class =2,isselect = false},
			{star = 0,Type = 1,class =3,isselect = false},
			{star = 0,Type = 1,class =4,isselect = false},
		},
		{
			{star = 0,Type = 2,class =1,isselect = false},
			{star = 0,Type = 2,class =2,isselect = false},
			{star = 0,Type = 2,class =3,isselect = false},
			{star = 0,Type = 2,class =4,isselect = false},
		},
		{
			{star = 0,Type = 3,class =1,isselect = false},
			{star = 0,Type = 3,class =2,isselect = false},
			{star = 0,Type = 3,class =3,isselect = false},
			{star = 0,Type = 3,class =4,isselect = false},
		},
		{
			{star = 1,Type = 4,class =1,isselect = false},
			{star = 0,Type = 4,class =2,isselect = false},
			{star = 0,Type = 4,class =3,isselect = false},
			{star = 0,Type = 4,class =4,isselect = false},
		},
	}

	--物品有个数
	UserDataCache.playinfo.itemInfo = UserDataCache.playinfo.itemInfo or {


	}
	--芯片佩戴
	UserDataCache.playinfo.heroSlug =  UserDataCache.playinfo.heroSlug or {
		{{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0}},
		{{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0}},
		{{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0}},
		{{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0},{id = 0,pos = 0}},
	}
	--图鉴怪物解锁
	UserDataCache.playinfo.monster = UserDataCache.playinfo.monster or{
		
	}
	--精英关卡关卡数
	UserDataCache.playinfo.infinityLevel = UserDataCache.playinfo.infinityLevel or 1800
	UserDataCache.playinfo.infinityAddLevel = UserDataCache.playinfo.infinityLevel or 0
--	--英雄材料个数 3个可以升级一个
--	UserDataCache.playinfo.heroLevelUp =  UserDataCache.playinfo.heroLevelUp or 0
--
--	--英雄合成位置个数
--	UserDataCache.playinfo.heroTowenNum =  UserDataCache.playinfo.heroTowenNum or 0
--	--英雄合成位置个数升级材料
--	UserDataCache.playinfo.heroTowenLevelUpNum =  UserDataCache.playinfo.heroTowenLevelUpNum or 0

	UserDataCache.playinfo.SlugSum = UserDataCache.playinfo.SlugSum or  UserDataCache.initSlugData()

	UserDataCache.playinfo.taskData = UserDataCache.playinfo.taskData or UserDataCache.initTaskData()
	
	UserDataCache.playinfo.plotMapDegree = UserDataCache.playinfo.plotMapDegree or 0
end


function UserDataCache.updateKillBossCount( ... )
	UserDataCache.playinfo.nowDayKillBossCount = UserDataCache.playinfo.nowDayKillBossCount + 1
	if UserDataCache.playinfo.myMaxlevelId >=61 then
		for i,v in ipairs(UserDataCache.playinfo.magic) do
			v.proess = v.proess + 2
		end
	end
	
	g_manager:find("UIMainHomeTitle"):setBigSkillProess()
end

function UserDataCache.fightValue()
	
end

function UserDataCache.updateKillMonsterCount( ... )
	UserDataCache.playinfo.totalKillNormalMonsterCount = UserDataCache.playinfo.totalKillNormalMonsterCount + 1
	
	if UserDataCache.playinfo.myMaxlevelId >=61 then
		for i,v in ipairs(UserDataCache.playinfo.magic) do
			v.proess = v.proess + 0.5
		end
	end
	g_manager:find("UIMainHomeTitle"):setBigSkillProess()

end

function UserDataCache.updateCompurseTowerCount( ... )
	UserDataCache.playinfo.totalCompurseTowerConunt = UserDataCache.playinfo.totalCompurseTowerConunt + 1
end

function UserDataCache.setMonsterData(id)
	for i,v in ipairs(UserDataCache.playinfo.monster) do
		if id ~= v then
			table.insert( UserDataCache.playinfo.monster, id )	
		end
	end
end

function UserDataCache.getHeroStar(Type,class)
	for i,v in ipairs(g_tabSrc("TAB_Tower")) do
		if v.Type == Type and v.Class == class then
			return v.Star
		end
	end
end


function UserDataCache.getHeroData(star,Type,class)
	for i,v in ipairs(g_tabSrc("TAB_Tower")) do
		if v.Type == Type and v.Class == class and v.Star == star then
			return v
		end
	end
end

function UserDataCache.initSlugData()
	UserDataCache.playinfo.SlugSum = {}
	for i = 1 ,1000 do
		UserDataCache.playinfo.SlugSum[i] = {id = 0,exp = 0,u_Att = {},lv = 0,pos = i,Type = 0}
	end
	return UserDataCache.playinfo.SlugSum
end

function UserDataCache.getSlugData()
	local SlugSum = {}
	for i,v in ipairs(UserDataCache.playinfo.SlugSum) do
		if v.id ~=0 then
			table.insert(SlugSum,v)
		end
	end

	return SlugSum
end

function UserDataCache.newSlugData(data)
	for i = 1 ,#UserDataCache.playinfo.SlugSum do
		if UserDataCache.playinfo.SlugSum[i].id == 0 then
			UserDataCache.playinfo.SlugSum[i].id = data.UpSlug1Gp 
			UserDataCache.playinfo.SlugSum[i].exp = 0
			UserDataCache.playinfo.SlugSum[i].lv = data.Lv 
			UserDataCache.playinfo.SlugSum[i].u_Att = g_getRandomSlugSecondary()
			UserDataCache.playinfo.SlugSum[i].Type = g_tab("TAB_Item",data.UpSlug1Gp,"Type")
			break
		end
	end
end

function UserDataCache.getDownTowerByPos(pos)
	for i,v in ipairs(UserDataCache.playinfo.downtowers) do
		if v.pos == pos then
			return v
		end
	end
end

function UserDataCache.getDownTowerPosById(id)
	for i,v in ipairs(UserDataCache.playinfo.downtowers) do
		if v.id == id then
			return v.pos
		end
	end
end

function UserDataCache.getTowerDownEmptyPos()
	for i,v in ipairs(UserDataCache.playinfo.downtowers) do
		if v.id ~= 0 then
			return v.pos
		end
	end
end


function UserDataCache.getTowerEmptyPos()
	for i,v in ipairs(UserDataCache.playinfo.towers) do
		if v.id == 0 and UserDataCache.playinfo.mylevelId >= g_tab("TAB_OpenPosition",v.pos,"OpenCheck") then
			return v.pos
		end
	end
end


function UserDataCache.getDownTowerNum(_type,lv)
	local num = 0
	for i,v in ipairs(UserDataCache.playinfo.downtowers) do
		local vType = g_tab("TAB_Tower",v.id,"Type")
		if vType == _type and v.lv >= lv then
			local Locked = g_tab("TAB_Guide",UserDataCache.playinfo.learnTaskId,"Locked")
			if Locked == 1 then
				num = num + 1
			else
				num = num + math.pow(2,v.lv-1)
			end
		end
	end

	return num
end

function UserDataCache.getTowerNum(_type,lv)
	local num = 0
	for i,v in ipairs(UserDataCache.playinfo.towers) do
		local vType = g_tab("TAB_Tower",v.id,"Type")
		if vType == _type and v.lv >= lv then
			num = num + 1
		end
	end

	return num
end


function UserDataCache.getTowerByPos(pos)
	for i,v in ipairs(UserDataCache.playinfo.towers) do
		if v.pos == pos then
			return v
		end
	end
end

function UserDataCache.getHeroNumById(id)
	if not UserDataCache.playinfo.itemInfo[id] then
		return 0
	else
		return UserDataCache.playinfo.itemInfo[id].itemNum
	end
end

function UserDataCache.getItemCount(id)
	if not UserDataCache.playinfo.itemInfo or not UserDataCache.playinfo.itemInfo[id] then
		return 0
	else
		return UserDataCache.playinfo.itemInfo[id].itemNum
	end
end

function UserDataCache.updateHeroHeroStar()
	
end

function UserDataCache.updateLastBuyGemsTime()
	UserDataCache.playinfo.lastBuyGemTime = os.time()
end

function UserDataCache.updateGemNum(count)
	UserDataCache.playinfo.myGem = UserDataCache.playinfo.myGem + count
end

function UserDataCache.updateBuyGemCount(count)
	UserDataCache.playinfo.buyGemCount = UserDataCache.playinfo.buyGemCount + count
end

function UserDataCache.updateGoldNum(getGold)
	UserDataCache.playinfo.myGold = UserDataCache.playinfo.myGold + getGold
	g_manager:find("UIMainHome"):updateCoinNum()
end

function UserDataCache.ResetPlotMapDegree( ... )
	UserDataCache.playinfo.plotMapDegree = 0
end

function UserDataCache.updatePlotMap(isReceive)
	-- local data = UserDataCache.playinfo.plotMap
	if UserDataCache.playinfo.plotMap[2] >=4 then
		UserDataCache.playinfo.plotMap[2]=0
		UserDataCache.playinfo.plotMap[1] = UserDataCache.playinfo.plotMap[1] + 1
		-- if UserDataCache.playinfo.plotMap[1] >=10 then
		-- 	UserDataCache.playinfo.plotMap[1] = 10
		-- end
	end
end

function UserDataCache.updateLevel()
	local Level = g_tab("TAB_Level",UserDataCache.playinfo.mylevelId,"Level")
	local passLevel = UserDataCache.playinfo.mylevelId
	UserDataCache.playinfo.mylevelId = UserDataCache.playinfo.mylevelId + 1
	UserDataCache.playinfo.plotMapDegree = UserDataCache.playinfo.plotMapDegree + 1
	-- if UserDataCache.playinfo.mylevelId > #g_tabSrc("TAB_Level") then
	-- 	UserDataCache.playinfo.mylevelId = UserDataCache.playinfo.mylevelId - 1
	-- end
	local NewLevel = g_tab("TAB_Level",UserDataCache.playinfo.mylevelId,"Level")
	local specil = false
	if NewLevel ~= Level then
		-- local effect = GameEffect.createEffect(self,4,26,nil,function ( ... )
		-- end,true,false)
		-- effect:setPosition(display.width/2,display.height/2)
		-- effect:addTo(g_manager,DlgManager._touchLayer)
		-- local dey = cc.DelayTime:create(0.5)
		-- local seq = cc.Sequence:create(dey,cc.CallFunc:create(function ( ... )
		-- 	g_closeDlgWithName("MapRoad")
		-- 	g_openDlgWithName("MapRoad",DlgManager._bg)
		-- 	effect:removeFromParent()
		-- end))
		-- g_manager:runAction(seq)
		g_openDlgWithName("UIMap",nil,{isCantouch = true}):hide()
		specil = true
	else
		if g_tab("TAB_Level",UserDataCache.playinfo.mylevelId,"Type") == 1 then
		else
			g_openDlgWithName("UIChapter",DlgManager._ui)
		end
	end
	g_openDlgWithName("UIMainHome"):setbaseHeroLv()
	if g_tab("TAB_Level",passLevel,"Type") == 1 then
		local BoxReward = g_tab("TAB_Level",passLevel,"BoxReward")
		local AddBoxReward = g_tab("TAB_Level",passLevel,"AddBoxReward")
		local datas = g_getRandomDropReward(BoxReward)
		local otherdatas = g_getRandomDropReward(AddBoxReward)
		print("dropId",BoxReward)
		-- g_openDlgWithName("UIRewardPanel",nil,{datas,otherdatas,specil})
		-- g_openDlgWithName("UIObtain",nil,{datas,otherdatas,specil}):hide()
		UserDataCache.updateItemInfos(datas)
	else
		g_checkNeedGuildTask()
	end

	UserDataCache.playinfo.myMaxlevelId = math.max(UserDataCache.playinfo.myMaxlevelId,UserDataCache.playinfo.mylevelId)
	g_manager:find("UIMainHome"):checkBtnOpen()
	g_manager:find("MapRoad"):checkBtnOpen()
	g_manager:find("UIMainHomeTitle"):checkBtnOpen()
	g_manager:find("MapRoad"):checkHeroLockOpen()
	
	GameUserDefault.saveLocalData("UserDataCacheInfo",UserDataCache.playinfo)
end

function UserDataCache.updateLevelByLose()
	local Level = g_tab("TAB_Level",UserDataCache.playinfo.mylevelId,"Level")
	UserDataCache.playinfo.mylevelId = UserDataCache.playinfo.mylevelId - 1
	if UserDataCache.playinfo.mylevelId == 0 then
		UserDataCache.playinfo.mylevelId = 1 
	end

	if g_tab("TAB_Level",UserDataCache.playinfo.mylevelId,"Type") == 1 then
		UserDataCache.playinfo.mylevelId = UserDataCache.playinfo.mylevelId + 1
	end

	g_openDlgWithName("UIMainHome"):setbaseHeroLv()
	g_openDlgWithName("UIChapter",DlgManager._ui)
	UserDataCache.playinfo.myMaxlevelId = math.max(UserDataCache.playinfo.myMaxlevelId,UserDataCache.playinfo.mylevelId)
end


function UserDataCache.getMaterialsShopData()
	local _type = 2
	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_ShopBuy")) do
		if v.Type == _type then
			datas[v.Number] = {configid = v.u_Goods[1],itemNum = v.u_Goods[2],u_Cost = v.u_Cost,isBuy = false}
		end
	end
	return datas
end

function UserDataCache.getSlugShopData()
	local _type = 1
	local datas = {}
	local datasWeight = {}
	for i,v in ipairs(g_tabSrc("TAB_ShopBuy")) do
		if v.Type == _type then
			datas[v.Number]=datas[v.Number] or {}
			datasWeight[v.Number] = datasWeight[v.Number] or 0
			datasWeight[v.Number] = datasWeight[v.Number] + v.Weight
			v.nowWeight = datasWeight[v.Number]
			table.insert(datas[v.Number],v)
		end
	end
	local shopDatas = {}
	for i,v in ipairs(datas) do
		local mrandomN = math.random(1,datasWeight[i])
		for k,m in ipairs(v) do
			if mrandomN <= m.nowWeight then
				shopDatas[m.Number] = {configid = m.u_Goods[1],itemNum = m.u_Goods[2],u_Cost = m.u_Cost,isBuy = false}
				break
			end
		end
	end
	dump(shopDatas)
-- i_id	Type	Number	u_Goods	u_Cost	Weight
-- 1	1	1	[4021,1]	[]	2000
-- 2	1	1	[4041,1]	[]	8000
-- 3	1	1	[5012,1]	[]	5000
-- 4	1	2	[2011,1]	[2,150]	2000
-- 5	1	2	[5032,1]	[2,600]	8000
-- 6	1	2	[5014,1]	[2,1500]	5000
-- 7	1	3	[3035,1]	[2,150]	2000
-- 8	1	3	[3023,1]	[2,600]	8000
-- 9	1	3	[3015,1]	[2,1500]	5000
-- 10	1	4	[4041,1]	[2,150]	2000
-- 11	1	4	[4024,1]	[2,600]	8000
-- 12	1	4	[4023,1]	[2,1500]	5000


	return shopDatas
end

--道具数量变更
function UserDataCache.updateItemInfo(data)
	local configid = data.configid
	local _type = g_tab("TAB_Item",configid,"Type")
	
	if configid == 1 then
		UserDataCache.updateGoldNum(data.itemNum)
	elseif configid == 2 then
		UserDataCache.updateGemNum(data.itemNum)
	elseif _type == 11 or _type == 12 or _type == 13 then
		for i,v in ipairs(g_tabSrc("TAB_SlugMain")) do
			if v.Lv == 1 and configid == v.UpSlug1Gp then
				UserDataCache.newSlugData(v)
			end
		end
	elseif  configid== 1005 or  configid == 1009  then
		if not UserDataCache.playinfo.itemInfo[1005] then
			UserDataCache.playinfo.heroStar[2][1].isselect = true
		end
		if not UserDataCache.playinfo.itemInfo[1009] then
			UserDataCache.playinfo.heroStar[2][1].isselect = true
		end
	else
		if UserDataCache.playinfo.itemInfo[configid] then
			UserDataCache.playinfo.itemInfo[configid].itemNum = UserDataCache.playinfo.itemInfo[configid].itemNum + data.itemNum
			if data.itemNum >0 then
				UserDataCache.playinfo.itemInfo[configid].itemNewGet = true
			end

			if UserDataCache.playinfo.itemInfo[configid].itemNum + data.itemNum <=0 then
				UserDataCache.playinfo.itemInfo[configid].itemNum = 0
			end
		else
			UserDataCache.playinfo.itemInfo[configid] = {}
			UserDataCache.playinfo.itemInfo[configid].itemNum = data.itemNum
			UserDataCache.playinfo.itemInfo[configid].configid = data.configid
		end
	end	
	GameUserDefault.saveLocalData("UserDataCacheInfo",UserDataCache.playinfo)
end

--道具数量变更
function UserDataCache.updateItemInfos(datas)
	if datas[1] and datas[1].configid then-- 二维数组
		for i,v in ipairs(datas) do
			UserDataCache.updateItemInfo(v)
		end
	else
		UserDataCache.updateItemInfo(datas)
	end

	UserDataCache.playinfo.honr = UserDataCache.getItemCount(3)
	-- 如果是宝物
end

function UserDataCache.updateTowerBaseLv()
	UserDataCache.playinfo.towerBaseLv = UserDataCache.playinfo.towerBaseLv + 1
	g_manager:find("UIMainHome"):setbaseHeroLv()
	
	g_needPlayLevelEff = true
	UserDataCache.updateAllHeros()
	g_checkLearnTaskEnd()
end

function UserDataCache.updateAllHeros( ... )
	for i,v in ipairs(UserDataCache.playinfo.towers) do
		if v.id ~= 0 then
			v.lv = math.max(v.lv,UserDataCache.playinfo.towerBaseLv)
		end
	end

	for i,v in ipairs(UserDataCache.playinfo.downtowers) do
		if v.id ~= 0 then
			v.lv = math.max(v.lv,UserDataCache.playinfo.towerBaseLv)
		end
	end
	
	g_manager:find("MapRoad"):updateDownTower()
	g_manager:find("MapRoad"):updateAllHeros()
end

	-- UserDataCache.playinfo.heroStar =  UserDataCache.playinfo.heroStar or{
	-- 	{
	-- 		{star = 1,Type = 1,class =1,isselect = true},
	-- 		{star = 0,Type = 1,class =2,isselect = false},
	-- 		{star = 0,Type = 1,class =3,isselect = false},
	-- 		{star = 0,Type = 1,class =4,isselect = false},
	-- 	},
	-- 	{
	-- 		{star = 1,Type = 2,class =1,isselect = true},
	-- 		{star = 0,Type = 2,class =2,isselect = false},
	-- 		{star = 0,Type = 2,class =3,isselect = false},
	-- 		{star = 0,Type = 2,class =4,isselect = false},
	-- 	},
	-- 	{
	-- 		{star = 1,Type = 3,class =1,isselect = true},
	-- 		{star = 0,Type = 3,class =2,isselect = false},
	-- 		{star = 0,Type = 3,class =3,isselect = false},
	-- 		{star = 0,Type = 3,class =4,isselect = false},
	-- 	},
	-- 	{
	-- 		{star = 1,Type = 4,class =1,isselect = true},
	-- 		{star = 0,Type = 4,class =2,isselect = false},
	-- 		{star = 0,Type = 4,class =3,isselect = false},
	-- 		{star = 0,Type = 4,class =4,isselect = false},
	-- 	},
	-- }

function UserDataCache.getNowBaseTowerData()
	for i,v in ipairs(g_tabSrc("TAB_Tool")) do
		if v.Type == 0 and v.Star == UserDataCache.playinfo.towerBaseLv then
			return v
		end
	end
end

function UserDataCache.getActiviData(_type)
	for i,v in ipairs(UserDataCache.playinfo.heroStar[_type]) do
		if v.Type == _type and v.isselect then
			return v
		end
	end
end

function UserDataCache.getTowerStar(_type,class)
	for i,v in ipairs(UserDataCache.playinfo.heroStar[_type]) do
		if v.class == class then
			return v.star
		end
	end
end

	-- UserDataCache.playinfo.towers = UserDataCache.playinfo.towers or {
	-- 	{id = 0,lv = 1,pos = 1},
function UserDataCache.updateAllTowerType(_type)
	local activiData = UserDataCache.getActiviData(_type)
	for i,v in ipairs(UserDataCache.playinfo.towers) do
		if v.id ~= 0 then
			local towerData = g_tab("TAB_Tower",v.id)
			local newData = UserDataCache.getHeroData(activiData.star,activiData.Type,activiData.class)
			if towerData.Type == _type then
				v.id = newData.id 
			end
		end
	end

	for i,v in ipairs(UserDataCache.playinfo.downtowers) do
		if v.id ~= 0 then
			local towerData = g_tab("TAB_Tower",v.id)
			local newData = UserDataCache.getHeroData(activiData.star,activiData.Type,activiData.class)
			if towerData.Type == _type then
				v.id = newData.id 
			end
		end
	end
end

function UserDataCache.getItemByType(data,type)
	local items = {}
    for i,v in ipairs(data) do
		if v.ItemType == type then
			table.insert( items,v )
		end
	end
	return items
end


function UserDataCache.updateHeroBaseLv()
	UserDataCache.playinfo.heroBaseLv = UserDataCache.playinfo.heroBaseLv + 1
	local lv = g_tab("TAB_ToolBuild",#g_tabSrc("TAB_ToolBuild"),"NeedLv") 
	UserDataCache.playinfo.heroBaseLv = math.min( UserDataCache.playinfo.heroBaseLv,lv)
	local MapRoad = g_manager:find("MapRoad")
	if MapRoad then
		MapRoad:checkDownHeroLockOpen()
	end
end
--根据类型取缓存item的值
--data传{1，2，3，4}这样的table
function UserDataCache.getItemBiFaByType(data)
	local items = {}
	for i,v in ipairs(g_tabSrc("TAB_Item")) do
		if GameUserDefault.is_include(v.Type, data) then
			for a,b in pairs(UserDataCache.playinfo.itemInfo) do
				if b.id == v.id then
					table.insert( items,b )
				end
			end	
		end
	end
end	

function UserDataCache.getTechnologyById(id)
	-- body
	print(id,"85858585")
	for i,v in ipairs(g_tabSrc("TAB_Technology")) do
		if v.id == id then
			return v
		end
	end
end

--从所有物品中取出兵法
function UserDataCache.getAllTechnology()
	local Technology = g_tabSrc("TAB_Technology")
	local itemData = UserDataCache.playinfo.itemInfo
	local data = {}
	if not itemData then
		return data
	end
	-- for i,v in ipairs(itemData) do
		for k,p in ipairs(Technology) do
			if itemData[p.id] then
				table.insert( data,{id = p.id,type = g_tab("TAB_Technology",p.id,"ItemType"),lv = g_tab("TAB_Technology",p.id,"Level"),num = itemData[p.id].itemNum} )
			end
		end
	-- end

	return data
end

-- function UserDataCache.technologyLvUp()
-- 	-- body

-- end
--穿上兵法
function UserDataCache.changeHeroTechnology(id,type,pos)
	for i,v in ipairs(UserDataCache.playinfo.heroTechnology) do
		if v.pos == pos and v.type == type then
			v.id = id
			return 
		end
	end
	table.insert(UserDataCache.playinfo.heroTechnology,{id = id,type = type,pos = pos})
end
--卸下兵法
function UserDataCache.unloadHeroTechnology(id,type,pos)
	for i,v in ipairs(UserDataCache.playinfo.heroTechnology) do
		if v.pos == pos and v.type == type then
			table.remove(UserDataCache.playinfo.heroTechnology,i)
			return 
		end
	end
end
--在兵法中去掉已穿戴的兵法
function UserDataCache.delDressInTechnology()
	local  data = {}
	-- data = UserDataCache.getAllTechnology()
	local IdData = {}
    for i,v in ipairs(UserDataCache.playinfo.heroTechnology) do
        if v then
            table.insert( IdData,v.id)
        end
    end
	-- if #UserDataCache.playinfo.heroTechnology == 0 then
	-- 	return UserDataCache.getAllTechnology()
	-- end
	
	for k,v in ipairs(UserDataCache.getAllTechnology()) do
		repeat
			if (GameUserDefault.is_include(v.id,IdData) and v.num == 1) or v.num <= 0 then
				break
			end
			if GameUserDefault.is_include(v.id,IdData) then
				v.num = v.num - 1
			end
			table.insert( data,v )
		until true		
	end
		
	return data
end
function UserDataCache.initTaskData()
	for i,v in ipairs(g_tabSrc("TAB_Mission")) do
		UserDataCache.playinfo.taskData = UserDataCache.playinfo.taskData or {}
		UserDataCache.playinfo.taskData[v.Condition] = UserDataCache.playinfo.taskData[v.Condition] or {}
		UserDataCache.playinfo.taskData[v.Condition].process = 0
		UserDataCache.playinfo.taskData[v.Condition].state = 0  --0 没有完成 1完成了（但是没领奖励）2、奖励已经领取
		UserDataCache.playinfo.taskData[v.Condition].taskId = UserDataCache.playinfo.taskData[v.Condition].taskId or v.id
	end
	return UserDataCache.playinfo.taskData
end

function UserDataCache.getHeroDataById(id)
	for i,v in ipairs(g_tabSrc("TAB_Tower")) do
		if v.u_Need[1] == id then
			return v
		end
	end
end

function UserDataCache.addHandBookMonster()
	if UserDataCache.playinfo.mylevelId >1800 then
		return 
	end
	local u_Monster = g_tab("TAB_Level",UserDataCache.playinfo.mylevelId,"u_Monster")
	for i,v in ipairs(u_Monster) do
		if not table.indexof(UserDataCache.playinfo.monster,v[1]) then
			table.insert(UserDataCache.playinfo.monster,v[1])
			if g_manager:find("UIMainHomeTitle") then
				g_manager:find("UIMainHomeTitle"):checkNewMonster(v[1])
			end
		end
	end
end

return UserDataCache