local UIActivityFund = class("UIActivityFund",ActBase)

function UIActivityFund:uiInit()
	self.csbPath = "res/ccs/UIActivityFund.csb"
	self:createNode()

	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_reward = g_seekWidgetByName(self._root,"Panel_reward")
	self.Panel_dot = g_seekWidgetByName(self._root,"Panel_dot")
	self.Panel_listview = g_seekWidgetByName(self._root,"Panel_listview")
	self.Text_process_num = g_seekWidgetByName(self._root,"Text_process_num")
	self.Text_now = g_seekWidgetByName(self._root,"Text_now")
	self.Panel_good = g_seekWidgetByName(self._root,"Panel_good")
	self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goToFunc))
	self.Text_buy = g_seekWidgetByName(self._root,"Text_buy")
	self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.toRecharge))
	self.Button_cost_add = g_seekWidgetByName(self._root,"Button_cost_add",handler(self,self.toBuyCount))
	self.Panel_coin_add = g_seekWidgetByName(self._root,"Panel_coin_add")
	self.Image_process_bg = g_seekWidgetByName(self._root,"Image_process_bg")
	self.Text_cost_coin = g_seekWidgetByName(self._root,"Text_cost_coin")
	self.Panel_no_honor = g_seekWidgetByName(self._root,"Panel_no_honor")
	self.Panel_honor = g_seekWidgetByName(self._root,"Panel_honor")
	self.Text_num = g_seekWidgetByName(self.Panel_no_honor,"Text_num")
	self.Text_2 = g_seekWidgetByName(self._root,"Text_2")
	self.Image_honor = g_seekWidgetByName(self._root,"Image_honor")
	self.Button_des = g_seekWidgetByName(self._root,"Button_des",handler(self,self.openHelp))
	self.Panel_list_select = g_seekWidgetByName(self._root,"Panel_list_select")
	self.Panel_select_item = g_seekWidgetByName(self._root,"Panel_select_item")
	self.Text_phase = g_seekWidgetByName(self._root,"Text_phase")
	self.Panel_province_show = g_seekWidgetByName(self._root,"Panel_province_show"):hide()
	self.ListView_province_show = g_seekWidgetByName(self._root,"ListView_province_show")
	self.Button_pull = g_seekWidgetByName(self._root,"Button_pull",handler(self,self.showSelectList))
	self.Image_pull_bg = g_seekWidgetByName(self._root,"Image_pull_bg",handler(self,self.showSelectList))
	self.Panel_time = g_seekWidgetByName(self._root,"Panel_time"):hide()
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")
	self.Text_time = g_createRichLabelByCopy(self.Text_time,"",OUTLINE_FLAG)
	self.Image_big_bg = g_seekWidgetByName(self._root,"Image_big_bg")
	self.Panel_open_effect = g_seekWidgetByName(self._root,"Panel_open_effect")
	self.Image_reward_bg = g_seekWidgetByName(self._root,"Image_reward_bg")
	local effect  = GameEffect.createEffect(self,4,13,nil,nil,false,false)
	effect:setAnimation(0,"animation",true)
	self.Panel_open_effect.effect = effect
    self.Panel_open_effect.effect:addTo(self.Panel_open_effect)
	effect:setPosition(self.Panel_open_effect:getContentSize().width/2,self.Panel_open_effect:getContentSize().height/2 )
	self.Panel_open_effect.effect:hide()
	
end

function UIActivityFund:openHelp( ... )
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end

function UIActivityFund:toBuyCount()

	local num = 0
	for i,v in ipairs(self.listdatas) do
		if v.progress < v.condition[1] then
			num = v.condition[1] - v.progress
			break
		end
	end
	
	local str = string.format(g_getStrById(3075),self.buyData.condition[2],num*self.buyData.condition[3],num)
	g_openDlgWithName("UISureAgain"):setData(str,function ( ... )
		local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
		reader.gmid = self.gmid
		reader.index = self.buyData.index
		reader.param:append(num)
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
	end,nil,1)

end

function UIActivityFund:goToFunc( ... )
	-- dump(self.listdatas[1].ruletype)
	g_checkActivityOpenJump(self.listdatas[1].ruletype)
