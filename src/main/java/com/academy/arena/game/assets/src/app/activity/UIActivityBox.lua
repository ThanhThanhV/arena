--魔盒秘密
local UIActivityBox = class('UIActivityBox', ActBase)

function UIActivityBox:uiInit()
	self.csbPath = 'res/ccs/UIActivityBox.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.showdetail))
	self:addTouchEventListenerWithType(self.nodes.Button_chake, handler(self, self.showcharge))
	self:addTouchEventListenerWithType(self.nodes.Image_box, handler(self, self.showtask))
	self:addTouchEventListenerWithType(self.nodes.Button_charge, handler(self, self.gocharge))
	self:addTouchEventListenerWithType(self.nodes.Button_charge_go, handler(self, self.gocharge))
end

function UIActivityBox:drawUI()
	-- print(self.reader)
	self.rule1033 	= {}
	self.rule1040 	= {}
	self.rules 		= {}
	self.jumpRule 	= ActBase.RULE_1033
	for i,rule in ipairs(self.reader.rule) do
		if rule.ruletype == ActBase.RULE_1033 or rule.ruletype == 1001 then
			table.insert(self.rule1033, rule)
			if self.jumpRule ~= rule.ruletype then
				self.jumpRule = rule.ruletype
			end
		elseif rule.ruletype == ActBase.RULE_1040 then
			table.insert(self.rule1040, rule)
		else
			table.insert(self.rules, rule)
		end
	end
	self.nodes.Text_title:setString(self.reader.activityname)
	-- rules
	self:stopAllActions()
	self.nodes.ListView_ion:removeAllChildren()
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_ion, -- 列表
		    num = 3, --每行多少列
		    datas = self.rules, --所有数据
		    item = self.nodes.Panel_mission, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.rules, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
	-- g_createListViewItem(self, self.nodes.ListView_ion, 3, self.rules, self.nodes.Panel_mission, handler(self, self.drawItem), #self.rules)
	-- 充值
	self.nodes.ListView_miss:removeAllChildren()
	for i,rule in ipairs(self.rule1033) do
		if rule.rewardstatus == 0 then
			-- for r,award in ipairs(rule.award) do
			-- 	local Panel_item = self.nodes.Panel_item:clone()
			-- 	local Item = G_ItemAll:icon({configid = award.configid, netData = {count = award.count}})
			-- 	Panel_item:addChild(Item)
			-- 	g_showItemTips(Panel_item, {configid = award.configid, netData = {count = award.count}})
			-- 	self.nodes.ListView_miss:addChild(Panel_item)
			-- end
				local args = {
				    parentUI = self, -- 父节点
				    listView = self.nodes.ListView_miss, -- 列表
				    num = 4, --每行多少列
				    datas = rule.award, --所有数据
				    item = self.nodes.Panel_item, -- 需要多次创建的控件
				    updateFunc = handler(self,self.updateItem2), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				    maxNum = #rule.award, --最大数据  应该跟datas 长度 一样
				    itemAction = nil, -- 控件效果 有默认的
				    parentLayer = nil, -- 默认参数 可以不传
				    boder = nil, -- 默认参数 可以不传 会自动计算
				    index = nil, -- 默认参数 可以不传 默认从1 开始
				    haveAction = nil, -- 是否要动画
				    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
				}
				g_createListViewItemNew(args)
			self.nodes.Text_cumulative:setString(rule.describe..string.format(g_getStrById(1108), rule.progress, rule.condition[1]))
			self.nodes.Image_received:hide()
			if rule.progress >= rule.condition[1] then
				self.nodes.Button_charge_go:hide()
				self.nodes.Button_charge:show()
			else
				self.nodes.Button_charge_go:show()
				self.nodes.Button_charge:hide()
			end
			self.nodes.Button_charge.data = rule
			break
		elseif i == #self.rule1033 then
			-- for r,award in ipairs(rule.award) do
			-- 	local Panel_item = self.nodes.Panel_item:clone()
			-- 	local Item = G_ItemAll:icon({configid = award.configid, netData = {count = award.count}})
			-- 	Panel_item:addChild(Item)
			-- 	g_showItemTips(Panel_item, {configid = award.configid, netData = {count = award.count}})
			-- 	self.nodes.ListView_miss:addChild(Panel_item)
			-- end

			local args = {
				    parentUI = self, -- 父节点
				    listView = self.nodes.ListView_miss, -- 列表
				    num = 4, --每行多少列
				    datas = rule.award, --所有数据
				    item = self.nodes.Panel_item, -- 需要多次创建的控件
				    updateFunc = handler(self,self.updateItem2), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				    maxNum = #rule.award, --最大数据  应该跟datas 长度 一样
				    itemAction = nil, -- 控件效果 有默认的
				    parentLayer = nil, -- 默认参数 可以不传
				    boder = nil, -- 默认参数 可以不传 会自动计算
				    index = nil, -- 默认参数 可以不传 默认从1 开始
				    haveAction = nil, -- 是否要动画
				    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
				}
				g_createListViewItemNew(args)
			self.nodes.Image_received:hide()
			self.nodes.Text_cumulative:setString(rule.describe..string.format(g_getStrById(1108), rule.progress, rule.condition[1]))
			if rule.rewardstatus > 0 then
				self.nodes.Button_charge_go:show()
				self.nodes.Button_charge:hide()
			else
				if rule.progress >= rule.condition[1] then
					self.nodes.Button_charge_go:hide()
					self.nodes.Button_charge:show()
				else
					self.nodes.Button_charge_go:show()
					self.nodes.Button_charge:hide()
				end
			end
			self.nodes.Button_charge.data = rule
		end
	end
	-- 任务
	if #self.rule1040 > 0 then
		local showone = false
		local showdot = false
		self:remReddot(self.nodes.Image_box)
		self.nodes.Text_today:setString(g_getStrById(560))
		for i,v in ipairs(self.rule1040) do
			if not showone and v.rewardstatus == 0 then
				showone = true
				g_loadTextureByCode(self.nodes.Image_act_itme, 'res/icon/Item/item_'..self.rule1040[i].condition[2]..'.png',self)
				self.nodes.Text_num:setString(ItemCache.getItemCount(self.rule1040[i].condition[2]))
				self.nodes.Text_amount:setString(self.rule1040[i].progress..'/'..self.rule1040[i].condition[1])
				self.nodes.LoadingBar_lv:setPercent(math.min(100, 100 * self.rule1040[i].progress / self.rule1040[i].condition[1]))
				self.nodes.Text_accu:setString(string.format(g_getStrById(1831), g_tab('TAB_Item', self.rule1040[i].condition[2], 's_Name')))
			end
			if not showdot and v.rewardstatus == 0 and v.progress >= v.condition[1] then
				showdot = true
				self:addReddot(self.__cname, self.nodes.Image_box, -10, -85, nil, 1, nil, nil, 'noinsert')
			end
		end
		if not showone then
			g_loadTextureByCode(self.nodes.Image_act_itme, 'res/icon/Item/item_'..self.rule1040[#self.rule1040].condition[2]..'.png',self)
			self.nodes.Text_num:setString(ItemCache.getItemCount(self.rule1040[#self.rule1040].condition[2]))
			self.nodes.Text_amount:setString(self.rule1040[#self.rule1040].progress..'/'..self.rule1040[#self.rule1040].condition[1])
			self.nodes.LoadingBar_lv:setPercent(math.min(100, 100 * self.rule1040[#self.rule1040].progress / self.rule1040[#self.rule1040].condition[1]))
			self.nodes.Text_accu:setString(string.format(g_getStrById(1831), g_tab('TAB_Item', self.rule1040[#self.rule1040].condition[2], 's_Name')))
		end
	end
	if g_manager:find('UIActivityTip') then
		if self._tipType == ActBase.RULE_1033 then
			g_manager:find('UIActivityTip'):updateRule(self.rule1033)
		else
			g_manager:find('UIActivityTip'):updateRule(self.rule1040)
		end
	end
end
function UIActivityBox:updateItem2(item)
	award = item.data
	local Item = G_ItemAll:icon({configid = award.configid, netData = {count = award.count}})
	item:addChild(Item)
	g_showItemTips(item, {configid = award.configid, netData = {count = award.count}})

end

function UIActivityBox:update()
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_time:setString(g_getStrById(402)..str)
end

function UIActivityBox:drawItem(item)
	local Text_mission = g_seekWidgetByName(item, 'Text_mission')
	Text_mission:setString(item.data.describe..string.format(g_getStrById(1108), item.data.progress, item.data.condition[1]))
	local Button_get = g_seekWidgetByName(item, 'Button_get')
	local Button_go = g_seekWidgetByName(item, 'Button_go')
	local Image_rece = g_seekWidgetByName(item, 'Image_rece')
	if item.data.rewardstatus > 0 then
		Button_get:hide()
		Button_go:hide()
		Image_rece:show()
	else
		Image_rece:hide()
		if item.data.progress >= item.data.condition[1] then
			Button_get:show()
			Button_go:hide()
		else
			Button_get:hide()
			Button_go:show()
		end
	end
	
	local ListView_1 = g_seekWidgetByName(item, 'ListView_1')
	local Panel_item = self.nodes.Panel_item:clone()
	local Item = G_ItemAll:icon({configid = item.data.award[1].configid, netData = {count = item.data.award[1].count}})
	Panel_item:addChild(Item)
	g_showItemTips(Panel_item, {configid = item.data.award[1].configid, netData = {count = item.data.award[1].count}})
	ListView_1:addChild(Panel_item)
	Button_get.data = item.data
	Button_go.data = item.data
	self:addTouchEventListenerWithType(Button_get, handler(self, self.buttonGet))
	self:addTouchEventListenerWithType(Button_go, handler(self, self.buttonGet))
end

function UIActivityBox:buttonGet(sender)
	if sender.data.progress >= sender.data.condition[1] then
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = self.reader.gmid
		reader.index = sender.data.index
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	else
		-- local open = g_checkJumpActivityOpen(sender.data.ruletype)
		-- local Jumpid = g_tab('TAB_ActivityJump', sender.data.ruletype, 'Jumpid')
		-- local jump, open = g_checkCanJump(Jumpid)
		-- if open then
		-- 	self:close()
		-- end
		-- if jump then
		-- 	g_openUIBySouceType(Jumpid)
		-- end
		g_checkActivityOpenJump(sender.data.ruletype)
	end
end

function UIActivityBox:gocharge(sender)
	if sender == self.nodes.Button_charge_go then
		-- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 1},9999)
		g_checkActivityOpenJump(self.jumpRule)
	else
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = self.reader.gmid
		reader.index = sender.data.index
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	end
end

function UIActivityBox:showdetail()
	g_openDlgWithName("UIRule",nil,{46})
end

function UIActivityBox:showcharge()
	self._tipType = ActBase.RULE_1033
	g_openDlgWithName('UIActivityTip', nil, {rules = self.rule1033, gmid = self.gmid})
end

function UIActivityBox:showtask()
	self._tipType = ActBase.RULE_1040
	g_openDlgWithName('UIActivityTip', nil, {rules = self.rule1040, gmid = self.gmid})
end

return UIActivityBox