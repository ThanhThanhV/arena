local UILoginExpend = class("UILoginExpend",UIBase) 

function UILoginExpend:onInit()
	self.csbPath = "res/ccs/UILoginExpend.csb"
	self:createNode()
	self.data = self._args.args
	g_seekWidgetByName(self._root,"Button_expend_1",handler(self,self.opneInapp))
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_expend_2 = g_seekWidgetByName(self._root,"Button_expend_2",handler(self,self.buyItem))
	self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Text_26 = g_seekWidgetByName(self._root,"Text_26")
	self:goinApp()
end

function UILoginExpend:goinApp()
	self.payData =  RechargeCache.getPaydatabyrecharId(self.data.recharId)
	dump(self.payData)
	self.appNum = ItemCache.getItemCount(88888)
	self.Text_26:setString(string.format(g_getStrById(3716),self.appNum) )
	self.Text_num:setString(self.payData.cashcoupon)
	if self.appNum < self.payData.cashcoupon then
		self.Text_26:setColor(g_getColorOfRGB("FF3519"))
	else
		self.Text_26:setColor(g_getColorOfRGB("00D300"))
	end

end

function UILoginExpend:opneInapp()
	local fun = self._args.func
	fun()
	self:close()
	
end

function UILoginExpend:buyItem()
	if self.appNum < self.payData.cashcoupon then
		g_showTipsById(3710)
		return
	end
	local reader = recharge_pb.MSG_RECHARGE_CASHCOUPON_REQ()
	reader.rechargeid = self.data.recharId
	reader.channel = tonumber(g_sdkChannelId)
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_CASHCOUPON_REQ,reader)
end

function UILoginExpend:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_RECHARGE_CASHCOUPON_RESP and reader.returncode == 0 then
		printLog(reader)
		self:close()
	end
end

return UILoginExpend