local UIActivitySupportMission = class('UIActivitySupportMission', UIBase)

function UIActivitySupportMission:onInit()
	self.csbPath = "res/ccs/UIActivitySupportMission.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.closeUI))
	self:visibleBack(false)
	self:drawUI()
end

function UIActivitySupportMission:drawUI()
	local gmdata = ActivityCache.datacaches[self._args.gmid]
	local ruleshow = {}
	for i,v in ipairs(gmdata.rule) do
		if v.ruletype < 9000 then
			table.insert(ruleshow, v)
		end
	end
	table.sort(ruleshow, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		local cA = a.progress >= a.condition[1]
		if cA then
			cA = 1
		else
			cA = 0
		end
		local cB = b.progress >= b.condition[1]
		if cB then
			cB = 1
		else
			cB = 0
		end
		if cA ~= cB then
			return cA > cB
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_rally, -- 列表
	    num = 1, --每行多少列
	    datas = ruleshow, --所有数据
	    item = self.nodes.Panel_rally, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #ruleshow, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIActivitySupportMission:drawItem(item)
	local Text_mission = g_seekWidgetByName(item, 'Text_mission')
	Text_mission:setString(item.data.describe)
	local Text_progress = g_seekWidgetByName(item, 'Text_progress')
	Text_progress:setString(string.format(g_getStrById(1108), item.data.progress, item.data.condition[1]))
	local Image_get = g_seekWidgetByName(item, 'Image_get')
	local Button_get = g_seekWidgetByName(item, 'Button_get')
	local Button_go = g_seekWidgetByName(item, 'Button_go')
	item.Image_get = Image_get --领奖刷新，g_seek重名
	item.Button_get = Button_get
	item.Button_go = Button_go
	if item.data.rewardstatus ~= 0 then
		Image_get:show()
		Button_get:hide()
		Button_go:hide()
	else
		Image_get:hide()
		Button_get:hide()
		Button_go:hide()
		if item.data.progress >= item.data.condition[1] then
			Button_get:show()
			Button_get.rule = item.data
			self:addTouchEventListenerWithType(Button_get, handler(self, self.toget))
		else
			Button_go:show()
			Button_go.rule = item.data
			self:addTouchEventListenerWithType(Button_go, handler(self, self.togo))
		end
	end
	local ListView_item = g_seekWidgetByName(item, 'ListView_item')
	for i,v in ipairs(item.data.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		g_showItemTips(Panel_item, v)
		ListView_item:pushBackCustomItem(Panel_item)
	end
end

function UIActivitySupportMission:togo(sender)
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivitySupportMission:toget(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self._args.gmid
	reader.index = sender.rule.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivitySupportMission:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		if reader.gmid == self._args.gmid then
			self:drawUI()
		end
	end
end

function UIActivitySupportMission:visibleBack(visb)
	local aview = g_manager:find(self._args.aviewbase.__cname)
	if aview then
		if visb then
			aview:showBackButton()
		else
			aview:hideBackButton()
		end
	end
end

function UIActivitySupportMission:closeUI()
	self:visibleBack(true)
	self:close()
end

return UIActivitySupportMission