local UIAdventureDaily = class("UIAdventureDaily",UIBase)

function UIAdventureDaily:onInit()
    self.csbPath = "res/ccs/UIAdventureDaily.csb"
    self:createNode()

    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touth",handler(self,self.close))

    self.ListView_40 = g_seekWidgetByName(self._root,"ListView_40")

    self.datas = {}
    for i,v in ipairs(g_tabSrc("TAB_Instance")) do
    	if not self.datas[v.Type] then
    		self.datas[v.Type] = {}
    	end
		table.insert(self.datas[v.Type],v)
	end

    self.Panel_type = g_seekWidgetByName(self._root,"Panel_type")
    for i,v in pairs(self.datas) do
  		local title = self.Panel_type:clone()
  		local Button_crossing = g_seekWidgetByName(title,"Button_crossing",handler(self,self.updatePages),nil,1.0)
  		Button_crossing._type = i
		Button_crossing:setName("Button_crossing_"..i)
  		local Text_type = g_seekWidgetByName(title,"Text_type")
  		Text_type:setString(self.datas[i][1].s_TypeName)
  		local Image_type = g_seekWidgetByName(title,"Image_type")
  		local Text_noopen = g_seekWidgetByName(title,"Text_noopen")
  		if g_player.lv >= g_tab("TAB_Source",45+i,"NeedPlayerLv") then
  			Text_noopen:hide()
  			title.R_OFF = nil
  		else
  			Text_noopen:show()
  			title.R_OFF = true
  		end
		g_loadTextureByCode(Image_type,"res/icon/UIAdventureDaily/ui_adventuredaily_"..self.datas[i][1].TitleIcon..".png",self)
		title.Panel_select_effect = g_seekWidgetByName(title,"Panel_select_effect")
  		self.ListView_40:pushBackCustomItem(title)
  		if GAME_NAME == "xiyou" then
  			self:addReddot(self.__cname, title, -35, -35, InstanceCache.reddotAdvDailyIns, 1, {type = i})
  		else
  			self:addReddot(self.__cname, title, -16, -16, InstanceCache.reddotAdvDailyIns, 1, {type = i})
  		end
	end
	-- dump(self.datas)
    self.Text_residuals = g_seekWidgetByName(self._root,"Text_residuals")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
    self.ListView_copies = g_seekWidgetByName(self._root,"ListView_copies")
    self.Button_onesweep = g_seekWidgetByName(self._root,"Button_onesweep",handler(self,self.sweep))
    self.Panel_copies = g_seekWidgetByName(self._root,"Panel_copies")
    self.Image_copies = g_seekWidgetByName(self._root,"Image_copies")

    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    if self._args and self._args._type then
    	self:updatePages({_type = self._args._type}) --Source跳转
    else
    	self:updatePages({_type = 1}) --Source跳转
    end
end

function UIAdventureDaily:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{5})
end

