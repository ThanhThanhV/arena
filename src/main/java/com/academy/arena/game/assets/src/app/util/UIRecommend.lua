local UIRecommend = class("UIRecommend",UIBase)

function UIRecommend:onInit()
	self.csbPath = "res/ccs/UIRecommend.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_reward_title")
	g_seekWidgetByName(self._root,"Text_close")
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_reward_item = g_seekWidgetByName(self._root,"Panel_reward_item")

	self:updateDraw()
end

function UIRecommend:updateDraw( ... )
	for i,v in ipairs(g_tabSrc("TAB_Recommend")) do
		local Panel_reward_item = self.Panel_reward_item:clone()
		
		self.ListView_reward:pushBackCustomItem(Panel_reward_item)
	end
end

return UIRecommend