--英灵战令
local UIActivityWar = class('UIActivityWar', ActBase)

function UIActivityWar:uiInit()
	self.csbPath = 'res/ccs/UIActivityWar.csb'
	self:createNode()
	self.btnindex = 1
	self.btns = {self.nodes.Button_reward_show, self.nodes.Button_mission}
	for i,v in ipairs(self.btns) do
		self:addTouchEventListenerWithType(v, handler(self, self.selectTab))
	end
	self.tabindex = 1
	self.tabs = {self.nodes.Button_day, self.nodes.Button_week, self.nodes.Button_final}
	for i,v in ipairs(self.tabs) do
		v.index = i
		self:addTouchEventListenerWithType(v, handler(self, self.missTabTouch))
	end
	self.Panel_my = g_seekWidgetByName(self._root,"Panel_my")
	self.Text_lv_my = g_seekWidgetByName(self.Panel_my,"Text_lv")
	self.ListView_high_reward_my = g_seekWidgetByName(self.Panel_my,"ListView_high_reward")
	self.ListView_nomel_reward_my = g_seekWidgetByName(self.Panel_my,"ListView_nomel_reward")

	self:addTouchEventListenerWithType(self.nodes.Button_unlock, handler(self, self.unlock))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.ListView_reward:addScrollViewEventListener(handler(self,self.selectedItemEventScrollView))

	self:addTouchEventListenerWithType(self.nodes.Button_tips, function()
		g_openDlgWithName("UIRule",nil,{66},9999)
	end)
end

