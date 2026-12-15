--特权礼包
local UIActivityTitlePrivilege = class('UIActivityTitlePrivilege', ActBase)

function UIActivityTitlePrivilege:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitlePrivilege.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showRules))
	-- g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_32.png",self)
	self.open = true
end

function UIActivityTitlePrivilege:drawUI()
	if not self.open then
		return
	end
	g_loadTextureByCode(self.nodes.Image_activity_show, 'res/icon/UIActivity/activtiy_pub_'..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..'.png',self)

	self.open = false
	self:stopAllActions()
	self.nodes.ListView_rally:removeAllChildren()

	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
	local rules = {}
	for i,v in ipairs(self.reader.rule) do
		if v.ruletype ~= 4012 and v.ruletype ~= 9015 then
			table.insert(rules, v)
		end
	end
	table.sort(rules, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	g_createListViewItem(self, self.nodes.ListView_rally, 1, rules, self.nodes.Panel_rally, handler(self,self.drawItem), #rules)
end

function UIActivityTitlePrivilege:drawItem(sender)
	local rule = sender.data
	local Text_mission = g_seekWidgetByName(sender, 'Text_mission')
	Text_mission:setString(sender.data.describe)
	local Text_progress = g_seekWidgetByName(sender, 'Text_progress')
	Text_progress:setString(string.format(g_getStrById(1108), sender.data.progress, sender.data.condition[1]))
	local Button_go = g_seekWidgetByName(sender, 'Button_go')
	Button_go.rule = rule
	self:addTouchEventListenerWithType(Button_go, handler(self, self.btnGo))
	local Button_get = g_seekWidgetByName(sender, 'Button_get')
	local Image_get = g_seekWidgetByName(sender, 'Image_get')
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
	local ListView_item = g_seekWidgetByName(sender, 'ListView_item')
	ListView_item:removeAllChildren()
	for i,v in ipairs(sender.data.award) do
		local d = {}
		d.rewardtype = v.rewardtype
		d.configid = v.configid
		d.count = v.count
		d.star = g_tab("TAB_Item", v.configid, 'Star')
		local Panel_item = self.nodes.Panel_item:clone()
		local Item = G_ItemAll:icon({configid = v.configid, netData = d})
		Panel_item:addChild(Item)
		g_showItemTips(Panel_item, {configid = v.configid, netData = d})
		ListView_item:addChild(Panel_item)
	end
end

function UIActivityTitlePrivilege:updateItem(reader)
	for i,v in ipairs(self.nodes.ListView_rally.cells) do
		if v.data.index == reader.index then
			v.data.rewardstatus = reader.rewardstatus
			self:drawItem(v)
			break
		end
	end
end

function UIActivityTitlePrivilege:btnGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityTitlePrivilege:btnGo(sender)
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityTitlePrivilege:showRules()
	g_openDlgWithName("UIRule",nil,{49, self.reader.des})
end

return UIActivityTitlePrivilege