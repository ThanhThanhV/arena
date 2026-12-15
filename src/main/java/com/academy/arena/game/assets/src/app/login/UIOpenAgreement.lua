local UIOpenAgreement = class("UIOpenAgreement",UIBase) 

function UIOpenAgreement:onInit()
	self.csbPath = "res/ccs/UIOpenAgreement.csb"
	self:createNode()
	-- g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_user = g_seekWidgetByName(self._root,"Text_user",handler(self,self.openUserAgreement))
	self.Text_rule = g_seekWidgetByName(self._root,"Text_rule",handler(self,self.openUserAgreement))
	self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.sureOk))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureOk))
	g_seekWidgetByName(self._root,"Image_close"):hide()
end

function UIOpenAgreement:openUserAgreement(sender)
	if sender == self.Text_user then
		g_openDlgWithName('UILoginAgree', DlgManager._tips, {sender = 'UserAgree'})
	elseif sender == self.Text_rule then
		g_openDlgWithName('UILoginAgree', DlgManager._tips, {sender = 'Privacy'})
	end
end

function UIOpenAgreement:sureOk(sender)
	if sender == self.Button_sure then
		g_manager:find("UILoginMain"):surecheck(true)
	else
		g_manager:find("UILoginMain"):surecheck(false)
	end
	self:close()
end

return UIOpenAgreement