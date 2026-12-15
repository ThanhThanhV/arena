local UISureAgainSellItem = class("UISureAgainSellItem",UIBase)

function UISureAgainSellItem:onInit()
	self.csbPath = "res/ccs/UISureAgainSellItem.csb"	
	self:createNode()

	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Button_cancel = g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.closeUI))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureAgain))
	self.Text_des1 = g_seekWidgetByName(self._root,"Text_des1")
	self.Text_des2 = g_seekWidgetByName(self._root,"Text_des2")

	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Text_cancle = g_seekWidgetByName(self._root,"Text_cancle")
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
end

function UISureAgainSellItem:closeUI()
	local callBack = self.cancelCallBack
	self:close()
	if callBack then
		callBack()
	end
end

function UISureAgainSellItem:setData(num,callBack,cancelBack)
	self.Text_num:setString(num)
	self.callBack = callBack
	self.cancelCallBack = cancelBack
end

function UISureAgainSellItem:sureAgain()
	local callBack = self.callBack
	self:close()
	callBack()
end

return UISureAgainSellItem