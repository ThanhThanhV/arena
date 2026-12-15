local UITowerRace = class("UITowerRace",UIBase)

function UITowerRace:onInit()
	self.csbPath = "res/ccs/UITowerRace.csb"
	self:createNode()

    self.race = self._args.data.Race
    self.raceType = { 12, 13, 14, 15, 16 }
	--dump(self._args.data)
	-- g_loadTextureByCode(self.nodes.Image_2,"",self)
	self.nodes.Image_2:loadTexture("ui_towerrace_"..self.race - 1 ..".png",1)

	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))

	self.ListView_tower = g_seekWidgetByName(self._root,"ListView_tower")
	g_raceTower = g_raceTower or {}
	g_raceTower[self.race] = nil
	self.Panel_tower = g_seekWidgetByName(self._root,"Panel_tower")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addCount)):hide()
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.showRank))
	self.Button_fund = g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openFund))
	self.title = {
        3929,3930,3931,3932,3933
    }
    self.Button_rewards = g_seekWidgetByName(self._root, "Button_rewards", handler(self, self.showReward))
    -- self:addSingleReddot(self.Button_rewards,-10,-5,function ()
    --     return RaceTowerCache.reddotRaceReward(self.raceType[self.race - 1])
    -- end)
    
	self.Text_rewards = g_seekWidgetByName(self._root,"Text_rewards")
	self.Text_rewards:setString(g_getStrById(self.title[self.race - 1]))
	self.Button_instr = g_seekWidgetByName(self._root,"Button_instr",handler(self,self.openHelp))
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}
	self.bgs = {1,3,5,7,9}
	self.data = self._args.data
	self.raceData = RaceTowerCache.getRaceInfo(self.data.Race)
	print(RaceTowerCache.getRaceInfo)
    dump(self.race)
	--dump(self.raceData)
	local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 37)
	if data then
		self.Button_fund:hide()
		for k,m in ipairs(data.rule) do
			if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
				self.Button_fund:show()
				break
			end
		end
	end
    self:addReddot(self.__cname, self.Button_fund, -16, -24, ActivityCache.reddotRaceTowerFund, 1, { _type = self.race })
    self:addReddot(self.__cname, self.nodes.Button_rewards, -16, -24, PlayerCache.reddotPlanPass, 1, {tid = self.raceType[self.data.Race - 1]})
	self.fightGround = {
		GameConst.FIGHT_TYPE_2011,
		GameConst.FIGHT_TYPE_2012,
		GameConst.FIGHT_TYPE_2013,
		GameConst.FIGHT_TYPE_2014,
		GameConst.FIGHT_TYPE_2015
	}
	self.lineupid = {
		24,25,26,27,28
	}
	self:drawBaseInfo()
	self:drawUI()
	local reader = racetower_pb.MSG_RACETOWER_INFO_REQ()
    reader.race_type = self.data.Race
    NetWorkManager.sendMsg(msg_pb.MSGID_RACETOWER_INFO_REQ,reader)
end

function UITowerRace:drawBaseInfo()
	if self.raceData.current_layer+1 < 3 then
		self.ListView_tower:jumpToBottom()
	else	
		self.ListView_tower:jumpToTop()
	end
	local Text_settle = g_seekWidgetByName(self._root,"Text_settle")
	local Text_settle_num = g_seekWidgetByName(self._root,"Text_settle_num")
	Text_settle:setString(g_getStrById(4027))
	if 	self.data.LevelLimit - self.raceData.today_challenge_count > 0 then
		
		Text_settle_num:setString(self.data.LevelLimit - self.raceData.today_challenge_count.."/"..self.data.LevelLimit)
	-- else
	-- 	local count = g_getVipCount(10022) --self.vipTime[g_getPlayerVipLevel()+1].u_Configure[1]
	-- 	Text_settle:setString(g_getStrById(362))
	-- 	Text_settle_num:setString((count - g_player.tower_buy_count) .. "/"..count)
	else
		-- Text_settle_num:setString(0)
		Text_settle_num:setString(self.data.LevelLimit - self.raceData.today_challenge_count.."/"..self.data.LevelLimit)
	end
end

