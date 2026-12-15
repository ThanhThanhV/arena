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
    		self.datas[v.Type].arr = {}
    		self.datas[v.Type].sort = v.Sort
    		self.datas[v.Type].instype = v.Type
    	end
		table.insert(self.datas[v.Type].arr,v)
	end
	table.sort( self.datas, function(a, b)
		if a.sort ~= b.sort then
			return a.sort < b.sort 
		end
	end )

    self.Panel_type = g_seekWidgetByName(self._root,"Panel_type")
    for i,v in pairs(self.datas) do
  		local title = self.Panel_type:clone()
  		local Button_crossing = g_seekWidgetByName(title,"Button_crossing",handler(self,self.updatePages),nil,1.0)
  		Button_crossing._type = i
  		Button_crossing.instype = v.instype
		Button_crossing:setName("Button_crossing_"..i)
  		local Text_type = g_seekWidgetByName(title,"Text_type")
  		Text_type:setString(self.datas[i].arr[1].s_TypeName)
  		local Image_type = g_seekWidgetByName(title,"Image_type")
  		local Text_noopen = g_seekWidgetByName(title,"Text_noopen")
  		local NeedPlayerLv = g_tab("TAB_Source",45+ v.instype,"NeedPlayerLv")
  		if v.instype == 6 then
  			NeedPlayerLv = g_tab("TAB_Source",252,"NeedPlayerLv")
  		end
  		if g_player.lv >= NeedPlayerLv then
  			Text_noopen:hide()
  			g_disGray(Button_crossing)
  			g_disGray(Image_type)
  			title.R_OFF = nil
  		else
  			Text_noopen:show()
  			Text_noopen:setString(string.format(g_getStrById(7), NeedPlayerLv))
  			g_gray(Button_crossing)
  			g_gray(Image_type)
  			title.R_OFF = true
  		end
		g_loadTextureByCode(Image_type,"res/icon/UIAdventureDaily/ui_adventuredaily_icon_"..self.datas[i].arr[1].TitleIcon..".png",self)
		title.Panel_select_effect = g_seekWidgetByName(title,"Panel_select_effect")
  		self.ListView_40:pushBackCustomItem(title)
  		if GAME_NAME == "xiyou" then
  			self:addReddot(self.__cname, title, -35, -35, InstanceCache.reddotAdvDailyIns, 1, {type = v.instype})
  		else
  			self:addReddot(self.__cname, title, -16, -16, InstanceCache.reddotAdvDailyIns, 1, {type = v.instype})
  		end
	end
	-- dump(self.datas)
    self.Text_residuals = g_seekWidgetByName(self._root,"Text_residuals")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
    self.ListView_copies = g_seekWidgetByName(self._root,"ListView_copies")
    self.Button_onesweep = g_seekWidgetByName(self._root,"Button_onesweep",handler(self,self.sweep))
    self.Panel_copies = g_seekWidgetByName(self._root,"Panel_copies")
    self.Image_copies = g_seekWidgetByName(self._root,"Image_copies")
    self.Button_free = g_seekWidgetByName(self._root,"Button_free",handler(self,self.freeSwep))
    self:addTouchEventListenerWithType(self.nodes.Button_hero_favor, function()
    	local openLv =  g_tab("TAB_GlobleValue",10322,"Value")
		if g_player.lv < openLv then
			g_openTips(g_getStrById(7),openLv)
			return
		end
		g_openDlgWithName("UIMyHeroFavor")
	end)

	if g_player.vipLv < 3 then
		self.Button_onesweep:hide()
	end

    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    if self._args and self._args._type then
    	self:updatePages({_type = self._args._type}) --Source跳转
    else
    	self:updatePages({_type = 1}) --Source跳转
    end

    self:addReddot(self.__cname, self.nodes.Button_hero_favor, -16, -18, FavorCache.checkHavePush, 1)
    self:showReddot()
end

function UIAdventureDaily:freeSwep()
	local strs = string.format(g_getStrById(4437),self:getSweepCount())
	g_openDlgWithName("UISureAgain"):setData(strs, function()
		NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_FREE_AUTOCHALLENGE_REQ)
	end,nil,1)