function UIActivityWar:drawUI()
	self.rewardDatas = {}
	self.rewardCirDatas = nil
	self.missionDatas = {{}, {}, {}}
	self.rule1035 = {}
	for i,v in ipairs(self.reader.rule) do
		if v.condition[3] == 1 then
			table.insert(self.missionDatas[1], v)
		elseif v.condition[3] == 2 then
			table.insert(self.missionDatas[2], v)
		elseif v.condition[3] == 0 then
			if v.ruletype == ActBase.RULE_1040 then
				if v.condition[4] == 0 then
					table.insert(self.rewardDatas, v) 
				end
			elseif v.ruletype == ActBase.RULE_1035 then
				self.rule1035 = v
			else
				table.insert(self.missionDatas[3], v)
			end
		end
	end
	for i,mission in ipairs(self.missionDatas) do
		table.sort(mission, function(a, b)
			local canA = a.rewardstatus == 0 and a.progress >= a.condition[1]
			if canA then
				canA = 1
			else
				canA = 0
			end
			local canB = b.rewardstatus == 0 and b.progress >= b.condition[1]
			if canB then
				canB = 1
			else
				canB = 0
			end
			if canA ~= canB then
				return canA > canB
			end
			if a.rewardstatus ~= b.rewardstatus then
				return a.rewardstatus < b.rewardstatus
			end
			if a.index ~= b.index then
				return a.index < b.index
			end
		end)
	end
	--积分进度
	local plan = nil
	for i,v in ipairs(self.rewardDatas) do
		local data = self.rewardDatas[#self.rewardDatas - i + 1]
		if data.progress >= data.condition[1] then
			plan = data
			break
		end
	end
	if not plan then
		plan = self.rewardDatas[1]
	end
	if plan then
		self.plan = plan
		self.nodes.Text_risk_medal_num:setString(string.format(g_getStrById(1264), self.plan.progress % 1000, 1000))
		self.nodes.LoadingBar_medal_value:setPercent((self.plan.progress % 1000) / 1000 * 100)
		self.nodes.BitmapFontLabel_medal_lv:setString(math.floor(self.plan.progress / 1000))
	end
	local sdata = g_FormatUnixTime2Date(self.reader.starttime)
	local edata = g_FormatUnixTime2Date(self.reader.endtime)
	self.nodes.Text_activity_time:setString(string.format(g_getStrById(2092), sdata.month, sdata.day, edata.month, edata.day))
	if self.rule1035.progress then
		if self.rule1035.progress >= self.rule1035.condition[1] then
			g_loadTextureByCode(self.nodes.Image_medal, 'res/icon/UIActivity/activity_war_lv_2.png',self)
			self.nodes.Button_unlock:hide()
		else
			g_loadTextureByCode(self.nodes.Image_medal, 'res/icon/UIActivity/activity_war_lv_1.png',self)
		end
	end
	--切页列表
	self:selectTab(self.btns[self.btnindex])

	--红点
	self:remReddot(self.nodes.Button_mission)
	for i,mission in ipairs(self.missionDatas) do
		self:remReddot(self.tabs[i])
		for j,rule in ipairs(mission) do
			if rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
				self:addReddot(self.__cname, self.tabs[i], -10, -10, nil, nil, nil, nil, 'noinsert')
				self:addReddot(self.__cname, self.nodes.Button_mission, -5, -7, nil, nil, nil, nil, 'noinsert')
				break
			end
		end
	end
	if self.nodes.Button_unlock:isVisible() then
		g_loadTextureByCode(self.nodes.Image_medal, 'res/icon/UIActivity/activity_war_lv_1.png',self)
		self.nodes.BitmapFontLabel_medal_lv:setFntFile(g_getdecode("res/fnt/activitywarblue.fnt"))
	else
		g_loadTextureByCode(self.nodes.Image_medal, 'res/icon/UIActivity/activity_war_lv_2.png',self)
		self.nodes.BitmapFontLabel_medal_lv:setFntFile(g_getdecode("res/fnt/activitywargold.fnt"))
	end
end

function UIActivityWar:selectTab(sender)
	if sender == self.nodes.Button_reward_show then
		self.btnindex = 1
		self.nodes.Panel_reward_show:show()
		self.nodes.Panel_mission:hide()
		self:drawReward()
	elseif sender == self.nodes.Button_mission then
		self.btnindex = 2
		self.nodes.Panel_reward_show:hide()
		self.nodes.Panel_mission:show()
		self:drawMission()
	end
	self:updatePageBtns(self.btns, sender)
end

-- 奖励预览
function UIActivityWar:drawReward()
	self:stopAllActions()
	self.costData = {}
	self.oneLocked = nil
	self.jumpitemindex = nil
	self.bigIndex = 1
	self.fristIndex = 1
	-- self.nodes.ListView_reward:addScrollViewEventListener(handler(self,self.selectedItemEventScrollView))
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	for i,v in ipairs(self.rewardDatas) do
        if v.rewardstatus == 0 and not self.jumpitemindex then
			self.jumpitemindex = i
		end
		if  #v.cost == 2 and v.rewardstatus ~= 0   then
			self.fristIndex = i
			self.bigIndex = i
		end
		if i < 41 then
            if v.cost then
				for _i,_v in ipairs(v.cost) do
					local cost = {}
					cost.configid = _v.configid  
					cost.count = _v.count
					cost.rewardtype = _v.rewardtype 
					self.costData[_v.configid] = self.costData[_v.configid]  or  {}
					self.costData[_v.configid].count = _v.count + (self.costData[_v.configid].count  or 0)
				end
			end	
		end
    end
    if self.oldplanProgress ~= self.plan.progress then
    	self.oldplanProgress = self.plan.progress
	    self.nodes.ListView_reward:removeAllChildren()
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_reward, -- 列表
		    num = 1, --每行多少列
		    datas = self.rewardDatas, --所有数据
		    item = self.nodes.Panel_get_item, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawRewardItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.rewardDatas, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	end
	
    self.costDataList = {}
    for i,v in pairs(self.costData) do
    	local info = g_tab("TAB_Item",i)
    	local data = {}
    	data.configid = i
    	data.count = v.count
    	data.Quality = info.Quality
    	data.Sequence = info.Sequence
    	-- data.id = info.id
    	table.insert(self.costDataList,data)
    end
    table.sort(self.costDataList , function(a,b)
    	-- return g_tab("TAB_Item",a.configid,"UseID") > g_tab("TAB_Item",b.configid,"UseID")
    	return g_sort_table_max(a,b,{"Quality","Sequence","count"})
    end )
	-- dump(self.jumpitemindex)
    if not self.jumpitemindex then
    	self.jumpitemindex = #self.rewardDatas
    end
    self.nodes.ListView_reward.jumpToIndexFunc(self.jumpitemindex) --,cc.p(0.5,0.55),cc.p(self.nodes.Panel_get_item:getAnchorPoint()))
    self.bigAward = self.rewardDatas[self.bigIndex]
	self:drawBigItem(self:findNextBigIndex())
    if self.rule1035.progress >= self.rule1035.condition[1] then
    	self.nodes.Image_buy_lock:hide()
    end

