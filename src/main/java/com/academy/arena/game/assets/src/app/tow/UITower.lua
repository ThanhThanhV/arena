local UITower = class("UITower",UIBase)

function UITower:onInit()
	self.csbPath = "res/ccs/UITower.csb"
	self:createNode()
	
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))

	self.ListView_tower = g_seekWidgetByName(self._root,"ListView_tower")

	self.vipTime = {}
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.VIPType == 10022  then
			table.insert( self.vipTime, v )
		end
	end
	self.Panel_tower = g_seekWidgetByName(self._root,"Panel_tower")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addCount)):hide()
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.showRank))
	self.Button_fund = g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openFund))
	if g_is_ios_check then
		self.Button_rank:hide()
	end
	self.Button_rewards = g_seekWidgetByName(self._root,"Button_rewards",handler(self,self.showReward))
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
	local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 1)
	if data then
		self.Button_fund:hide()
		for k,m in ipairs(data.rule) do
			if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
				self.Button_fund:show()
				break
			end
		end
	end
	self:drawBaseInfo()
	self:drawUI()
	if g_player.tower_process+1 < 3 then
		self.ListView_tower:jumpToBottom()
	else	
		self.ListView_tower:jumpToTop()
		-- local height = self.Panel_tower:getContentSize().height*(g_player.tower_process+2)
		-- local zHeight = self.Panel_tower:getContentSize().height*3 - 80
		-- self.ListView_tower:jumpToPercentVertical(zHeight/height *100)
	end

	g_setDefaultLinetype(2)

	self:addReddot(self.__cname, self.nodes.Button_rewards, -16, -24, PlayerCache.reddotPlanPass, 1, {tid = 2})
	self:addReddot(self.__cname, self.Button_fund, -16, -24, ActivityCache.reddotTowerFund, 1)
	self.planlist = {}
    for i,v in ipairs(g_player.planlist) do
        if v.tid == 9 then
            self.planlist.tid = v.tid
            self.planlist.val = v.val
            self.planlist.activation = v.activation
            self.planlist.rewardindex = v.rewardindex
        end
    end
	self.nodes.Text_rewards:setString(g_getStrById(2242))
	if self.planlist.activation == 9 then
		self:addReddot(self.__cname, self.nodes.Button_rewards, -16, -24, PlayerCache.reddotPlanPass, 1, {tid = 9})
	end
	self:showReddot()
	-- self.ListView_tower:setBounceEnabled(false)

	if GAME_NAME == "xiyou" then
		self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))
	end
end

function UITower:openFund()
	g_openUIBySouceType(273)

end

function UITower:closeUI()
	self:showReddot()
	self:close()
	if g_manager:find('UITowerChoice') then
		g_manager:find('UITowerChoice'):updateListView()
	end
end

function UITower:Recharge( )
    --todo 充值界面
    -- g_showTipsById(161)
    self:close()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end

function UITower:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{1})
end

function UITower:showReward( ... )
	-- g_showTipsById(161)
	-- g_openDlgWithName("UIChapterRewardBox",DlgManager._ui,{Type = 2})
	g_openDlgWithName("UITowerTarget",DlgManager._window)
end

function UITower:showRank( ... )
	g_openUIBySouceType(27)
end

function UITower:addCount( ... )
	g_showTipsById(161)
end

function UITower:drawBaseInfo( ... )
	local Text_settle = g_seekWidgetByName(self._root,"Text_settle")
	local Text_settle_num = g_seekWidgetByName(self._root,"Text_settle_num")

	if g_player.tower_curr_count > 0 then
		local count = g_getVipCount(10021)
		Text_settle:setString(g_getStrById(359))
		Text_settle_num:setString(g_player.tower_curr_count)
	else
		local count = g_getVipCount(10022) --self.vipTime[g_getPlayerVipLevel()+1].u_Configure[1]
		Text_settle:setString(g_getStrById(362))
		Text_settle_num:setString((count - g_player.tower_buy_count) .. "/"..count)
	end
end

function UITower:drawUI( ... )
	local minNum = math.max(g_player.tower_process+2,3)
	print('minNum',minNum)
	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_ClimbTower")) do
		if i <= minNum and v.Type == 1 then
			table.insert(datas,v)
		end
	end
	
	table.sort( datas,function (a,b)
		return a.id > b.id
	end)
	-- self.ListView_tower:stopAllActions()
	-- self.ListView_tower:removeAllChildren()
	-- self.ListView_tower.posY = self.ListView_tower:getInnerContainer():getPositionY() + 1
	-- for i,v in ipairs(datas) do
                        
	-- 	local item = ListCell:create(self.Panel_tower, v, i, 4, handler(self,self.drawFloor))
	-- 	self.ListView_tower:pushBackCustomItem(item)
	-- end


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
	    showNum = 4 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	self:showReddot()
	-- g_createListViewItem(self.ListView_tower,self.ListView_tower,1,datas,self.Panel_tower,handler(self,self.drawFloor),nil,nil,nil,nil,nil,nil,false)
end

-- function UITower:updateUI()
-- 	for i,v in ipairs(self.ListView_tower.cells) do
-- 		self:drawFloor(v, true)
-- 	end
-- end

-- function UITower:update( ... )
	-- if self.ListView_tower then
	-- 	local innerSize = self.ListView_tower:getInnerContainerSize()
 --        local listviewSize = self.ListView_tower:getContentSize()
 --        local direct = self.ListView_tower:getDirection()
 --        local posY = self.ListView_tower:getInnerContainer():getPositionY()
 --        if posY ~= self.ListView_tower.posY then
	--         for i,item in ipairs(self.ListView_tower:getItems()) do
	--             local itemSize = item:getContentSize()
	--             local itemPosY = item:getPositionY()
	--             -- aa = bb +cc 
	--             if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
	--                 item:reload()
	--             else
	--                 item:unload()
	--             end
	--         end
	--         self.ListView_tower.posY = self.ListView_tower:getInnerContainer():getPositionY()
 --        end
 --    end
