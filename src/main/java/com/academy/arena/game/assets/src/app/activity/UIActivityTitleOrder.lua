--开服双倍
local UIActivityTitleOrder = class('UIActivityTitleOrder', ActBase)

function UIActivityTitleOrder:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleOrder.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_ques, handler(self, self.showRules))
	self.open = true
end

function UIActivityTitleOrder:drawUI()
	-- if not self.open then
	-- 	return
	-- end
	-- self.open = false
	self:stopAllActions()
	self.nodes.ListView_rally:removeAllChildren()
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_"..ActivityCache.getActivityDesp(self.reader.activityid, self.reader.picture).Pictureid..".png",self)
	self.nodes.Text_tip:setString(self.data.des)

	printLog(self.reader)
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	if self.reader.activityid == 1012 then --每日累充
		self.nodes.Text_residuals:setString(g_getStrById(1679))--string.format(g_getStrById(1405), str))
	else
		if self.copytext then
			self.copytext:setString(string.format(g_getStrById(3150), str))
		else
			self.copytext = g_createRichLabelByCopy(self.nodes.Text_residuals, string.format(g_getStrById(3150), str), OUTLINE_FLAG)
		end
	end
	table.sort(self.data.rule, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus > b.rewardstatus
		end
		local dona = 0
		if a.condition[3] ~= a.progress then
			dona = 1
		end
		local donb = 0
		if b.condition[3] ~= b.progress then
			donb = 1
		end
		if dona ~= donb then
			return dona > donb
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	g_createListViewItem(self, self.nodes.ListView_rally, 1, self.data.rule, self.nodes.Panel_rally, handler(self,self.drawItem), #self.reader.rule)
end

function UIActivityTitleOrder:drawItem(sender)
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
	local Text_progress = g_seekWidgetByName(sender, 'Text_progress')
	Button_go:hide()
	Image_get:hide()
	Button_get:hide()
	Text_progress:setString(string.format(g_getStrById(969), math.max(0, rule.condition[3] - rule.progress)))
	if rule.rewardstatus > 0 then
		g_disGray(Button_get)
		Button_get.index = rule.index
		Button_get:show()
		self:addTouchEventListenerWithType(Button_get, handler(self, self.btnGet))
	elseif rule.condition[3] == rule.progress then
		Image_get:show()
	else
		-- g_gray(Button_get)
		Button_go:show()
		self:addTouchEventListenerWithType(Button_go, handler(self, self.btngoto))
	end
	local ListView_item = g_seekWidgetByName(sender, 'ListView_item')
	ListView_item:removeAllChildren()
	--dump(#sender.data.award)
	for i,v in ipairs(sender.data.award) do
		v.star = g_tab('TAB_Item', v.configid, 'Star')
		local Panel_item = self.nodes.Panel_item:clone()
		local Item = G_ItemAll:icon({configid = v.configid, netData = v})
		Panel_item:addChild(Item)
		g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		-- ListView_item:addChild(Panel_item)
		ListView_item:pushBackCustomItem(Panel_item)
	end
end

function UIActivityTitleOrder:updateItem(reader)
	for i,v in ipairs(self.nodes.ListView_rally.cells) do
		if v.data.index == reader.index then
			v.data.rewardstatus = reader.rewardstatus
			self:drawItem(v)
			break
		end
	end
end

function UIActivityTitleOrder:btngoto(sender)
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityTitleOrder:btnGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityTitleOrder:btnGo(sender)
	-- local Jumpid = g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid')
	-- if Jumpid then 
	-- 	if g_checkCanJump(Jumpid) then
	-- 		-- self:delayFunc(function ()
	-- 			-- g_closeDlgWithName(self.aviewbase.__cname)
	-- 			g_closeActivityView()
	-- 		-- end)
	-- 		g_openUIBySouceType(Jumpid)
	-- 	end
	-- else
	-- 	print("-=-=-=-=-=-=-=-=-=-=-=此活动跳转没有",sender.rule.ruletype)
	-- end
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityTitleOrder:showRules()
	-- if self.reader.activityid == 1012 then --每日累充
	-- 	g_openDlgWithName("UIRule",nil,{49})
	-- elseif 	self.reader.activityid == 1027 then
	-- 	g_openDlgWithName("UIRule",nil,{49})	
	-- else
		g_openDlgWithName("UIRule",nil,{48, self.data.des})
	-- end
end

return UIActivityTitleOrder