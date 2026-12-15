local UIResearchChoice = class("UIResearchChoice",UIBase)

function UIResearchChoice:onInit()
	self.csbPath = "res/ccs/UIResearchChoice.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self.Button_awake = g_seekWidgetByName(self._root,"Button_awake",handler(self,self.openUIResearch))
	self.Button_awake.index = 1
	self.Button_sendback = g_seekWidgetByName(self._root,"Button_sendback",handler(self,self.openUIResearch))
	self.Button_sendback.index = 2
	self.Button_return = g_seekWidgetByName(self._root,"Button_return",handler(self,self.openUIBackOff))
	self.Button_return.index = 1
	self.Button_conver = g_seekWidgetByName(self._root,"Button_conver",handler(self,self.openUIBackOff))
	self.Button_conver.index = 2
	self.Button_time_return = g_seekWidgetByName(self._root,"Button_time_return",handler(self,self.openUIBackOff))
	self.Button_time_return.index = 3
end

function UIResearchChoice:openUIResearch(sender)
	g_openDlgWithName("UIResearch",DlgManager._ui,{_type = sender.index})
end

function UIResearchChoice:openUIBackOff(sender)
	g_openDlgWithName("UIBackOff",DlgManager._ui,{selectPage = sender.index})
end

return UIResearchChoice