end

function UIActivityWar:selectedItemEventScrollView(sender,eventType)
	if eventType == 9 then
		-- print('self:setBigData(sender) --')
		self:setBigData(sender)
	end

end

function UIActivityWar:findNextBigIndex( )
	local award = {}
	-- if self.lastBigIndex and  self.lastBigIndex > self.bigIndex and self.bigIndex == 5 then
	-- 	return self.rewardDatas[5]
	-- end
	for i,v in ipairs(self.rewardDatas) do
		if  #v.cost == 2 and v.rewardstatus == 0  and i >= self.bigIndex and i > 1 then
			self.lastBigIndex = i
			return v
		end
		if  #v.cost == 2   then
			award = v
			self.lastBigIndex = i
		end
		
    end

	return award
end

function UIActivityWar:setBigData(sender)
	local award = {}
	for i,v in ipairs(sender.cells) do
		if v ~= "nil" then
			table.insert( award, v )
		end
	end
	-- for i,v in ipairs(award) do
	-- 	if #v.data.cost == 2 then
	-- 		if  self.lastBigIndex < v.index then
	-- 			for i,v in ipairs(sender.cells) do
	-- 				if v ~= "nil" then
	-- 					if v.data and v.data.cost and self.bigAward ~= v.data and   award[1].data.cost == 2 and #v.data.cost == 2 and sender.cells[self.bigIndex] == "nil" and v.index >= self.fristIndex then
	-- 							self.bigIndex = v.index
	-- 							self.bigAward = v.data
	-- 							self:drawBigItem(self:findNextBigIndex())
	-- 						break
	-- 					end
						
	-- 				end
	-- 			end
	-- 		end
	-- print('self.bigIndex', self.bigIndex)
	-- print('self.fristIndex', self.fristIndex)
	-- 		if  self.lastBigIndex > v.index then
				local nowmax = 0
				for i,v in ipairs(sender.cells) do
					if v ~= "nil" and v.data then
						if v.index > nowmax then
							nowmax = v.index
						end
					end
				end
				-- print('nowmax', nowmax)
				for i,v in ipairs(self.rewardDatas) do
					if v and v.cost and #v.cost == 2 and  i >= nowmax-1 then
							self.bigIndex = i
							self.bigAward = v
							self:drawBigItem(self:findNextBigIndex())
						break
					end
						
				end
				-- print('self.bigIndex', self.bigIndex)
	-- 		end
	-- 	end
	-- end
	
	
	
end

