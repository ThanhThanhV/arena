local UIWar = class('UIWar', UIBase)

function UIWar:onInit()
	self.csbPath = 'res/ccs/UIWar.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_rank, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_atlas, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_shop, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_sacrifice, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_fund,handler(self,self.openFund))
	self:setDefaultLine()
	self:setDefaultShow()
	self:drawList()
end

function UIWar:setDefaultShow()
	self.defaultshow = {}
	for i,v in ipairs(g_tabSrc('TAB_TreasureStage')) do
		if v.Show == 1 then
			table.insert(self.defaultshow, v)
		end
	end
end


function UIWar:openFund()
	g_openUIBySouceType(275)
end


function UIWar:setDefaultLine()
	g_setDefaultLinetype(14)
end

function UIWar:drawList()
	local data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1048, 20)
	if data then
		self.nodes.Button_fund:hide()
		for k,m in ipairs(data.rule) do
			if m.progress >= m.condition[1] and m.ruletype ~= 1035 and m.ruletype ~= 9020 and m.ruletype ~= 9021 and m.ruletype ~= 9023 then
				self.nodes.Button_fund:show()
				break
			end
		end
	end
	self:addReddot(self.__cname, self.nodes.Button_fund, -16, -24, ActivityCache.reddotWarMainFund, 1)
	self:showReddot()
	self:stopAllActions()
	self.nodes.ListView_list:removeAllChildren()
	local levellist = table.clone(TreasureCache.maplist)
	if #levellist < #self.defaultshow then
		for i=#levellist + 1,#self.defaultshow do
			local nextlevel = {}
			nextlevel.boxstatus = 0
			nextlevel.starnum = 0
			nextlevel.holdlist = {}
			nextlevel.stage = i
			nextlevel.defaultshow = true
			table.insert(levellist, nextlevel)
		end
	end
	self:setFightCount()
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_list, -- 列表
	    num = 1, --每行多少列
	    datas = levellist, --所有数据
	    item = self.nodes.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #levellist, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #levellist, -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	    dieSure = 1
	}
	g_createListViewItemNew(args)
	self.nodes.ListView_list:jumpToBottom()
	self:addReddot(self.__cname, self.nodes.Button_sacrifice, -17, -17, TreasureCache.reddotTreasureBuilding, 1)
	self:showReddot()
end

function UIWar:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_GETBOXREWARD_RESP and reader.returncode == 0 then
		self:refItemReddot()
	elseif msgid == msg_pb.MSGID_TREASURE_AUTO_RESP and reader.returncode == 0 then
		self:refItemReddot()
		self:setFightCount()
	elseif msgid == msg_pb.MSGID_TREASURE_BUY_RESP and reader.returncode == 0 then
		self:refItemReddot()
		self:setFightCount()
	elseif msgid == msg_pb.MSGID_TREASURE_INFO_RESP and reader.returncode == 0 then
		self:drawList()
	elseif msgid == msg_pb.MSGID_TREASURE_LUCKDRAW_BOX_RESP and reader.returncode == 0 then
		-- self:showReddot()
	end
end

function UIWar:setFightCount()
	self.nodes.Text_num:setString(TreasureCache.buycount)
	self.nodes.Text_item_num:setString(string.format(g_getStrById(1218), TreasureCache.count, g_getVipCount(90022)))
end

function UIWar:refItemReddot()
	for i,v in ipairs(self.nodes.ListView_list.cells) do
		if v and v ~= "nil" then
			local data = v.data
			local Button_reward = g_seekWidgetByName(v, 'Button_reward')
			self:remReddot(Button_reward)
			if TreasureCache.reddotTreasureReward(1, data.stage) then
				self:addReddot(self.__cname, Button_reward, -10, -15, nil, 1, nil, nil, 'noinsert')
			end
		end
	end
end

function UIWar:reddotImage(sender)
    if TreasureCache.tolstar < sender.Stage.Progress then
		    return false
	else
		if not TreasureCache.mapdata[sender.data.stage] then
            return false
		end
	end
	if TreasureCache.count > 0 then 
	       return true
    end
end

