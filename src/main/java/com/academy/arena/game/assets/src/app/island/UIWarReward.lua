local UIWarReward = class('UIWarReward', UIBase)

function UIWarReward:onInit()
	self.csbPath = 'res/ccs/UIWarReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_115.png",self)

	self:drawRewardList()
end

function UIWarReward:drawRewardList()
	local totolStar = 0
	local boxstatus = 0
	if TreasureCache.mapdata[self._args.stage] then
		totolStar = TreasureCache.mapdata[self._args.stage].starnum
		boxstatus = TreasureCache.mapdata[self._args.stage].boxstatus
	end
	for i,v in ipairs(g_tab('TAB_TreasureStage', self._args.stage, 'u_StarPrice')) do
		local Panel_list = self.nodes.Panel_list:clone()
		local Button_complete = g_seekWidgetByName(Panel_list, 'Button_complete', handler(self, self.onGetReward))
		local Button_no = g_seekWidgetByName(Panel_list, 'Button_no')
		local Image_get = g_seekWidgetByName(Panel_list, 'Image_get')
		Panel_list.Image_get = Image_get
		local Text_target = g_seekWidgetByName(Panel_list, 'Text_target')
		Text_target:setString(string.format(g_getStrById(2534), v[1], totolStar, v[1]))
		local ListView_item = g_seekWidgetByName(Panel_list, 'ListView_item')
		for j,k in ipairs(g_getRewardByDropId(v[2])) do
			local Panel_item = self.nodes.Panel_item:clone()
			Panel_item:addChild(G_ItemAll:icon(k))
			g_showItemTips(Panel_item, k)
			ListView_item:pushBackCustomItem(Panel_item)
		end
		if g_isFinishByIndex(boxstatus, i) then
			Button_no:hide()
			Button_complete:hide()
			Image_get:show()
		else
			Image_get:hide()
			if totolStar >= v[1] then
				Button_complete:show()
				Button_complete.pos = i
				self:addTouchEventListenerWithType(Button_complete, handler(self, self.onGetReward))
				Button_no:hide()
			else
				Button_no:show()
				Button_complete:hide()
				self:addTouchEventListenerWithType(Button_no, handler(self, self.gotoLevel))
			end
		end
		self.nodes.ListView_list:pushBackCustomItem(Panel_list)
	end
end

function UIWarReward:gotoLevel(sender)
	g_openDlgWithName('UIWarMain', DlgManager._ui, {stage = self._args.stage})
	self:close()
end

function UIWarReward:onGetReward(sender)
	local reader = treasure_pb.MSG_TREASURE_GETBOXREWARD_REQ()
	reader.stage = self._args.stage
	reader.pos = sender.pos
	self.pos = sender.pos
	NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_GETBOXREWARD_REQ, reader)
end

function UIWarReward:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_GETBOXREWARD_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.nodes.ListView_list:getItems()) do
			if i == self.pos then
				g_seekWidgetByName(v, 'Button_complete'):hide()
				g_seekWidgetByName(v, 'Button_no'):hide()
				v.Image_get:show()
			end
		end
		g_award(reader)
		-- self:showReddot()
	end
end

return UIWarReward