function UIActivityWar:drawBigItem( data )
	-- aa = vvv + bbb
	self.Text_lv_my:setString(data.condition[1] / 1000)
	self.ListView_high_reward_my:removeAllChildren()
	self.ListView_nomel_reward_my:removeAllChildren()

	for i,v in ipairs(data.award) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = g_seekWidgetByName(Panel_goods, 'Panel_item')
		local Image_lock = g_seekWidgetByName(Panel_goods, 'Image_lock')
		local Image_get = g_seekWidgetByName(Panel_goods,"Image_get")
		Item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = {count = v.count}})
		if data.rewardstatus ~= 0 then
			Image_lock:hide()
			Image_get:show()
		else
			Image_lock:show()
			Image_get:hide()
		end
		self.ListView_nomel_reward_my:pushBackCustomItem(Panel_goods)
	end
	for i,v in ipairs(data.cost) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = g_seekWidgetByName(Panel_goods, 'Panel_item')
		local Image_lock = g_seekWidgetByName(Panel_goods, 'Image_lock')
		local Image_get = g_seekWidgetByName(Panel_goods,"Image_get")
		Item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = {count = v.count}})
		if data.rewardstatus > 0 and self.rule1035.progress >= self.rule1035.condition[1] then
			Image_lock:hide()
			Image_get:show()
		else
			Image_lock:show()
			Image_get:hide()
		end
		-- 未解锁王者
		if data.rewardstatus == 0 and not self.oneLocked then
			self.oneLocked = true
			if self.rule1035.progress >= self.rule1035.condition[1] then
				Image_lock:hide()
			else
				Image_lock:show()
			end

		elseif data.rewardstatus > 0 then
			Image_lock:hide()
		end

		self.ListView_high_reward_my:pushBackCustomItem(Panel_goods)
	end

end

function UIActivityWar:drawRewardItem(Panel_get_item)
	local rule = Panel_get_item.data
	-- printLog(rule)
	local DrawPanel = nil
	local Isheighter = false
	g_seekWidgetByName(Panel_get_item, 'Panel_max'):hide()
	g_seekWidgetByName(Panel_get_item, 'Panel_nomel'):hide()
	if math.floor(rule.condition[1] / 1000) > 40 then
		Isheighter = true
		DrawPanel = g_seekWidgetByName(Panel_get_item, 'Panel_max')
	else
		DrawPanel = g_seekWidgetByName(Panel_get_item, 'Panel_nomel')
	end
	DrawPanel:show()
	local Text_lv = g_seekWidgetByName(DrawPanel, 'Text_lv')
	if Isheighter then
		Text_lv:setString('40+')
	else
		Text_lv:setString(rule.condition[1] / 1000)
	end
	--普通奖励
	local ListView_nomel_reward = g_seekWidgetByName(DrawPanel, 'ListView_nomel_reward')
	for i,v in ipairs(rule.award) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = g_seekWidgetByName(Panel_goods, 'Panel_item')
		local Image_lock = g_seekWidgetByName(Panel_goods, 'Image_lock')
		local Image_get = g_seekWidgetByName(Panel_goods,"Image_get")
		Item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = {count = v.count}})
		if rule.rewardstatus > 0 then
			Image_lock:hide()
			Image_get:show()
		else
			Image_lock:show()
			Image_get:hide()
		end
		ListView_nomel_reward:pushBackCustomItem(Panel_goods)
	end
	-- local Image_nomel_reward = g_seekWidgetByName(DrawPanel, 'Image_nomel_reward')
	-- local Image_nomel_get = g_seekWidgetByName(DrawPanel, 'Image_nomel_get')
	-- if rule.rewardstatus > 0 then
	-- 	Image_nomel_reward:show()
	-- 	Image_nomel_get:show()
	-- else
	-- 	Image_nomel_reward:hide()
	-- 	Image_nomel_get:hide()
	-- end
	--高级奖励
	local ListView_high_reward = g_seekWidgetByName(DrawPanel, 'ListView_high_reward')
	for i,v in ipairs(rule.cost) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		local Item = g_seekWidgetByName(Panel_goods, 'Panel_item')
		local Image_lock = g_seekWidgetByName(Panel_goods, 'Image_lock'):hide()
		local Image_get = g_seekWidgetByName(Panel_goods,"Image_get")
		local Image_1 = g_seekWidgetByName(DrawPanel,"Image_locked")
		Item:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		g_showItemTips(Panel_goods, {configid = v.configid, netData = {count = v.count}})
		if rule.rewardstatus > 0 and self.rule1035.progress >= self.rule1035.condition[1] then
			Image_lock:hide()
			Image_get:show()
		else
			Image_lock:show()
			Image_get:hide()
		end
		-- local Image_locked = g_seekWidgetByName(DrawPanel,"Image_locked")
		-- 未解锁王者
		-- if rule.rewardstatus == 0 and not self.oneLocked then
			-- self.oneLocked = true
			-- self.jumpitemindex = DrawPanel.index

		-- else
		
		-- end	
		-- Image_1:hide()
		if self.rule1035.progress >= self.rule1035.condition[1] then
	-- 		Image_locked:hide()
	-- 		Image_lock:hide()
			Image_1:hide()
		else
			Image_1:show()
			if rule.rewardstatus ~= 0 then
				Image_lock:hide()
			else
				Image_lock:show()
			end
	-- 		Image_locked:show()
	-- 		Image_lock:show()
		end

		-- elseif rule.rewardstatus > 0 then
		-- 	Image_locked:hide()
		-- 	Image_lock:hide()

		ListView_high_reward:pushBackCustomItem(Panel_goods)
	end

	
	
	-- local Image_high_reward = g_seekWidgetByName(DrawPanel, 'Image_high_reward')
	-- local Image_high_get = g_seekWidgetByName(DrawPanel, 'Image_high_get')
	-- if rule.rewardstatus > 0 and self.rule1035.progress >= self.rule1035.condition[1] then
	-- 	Image_high_reward:show()
	-- 	Image_high_get:show()
	-- else
	-- 	Image_high_reward:hide()
	-- 	Image_high_get:hide()
	-- end
	-- local Image_locked = g_seekWidgetByName(DrawPanel, 'Image_locked')
	-- if rule.rewardstatus == 0 and not self.oneLocked then
	-- 	self.oneLocked = true
	-- 	self.jumpitemindex = DrawPanel.index
	-- 	if self.rule1035.progress >= self.rule1035.condition[1] then
	-- 		Image_locked:hide()
	-- 	else
	-- 		Image_locked:show()
	-- 	end
	-- 	Image_nomel_get:show()
	-- 	Image_high_get:show()
	-- else
	-- 	Image_locked:hide()
	-- end
	-- if Isheighter then
	-- 	Image_high_get:hide()
	-- 	Image_nomel_get:hide()
	-- 	Image_nomel_reward:hide()
	-- 	Image_high_reward:hide()
	-- end
