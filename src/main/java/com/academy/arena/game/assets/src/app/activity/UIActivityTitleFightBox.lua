local UIActivityTitleFightBox = class('UIActivityTitleFightBox', UIBase)

function UIActivityTitleFightBox:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleFightBox.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	self.boxlist = {}
	for i,v in ipairs(self._args.boxlist) do --外部需要原序
		local box = {}
		box.pos = v.pos
		box.score = v.score
		box.rewardid = v.rewardid
		box.award = v.award
		table.insert(self.boxlist, box)
	end
	table.sort(self.boxlist, function(a, b)
		local aF = g_isFinishByIndex(self._args.boxmark, a.pos)
		if aF then
			aF = 1
		else
			aF = 0
		end
		local bF = g_isFinishByIndex(self._args.boxmark, b.pos)
		if bF then
			bF = 1
		else
			bF = 0
		end
		if aF ~= bF then
			return aF < bF
		end
		local aD = a.score <= self._args.countdone
		if aD then
			aD = 1
		else
			aD = 0
		end
		local bD = b.score <= self._args.countdone
		if bD then
			bD = 1
		else
			bD = 0
		end
		if aD ~= bD then
			return aD > bD
		end
		if a.pos ~= b.pos then
			return a.pos < b.pos
		end
	end)
	g_createListViewItem(self, self.nodes.ListView_can_select, 1, self.boxlist, self.nodes.Panel_hero_help, handler(self, self.drawItem), #self.boxlist)
end

function UIActivityTitleFightBox:drawItem(item)
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(string.format(g_getStrById(2148), item.data.score))
	local ListView_3 = g_seekWidgetByName(item, 'ListView_3')
	ListView_3:removeAllChildren()
	local Image_received = g_seekWidgetByName(item, 'Image_received')
	local Button_cancels = g_seekWidgetByName(item, 'Button_cancels')
	local Text_cancels = g_seekWidgetByName(item, 'Text_cancels')
	if g_isFinishByIndex(self._args.boxmark, item.data.pos) then
		Image_received:show()
		Button_cancels:hide()
	else
		Image_received:hide()
		Button_cancels:show()
		Button_cancels:setTouchEnabled(true)
		self:addTouchEventListenerWithType(Button_cancels, handler(self, self.getAward))
		Text_cancels:setString(g_getStrById(126))
		if item.data.score <= self._args.countdone then
			g_disGray(Button_cancels)
		else
			g_gray(Button_cancels)
		end
		Button_cancels.data = item.data
	end
	for i,award in ipairs(item.data.award) do
		local Panel_itme = self.nodes.Panel_itme:clone()
		local Item = G_ItemAll:icon({configid = award.configid, netData = {count = award.count}})
		Panel_itme:addChild(Item)
		g_showItemTips(Panel_itme, {configid = award.configid, netData = {count = award.count}})
		ListView_3:addChild(Panel_itme)
	end
end

function UIActivityTitleFightBox:getAward(sender)
	local reader = activity_pb.MSG_ACTIVITY_TRIAL_BOX_REQ()
	reader.pos = sender.data.pos
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_BOX_REQ, reader)
end

function UIActivityTitleFightBox:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TRIAL_BOX_RESP and reader.returncode == 0 then
		self._args.boxmark = reader.boxmark
		for i,v in ipairs(self.nodes.ListView_can_select.cells) do
			self:drawItem(v)	
		end
		if not g_manager:find('UIActivityTitleFighting') then
			g_award(reader)
		end
	end
end

return UIActivityTitleFightBox