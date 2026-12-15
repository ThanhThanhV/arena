local UIContestStrategy = class("UIContestStrategy",UIBase)

function UIContestStrategy:onInit()
	self.csbPath = "res/ccs/UIContestStrategy.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_138.png",self)
end

return UIContestStrategy