end

function UIActivityWar:update()
	if self.nodes.Panel_mission:isVisible() and self.endtimes then
		local str,senconds = g_getTimeLoadString(self.endtimes)
		self.nodes.Text_last_time:setString(str)
	end
	if self.secondAward then --
		if g_manager:find('UIReward') then
		else
			print('高级奖励弹出')
			-- g_award(self.secondAward)
			if self.plan then
				local unlocked = not self.nodes.Button_unlock:isVisible()
				g_openDlgWithName('UIActivityWarUp',nil, {award = self.secondAward.award, level = math.floor(self.plan.progress / 1000), unlocked = unlocked}, 9999)
			end
			self.secondAward = nil
		end
	end
	if self.nodes.ListView_reward then
        -- local innerSize = self.nodes.ListView_reward:getInnerContainerSize()
        -- local listviewSize = self.nodes.ListView_reward:getContentSize()
        -- local posY = self.nodes.ListView_reward:getInnerContainer():getPositionY()
        -- if posY ~= self.nodes.ListView_reward.posY then
        --     for i,item in ipairs(self.nodes.ListView_reward:getItems()) do
        --         local itemSize = item:getContentSize()
        --         local itemPosY = item:getPositionY()
        --         -- aa = bb +cc 
        --         if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
        --             item:reload()
        --         else
        --             item:unload()
        --         end
        --     end
        --     self.nodes.ListView_reward.posY = self.nodes.ListView_reward:getInnerContainer():getPositionY()
        -- end
    end
end

-- 积分任务
function UIActivityWar:drawMission()
	self:missTabTouch(self.tabs[self.tabindex])
