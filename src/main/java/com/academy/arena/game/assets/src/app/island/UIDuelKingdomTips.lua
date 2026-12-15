local UIDuelKingdomTips = class("UIDuelKingdomTips",UIBase)

function UIDuelKingdomTips:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomTips.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touth",handler(self,self.sure))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	-- self.Text_des:setString(string.format(g_getStrById(4292),CrosspvpCache.autolevel,CrosspvpCache.autolevel - g_tab("TAB_GlobleValue",10414,"Value")))
	self.rich_Text_des = self.rich_Text_des or g_createRichLabelByCopy(self.Text_des,string.format(g_getStrById(4292),CrosspvpCache.autolevel,CrosspvpCache.autolevel - g_tab("TAB_GlobleValue",10414,"Value")))
	self.rich_Text_des:setContentSize(self.Text_des:getContentSize().width, 0)
	self.rich_Text_des:ignoreContentAdaptWithSize(false)
	self.rich_Text_des:formatText()
	-- Panel_explain:setContentSize(width,self.rich_Text_des:getContentSize().height)
end

function UIDuelKingdomTips:sure()
	NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_AUTO_REQ)
end

function UIDuelKingdomTips:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_DUELKING_AUTO_RESP and reader.returncode == 0 then
		self:close()
	end
end

return UIDuelKingdomTips