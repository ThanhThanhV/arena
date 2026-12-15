local UIAdventureTrialType = class('UIAdventureTrialType', UIBase)

function UIAdventureTrialType:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialType.csb'
	self:createNode()

	self:initUI()
end

function UIAdventureTrialType:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.close))

	g_seekWidgetByName(self._root, 'Text_sure')
	self.Button_sure = g_seekWidgetByName(self._root, 'Button_sure', handler(self, self.close))
	self.Text_open_time = g_seekWidgetByName(self._root, 'Text_open_time')
	self.Image_27 = g_seekWidgetByName(self._root, 'Image_27')
	self.Text_des = g_seekWidgetByName(self._root, 'Text_des')
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_47.png",self)
	g_loadTextureByCode(self.Image_27, 'res/icon/UIAdventureTrial/adventuretrial_'..AdventureCache.openData.nexttype..'.png',self)
end

function UIAdventureTrialType:update() 
	local str,senconds = g_getTimeLoadString(AdventureCache.openData.nexttypetime)
	self.Text_open_time:setString(string.format(g_getStrById(850), str))
end

return UIAdventureTrialType