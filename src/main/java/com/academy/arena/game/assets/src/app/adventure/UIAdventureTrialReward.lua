local UIAdventureTrialReward = class('UIAdventureTrialReward', UIBase)

function UIAdventureTrialReward:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialReward.csb'
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self:initUI()

	self.ctype = self._args.ctype

	--排行奖励 TAB_EndlessReward		u_RewardDrop
	--日常奖励 TAB_EndlessLevel 		EveryDayReward
	--通关奖励 TAB_StageClear   		u_Reward
	self:uiTouchHandler(self.Button_colligate)
end

function UIAdventureTrialReward:initUI()
	g_seekWidgetByName(self._root, 'Text_22')
	-- g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))

	self.ListView_reward = g_seekWidgetByName(self._root, 'ListView_reward')
	self.Panel_get_item = g_seekWidgetByName(self._root, 'Panel_get_item')
	self.Panel_goods = g_seekWidgetByName(self._root, 'Panel_goods')
	self.Button_item = g_seekWidgetByName(self._root, 'Button_item')
	self.ListView_button = g_seekWidgetByName(self._root, 'ListView_button')
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_44.png",self)
	self.btns = {}
	self.Button_colligate = g_seekWidgetByName(self._root, 'Button_colligate', handler(self, self.uiTouchHandler))
	self.Button_rank = g_seekWidgetByName(self._root, 'Button_rank', handler(self, self.uiTouchHandler))
	self.Button_synth = g_seekWidgetByName(self._root, 'Button_synth', handler(self, self.uiTouchHandler))
	table.insert(self.btns, self.Button_colligate)
	table.insert(self.btns, self.Button_rank)
	table.insert(self.btns, self.Button_synth)

	local ctype, curchapterid, maxchapterid, over = AdventureCache.getTypchapterData(AdventureCache.openData.Types[1])
	-- if maxchapterid >= 200 then
	-- 	for i=1,4 do
	-- 		local Button_item = self.Button_item:clone()
	-- 		local Text_type = g_seekWidgetByName(Button_item, 'Text_type')
	-- 		Text_type:setString(g_getStrById(652 + i))
	-- 		Button_item:setName(i)
	-- 		self:addTouchEventListenerWithType(Button_item, handler(self, self.uiTouchHandler))
	-- 		self.ListView_button:addChild(Button_item)
	-- 		table.insert(self.btns, Button_item)
	-- 	end
	-- end
end

