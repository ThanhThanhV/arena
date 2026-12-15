local UIActivitySupportOver = class("UIActivitySupportOver",UIBase)

function UIActivitySupportOver:onInit( ... )
    self.csbPath = 'res/ccs/UIActivitySupportOver.csb'
	self:createNode()
    g_seekWidgetByName(self._root,"Button_over",handler(self,self.close))

    local effect = GameEffect.createEffect(self,4,147,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_win_effect)
end

return UIActivitySupportOver