function UIWar:drawItem(Panel_list)
	local data = Panel_list.data
	local Stage = g_tab('TAB_TreasureStage', data.stage)
	local Image_bg = g_seekWidgetByName(Panel_list, 'Image_bg')
	g_loadTextureByCode(Image_bg, 'res/icon/UIWar/war_'..Stage.Banner..'.png',self)
	if Stage.id == #TreasureCache.maplist then 
        self:addReddot(self.__cname, Image_bg, -5, -3, self.reddotImage, 1, {Stage = Stage, data = data})
	end
	local Text_chapter_num = g_seekWidgetByName(Panel_list, 'Text_chapter_num')
	Text_chapter_num:setString(Stage.s_Name)
	local Image_perfect = g_seekWidgetByName(Panel_list, 'Image_perfect'):hide()
	local needstar = 0
	for i,level in ipairs(g_tabSrc('TAB_TreasureLevel')) do
		if level.Stage == data.stage then
			needstar = needstar + #level.u_StarType
		end
	end
	if data.starnum >= needstar then
		Image_perfect:show()
	end
	local Button_reward = g_seekWidgetByName(Panel_list, 'Button_reward', handler(self, self.showBoxs))
	Button_reward:setPosition(Button_reward:getPositionX() - 5,Panel_list:getContentSize().height/2)
	Button_reward.stage = data.stage
	self:remReddot(Button_reward)
	if TreasureCache.reddotTreasureReward(1, data.stage) then
		self:addReddot(self.__cname, Button_reward, -10, -15, nil, 1, nil, nil, 'noinsert')
	end
	local Button_reward_mask = g_seekWidgetByName(Panel_list, 'Button_reward_mask', handler(self, self.showBoxs)):hide()
	Button_reward_mask.stage = data.stage
	local Image_mask = g_seekWidgetByName(Panel_list, 'Image_mask'):hide()
	if TreasureCache.tolstar < Stage.Progress then
		Panel_list.locked = true
		Button_reward_mask:setTouchEnabled(false)
		Button_reward:setTouchEnabled(false)
		Image_mask:show()
	else
		if not TreasureCache.mapdata[data.stage] then
			Panel_list.locked = true
			Image_mask:show()
			Button_reward_mask:setTouchEnabled(false)
			Button_reward:setTouchEnabled(false)
		end
	end
	local Text_notice = g_seekWidgetByName(Panel_list, 'Text_notice')
	if Panel_list.data.defaultshow then
		Text_notice:setString(string.format(g_getStrById(2772), Stage.Progress))
	else
		Text_notice:setString(string.format(g_getStrById(2259), Stage.Progress))
	end
	g_setLabelScale(Text_notice)
	local Text_ten_tips = g_seekWidgetByName(Panel_list, 'Text_ten_tips')
	Text_ten_tips:setString(Stage.s_Name)
	self:addTouchEventListenerWithType(Panel_list, handler(self, self.showStageLevel))
end

function UIWar:showBoxs(sender)
	g_openDlgWithName('UIWarReward', nil, {stage = sender.stage})
end

function UIWar:showStageLevel(sender)
	if FightCache.battleData[GameConst.FIGHT_TYPE_12000] then
		if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_12000) then
			return
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_12000,line_type = 14})
		return
	end
	if sender.locked then
		if sender.data.defaultshow then
			g_openTips(string.format(g_getStrById(2772), g_tab('TAB_TreasureStage', sender.data.stage, 'Progress')))
		else
			g_openTips(string.format(g_getStrById(2259), g_tab('TAB_TreasureStage', sender.data.stage, 'Progress')))
		end
	else
		g_openDlgWithName('UIWarMain', DlgManager._ui, {stage = sender.data.stage})
	end
end

function UIWar:touchHandler(sender)
	if sender == self.nodes.Button_tips then
		g_openDlgWithName("UIRule",nil,{72}) 
	elseif sender == self.nodes.Button_atlas then
		g_openDlgWithName("UITreasureList")
	elseif sender == self.nodes.Button_shop then
		g_openDlgWithName("UITreasureShop")
	elseif sender == self.nodes.Button_sacrifice then
		g_openDlgWithName("UITreasureFete")
	elseif sender == self.nodes.Button_rank  then
		g_openDlgWithName("UIWarRank")
	elseif sender == self.nodes.Button_add then
		if TreasureCache.count >= g_getVipCount(90022) then
			g_showTipsById(1739)
		else
			if TreasureCache.buycount > 0 then
				local vipcount = g_getVipCount(90022)
				local leftcount = vipcount - TreasureCache.buycount
				local u_Price = g_tab("TAB_PurchaseTimes",16,"u_Price")
				local cost = u_Price[leftcount + 1] or u_Price[#u_Price]
				g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(543), 8002, cost, 1) , function( ... )
					NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_BUY_REQ)
				end, nil, 1)
			else
				g_showTipsById(1731)
			end
		end
	end
end

return UIWar