function UIAdventureTrialReward:updatePageBtns(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
	if sender == self.Button_colligate then
		self.nodes.Text_22:show()
	else
		self.nodes.Text_22:hide()
	end
end

function UIAdventureTrialReward:uiTouchHandler(sender)
	self:updatePageBtns(sender)
	self.ListView_reward:removeAllChildren()
	self:stopAllActions()
	-- self.ctype, self.curchapterid, self.maxchapterid, self.over = AdventureCache.getTypchapterData(self.ctype)
	self.ctype, self.curchapterid, self.maxchapterid, self.over, self.initchapterid, self.first, self.rewardchapterid = AdventureCache.getTypchapterData(self.ctype)
	if sender == self.Button_colligate then --日常
		-- 1、根据玩家当前关卡，顺延展示10关的日常奖励	
		-- 		当前关卡：若玩家本日未挑战，则当前关卡=起点关卡
		-- 		若玩家本日已挑战，则当前关卡=今日挑战的最高关卡
		-- 2、日常奖励第一行，不显示【通关第x关】，显示【当前关卡】	
		-- 3、不再显示X关后领取的文本	
		local themax = 0
		local matchin = false
		for i,v in ipairs(g_tabSrc('TAB_EndlessLevel')) do
			if v.Type == self.ctype then
				matchin = true
				themax = v.Level
			elseif matchin == true then
				break
			end
		end
		local startindex = 0
		if self.first == 1 then
			startindex = self.initchapterid
		else
			startindex = self.rewardchapterid
		end
		self.startInitIndex = startindex
		if startindex + 10 > themax then
			startindex = themax - 10
		end
		local datas = {}
		for i=startindex,startindex + 10 do
			local t = {}
			t.curchapterid = i
			local lesslevel = LocalData.getEndlessLevelData(self.ctype, t.curchapterid)
			if lesslevel then
				t.DropID = lesslevel.EveryDayReward
				table.insert(datas, t)
			end
		end
		self.type_ = 1
		g_createListViewItem(self, self.ListView_reward, 1, datas, self.Panel_get_item, handler(self,self.drawItem), #datas,nil,nil,nil,nil)
	elseif sender == self.Button_rank then --排行
		local datas = g_tab('TAB_EndlessReward', self.ctype, 'u_RewardDrop')
		self.type_ = 2
		g_createListViewItem(self, self.ListView_reward, 1, datas, self.Panel_get_item, handler(self,self.drawItem), #datas,nil,nil,nil,nil)
	elseif sender == self.Button_synth then --综合
		local tabs = g_tabSrc('TAB_StageClear')
		local stageDatas = {}
		local datas = {}
		for i,v in ipairs(tabs) do
			if v.Type == 3 then
				table.insert(stageDatas, v)
				if v.Param >= self.maxchapterid and #datas < 10 then
					table.insert(datas, v)
				end
			end
		end
		local datasLen = #datas
		local addlen = 1
		if datasLen == 0 then
			datasLen = 1
			addlen = 0
		end
		for i=datasLen, (10 - datasLen) do
			table.insert(datas, 1, stageDatas[#stageDatas - datasLen - addlen])
			addlen = addlen + 1
		end
		self.type_ = 3
		--dump(datas)
		g_createListViewItem(self, self.ListView_reward, 1, datas, self.Panel_get_item, handler(self,self.drawItem), #datas,nil,nil,nil,nil)
	else
		local ranktype = tonumber(sender:getName()) + 3 --2科技 3魔法 4格斗 5神魔
		local tabs = g_tabSrc('TAB_StageClear')
		local datas = {}
		for i,v in ipairs(tabs) do
			if v.Type == ranktype then
				if v.Param > self.curchapterid and #datas < 10 then
					table.insert(datas, v)
				end
			end
		end
		self.type_ = ranktype
		g_createListViewItem(self, self.ListView_reward, 1, datas, self.Panel_get_item, handler(self,self.drawItem), #datas,nil,nil,nil,nil)
	end
end

function UIAdventureTrialReward:drawItem(item)
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	local Text_21 = g_seekWidgetByName(item, 'Text_21')
	ListView_reward:removeAllChildren()
	if self.type_ == 1 then
		if item.data.curchapterid == self.startInitIndex then
			Text_rank:setString(g_getStrById(157))
		else
			Text_rank:setString(string.format(g_getStrById(336), item.data.curchapterid))
		end
		for i,v in ipairs(g_tabSrc("TAB_Drop")) do
			if v.DropID == item.data.DropID then
				local goods = self.Panel_goods:clone()
				local Item = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
				Item:setScale(1)
				goods:addChild(Item)
				g_showItemTips(goods, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
				ListView_reward:addChild(goods)
			end
		end
		Text_21:setString(string.format(g_getStrById(602), item.index))
		Text_21:hide()
	elseif self.type_ == 2 then
		if item.data[1] == item.data[2] then
			Text_rank:setString(g_getStrById(477)..item.data[1])
		else
			Text_rank:setString(g_getStrById(477)..item.data[1]..'-'..item.data[2])
		end
		local dropdatas = {}
		for i,v in ipairs(g_tabSrc("TAB_Drop")) do
			if item.data[3] == v.DropID then
				-- table.insert(dropdatas, v)
				local goods = self.Panel_goods:clone()
				local Item = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
				Item:setScale(1)
				goods:addChild(Item)
				g_showItemTips(goods, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
				ListView_reward:addChild(goods)
			end
		end
		-- g_createListViewItemWidth(self, ListView_reward, 1, dropdatas, self.Panel_goods, handler(self,self.drawDrop), #dropdatas,nil,nil,nil,nil)
		Text_21:setString('')
	else
		Text_rank:setString(item.data.s_Description)
		if self.maxchapterid >= item.data.Param then
			Text_21:setString('')
		else
			Text_21:setString(string.format(g_getStrById(602), item.data.Param - self.maxchapterid))
		end
		for i,v in ipairs(item.data.u_Reward) do
			local Goods = self.Panel_goods:clone()
			local Item = G_ItemAll:icon({configid = v[1], netData = {count = v[2], star = g_tab('TAB_Item', v[1], 'Star')}})
			Item:setScale(1)
			Goods:addChild(Item)
			g_showItemTips(Goods, {configid = v[1], netData = {count = v[2]}})
			ListView_reward:addChild(Goods)
		end
	end
end

function UIAdventureTrialReward:drawDrop(drop)
	local item = G_ItemAll:icon({configid = drop.data.DropItemID, netData = {count = drop.data.MaxDropNum}})
	item:setScale(1)	
	drop:addChild(item)
	g_showItemTips(drop, {configid = drop.data.DropItemID, netData = {count = drop.data.MaxDropNum}})
end

return UIAdventureTrialReward

