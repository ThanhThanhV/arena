local UIDuelCardIdentifyOpen = class('UIDuelCardIdentifyOpen', UIBase)

function UIDuelCardIdentifyOpen:onInit()
	self.csbPath = "res/ccs/UIDuelCardIdentifyOpen.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_action, handler(self, self.close))
	self.nodes.Text_seat:setString(self._args.des)

	local effect = GameEffect.createEffect(self,4,196,nil, function()
		local eft = GameEffect.createEffect(self,4,196,nil,nil,false,true)
		eft:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, 0))
	    eft:setAnimation(0,"open_"..(self._args.index +2),true)
	    eft:addTo(self.nodes.Panel_effect)
	end) 
    effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, 0))
    effect:setAnimation(0,"open_"..self._args.index,false)
    effect:addTo(self.nodes.Panel_effect)
end

return UIDuelCardIdentifyOpen