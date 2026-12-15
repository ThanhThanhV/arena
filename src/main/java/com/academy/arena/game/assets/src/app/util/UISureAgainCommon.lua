local UISureAgainCommon = class("UISureAgainCommon",UIBase)

function UISureAgainCommon:onInit()
	self.csbPath = "res/ccs/UISureAgainCommon.csb"	
	self:createNode()
	if g_IsInGuide() then
		self.needPlayUIAction = false
	end
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Button_cancel = g_seekWidgetByName(self._root,"Button_cancel",handler(self,self.closeUI))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureAgain))
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Text_cancle = g_seekWidgetByName(self._root,"Text_cancle")
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Panel_cost = g_seekWidgetByName(self._root, "Panel_cost"):hide()
	self.Text_num = g_seekWidgetByName(self.Panel_cost, "Text_num")
end

function UISureAgainCommon:closeUI()
	local callBack = self.cancelCallBack
	if self.isConnextFail then
		callBack = self.callBack
	end
	self:close()
	if callBack then
		callBack()
	end
end

function UISureAgainCommon:notouch()
	
end

function UISureAgainCommon:setConnectFail()
	self.isConnextFail = true
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch")
	return self
end

function UISureAgainCommon:setData(des,callBack,cancelBack)
	self.Text_des:setString(des)
	self.callBack = callBack
	self.cancelCallBack = cancelBack
	return self
end

function UISureAgainCommon:sureAgain()
	local callBack = self.callBack
	self:close()
	callBack()
end

return UISureAgainCommon