function UITowerRace:drawUI( ... )
	local minNum = math.max(self.raceData.current_layer+2,3)
	print('minNum',minNum)
	self.minNum = minNum
	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_ClimbTower")) do
		if #datas < minNum and v.Type == self.race then
			table.insert(datas,v)
		end
	end
	table.sort( datas,function (a,b)
		return a.id > b.id
	end)
	---- dump(datas)

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_tower, -- 列表
	    num = 1, --每行多少列
	    datas = datas, --所有数据
	    item = self.Panel_tower, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawFloor), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 3 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self:showReddot()
	-- g_createListViewItem(self.ListView_tower,self.ListView_tower,1,datas,self.Panel_tower,handler(self,self.drawFloor),nil,nil,nil,nil,nil,nil,false)
end

function UITowerRace:drawFloor(item, update)
	local ListView_heros = g_seekWidgetByName(item,"ListView_heros")
	local data = item.data
	local Text_layers = g_seekWidgetByName(item,"Text_layers")
	Text_layers:setString(data.s_Name)
	local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()

	local Button_challenge = g_seekWidgetByName(item,"Button_challenge")
	if not Button_challenge then
		Button_challenge = g_seekWidgetByName(item,"Button_challenge_"..item.index)
	end
	local Image_celebrity_bg = g_seekWidgetByName(item,"Image_celebrity_bg")
	g_loadTextureByCode(Image_celebrity_bg,"res/icon/UITowerRace/ui_towerrace_"..self.bgs[data.Type-1]..".png",self)
	Button_challenge:hide()
	self:addTouchEventListenerWithType(Button_challenge, handler(self,self.openLine))
	local Text_challenge = g_seekWidgetByName(item,"Text_challenge")
	 
	Button_challenge:setName("Button_challenge_"..item.index)
	Button_challenge.data = data
	local Button_raiding = g_seekWidgetByName(item,"Button_raiding",handler(self,self.raidingFunc)):hide()
	Button_raiding.layer = item.data.id
	Button_raiding.index = 1
	local Button_raiding_cost = g_seekWidgetByName(item,"Button_raiding_cost",handler(self,self.raidingFunc)):hide()
	Button_raiding_cost.layer = item.data.id
	Button_raiding_cost.index = 2
	-- g_seekWidgetByName(item,"Text_challenge")
	-- Text_challenge:setString(g_getStrById(3994).."(".. (self.data.LevelLimit-self.raceData.today_challenge_count).."/"..self.data.LevelLimit..")")
	Text_challenge:setString(string.format(g_getStrById(3994),self.data.LevelLimit-self.raceData.today_challenge_count))
	g_seekWidgetByName(item,"Text_raiding")
	g_seekWidgetByName(item,"Text_raiding_cost_num")
	local Text_raiding_cost = g_seekWidgetByName(item,"Text_raiding_cost")
	local Image_celebrity_bg = g_seekWidgetByName(item,"Image_celebrity_bg")
	g_seekWidgetByName(item,"Text_message")
	local Button_message = g_seekWidgetByName(item,"Button_message",handler(self,self.lookLayerInfo))
	Button_message.layer = item.data.Level

	local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
	local price = u_Price[g_player.tower_buy_count+1] or u_Price[#u_Price]
	self.price = price                                           
	Text_raiding_cost:setString(price)
	print("self.raceData.current_layer",self.raceData.current_layer)
	--dump(item.allDatas[#item.allDatas].id)
	self:addSingleReddot(Button_challenge,-10,-5,function ()
       return RaceTowerCache.getRoddetByIndex(self.race-1)
    end)
    -- Button_challenge:hide()
	if item.data.id - item.allDatas[#item.allDatas].id +1 == self.raceData.current_layer+1 then -- 当前
		Button_challenge:show()
		print("=====")
		-- Image_mask:hide()
		-- print(debug.traceback())
	elseif item.data.id - item.allDatas[#item.allDatas].id +1 > self.raceData.current_layer+1 then -- 下一关 锁住
		Image_mask:show()
		return
	else
		if item.data.id - item.allDatas[#item.allDatas].id +1 == self.raceData.current_layer and self.data.LevelLimit - self.raceData.today_challenge_count > 0 then
			-- self:addSingleReddot(Button_challenge,-10,-15,function ()
	  --          return RaceTowerCache.getRoddetByIndex(self.race-1)
	  --       end)
			-- self:showReddot()
		end
		if self.data.LevelLimit - self.raceData.today_challenge_count <= 0 then
			Button_raiding_cost:hide()
			-- Button_challenge:show()
			Button_challenge:setBright(false)
		else
			-- Button_raiding:show()
			-- self:addReddot(self.__cname, Button_raiding, -10, -6, PlayerCache.reddotTowerSweep, 1)
		end

		g_loadTextureByCode(Image_celebrity_bg,"res/common_bg/common_bg_38.png",self)
		ListView_heros:hide()
		g_loadTextureByCode(Image_celebrity_bg,"res/icon/UITowerRace/ui_towerrace_"..(self.bgs[data.Type-1]+1)..".png",self)
		return
	end
	-- g_createListViewItem(ListView_heros,ListView_heros,5,data.u_Monster,self.Panel_hero,handler(self,self.drawHero))
	if not update then
		ListView_heros:removeAllChildren()
		for i,v in ipairs(data.u_Monster) do
			local Panel_hero = self.Panel_hero:clone()
			Panel_hero.data = v
			self:drawHero(Panel_hero)
			ListView_heros:pushBackCustomItem(Panel_hero)
		end
		local startPos = ListView_heros:getPositionX() + ListView_heros:getContentSize().width / 2 - (self.Panel_hero:getContentSize().width / 2 * (#data.u_Monster))
		ListView_heros:setPositionX(startPos)
	end
end

function UITowerRace:drawHero(item)
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Panel_hero_hold = g_seekWidgetByName(item,"Panel_hero_hold")
	local Image_type = g_seekWidgetByName(item,"Image_type")
	local Text_hero_lv = g_seekWidgetByName(item,"Text_hero_lv")
	local monsterData = item.data
	local monsterId = item.data[1]
	local monsterTabData = g_tab("TAB_MonsterEX",monsterId)
	local animation = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
	animation:addTo(Panel_hero_hold)
	animation:setScale(0.3)
	animation:setPosition(Panel_hero_hold:getContentSize().width/2,0)
	animation:setAnimation(0,"holdon",true)
	Text_hero_lv:setString("Lv "..monsterTabData.Level)
	Image_type:loadTexture(self.raceImgs[monsterTabData.HeroRace],1)
end

function UITowerRace:lookLayerInfo(sender)
	g_openDlgWithName("UIRaceTowerMessage",nil,{layer = sender.layer,race = self.race})
end

function UITowerRace:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{101})
end

function UITowerRace:showReward( ... )
	-- g_showTipsById(161)
	-- g_openDlgWithName("UIChapterRewardBox",DlgManager._ui,{Type = 2})
	g_openDlgWithName("UIRaceTowerTarget",DlgManager._window,{race = self.race})
end

function UITowerRace:showRank( ... )
	-- g_openUIBySouceType(27)
	g_openDlgWithName("UITowerRaceRank",nil,{race = self.race})
end

function UITowerRace:addCount( ... )
	g_showTipsById(161)
end
function UITowerRace:openFund()
	g_openUIBySouceType(300)

end

function UITowerRace:openLine(sender)
	if self.data.LevelLimit - self.raceData.today_challenge_count <= 0 then
		return g_showTipsById(3993)	
	end
	g_raceTower[sender.data.NeedRace] = sender.data
	-- print(self.race - 1)
	---- dump(self.fightGround[3])
	---- dump(self.fightGround)
	g_openDlgWithNameMore("UILine",DlgManager._ui,{data = self.data,raceTower =sender.data,race = sender.data.NeedRace ,_type = self.fightGround[self.race - 1],line_type = self.lineupid[self.race - 1], uifrom = self.__cname, uifromZOrder = DlgManager._ui})
	self:delayFunc(function ()
		self:close()
	end)

end

function UITowerRace:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOWER_FASTCHALLENGE_RESP then
		if reader.returncode == 0 then
			g_openDlgWithName("UIReward",DlgManager._border,reader.award)
			self:drawBaseInfo()
			-- self:updateUI()
			self:drawUI()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_RACETOWER_CHALLENGE_REQ then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawUI()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then

	elseif msgId == msg_pb.MSGID_RACETOWER_INFO_RESP and reader.returncode == 0 then
		self.raceData = RaceTowerCache.getRaceInfo(self.data.Race)
		self:drawBaseInfo()
		self:drawUI()
	end
end
return UITowerRace