end

function UIActivityFund:toRecharge( ... )
	if g_manager:find("UIGuildTask") or g_manager:find("UIWeakGuide") then
	else
	g_openDlgWithName("UIActivityFundBuy",nil,
		{rechargeData = self.rechargeData, listdatas = self.listdatas, acData = self.reader,imgIndex = self.imgIndex ,paydata = RechargeCache.getRechargeDataByChargeid(self.rechargeData.condition[2])})
	end
end
function UIActivityFund:getNowPerIndex()
	local num = 0
	for i,v in ipairs(self.listdatas) do
		if self.listdatas[1].progress >= v. condition[1] then
			num = num + 1
		end
	end
	return num
end

function UIActivityFund:showSelectList()
	if self.Panel_province_show:isVisible() then
		self.Panel_province_show:hide()
	else
		self.Panel_province_show:show()
	end
	
end

function UIActivityFund:drawSelectList( ... )
	self.Panel_list_select = g_seekWidgetByName(self._root,"Panel_list_select")
	self.Panel_select_item = g_seekWidgetByName(self._root,"Panel_select_item")
	self.allActivDatas = {}
	
	for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
		if self.tab.Difference == v.Difference then
			local data = ActivityCache.getGmdataByPicidAndActid(v.Activityid, v.Photoid)
			local isb = false
			if not data then
				isb = true
				break
			end
			table.insert(self.allActivDatas,v)
			for k,rule in ipairs(data.rule) do
				if rule.ruletype ~= 1035 and rule.ruletype ~= 9020 and rule.ruletype ~= 9021 and rule.ruletype ~= 9023 and rule.progress <= rule.condition[1] then
					isb = true
					break
				end
			end
			if isb then
				break
			end
		end
	end
	print("------",#self.allActivDatas)
	if #self.allActivDatas > 1 then
		self.Panel_list_select:show()
		self.Text_phase:setString(self.allActivDatas[#self.allActivDatas].s_Name)
		for i,v in ipairs(self.allActivDatas) do
			local Panel_select_item = self.Panel_select_item:clone()
			Panel_select_item.Image_gou = g_seekWidgetByName(Panel_select_item,"Image_gou"):hide()
			local Text_phase_name = g_seekWidgetByName(Panel_select_item,"Text_phase_name")
			Text_phase_name:setString(v.s_Name)
			self.ListView_province_show:pushBackCustomItem(Panel_select_item)
			Panel_select_item.data = v
			UIBase:addTouchEventListenerWithType(Panel_select_item,handler(self,self.changePage))

			self:addSingleReddot(Panel_select_item,-5,-5,function ()
				return ActivityCache.AcFundPush(v.Activityid,v.Photoid)
			end)
			
		end
	else
		self.Panel_list_select:hide()
	end

end

function UIActivityFund:changePage(sender)
	for i,v in ipairs(self.ListView_province_show:getItems()) do
		v.Image_gou:hide()
	end
	sender.Image_gou:show()
	self.Text_phase:setString(sender.data.s_Name)
	self:showSelectList()
	local data = ActivityCache.getGmdataByPicidAndActid(sender.data.Activityid, sender.data.Photoid)
	self.reader 		= ActivityCache.datacaches[data.gmid]
	
	self.gmid 				= self.reader.gmid
	self.activityid 		= self.reader.activityid

	self.tab 				= ActivityCache.getActivityDesp(self.activityid,self.reader.picture)
	self.ListView_reward:stopAllActions()
	self.ListView_reward:removeAllItems()
	self:initData()
	self:drawUI()


end

function UIActivityFund:update( ... )
	if self.tab and self.tab.Difference == 10491 then
		local day = TopCompetitionCache.openday or 10
		local time = string.format(g_getStrById(3079), g_getTimeLoadString((g_getAppointTimestamp(59, 59, 23) - g_server_time) + g_server_time + (g_tab('TAB_StageSeason', 4, 'FinishTime') - day ) * 24 * 3600 , nil, true))
		self.Text_time:setString(time)
	elseif self.tab.Difference == 10601 then
		
		if g_server_time >= self.rechargeData.condition[3] then
			self.Text_time:setString(g_getStrById(1841))
		else
		  	local str,senconds = g_getTimeLoadString(self.rechargeData.condition[3])
		    self.Text_time:setString(string.format(g_getStrById(3079),str))
		end
	end
end

function UIActivityFund:drawUI( ... )
	-- dump(self.tab)
	self.listdatas = {}
	self.rechargeData = nil
	for i,v in ipairs(self.reader.rule) do
		if v.ruletype ~= 1035 and v.ruletype ~= 9020 and v.ruletype ~= 9021 and v.ruletype ~= 9023 then
			table.insert(self.listdatas,v)
		elseif v.ruletype == 1035 then
			self.rechargeData = v
		elseif v.ruletype == 9020 then
			self.buyData = v
		end
	end

	local itemData = g_tab("TAB_Item",self.rechargeData.award[1].configid)
	if itemData.ItemType == 4052 then
		-- self.Panel_no_honor:hide()
		self.Panel_honor:show()
		for i,v in ipairs(g_tabSrc("TAB_RoleTitle")) do
			if v.u_Rule[1] == 3 and v.u_Rule[2] == self.rechargeData.award[1].configid then
				g_loadTextureByCode(self.Image_honor,"res/icon/Honor/honor_".. v.TitlesIcon ..".png",self)
				self.Text_2:setString(string.format(g_getStrById(3040),v.Effective))
				break
			end
		end
		g_showItemTips(self.Image_honor, {configid = self.rechargeData.award[1].configid})
	else
		-- self.Panel_no_honor:show()
		self.Panel_honor:hide()
	end

	print('===self.rechargeData.progress===',self.rechargeData.progress)
	if self.rechargeData.progress > 0 then
		self.Panel_honor:hide()
		self.Panel_no_honor:hide()
		
		self.Panel_open_effect.effect:show()
	else
		self.Panel_open_effect.effect:hide()
	end
	print("self._args.Difference",self.tab.Difference)
	local imgIndex = 0
	if self.tab.Difference == 10481 then
		self.Text_now:setString(g_getStrById(3065))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 1
	elseif self.tab.Difference == 10482 then
		self.Text_now:setString(g_getStrById(3066))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 2

	elseif self.tab.Difference == 10483 then
		self.Text_now:setString(g_getStrById(3064))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 3
	elseif self.tab.Difference == 10484 then
		self.Text_now:setString(g_getStrById(3067))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 4
	elseif self.tab.Difference == 10485 then
		self.Text_now:setString(g_getStrById(3613))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 7
	elseif self.tab.Difference == 10486 then
		self.Text_now:setString(g_getStrById(3064))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 8
	elseif self.tab.Difference == 10487 then
		self.Text_now:setString(g_getStrById(4003))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 9	
	elseif self.tab.Difference == 10488 then
		self.Text_now:setString(g_getStrById(157))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 10	
	elseif self.tab.Difference == 10489 then
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		imgIndex = 11
	elseif self.tab.Difference == 10491 then
		self.Text_now:setString(g_getStrById(3068))
		self.Image_process_bg:hide()
		self.Panel_coin_add:show()
		self.Text_cost_coin:setString(g_getStrById(3068)..":"..self.listdatas[1].progress)
		self.Panel_time:show()
		imgIndex = 5

		local canBuy = true
		if self.listdatas[#self.listdatas].progress >= self.listdatas[#self.listdatas].condition[1] then
			canBuy = false
		end

		if TopCompetitionCache.openday and TopCompetitionCache.openday >= self.buyData.condition[5] then
		else
			canBuy = false
		end

		if canBuy then
			self.Button_cost_add:show()
		else
			self.Button_cost_add:hide()
		end
		-- local day = TopCompetitionCache.openday or 10
		-- local time = string.format(g_getStrById(3079), g_getTimeLoadString((g_getAppointTimestamp(59, 59, 23) - g_server_time) + g_server_time + (g_tab('TAB_StageSeason', 3, 'StartTime') - day -  1) * 24 * 3600 , nil, true))
		print("time---------------",time)

	elseif self.tab.Difference == 10601 then
		self.Text_now:setString(g_getStrById(3611))
		self.Image_process_bg:show()
		self.Panel_coin_add:hide()
		self.Panel_time:show()
		imgIndex = 6
	end
	self.imgIndex = imgIndex
	g_loadTextureByCode(self.Image_big_bg,"res/images/UIActivityFund/activityfund_bg_" .. imgIndex.. ".png",self)
	if self.rechargeData.progress > 0 then
		g_loadTextureByCode(self.nodes.Image_buy_fund,"res/icon/UIActivityFund/activityfund_get_"..imgIndex .. ".png",self) 
		self.nodes.Image_buy_lock:hide()
		self.Button_buy:hide()
		g_disGray(self.nodes.Image_fund_bg)
	else
		g_loadTextureByCode(self.nodes.Image_buy_fund,"res/icon/UIActivityFund/activityfund_no_get_".. imgIndex ..".png",self) 
		self.nodes.Image_buy_lock:show()
		self.Button_buy:show()
		g_gray(self.nodes.Image_fund_bg)
	end
	self.nodes.Text_tips:setString(self.rechargeData.describe)
	g_loadTextureByCode(self.Image_reward_bg,"res/icon/UIActivityFund/activityfund_list_"..imgIndex..".png",self)
	

	print('self.listdatas[1].progress',self.listdatas[1].progress,self.reader.parameters[1])
	self.Text_process_num:setString(self.listdatas[1].progress)
	self.Text_buy:setString(string.format(g_getStrById(3041),self.reader.activityname))
	self.Text_num:setString(self.reader.parameters[1])
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_reward, -- 列表
	    num = 1, --每行多少列
	    datas = self.listdatas, --所有数据
	    item = self.Panel_reward, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateListItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.listdatas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	if #self.ListView_reward:getItems() == 0 then
		g_createListViewItemNew(args)

		local Panel_listview = self.Panel_listview:clone()
		Panel_listview:setPosition(Panel_listview:getContentSize().width/2,self.ListView_reward.parentLayer:getContentSize().height)
		Panel_listview:setLocalZOrder(2)
		self.LoadingBar_active = g_seekWidgetByName(Panel_listview,"LoadingBar_active")
		self.Image_active = g_seekWidgetByName(Panel_listview,"Image_active")
		self.ListView_reward.parentLayer:addChild(Panel_listview)
		self.Panel_dots = {}
		for i,v in ipairs(self.listdatas) do
			local Panel_dot = self.Panel_dot:clone()
			local Text_score = g_seekWidgetByName(Panel_dot,"Text_score")
			Text_score:setString(v.condition[1])
			Panel_dot:setPosition(self.Panel_listview:getContentSize().width/2 - Panel_dot:getContentSize().width/2,self.ListView_reward.posInfo[i].pos.y + self.Panel_reward:getContentSize().height/2 - Panel_dot:getContentSize().height/2)
			Panel_dot:setLocalZOrder(3)
			self.ListView_reward.parentLayer:addChild(Panel_dot)
			local Image_be = g_seekWidgetByName(Panel_dot,"Image_be")
			local Image_dot = g_seekWidgetByName(Panel_dot,"Image_dot")
			if v.progress < v.condition[1] then
				Image_be:hide()
				g_gray(Image_dot)
			else
				Image_be:show()
				g_disGray(Image_dot)
			end
			table.insert(self.Panel_dots,Panel_dot)
		end
		local width = self.Panel_reward:getContentSize().height*(#self.listdatas -1) + (#self.listdatas - 1)*self.ListView_reward:getItemsMargin()
		self.Image_active:setContentSize(width,self.Image_active:getContentSize().height)
		self.LoadingBar_active:setContentSize(width,self.LoadingBar_active:getContentSize().height)
		self.LoadingBar_active:setPercent(self:getNowPerIndex()*100/(#self.listdatas-1))

		local index = 1
		for i,v in ipairs(self.listdatas) do
			if v.progress >= v.condition[1] and v.rewardstatus == 0 then
				index = i
				break
			elseif v.progress >= v.condition[1] and v.rewardstatus == 1 and self.rechargeData.progress > 0 then
				index = i
				break
			end
		end
		self.ListView_reward:jumpToPercentVertical(index/#self.listdatas*100)
		self.ListView_reward.jumpToIndexFunc(index)
	else
		self.ListView_reward.datas = self.listdatas
		for i,v in ipairs(self.ListView_reward.cells) do
			if v ~= "nil" then
				v.data = self.listdatas[i]
			end
			self:updateListItem(v)
		end
		for i,v in ipairs(self.listdatas) do
			local Panel_dot = self.Panel_dots[i]
			local Text_score = g_seekWidgetByName(Panel_dot,"Text_score")
			Text_score:setString(v.condition[1])
			-- Panel_dot:setPosition(self.Panel_listview:getContentSize().width/2 - Panel_dot:getContentSize().width/2,self.ListView_reward.posInfo[i].pos.y + self.Panel_reward:getContentSize().height/2 - Panel_dot:getContentSize().height/2)
			Panel_dot:setLocalZOrder(3)
			-- self.ListView_reward.parentLayer:addChild(Panel_dot)
			local Image_be = g_seekWidgetByName(Panel_dot,"Image_be")
			local Image_dot = g_seekWidgetByName(Panel_dot,"Image_dot")
			if v.progress < v.condition[1] then
				Image_be:hide()
				g_gray(Image_dot)
			else
				Image_be:show()
				g_disGray(Image_dot)
			end
		end
		self.LoadingBar_active:setPercent(self:getNowPerIndex()*100/(#self.listdatas-1))
	end

	self:addSingleReddot( self.Image_pull_bg, -5, -5,function ( ... )
		return ActivityCache.allAcFundPush(self.reader.activityid, self.reader.picture)
	end)

	

end

function UIActivityFund:updateListItem(item)
	if item == "nil" then
		return
	end
	local ListView_good = g_seekWidgetByName(item,"ListView_good")
	local ListView_goods = g_seekWidgetByName(item,"ListView_goods")
	local Image_reward_bg = g_seekWidgetByName(item,"Image_reward_bg")
	-- Image_reward_bg:
	-- g_loadTextureByCode(Image_reward_bg,"res/icon/UIActivityFund/activityfund_list_"..i..".png",self)
	ListView_good:removeAllItems()
	ListView_goods:removeAllItems()
	for i,v in ipairs(item.data.award) do
		local Panel_good = self.Panel_good:clone()
		local Panel_item = g_seekWidgetByName(Panel_good,"Panel_item")
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
		g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
		Panel_item:addChild(nitem)
		ListView_good:pushBackCustomItem(Panel_good)
		local Image_frame = g_seekWidgetByName(Panel_good,"Image_frame"):hide()
		local Image_have = g_seekWidgetByName(Panel_good,"Image_have")
		local Image_locked = g_seekWidgetByName(Panel_good,"Image_locked"):hide()
		if item.data.rewardstatus >= 1 then
			Image_have:show()
		else
			Image_have:hide()
		end
	end

	for i,v in ipairs(item.data.cost) do
		local Panel_good = self.Panel_good:clone()
		local Panel_item = g_seekWidgetByName(Panel_good,"Panel_item")
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
		Panel_item:addChild(nitem)
		g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
		ListView_goods:pushBackCustomItem(Panel_good)
		local Image_have = g_seekWidgetByName(Panel_good,"Image_have")
		local Image_locked = g_seekWidgetByName(Panel_good,"Image_locked")
		if self.rechargeData.progress > 0 then
			Image_locked:hide()
		else
			Image_locked:show()
		end
		if item.data.rewardstatus >= 3 then
			Image_have:show()
		else
			Image_have:hide()
		end
	end	

	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getReward))
	if not Button_get then
		Button_get = g_seekWidgetByName(item,"Button_get_"..item.index,handler(self,self.getReward))
	end
	Button_get:setName("Button_get_"..item.index)
	if item.data.progress < item.data.condition[1] then
		Button_get:loadTextures("common_11.png","common_11.png","common_11.png",1)
	else
		Button_get:loadTextures("common_9.png","common_9.png","common_9.png",1)
	end
	self:addSingleReddot(Button_get,-5,-5,function ()
		if item.data.progress >= item.data.condition[1] and item.data.rewardstatus == 0 then
			return true
		end
		if self.rechargeData.progress > 0 and item.data.progress >= item.data.condition[1] and item.data.rewardstatus < 3 then
			return true
		end
		return 
	end)
	local Image_got = g_seekWidgetByName(item,"Image_got")
	local Text_get = g_seekWidgetByName(item,"Text_get")
	Button_get.data = item.data
	if item.data.rewardstatus >= 3 then
		Image_got:show()
		Button_get:hide()
	else
		Image_got:hide()
		Button_get:show()
	end

	if item.data.rewardstatus == 1 then
		if g_language == "en" then
			if self.rechargeData.progress > 0 then
				Text_get:setString(g_getStrById(126))
			else
				Text_get:setString(g_getStrById(3178))
			end
		else
			Text_get:setString(g_getStrById(3077))
		end
	elseif item.data.progress >= item.data.condition[1] then
		Text_get:setString(g_getStrById(130))
	else
		-- if g_language == "en" then
		-- 	Text_get:setString(g_getStrById(3178))
		-- else
			Text_get:setString(g_getStrById(130))
		-- end
	end

end



function UIActivityFund:sortData()
	local datas = {}
	for k,gmdata in pairs(ActivityCache.datacaches) do
		if self.reader.activityname == gmdata.activityname then
			table.insert(datas,gmdata)
		end
	end
	table.sort( datas,function (a,b)
		return a.picture < b.picture
	end)
	for i,acdata in ipairs(datas) do
		for k,rule in ipairs(acdata.rule) do
			if rule.rewardstatus ~= 3 and rule.ruletype ~= 1035 and rule.ruletype ~= 9021 and rule.ruletype ~= 9020 then
				return acdata
			end
		end
	end

	return datas[#datas]
	
end

function UIActivityFund:updateSelectPushNode()
	for i,v in ipairs(self.ListView_province_show:getItems()) do
		self:addSingleReddot(v,-5,-5,function ()
			return ActivityCache.AcFundPush(v.data.Activityid,v.data.Photoid)
		end)
	end
end

--后台刷新
function UIActivityFund:backendUpdate()

	self.reader 		= ActivityCache.datacaches[self.gmid]
	if not self.first then
		self:drawSelectList()
		local data = self.allActivDatas[#self.allActivDatas]
		for i,v in ipairs(self.ListView_province_show:getItems()) do
			if data.Photoid == v.data.Photoid then
				v.Image_gou:show()
			else
				v.Image_gou:hide()
			end
		end
		data = ActivityCache.getGmdataByPicidAndActid(data.Activityid, data.Photoid)
		self.reader 		= ActivityCache.datacaches[data.gmid]
		-- self.reader 		= self:sortData()
		self.first = true	

	end
	self.gmid 				= self.reader.gmid
	self.activityid 		= self.reader.activityid
	self.tab 				= ActivityCache.getActivityDesp(self.activityid,self.reader.picture)
	self:initData()
	self:updateSelectPushNode()
	self:drawUI()
end

function UIActivityFund:getCanOpenAwardData()
	self.Canawrad = {}
	self.Keepawrad = {}
	for i,v in ipairs(self.listdatas) do
		if v.rewardstatus == 1 and self.rechargeData.progress > 0 then
			table.insert(self.Keepawrad,v)
		elseif v.rewardstatus == 0 and v.progress >= v.condition[1] then
			table.insert(self.Canawrad,v)
		end
	end
	
end

function UIActivityFund:getReward(sender)
	if sender.data.progress < sender.data.condition[1] then
		print('条件没有达成')
		dump(self.tab.Difference)
		if self.tab.Difference == 10481 then
			g_showTipsById(3071)
		elseif self.tab.Difference == 10482 then
			g_showTipsById(3072)
		elseif self.tab.Difference == 10483 then
			g_showTipsById(3070)
		elseif self.tab.Difference == 10484 then
			g_showTipsById(3073)
		elseif self.tab.Difference == 10491 then
			g_showTipsById(3074)
		elseif self.tab.Difference == 10601 then
			g_showTipsById(3610)
		elseif self.tab.Difference == 10485 then
			g_showTipsById(3610)
		elseif self.tab.Difference == 10486 then
			g_showTipsById(3829)
		elseif self.tab.Difference == 10487 then
			g_showTipsById(3829)	
		end
		return
	end
	self:getCanOpenAwardData()

	print('=======d==',sender.data.rewardstatus,self.rechargeData.progress)
	if sender.data.rewardstatus == 1 and self.rechargeData.progress == 0 then
		print("没有购买")
		self:toRecharge()
		g_showTipsById(3069,self.reader.activityname)
		return 
	elseif sender.data.rewardstatus == 1 and self.rechargeData.progress > 0 then
		-- local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
		-- reader.gmid = self.gmid
		-- reader.index = sender.data.index
		-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
		if self.isGetReward then
			return
		end
		self.isGetReward = true
		local reader = activity_pb.MSG_ACTIVITY_OPERATION_LIST_REQ()
		for i,v in ipairs(self.Keepawrad) do
			local activitdata = reader.req_list:add()
			activitdata.gmid = self.gmid
			activitdata.index = v.index
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_LIST_REQ,reader)
		return
	end
	if self.isGetReward then
		return
	end
	self.isGetReward = true
	-- local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	-- reader.gmid = self.gmid
	-- reader.index = sender.data.index
	-- reader.count = 1
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	-- dump(self.Canawrad)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_LIST_REQ()
	for i,v in ipairs(self.Canawrad) do
		local activitdata = reader.reward_list:add()
		activitdata.gmid = self.gmid
		activitdata.index = v.index
		activitdata.count = 1
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_LIST_REQ,reader)
	g_not_show_act_reawrd = true
end


function UIActivityFund:onExit( ... )
	g_not_show_act_reawrd = false
end

function UIActivityFund:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then  		--活动领奖
		if g_isBuyActivityFunc then
			g_award(reader)
			return
		end
		if self.rechargeData and self.rechargeData.progress == 0 then
			g_openDlgWithName("UIActivityFundReward",nil,{rechargeData = self.rechargeData,listdatas = self.listdatas,goFunc = handler(self,self.toRecharge),award = reader.award})
		else
			g_award(reader)
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_LIST_RESP and reader.returncode == 0 then
		local data = self:getallReward(reader)
		self.isGetReward = false
		if self.rechargeData and self.rechargeData.progress == 0 then
			g_openDlgWithName("UIActivityFundReward",nil,{rechargeData = self.rechargeData,listdatas = self.listdatas,goFunc = handler(self,self.toRecharge),award = data.award})
		else
			g_award(data)
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_OPERATION_LIST_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.isGetReward = false
		local data = {}
		data.award = {}
		for i,v in ipairs(reader.res_list) do
			for _i,_v in ipairs(v.award) do
				table.insert(data.award,_v)
			end
		end
		g_award(self:getallReward(data))
	end
end

function UIActivityFund:getallReward(reader)
	local data = {}
	data.award = {}
	local count = 1
	for i,v in ipairs(reader.award) do
		if data.award then
			local isHave = false
			for _i,_v in ipairs(data.award) do
				if v.configid == _v.configid then
					_v.count = _v.count + v.count
					isHave = true
				end
			end
			if not isHave then
				if not data.award[count] then
					data.award[count] = {}
				end
				data.award[count].id = v.id
				data.award[count].configid = v.configid
				data.award[count].count = v.count
				-- data.award[count].award_type = v.award_type
				count = count + 1
			end
		else
			if not data.award[count] then
				data.award[count] = {}
			end
			data.award[count].id = v.id
			data.award[count].configid = v.configid
			data.award[count].count = v.count
			-- data.award[count].award_type = v.award_type
			count = count + 1
		end
	end
	return data
end

return UIActivityFund