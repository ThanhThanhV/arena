local UIMyHeroSubdue = class("UIMyHeroSubdue",UIBase)

function UIMyHeroSubdue:onInit()
	self.csbPath = "ccs/UIMyHeroSubdue.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
end

return UIMyHeroSubdue