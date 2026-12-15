local UIHookHunterSweep = class("UIHookHunterSweep",UIBase)

function UIHookHunterSweep:onInit()
	self.csbPath = "res/ccs/UIHookHunterSweep.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_close, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, function()
		NetWorkManager.sendMsg(msg_pb.MSGID_HUNTERTRIAL_AUTO_CHALLENGE_REQ)
	end)
	self.nodes.Text_tips:setString(string.format(g_getStrById(3777), PlayerCache.htrialRecord.floor - 1))
	local drops = g_getRewardByDropId(g_tab('TAB_HunterTrial', PlayerCache.htrialRecord.floor - 1, 'ClearDrop'))
	for i,v in ipairs(drops) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v.netData}))
		g_showItemTips(Panel_item,{configid = v.configid, netData = v} )
		self.nodes.ListView_8:pushBackCustomItem(Panel_item)
	end
	self.nodes.ListView_8:setPositionX(self.nodes.ListView_8:getPositionX() + (self.nodes.ListView_8:getContentSize().width - #drops * self.nodes.Panel_item:getContentSize().width - (#drops - 1)* self.nodes.ListView_8:getItemsMargin()) / 2)
	self.nodes.ListView_8:setTouchEnabled(false)
end

function UIHookHunterSweep:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_HUNTERTRIAL_AUTO_CHALLENGE_RESP and reader.returncode == 0 then
		g_award(reader)
		self:close()
	end
end

return UIHookHunterSweep