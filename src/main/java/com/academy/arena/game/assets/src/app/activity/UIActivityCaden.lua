--华彩绘章

--天数    --规则            --页签名字
--subid   --ruletype  >.
--		  --ruletype    >  --classify
--		  --ruletype  >`
--
--subid   --ruletype  >.
--		  --ruletype    >  --classify
--		  --ruletype  >`
--
--
--subid   --ruletype  >.
--		  --ruletype    >  --classify
--		  --ruletype  >`
--

local UIActivityCaden = class('UIActivityCaden', ActBase)

function UIActivityCaden:uiInit()
	self.csbPath = 'res/ccs/UIActivityCaden.csb'
	self:createNode()
	g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
end

function UIActivityCaden:drawUI()
	if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
		self.notdraw = false
		return
	end
	self.subdata = {}
	self.boxdata = {}
	for i,rule in ipairs(self.reader.rule) do
		if rule.ruletype == ActBase.RULE_1024 then
			table.insert(self.boxdata, rule)
		else
			self.subdata[rule.subid] = self.subdata[rule.subid] or {}
			table.insert(self.subdata[rule.subid], rule)
		end
	end
	self.paneldays = {}
	for i,rule in pairs(self.subdata) do
		local Panel_day = self.nodes['Panel_day_'..rule[1].subid]
		-- print('---Panel_day-----', rule[1].subid)
		Panel_day.subid = rule[1].subid
		local Panel_itemreward = g_seekWidgetByName(Panel_day, 'Panel_itemreward')
		local Panel_item = self.nodes.Panel_item:clone()
		local Item = G_ItemAll:icon({configid = rule[1].award[1].configid,netData = {star = g_tab("TAB_Item",rule[1].award[1].configid,"Star")}})
		Item:hidBack()
		Panel_itemreward:removeAllChildren()
		Panel_item:addChild(Item)
		Panel_item:setPosition(cc.p(0, 0))
		Panel_itemreward:addChild(Panel_item)
		if rule[1].subid > self.reader.openday then
		 	Item:setGray()
		 	Panel_day.R_OFF = true
		else
			Panel_day.R_OFF = false
		end
		local Text_days = g_seekWidgetByName(Panel_day, 'Text_days')
		Text_days:setString(string.format(g_getStrById(1093), rule[1].subid))
		local Text_days_select = g_seekWidgetByName(Panel_day, 'Text_days_select')
		Text_days_select:setString(string.format(g_getStrById(1093), rule[1].subid))
		table.insert(self.paneldays, Panel_day)
		self:addReddot(self.__cname, Panel_day, -18, -81, ActivityCache.reddotSubidParty, 1, {gmid = self.reader.gmid, subid = rule[1].subid})
		self:addTouchEventListenerWithType(Panel_day, handler(self, self.chooseDay))
	end
	if self.chooseday then
		self:chooseDay(self.paneldays[self.chooseday])
	else
		if self.reader.openday > 7 then
			self:chooseDay(self.paneldays[#self.paneldays])
		else
			self:chooseDay(self.paneldays[self.reader.openday])
		end
	end
	self:drawBox()
end

function UIActivityCaden:chooseDay(sender)
	if sender.subid > self.reader.openday then
		return g_showTipsById(1380)
	end
	self.chooseday = sender.subid
	for i,v in ipairs(self.paneldays) do
		if v == sender then
			g_seekWidgetByName(v, 'Image_days_select'):show()
			g_seekWidgetByName(v, 'Text_days'):hide()
		else
			g_seekWidgetByName(v, 'Image_days_select'):hide()
			g_seekWidgetByName(v, 'Text_days'):show()
		end
	end
	self.ruledata = {}
	
	local tablekey = {} --forp 乱序，存key遍历创建页签
	for i,v in ipairs(self.subdata[sender.subid]) do   --classify 分类
		if v.ruletype ~= ActBase.RULE_1024 then
			local clsIndex = self:indexIfclsByRuletype(v.ruletype)
			-- print('v.index:', v.index , 'v.ruletype:', v.ruletype, 'clsIndex:', clsIndex)
			self.ruledata[clsIndex] = self.ruledata[clsIndex] or {}
			table.insert(self.ruledata[clsIndex], v)
			if not table.indexOf(tablekey, clsIndex) then
				table.insert(tablekey, clsIndex)
			end
		end
	end
	-- dump(tablekey)
	self.clsIndex = nil
	self.nodes.ListView_btn:removeAllChildren()
	self.tabs = {}
	self.tabsarr = {}
	for k,v in pairs(tablekey) do  --创建页签按钮
		table.insert(self.tabsarr, v)
	end
	self:stopAllActions()
	self.nodes.ListView_btn:removeAllChildren()
	g_createListViewItemWidth(self, self.nodes.ListView_btn, 1, self.tabsarr, self.nodes.Panel_btn, handler(self, self.drawListTabItem), #self.tabsarr)
end

function UIActivityCaden:drawListTabItem(Panel_btn)
	local Button_btn = g_seekWidgetByName(Panel_btn, 'Button_btn')
	local v = Panel_btn.data
	Button_btn.clsIndex = v
	local Text_btn = g_seekWidgetByName(Panel_btn, 'Text_btn')
	table.insert(self.tabs, Button_btn)
	self:addTouchEventListenerWithType(Button_btn, handler(self, self.chooseRule))
	Text_btn:setString(g_tab('TAB_ActivityClassify', v, 's_Describe'))
	-- print('[clasify adddot], self.reader.gmid, classify, self.chooseday', self.reader.gmid, v, self.chooseday)
	self:addReddot(self.__cname, Button_btn, -25, -15, ActivityCache.reddotClassify, 1, {gmid = self.reader.gmid, classify = v, subid = self.chooseday})
	if Panel_btn.index == #self.tabsarr then
		self:chooseRule(self.tabs[1])
		self:showReddot()
	end
end

function UIActivityCaden:chooseRule(sender)
	-- print('sender.clsIndex:', sender.clsIndex)
	-- dump(self.ruledata[sender.clsIndex])
	table.sort(self.ruledata[sender.clsIndex], function(a, b)
		if a.rewardstatus ~= b.rewardstatus then  
			return a.rewardstatus < b.rewardstatus
		end
		local astate = 0
		if a.progress >= a.condition[1] then
			astate = 1
		end
		local bstate = 0
		if b.progress >= b.condition[1] then
			bstate = 1
		end
		if astate ~= bstate then
			return astate > bstate
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	if self.clsIndex ~= sender.clsIndex then
		self:updatePageBtns(sender)
	end
	self.clsIndex = sender.clsIndex
	self:stopAllActions()
	self.nodes.ListView_reward:removeAllChildren()
	-- g_createListViewItem(self, self.nodes.ListView_reward, 1, self.ruledata[sender.clsIndex], self.nodes.Panel_rally, handler(self, self.drawItem), #self.ruledata[sender.clsIndex])
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_reward, -- 列表
		    num = 1, --每行多少列
		    datas = self.ruledata[sender.clsIndex], --所有数据
		    item = self.nodes.Panel_rally, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.ruledata[sender.clsIndex], --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
end

function UIActivityCaden:updatePageBtns(sender)
	for i,v in ipairs(self.tabs) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIActivityCaden:indexIfclsByRuletype(ruletype)
	for i,v in ipairs(g_tabSrc('TAB_ActivityClassify')) do
		if table.indexOf(v.u_Type, ruletype) then
			-- dump(i)
			return i
		end
	end
end

function UIActivityCaden:drawItem(Panel_rally)
	local rule = Panel_rally.data
	local Text_mission = g_seekWidgetByName(Panel_rally, 'Text_mission')
	Text_mission:setString(rule.describe)
	local Text_progress = g_seekWidgetByName(Panel_rally, 'Text_progress')
	Text_progress:setString(string.format(g_getStrById(1108), rule.progress, rule.condition[1]))
	local Image_get = g_seekWidgetByName(Panel_rally, 'Image_get')
	local Panel_buy_front = g_seekWidgetByName(Panel_rally, 'Panel_buy_front')
	local Text_buy_num = g_seekWidgetByName(Panel_rally, 'Text_buy_num')
	local Text_des_buy = g_seekWidgetByName(Panel_rally, 'Text_des_buy')
	local Button_get = g_seekWidgetByName(Panel_rally, 'Button_get')
	Button_get.rule = rule
	local Button_buy = g_seekWidgetByName(Panel_rally, 'Button_buy')
	Button_buy.rule = rule
	local Button_go = g_seekWidgetByName(Panel_rally, 'Button_go')
	Button_go.rule = rule
	-- print('rule.subid, rule.ruletype, rule.index, rule.rewardstatus, self.reader.gmid', rule.subid, rule.ruletype, rule.index, rule.rewardstatus, self.reader.gmid)
	if rule.ruletype == ActBase.SEVENDAY_1034 then --特殊规则  1原价 2现价 3Vip限制 4已买 5限购数
		if rule.condition[4] >= rule.condition[5] then
			Image_get:show()
			Button_get:hide()
			Button_go:hide()
			Button_buy:hide()
			Panel_buy_front:hide()
		else
			Button_buy:show()
			Panel_buy_front:show()
			Text_buy_num:setString(rule.condition[2])
			Text_des_buy:setString(string.format(g_getStrById(1682), rule.condition[1]))
			self:addTouchEventListenerWithType(Button_buy, handler(self, self.btnGet))
		end
		Text_progress:setString(string.format(g_getStrById(969), rule.condition[5] - rule.condition[4]))
	else
		if rule.rewardstatus > 0 then
			Image_get:show()
			Button_get:hide()
			Button_go:hide()
			Button_buy:hide()
			Panel_buy_front:hide()
		else
			Image_get:hide()
			Button_buy:hide()
			Panel_buy_front:hide()
			if rule.progress >= rule.condition[1] then
				Button_get:show()
				Button_go:hide()
				self:addTouchEventListenerWithType(Button_get, handler(self, self.btnGet))
			else
				Button_get:hide()
				Button_go:show()
				self:addTouchEventListenerWithType(Button_go, handler(self, self.btnGoto))
			end
		end
	end
	local ListView_item = g_seekWidgetByName(Panel_rally, 'ListView_item')
	for i,v in ipairs(rule.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = {star = g_tab("TAB_Item",v.configid,"Star"),count = v.count}}))
		g_showItemTips(Panel_item, v)
		ListView_item:addChild(Panel_item)
	end
end

function UIActivityCaden:drawBox()
	self.nodes.Panel_long:removeAllChildren()
	for i,box in ipairs(self.boxdata) do
		local boxIndex
		if i == 1 then
			boxIndex = 1
		elseif i == #self.boxdata then
			boxIndex = 3
		else
			boxIndex = 2
		end
		local Panel_reward_btn = self.nodes.Panel_reward_btn:clone()
		local Panel_get_effect = g_seekWidgetByName(Panel_reward_btn, 'Panel_get_effect')
		Panel_get_effect:removeAllChildren()
		local Button_reward = g_seekWidgetByName(Panel_reward_btn, 'Button_reward')
		Button_reward.box = box
		local Image_box = g_seekWidgetByName(Panel_reward_btn, 'Image_box'):show()
		if box.rewardstatus > 0 then
			g_loadTextureByCode(Image_box,'res/icon/Box/box_open_'..boxIndex ..'.png',self)
		else
			g_loadTextureByCode(Image_box,'res/icon/Box/box_'..boxIndex ..'.png',self)
			if box.progress >= box.condition[1] then
				Image_box:hide()
				local GameEffect = GameEffect.createEffect(self,4, 94, nil, nil, false, true)
				GameEffect:setPosition(cc.p(Panel_get_effect:getContentSize().width / 2, Panel_get_effect:getContentSize().height / 2))
				GameEffect:setAnimation(0,"box_"..boxIndex,true)
				GameEffect:addTo(Panel_get_effect)
			end
		end
		self:addTouchEventListenerWithType(Button_reward, handler(self, self.showBoxReward))
		local Text_box_num = g_seekWidgetByName(Panel_reward_btn, 'Text_box_num')
		Text_box_num:setString(box.condition[1])
		Panel_reward_btn:setPosition(cc.p(box.condition[1] / self.boxdata[#self.boxdata].condition[1] * self.nodes.Panel_long:getContentSize().width - Panel_reward_btn:getContentSize().width / 2, - Panel_reward_btn:getContentSize().width / 2))
		self.nodes.Panel_long:addChild(Panel_reward_btn)
		if i == #self.boxdata then
			self.nodes.Text_num:setString(box.progress)
			self.nodes.LoadingBar_reward:setPercent(math.min(100, 100 * box.progress / self.boxdata[#self.boxdata].condition[1]))
		end
	end
end

function UIActivityCaden:showBoxReward(sender)
	if sender.box.rewardstatus == 0 and sender.box.progress >= sender.box.condition[1] then
		self:reawrdBox({box = sender.box, gmid = self.reader.gmid})
	else
		local reward = {}
		for i,v in ipairs(sender.box.award) do
			local data = {}
			data.configid = v.configid
			data.count = v.count
			table.insert(reward, data)
		end
		g_openDlgWithName('UIRewardBox', DlgManager._border, {reward, {box = sender.box, gmid = self.reader.gmid}, handler(self, self.reawrdBox), 'UIActivityCaden'})
	end
end

function UIActivityCaden:btnGoto(sender)
	-- print('sender.rule.ruletype', sender.rule.ruletype)
	-- local jump, open = g_checkCanJump(g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid'))
	-- if jump then
	-- 	-- self:delayFunc(function ()
	-- 		self:close()
	-- 	-- end)
	-- 	g_openUIBySouceType(g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid'))
	-- end
	-- if open then
	-- 	-- self:delayFunc(function ()
	-- 	if not jump then
	-- 		self:close()
	-- 	end
	-- 	-- end)
	-- end
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityCaden:reawrdBox(rule)
	if rule.box.rewardstatus == 0 and rule.box.progress >= rule.box.condition[1] then
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = rule.gmid
		reader.index = rule.box.index
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
		self.notdraw = true
	end
end

function UIActivityCaden:btnGet(sender)
	if sender.rule.ruletype == ActBase.SEVENDAY_1034 then
		if g_player.vipLv < sender.rule.condition[3] then
		return g_openTips(string.format(g_getStrById(1685), g_checkShowSvip(sender.rule.condition[3]) ))
		end
		if g_player.diamond < sender.rule.condition[2] then
			return g_openTips(string.format(g_getStrById(312), g_tab("TAB_Item", 8002, 's_Name')))
		end
	end
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.reader.gmid
	reader.index = sender.rule.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	self.notdraw = true
end

function UIActivityCaden:updateItem(reader)
	-- print(reader.index, reader.rewardstatus)
	for i,v in ipairs(self.ruledata[self.clsIndex]) do
		if v.index == reader.index then
			-- print('v.rewardstatus = reader.rewardstatus', 'self.ruledata')
			v.rewardstatus = reader.rewardstatus
			if v.ruletype == ActBase.SEVENDAY_1034 then
				v.condition[4] = v.condition[4] + 1
			end
			break
		end
	end
	for i,v in ipairs(self.boxdata) do
		if v.index == reader.index then
			v.rewardstatus = reader.rewardstatus
			-- print('v.rewardstatus = reader.rewardstatus', 'self.boxdata')
			-- break
		end
		v.progress = v.progress + 1
	end
	self:chooseRule({clsIndex = self.clsIndex})
	self:drawBox()
end

function UIActivityCaden:update()
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_1:setString(string.format(g_getStrById(1508), str))
end

 return UIActivityCaden