end

function UIActivityWar:missTabTouch(sender)
	self.tabindex = sender.index
	if self.tabindex == 1 then
		self.endtimes = g_getAppointTimestamp(0, 0, 24) - g_init_zone_time
	elseif self.tabindex == 2 then
		local datas = string.split(os.date("%d %m %Y", self.reader.starttime), ' ')
		local day = tonumber(datas[1])
		local month = tonumber(datas[2])
		local year = tonumber(datas[3])
		local svrsatrtimes = g_getAppointTimestamp(0, 0, 0, day, month, year)
		while(g_server_time >= svrsatrtimes) do
			svrsatrtimes = svrsatrtimes + 7 * 24 * 3600
		end
		self.endtimes = svrsatrtimes - g_init_zone_time
	elseif self.tabindex == 3 then
		self.endtimes = self.reader.endtime 
	end
	self:updatePageBtns(self.tabs, self.tabs[self.tabindex])
	self:stopAllActions()
	self.nodes.ListView_mission_reward:removeAllChildren()
	g_createListViewItem(self, self.nodes.ListView_mission_reward, 1, self.missionDatas[self.tabindex], self.nodes.Panel_daily_list, handler(self, self.drawMissionItem), #self.missionDatas[self.tabindex])
end

function UIActivityWar:drawMissionItem(Panel_daily_list)
	local rule = Panel_daily_list.data
	local Panel_mission_item = g_seekWidgetByName(Panel_daily_list, 'Panel_mission_item')
	Panel_mission_item:addChild(G_ItemAll:icon({configid = rule.award[1].configid, netData = {count = rule.award[1].count}}))
	g_showItemTips(Panel_mission_item, {configid = rule.award[1].configid, netData = {count = rule.award[1].count}})
	local Text_mission = g_seekWidgetByName(Panel_daily_list, 'Text_mission')
	Text_mission:setString(string.split(rule.describe, "|")[1])
	local Text_mission_des = g_seekWidgetByName(Panel_daily_list, 'Text_mission_des')
	Text_mission_des:setString(string.split(rule.describe, "|")[2]..string.format(g_getStrById(1108),  g_getBigNumString(rule.progress), g_getBigNumString(rule.condition[1])))
	local Image_complete = g_seekWidgetByName(Panel_daily_list, 'Image_complete')
	local Button_go = g_seekWidgetByName(Panel_daily_list, 'Button_go', handler(self, self.toGo))
	Button_go.rule = rule
	local Button_get = g_seekWidgetByName(Panel_daily_list, 'Button_get', handler(self, self.toGet))
	Button_get.rule = rule
	if rule.rewardstatus > 0 then
		Image_complete:show()
		Button_go:hide()
		Button_get:hide()
	else
		if rule.progress >= rule.condition[1] then
			Button_go:hide()
			Button_get:show()
		else
			Button_go:show()
			Button_get:hide()
		end
		Image_complete:hide()
	end
end

function UIActivityWar:updatePageBtns(tabs, sender)
	for i,v in ipairs(tabs) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

-- 奖励要弹框2次
function UIActivityWar:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then  		--活动领奖
		if reader.gmid == 0 then --战令活动同时领取2种奖励，第二次弹出活动界面处理
			self.secondAward = reader
			print('高级奖励')
		end
	end
end

function UIActivityWar:toGo(sender)
	-- local Jumpid = g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid')
	-- local jump, open = g_checkCanJump(Jumpid)
	-- if open then
	-- 	self:close()
	-- end
	-- if jump then
	-- 	g_openUIBySouceType(Jumpid)
	-- end
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityWar:toGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = sender.rule.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityWar:unlock()
	g_openDlgWithName('UIActivityWarBuy', nil, {gmid = self.gmid, rule = self.rule1035, cost = self.costDataList, level = self.nodes.BitmapFontLabel_medal_lv:getString()}, 9999)
end

return UIActivityWar