function UIAdventureDaily:updatePages( sender )

	if g_player.lv < g_tab("TAB_Source",45+sender._type,"NeedPlayerLv") then
		g_openTips(string.format(g_getStrById(7),g_tab("TAB_Source",45+sender._type,"NeedPlayerLv")))
		return
	end
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver(true,"UIAdventureDaily")
	end
	
	self._typepage = sender._type
	self:stopAllActions()
	self.ListView_copies:removeAllItems()
	self.netdata = InstanceCache.getDataByType(sender._type)
	for i,v in ipairs(self.ListView_40:getItems()) do
		if sender._type == i then
			v.Image_select = g_seekWidgetByName(v,"Image_select"):show()
			-- v.Panel_select_effect:show()
			self.artifact_effect = GameEffect.createEffect(self,4,40,nil,nil,false,false)
		    self.artifact_effect:addTo(v.Panel_select_effect)
		    self.artifact_effect:setPosition(v.Panel_select_effect:getContentSize().width/2,v.Panel_select_effect:getContentSize().height/2)
		    self.artifact_effect:setAnimation(0,"animation",true)
		    -- self.artifact_effect:setScale(0.5)
		else
			v.Image_select = g_seekWidgetByName(v,"Image_select"):hide()
			v.Panel_select_effect:removeAllChildren()
		end
	end
	self:updateCount()
	g_loadTextureByCode(self.Image_copies,"res/icon/UIAdventureDaily/ui_adventuredaily_"..self.datas[sender._type][1].Icon..".png",self)

	g_createListViewItem(self,self.ListView_copies,1,self.datas[sender._type],self.Panel_copies,handler(self,self.updateItem))

	local num = self.netdata.difficulty - 1
	if num < 0 then
		num = 0
	-- elseif num >= #self.datas[sender._type] then
	end
	local percent = (num + num * 0.85) / #self.datas[sender._type]
	self.ListView_copies:jumpToPercentVertical(percent*100)
	print("=======",percent,#self.datas[sender._type],self.netdata.difficulty)
	-- dump(self.netdata)
end

function UIAdventureDaily:midnightRefresh()
	if self.updatePages and self._typepage then
		self:updatePages({_type = self._typepage})
	end
end

function UIAdventureDaily:Recommend( ... )
	for i,v in ipairs(self.ListView_copies.cells) do
		if self.recommend == i then
			v.Image_forward:show()
		end
	end
		-- if #self.datas[self.netdata.instancetype] == #self.ListView_copies.cells then
		-- 	print("============",self.netdata.difficulty)
		-- 	self.ListView_copies:jumpToItem(self.netdata.difficulty - 1, cc.p(0,1), cc.p(0,1))
		-- end
end

function UIAdventureDaily:updateCount( ... )
	self.Button_onesweep.difficulty = self.netdata.difficulty
	self.Button_onesweep.Type = self.netdata.instancetype
	self.Button_onesweep.all = 1

	print("=====count=====",self.netdata.count,self.netdata.difficulty,self.netdata.buycount,g_getVipCount(10032),g_player.vipLv)
	if self.netdata.count > 0 then
		self.Text_residuals:setString(g_getStrById(744)..self.netdata.count)
	else
		self.Text_residuals:setString(g_getStrById(745)..(g_getVipCount(10032) - self.netdata.buycount))
	end

	if (self.netdata.count == 0 and (g_getVipCount(10032) - self.netdata.buycount) == 0) or self.netdata.difficulty == 0 then --没有扫荡次数
		self.Button_onesweep:setBright(false)
	else
		self.Button_onesweep:setBright(true)
	end
end

function UIAdventureDaily:updateItem( item )
	local Text_difficulty = g_seekWidgetByName(item,"Text_difficulty")
	local ListView_item = g_seekWidgetByName(item,"ListView_item")
	local Button_challenge = g_seekWidgetByName(item,"Button_challenge",handler(self,self.challenge))
	for i,v in ipairs(item:getChildren()) do 
		if v:getName() == 'Button_challenge_'..item.index then
			Button_challenge = v
		end
	end
	Button_challenge:setName("Button_challenge_"..item.index)
	Button_challenge.Type = item.data.Type
	Button_challenge.difficulty = item.data.Difficulty
	Button_challenge.Formationid = item.data.Formationid
	Button_challenge.FightGround = item.data.FightGround
	local Button_raiding = g_seekWidgetByName(item,"Button_raiding",handler(self,self.sweep))
	Button_raiding.difficulty = item.data.Difficulty
	Button_raiding.Type = item.data.Type
	Button_raiding.all = 0
	local Image_coin_icon = g_seekWidgetByName(item,"Image_coin_icon")
	local Button_notopen = g_seekWidgetByName(item,"Button_notopen", function()
		g_openTips(string.format(g_getStrById(354),item.data.FightValueRecommend))
	end)
	item.Image_forward = g_seekWidgetByName(item,"Image_forward"):hide()
	local Text_fight_open = g_seekWidgetByName(item,"Text_fight_open")
	local Image_difficulty = g_seekWidgetByName(item,"Image_difficulty")

	local Text_raiding_des = g_seekWidgetByName(item,"Text_raiding_des")
	local Text_raiding_num = g_seekWidgetByName(item,"Text_raiding_num")
	local Text_challenge = g_seekWidgetByName(item,"Text_challenge")
	local Text_challenge_num = g_seekWidgetByName(item,"Text_challenge_num")
	local Image_challenge_icon = g_seekWidgetByName(item,"Image_challenge_icon")
	local Text_notopen = g_seekWidgetByName(item,"Text_notopen")

	Text_difficulty:setString(item.data.s_Name)
	Image_difficulty:loadTexture("common_"..item.data.DifficultyIcon..".png",1)
	local u_Price = g_tab("TAB_PurchaseTimes",item.data.Type+2,"u_Price")
	local price = u_Price[self.netdata.buycount+1] or u_Price[#u_Price]
	if self.netdata.count > 0 then
		-- Text_raiding_num:setString("0")
		Text_raiding_num:hide()
		Image_coin_icon:hide()
		Text_raiding_des:setPositionX(Button_raiding:getContentSize().width/2)
		Text_challenge_num:hide()
		Image_challenge_icon:hide()
		Text_challenge:setPositionX(Button_challenge:getContentSize().width/2)
	else
		Text_raiding_num:show()
		Image_coin_icon:show()
		Text_raiding_des:setPositionX(117)
		Text_raiding_num:setString(price)
		Text_challenge_num:show()
		Image_challenge_icon:show()
		Text_challenge:setPositionX(117)
		Text_challenge_num:setString(price)
	end
	-- dump(self.datas[self._typepage])
	-- dump(self.netdata)
    -- self.netdata.difficulty = 2 --g_player.maxpower
    local nextIndex = item.index + 1
    if nextIndex > #self.datas[self._typepage] then
    	nextIndex = #self.datas[self._typepage]
    end
    local nextFight = self.datas[self._typepage][nextIndex].FightValueRecommend
    print("-=-=-=-=-=-=-=--=推荐",(self.netdata.difficulty + 1 == item.data.Difficulty and g_player.maxfightpower >= item.data.FightValueRecommend)
    	,(self.netdata.difficulty == #self.datas[self._typepage] and item.data.Difficulty == #self.datas[self._typepage])
    ,(self.netdata.difficulty == item.data.Difficulty and g_player.maxfightpower < nextFight))

	if (self.netdata.difficulty + 1 == item.data.Difficulty and g_player.maxfightpower >= item.data.FightValueRecommend) 
	or (self.netdata.difficulty == #self.datas[self._typepage] and item.data.Difficulty == #self.datas[self._typepage])
	or (self.netdata.difficulty == item.data.Difficulty and g_player.maxfightpower < nextFight) then
		item.Image_forward:show()
	end
	if g_player.maxfightpower >= item.data.FightValueRecommend then --开启
		self.recommend = item.data.Difficulty
		if self.netdata.difficulty >= item.data.Difficulty then
			Button_challenge:hide()
			Button_raiding:show()
		else
			Button_challenge:show()
			Button_raiding:hide()
		end
		Button_notopen:hide()
		Text_fight_open:hide()
	else --未开启
		Button_raiding:hide()
		Button_challenge:hide()
		Button_notopen:show()
		Text_fight_open:show()
		Text_fight_open:setString(string.format(g_getStrById(354),item.data.FightValueRecommend))
	end

	local reward = {}
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if item.data.ResDrop == v.DropID then
			table.insert(reward,v)
		end
	end
	ListView_item:removeAllItems()
	for i,v in ipairs(reward) do
		local cell = self.Panel_item:clone()
		local itemData = {}
		itemData.count = v.MinDropNum
		print(v.MinDropNum)
		local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = itemData})
		cell:addChild(nitem)
		g_showItemTips(cell,{configid = v.DropItemID,netData = itemData})
		ListView_item:pushBackCustomItem(cell)
	end

	-- if item.data.Difficulty == #self.datas[self.netdata.instancetype] then
	-- 	self:Recommend()
	-- end
	-- self:addReddot(self.__cname, item, -29, -36, InstanceCache.reddotAdvDailyInsType, 1, {diffid = item.data.id})
	if item.index == #item.allDatas then
		self:showReddot()
	end
end

function UIAdventureDaily:onExit( ... )
	if g_manager:find("UIWeakGuide") then
		g_closeDlgWithName("UIWeakGuide")
	end
	-- if not g_manager:find("UICity") then
		-- g_openDlgWithName("UICity",DlgManager._view)
	-- end
end

function UIAdventureDaily:challenge( sender )
	if self.netdata.count == 0 and (g_getVipCount(10032) - self.netdata.buycount) == 0 then
		-- g_openTips(g_getStrById(362)..0)
		g_openTips(string.format(g_getStrById(1921),g_player.vipLv + 1))
		return
	end
	if sender.difficulty > self.netdata.difficulty + 1 then
		g_openTips(g_getStrById(386))
	else
		local u_Price = g_tab("TAB_PurchaseTimes",sender.Type+2,"u_Price")
		local price = u_Price[self.netdata.buycount+1] or u_Price[#u_Price]
		if self.netdata.count == 0 and g_player.diamond < price then
			return g_showItemNotEnough(8002)
		end
		self.selectDiff = sender.difficulty --副本难度
		-- Formationid --阵型id
		-- FightGround --场景规则
		-- instancetype = sender.Type --副本类型
		-- difficulty = sender.difficulty --副本难度
		-- dump({_type = sender.FightGround,line_type = sender.Formationid,instancetype = sender.Type,difficulty = sender.difficulty})
		local __cname = self.__cname
		local __type = self._typepage
		g_openDlgWithNameMore("UILine", DlgManager._ui,{
			_type = sender.FightGround,
			line_type = 1, 
			instancetype = sender.Type,
			difficulty = sender.difficulty,
			uifrom = __cname,
			uifromZOrder = DlgManager._view,
			uifromParams = {_type = __type}
		})
		self:delayFunc(function ()
			self:close()
			-- if g_manager:find('UIAdventure') then
			-- 	g_closeDlgWithName('UIAdventure')
			-- end
		end)
	end
	-- local reader = instance_pb.MSG_INSTANCE_CHALLENGE_REQ()
	-- reader.instancetype = sender.Type
	-- reader.difficulty = sender.difficulty
	-- NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_CHALLENGE_REQ,reader)
end

function UIAdventureDaily:sweep( sender )
	if self.netdata.difficulty == 0 then
		return g_showTipsById(1867)
	end
	if self.netdata.difficulty == 0 then
		return
	end

	if self.netdata.count == 0 and (g_getVipCount(10032) - self.netdata.buycount) == 0 then
		-- g_openTips(g_getStrById(362)..0)
		g_openTips(string.format(g_getStrById(1921),g_player.vipLv + 1))
		return
	end
	self.selectDiff = sender.difficulty
	self.all = sender.all
	if sender.all == 0 then
		local u_Price = g_tab("TAB_PurchaseTimes",sender.Type+2,"u_Price")
		local price = u_Price[self.netdata.buycount+1] or u_Price[#u_Price]
		if self.netdata.count == 0 and g_player.diamond < price then
			return g_showItemNotEnough(8002)
		end
		local reader = instance_pb.MSG_INSTANCE_AUTOCHALLENGE_REQ()
		reader.instancetype = sender.Type
		reader.difficulty = sender.difficulty
		reader.all = sender.all
		NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_AUTOCHALLENGE_REQ,reader)
	else
		local u_Price = g_tab("TAB_PurchaseTimes",sender.Type+2,"u_Price")
		local price = 0
		local buyNum = g_getVipCount(10032) - self.netdata.buycount
		for i=1,buyNum do
			price = price + (u_Price[self.netdata.buycount+i] or u_Price[#u_Price])
		end
		local str = string.format(g_getStrById(351),self.netdata.count,buyNum,8002,price)
		if self.netdata.count == 0 and g_player.diamond < price then
			return g_showItemNotEnough(8002)
		end
		g_openDlgWithName("UISureAgain"):setData(str,function ()
	        local reader = instance_pb.MSG_INSTANCE_AUTOCHALLENGE_REQ()
			reader.instancetype = sender.Type
			reader.difficulty = sender.difficulty
			reader.all = sender.all
			NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_AUTOCHALLENGE_REQ,reader)
	    end,nil,1)
	end
end

function UIAdventureDaily:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_INSTANCE_CHALLENGE_RESP then
		if reader.returncode == 0 then
			InstanceCache.updateInfo(reader)
			self.netdata = reader.instance--InstanceCache.getDataByType(self.selectDiff)
			printLog(reader.instance)
			dump(self.netdata)
			self:updateCount()
			for i,v in ipairs(self.ListView_copies.cells) do
				if v.data.Difficulty == self.selectDiff and self.netdata.difficulty == v.data.Difficulty then
					self:updateItem(v)
				end
			end
			-- self:Recommend()
			-- print("****************++++++++++++",self.netdata.instancetype,self.netdata.difficulty)
		end
	elseif msgId == msg_pb.MSGID_INSTANCE_AUTOCHALLENGE_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			InstanceCache.updateInfo(reader)
			self.netdata = reader.instance
			self:updateCount()
			for i,v in ipairs(self.ListView_copies.cells) do
				-- if v.data.Difficulty == self.selectDiff and self.netdata.difficulty == v.data.Difficulty then
					self:updateItem(v)
				-- end
			end
			-- self:Recommend()
			if self.all == 1 then
				self:updatePages({_type = self.netdata.instancetype})
			end
			-- self:showReddot()
		end
	-- elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
	-- 	self:updateGem()
	-- 	self:updateCoin()
	-- elseif msgId == msg_pb.MSGID_INSTANCE_BUY_CHALLENGE_RESP then
	-- 	self:updateCount()
	end
end

return UIAdventureDaily