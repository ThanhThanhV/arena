local UISupremeRankReward = class("UISupremeRankReward",UIBase)
function UISupremeRankReward:onInit()
	self.csbPath = "res/ccs/UISupremeRankReward.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
end

return UISupremeRankReward