local UIExpedWin = class("UIExpedWin",UIBase)

function UIExpedWin:onInit()
    self.csbPath = 'res/ccs/UIExpedWin.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_data, function()
    	g_openDlgWithName("UIFightData",DlgManager._tips,{
    		notes = self._args.battleData.notes,
    		leftName = self._args.leftName,
    		rightName = self._args.rightName,
    		battledata = self._args.battleData
    	})
    	self:close()
	end)
	-- local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
 --    effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
 --    effect:setAnimation(0,"animation_2",false)
 --    effect:addTo(self.nodes.Panel_effect)
end

return UIExpedWin