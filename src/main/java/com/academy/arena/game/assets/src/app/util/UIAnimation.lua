local UIAnimation = class("UIAnimation",UIBase)

function UIAnimation:onInit()
	self.csbPath = "res/ccs/UIAnimation.csb"
	self.openCsbStr = self._args.csbName
    self:createNode()
end

function UIAnimation:actionsCallBackEventBase(frame)
	dump("123456",eventName)
	local eventName = frame:getEvent()  
	if eventName == 'change' then
		g_openDlgWithName(self.openCsbStr,DlgManager._ui)
	elseif eventName == 'end' then
		self:close()
	end
	dump("eventName",eventName)
	
end

return UIAnimation