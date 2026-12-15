--点石成金
local UIActivityTitleGold = class('UIActivityTitleGold', ActBase)

function UIActivityTitleGold:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleGold.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_rank, handler(self, self.showRank))
	self:addTouchEventListenerWithType(self.nodes.Button_rewards, handler(self, self.showRewards))
	self:addTouchEventListenerWithType(self.nodes.Button_ques,handler(self,self.openRule))
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_3.png",self)
	local reader = ranking_pb.MSG_RANKING_INFO_REQ()
	reader.rank = 14
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
end

function UIActivityTitleGold:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
		self.rankreader = reader
	end
end

function UIActivityTitleGold:openRule( )
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end

function UIActivityTitleGold:drawUI()
	table.sort(self.reader.rule, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	if not self.reader.des or self.reader.des == "" then
		self.nodes.Button_ques:hide()
	end	
	printLog(self.reader.picture)
	-- print("=============================")
	if self.reader.picture == 2 then
		g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_49.png",self)
	end
	self:stopAllActions()
	self.nodes.ListView_rally:removeAllChildren()
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	if g_server_time > self.reader.endtime then
		self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), g_getStrById(1841)))
	else
		self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
	end
	g_createListViewItem(self, self.nodes.ListView_rally, 1, self.reader.rule, self.nodes.Panel_rally, handler(self, self.drawItem), #self.reader.rule)
end

function UIActivityTitleGold:drawItem(Panel_rally)
	local rule = Panel_rally.data
	local Text_mission = g_seekWidgetByName(Panel_rally, 'Text_mission')
	Text_mission:setString(rule.describe)
	local Text_progress = g_seekWidgetByName(Panel_rally, 'Text_progress')
	Text_progress:setString(rule.progress..'/'..rule.condition[1])
	local Button_go = g_seekWidgetByName(Panel_rally, 'Button_go')
	self:addTouchEventListenerWithType(Button_go, handler(self, self.btnGoto))
	local Button_get = g_seekWidgetByName(Panel_rally, 'Button_get')
	local Image_get = g_seekWidgetByName(Panel_rally, 'Image_get')
	if rule.rewardstatus > 0 then
		Image_get:show()
		Button_go:hide()
		Button_get:hide()
	else
		if rule.progress >= rule.condition[1] then
			Button_go:hide()
			Button_get:show()
			Button_get.index = rule.index
			self:addTouchEventListenerWithType(Button_get, handler(self, self.btnGet))
		else
			Button_go:show()
			Button_get:hide()
		end
	end
	local ListView_item = g_seekWidgetByName(Panel_rally, 'ListView_item')
	for i,v in ipairs(rule.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		ListView_item:addChild(Panel_item)
	end
end

function UIActivityTitleGold:btnGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.reader.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityTitleGold:btnGoto(sender)
	printLog(self.reader.picture)
	if self.reader.picture == 2 then
		g_closeActivityView()
		g_openDlgWithName('UIChess',DlgManager._view)
	else	
		g_openDlgWithName('UIGold')
	end	
end

function UIActivityTitleGold:showRank()
	if g_player.lv >= g_tab('TAB_Source', 24, 'NeedPlayerLv') then
		local rankType = 14
		if self.reader.picture == 2 then
			rankType = 21
		end	
		g_openDlgWithName('UIActivityTitleGoldRank', nil, {reader = self.rankreader,rankType = rankType})
	else
		g_openTips(string.format(g_getStrById(7), g_tab('TAB_Source', 24, 'NeedPlayerLv')))
	end
end

function UIActivityTitleGold:showRewards()
	g_openDlgWithName('UIActivityTitleGoldReward', nil, {rank = self.reader.rank, reader = self.rankreader})
end

function UIActivityTitleGold:updateItem(reader)
	for i,rule in ipairs(self.reader.rule) do
		if rule.index == reader.index then
			rule.rewardstatus = reader.rewardstatus
			break
		end
	end
	self:drawUI()
end

return UIActivityTitleGold