end

function UIAdventureDaily:getSweepCount()
	local count = 0
	local diffCount = 0
	for i,v in ipairs(InstanceCache.info) do
		if v.difficulty == 9 then
			count = v.count + count
			diffCount = diffCount + 1
		end
	end
	if diffCount < #InstanceCache.info then
		count = 0
	end
	return count
end

function UIAdventureDaily:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{5})
end

function UIAdventureDaily:updatePages( sender )
	local instype = self.datas[sender._type].instype
	local NeedPlayerLv = g_tab("TAB_Source",45+ instype,"NeedPlayerLv")
	if instype == 6 then
		NeedPlayerLv = g_tab("TAB_Source",252,"NeedPlayerLv")
	end
	if g_player.lv < NeedPlayerLv then
		g_openTips(string.format(g_getStrById(7),NeedPlayerLv))
		return
	end
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver(true,"UIAdventureDaily")
	end
	self.nodes.Button_hero_favor:setVisible(sender._type == 3)
	self._typepage = sender._type
	self:stopAllActions()
	self.ListView_copies:removeAllItems()
	self.netdata = InstanceCache.getDataByType(self.datas[sender._type].instype)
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
	g_loadTextureByCode(self.Image_copies,"res/icon/UIAdventureDaily/ui_adventuredaily_"..self.datas[sender._type].arr[1].Icon..".png",self)
	self.Button_free:setVisible(self:getSweepCount() ~= 0)
	local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_copies, -- 列表
        num = 1, --每行多少列
        datas = self.datas[sender._type].arr, --所有数据
        item = self.Panel_copies, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.datas[sender._type].arr, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #self.datas[sender._type].arr -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)


	local num = self.netdata.difficulty - 1
	if num < 0 then
		num = 0
	-- elseif num >= #self.datas[sender._type] then
	end
	local percent = (num + num * 0.85) / #self.datas[sender._type].arr
	
	print("==1==3==5=",percent,#self.datas[sender._type].arr,self.netdata.difficulty)
	self.ListView_copies.jumpToIndexFunc(math.max(self.netdata.difficulty, 1))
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

	-- print("=====count=====",self.netdata.count,self.netdata.difficulty,self.netdata.buycount,g_getVipCount(10032),g_player.vipLv)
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
	-- Image_difficulty:loadTexture("common_"..item.data.DifficultyIcon..".png",1)
	g_loadTextureByCode(Image_difficulty,"res/icon/UIAdventureDaily/ui_adventuredaily_level_"..item.data.DifficultyIcon..".png",self)
	local u_Price = g_tab("TAB_PurchaseTimes",item.data.Type+2,"u_Price")
	if item.data.Type == 6 then
		u_Price = g_tab("TAB_PurchaseTimes",20,"u_Price")
	end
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
    if nextIndex > #self.datas[self._typepage].arr then
    	nextIndex = #self.datas[self._typepage].arr
    end
    local nextFight = self.datas[self._typepage].arr[nextIndex].FightValueRecommend
    -- print("-=-=-=-=-=-=-=--=推荐",(self.netdata.difficulty + 1 == item.data.Difficulty and g_player.maxfightpower >= item.data.FightValueRecommend)
    -- 	,(self.netdata.difficulty == #self.datas[self._typepage].arr and item.data.Difficulty == #self.datas[self._typepage].arr)
    -- ,(self.netdata.difficulty == item.data.Difficulty and g_player.maxfightpower < nextFight))

	if (self.netdata.difficulty + 1 == item.data.Difficulty and g_player.maxfightpower >= item.data.FightValueRecommend) 
	or (self.netdata.difficulty == #self.datas[self._typepage].arr and item.data.Difficulty == #self.datas[self._typepage].arr)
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
	ListView_item:stopAllActions()
	ListView_item:removeAllChildren()
	-- if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") or FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") or true then
		
		for i=1,#reward do
	    	local cell = self.Panel_item:clone()
			local itemData = {}
			itemData.count = reward[i].MinDropNum
			local nitem = G_ItemAll:icon({configid = reward[i].DropItemID,netData = itemData})
			cell:addChild(nitem)
			ListView_item:pushBackCustomItem(cell)
			g_showItemTips(cell,{configid = reward[i].DropItemID,netData = itemData})
	    end
	-- else
	-- 	local args = {
	--         parentUI = self, -- 父节点
	--         listView = ListView_item, -- 列表
	--         num = #reward, --每行多少列
	--         datas = reward, --所有数据
	--         item = self.Panel_item, -- 需要多次创建的控件
	--         updateFunc = handler(self,self.updatepanelitem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	--         maxNum = #reward, --最大数据  应该跟datas 长度 一样
	--         itemAction = nil, -- 控件效果 有默认的
	--         parentLayer = nil, -- 默认参数 可以不传
	--         boder = nil, -- 默认参数 可以不传 会自动计算
	--         index = nil, -- 默认参数 可以不传 默认从1 开始
	--         haveAction = false, -- 是否要动画
	--         showNum = #reward -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	--     }
	    -- g_createListViewItemNew(args)
    -- g_createListViewItemWidth(self,ListView_item,nil,reward,self.Panel_item,handler(self,self.updatepanelitem),#reward,nil,nil,nil,nil)
    -- end

	if #reward > 3 then
		ListView_item:setTouchEnabled(true)
	else
		ListView_item:setTouchEnabled(false)
	end

	-- if item.data.Difficulty == #self.datas[self.netdata.instancetype] then
	-- 	self:Recommend()
	-- end
	-- self:addReddot(self.__cname, item, -29, -36, InstanceCache.reddotAdvDailyInsType, 1, {diffid = item.data.id})
	if item.index == #item.allDatas then
		self:showReddot()
	end
end

function UIAdventureDaily:updatepanelitem(item)
	local cell = item
	local v = item.data
	local itemData = {}
	itemData.count = v.MinDropNum
	print(v.MinDropNum)
	local nitem = G_ItemAll:icon({configid = v.DropItemID,netData = itemData})
	cell:addChild(nitem)
	nitem:setPositionY(34)
	g_showItemTips(cell,{configid = v.DropItemID,netData = itemData})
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
		g_openTips(string.format(g_getStrById(1921),g_checkShowSvip( g_player.vipLv + 1)))
		return
	end
	if sender.difficulty > self.netdata.difficulty + 1 then
		g_openTips(g_getStrById(386))
	else
		local u_Price = g_tab("TAB_PurchaseTimes",sender.Type+2,"u_Price")
		if sender.Type == 6 then
			u_Price = g_tab("TAB_PurchaseTimes",20,"u_Price")
		end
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
		g_openTips(string.format(g_getStrById(1921),g_checkShowSvip( g_player.vipLv + 1)))
		return
	end
	self.selectDiff = sender.difficulty
	self.all = sender.all
	if sender.all == 0 then
		local u_Price = g_tab("TAB_PurchaseTimes",sender.Type+2,"u_Price")
		if sender.Type == 6 then
			u_Price = g_tab("TAB_PurchaseTimes",20,"u_Price")
		end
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
		if sender.Type == 6 then
			u_Price = g_tab("TAB_PurchaseTimes",20,"u_Price")
		end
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
				if v ~= 'nil' and v.data.Difficulty == self.selectDiff and self.netdata.difficulty == v.data.Difficulty then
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
					if v ~= 'nil'  then
						self:updateItem(v)
					end
				-- end
			end
			-- self:Recommend()
			if self.all == 1 then
				self:updatePages({_type = self._typepage})
			end
			-- self:showReddot()
		end
	-- elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
	-- 	self:updateGem()
	-- 	self:updateCoin()
	-- elseif msgId == msg_pb.MSGID_INSTANCE_BUY_CHALLENGE_RESP then
	-- 	self:updateCount()
	elseif msgId == msg_pb.MSGID_INSTANCE_FREE_AUTOCHALLENGE_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_INSTANCE_GETINFO_REQ)
		printLog(reader)
		g_award(reader)
	elseif msgId == msg_pb.MSGID_INSTANCE_GETINFO_RESP and reader.returncode == 0 then
		printLog(reader)
		self:updatePages({_type = self._typepage})
	end
end

return UIAdventureDaily