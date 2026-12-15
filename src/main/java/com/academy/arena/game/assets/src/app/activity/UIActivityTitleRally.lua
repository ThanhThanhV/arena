--英雄集结
local UIActivityTitleRally = class('UIActivityTitleRally', ActBase)

function UIActivityTitleRally:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleRally.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showRules))
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_1.png",self)
end

function UIActivityTitleRally:drawUI()

	self:stopAllActions()
	self.nodes.ListView_rally:removeAllChildren()
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
	table.sort(self.reader.rule, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		local cona = a.progress >= a.condition[1]
		if cona then
			cona = 1
		else
			cona = 0
		end
		local conb = b.progress >= b.condition[1]
		if conb then
			conb = 1
		else
			conb = 0
		end
		if cona ~= conb then
			return cona > conb
		end
		
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	g_createListViewItem(self, self.nodes.ListView_rally, 1, self.reader.rule, self.nodes.Panel_rally, handler(self,self.drawItem), #self.reader.rule)
end

function UIActivityTitleRally:drawItem(sender)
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
	--dump(#sender.data.award)
	for i,v in ipairs(sender.data.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		local Item = G_ItemAll:icon({configid = v.configid, netData = v})
		Panel_item:addChild(Item)
		g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		ListView_item:addChild(Panel_item)
	end
end

function UIActivityTitleRally:updateItem(reader)
	for i,v in ipairs(self.nodes.ListView_rally.cells) do
		if v.data.index == reader.index then
			v.data.rewardstatus = reader.rewardstatus
			self:drawUI(v)
			break
		end
	end
end

function UIActivityTitleRally:btnGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityTitleRally:btnGo(sender)
	-- local Jumpid = g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid')
	-- if g_checkCanJump(Jumpid) then
	-- 	-- self:delayFunc(function ()
	-- 		-- g_closeDlgWithName(self.aviewbase.__cname)
	-- 		g_closeActivityView()
	-- 	-- end)
	-- 	g_openUIBySouceType(Jumpid)
	-- end
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityTitleRally:showRules()
	g_openDlgWithName("UIRule",nil,{43})
end

return UIActivityTitleRally