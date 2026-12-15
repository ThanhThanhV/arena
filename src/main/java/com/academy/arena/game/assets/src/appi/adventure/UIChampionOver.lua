local UIChampionOver = class("UIChampionOver",UIBase)

function UIChampionOver:onInit()
	self.csbPath = "res/ccs/UIChampionOver.csb"
	self:createNode()

	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_over")

	self.Button_over = g_seekWidgetByName(self._root,"Button_over",handler(self,self.close))
	self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
	AudioUtils.playEffect("ui_getgoodsmall")

	self.Panel_win_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4,59, nil, nil, false, false)
    effect:setPosition(cc.p(self.Panel_win_effect:getContentSize().width / 2,self.Panel_win_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.Panel_win_effect)

end

return UIChampionOver