-- end

function UITower:openLine(sender)
	g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2000,line_type = 2, uifrom = self.__cname, uifromZOrder = DlgManager._ui})
	self:delayFunc(function ()
		self:close()
	end)
	if g_manager:find("UIGuildTask") then
		g_checkLearnTaskEnd(true)
	end
end

function UITower:onExit( ... )
	if g_manager:find("UITowerChoice") then
		g_manager:find("UITowerChoice"):setList()
	end
end

function UITower:raidingFunc(sender)
	if g_player.tower_buy_count >= self.vipTime[g_getPlayerVipLevel()+1].u_Configure[1] then
		g_showTipsById(887)
		return 
	end
	if g_player.tower_curr_count <= 0 then
		if self.price and 	ItemCache.getItemCount(8002)<self.price	then
			g_showItemNotEnough(8002)
			return 
		end
	end
	local fuc = function()
		local reader = tower_pb.MSG_TOWER_FASTCHALLENGE_REQ()
		reader.layer = sender.layer
		NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_FASTCHALLENGE_REQ,reader)	
	end
	if sender.index == 2 then
		g_openDlgWithName("UISureAgain"):setData( string.format( g_getStrById(908),8002,self.price, g_getVipCount(10022)-g_player.tower_buy_count),function ()
	        fuc()
	    end,nil,1)
	else
		fuc()
	end
end

function UITower:drawFloor(item, update)
	local ListView_heros = g_seekWidgetByName(item,"ListView_heros")
	local data = item.data
	local Text_layers = g_seekWidgetByName(item,"Text_layers")
	Text_layers:setString(data.s_Name)
	local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()

	local Button_challenge = g_seekWidgetByName(item,"Button_challenge")
	if not Button_challenge then
		Button_challenge = g_seekWidgetByName(item,"Button_challenge_"..item.index)
	end
	Button_challenge:hide()
	self:addTouchEventListenerWithType(Button_challenge, handler(self,self.openLine))
	
	Button_challenge:setName("Button_challenge_"..item.index)
	Button_challenge.data = data
	local Button_raiding = g_seekWidgetByName(item,"Button_raiding",handler(self,self.raidingFunc)):hide()
	Button_raiding.layer = item.data.id
	Button_raiding.index = 1
	local Button_raiding_cost = g_seekWidgetByName(item,"Button_raiding_cost",handler(self,self.raidingFunc)):hide()
	Button_raiding_cost.layer = item.data.id
	Button_raiding_cost.index = 2
	g_seekWidgetByName(item,"Text_challenge")
	g_seekWidgetByName(item,"Text_raiding")
	g_seekWidgetByName(item,"Text_raiding_cost_num")
	local Text_raiding_cost = g_seekWidgetByName(item,"Text_raiding_cost")
	local Image_celebrity_bg = g_seekWidgetByName(item,"Image_celebrity_bg")
	g_seekWidgetByName(item,"Text_message")
	local Button_message = g_seekWidgetByName(item,"Button_message",handler(self,self.lookLayerInfo))
	Button_message.layer = item.data.id

	local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
	local price = u_Price[g_player.tower_buy_count+1] or u_Price[#u_Price]
	self.price = price                                           
	Text_raiding_cost:setString(price)
	if item.data.id == g_player.tower_process+1 then -- 当前
		Button_challenge:show()
	elseif item.data.id > g_player.tower_process+1 then -- 下一关 锁住
		Image_mask:show()
	else
		if item.data.id == g_player.tower_process and g_player.tower_curr_count > 0 then
			self:addReddot(self.__cname, Button_raiding, -10, -6, PlayerCache.reddotTowerSweep, 1)
			-- self:showReddot()
		end
		if g_player.tower_curr_count <= 0 then
			Button_raiding_cost:show()
		else
			Button_raiding:show()
			-- self:addReddot(self.__cname, Button_raiding, -10, -6, PlayerCache.reddotTowerSweep, 1)
		end

		g_loadTextureByCode(Image_celebrity_bg,"res/common_bg/common_bg_38.png",self)
		ListView_heros:hide()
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
	end
end

function UITower:lookLayerInfo(sender)
	g_openDlgWithName("UITowerMessage",nil,{layer = sender.layer})
end

function UITower:drawHero(item)
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Panel_hero_hold = g_seekWidgetByName(item,"Panel_hero_hold")
	local Image_type = g_seekWidgetByName(item,"Image_type")
	local Text_hero_lv = g_seekWidgetByName(item,"Text_hero_lv")
	local monsterData = item.data
	local monsterId = item.data[1]
	local monsterTabData = g_tab("TAB_Monster",monsterId)
	local animation = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
	animation:addTo(Panel_hero_hold)
	animation:setScale(0.3)
	animation:setPosition(Panel_hero_hold:getContentSize().width/2,0)
	animation:setAnimation(0,"holdon",true)
	Text_hero_lv:setString("Lv "..monsterTabData.Level)
	Image_type:loadTexture(self.raceImgs[monsterTabData.HeroRace],1)
end

function UITower:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOWER_FASTCHALLENGE_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			g_openDlgWithName("UIReward",DlgManager._border,reader.award)
			self:drawBaseInfo()
			-- self:updateUI()
			self:drawUI()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_TOWER_CHALLENGE_RESP then
		if reader.returncode == 0 then
			self:drawBaseInfo()
			self:drawUI()
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        end
	end
end

return UITower
