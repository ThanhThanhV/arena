--名花倾城
local UIActivitySupportGo = class('UIActivitySupportGo', ActBase)

function UIActivitySupportGo:uiInit()
	self.csbPath = 'res/ccs/UIActivitySupportGo.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showView))
	self:addTouchEventListenerWithType(self.nodes.Button_look, handler(self, self.showView))
	self:addTouchEventListenerWithType(self.nodes.Button_go, handler(self, self.showView))
end

function UIActivitySupportGo:drawUI()
	g_loadTextureByCode(self.nodes.Image_name, 'res/icon/ActivitySupport/activitysupport_name_'..self.reader.parameters[1]..'.png',self) 
	g_loadTextureByCode(self.nodes.Image_title,'res/icon/ActivitySupport/activitysupport_long_'..self.reader.parameters[1]..'.png',self)
	local sdata = g_FormatUnixTime2Date(self.reader.starttime)
	local edata = g_FormatUnixTime2Date(self.reader.endtime)
	self.nodes.Text_times:setString(string.format(g_getStrById(2092), sdata.month, sdata.day, edata.month, edata.day))
	self.nodes.Panel_beauty_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4, g_tab('TAB_Hearten', self.reader.parameters[1], 'EffcetId'), nil, nil, false, true)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_beauty_effect:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_beauty_effect)
end

function UIActivitySupportGo:showView(sender)
	if sender == self.nodes.Button_tips then
		g_openDlgWithName("UIRule",nil,{67, self.reader.des})
	elseif sender == self.nodes.Button_look then
		g_openDlgWithName('UISupportMain', DlgManager._ui, {
			support = {
				configid = self.reader.parameters[1]
			}, 
			look = true
		}, 9999)
	elseif sender == self.nodes.Button_go then
		g_closeActivityView()
		g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1034,picture = 1},9999)
	end
end

return UIActivitySupportGo
