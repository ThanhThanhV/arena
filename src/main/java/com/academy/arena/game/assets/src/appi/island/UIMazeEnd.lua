local UIMazeEnd = class("UIMazeEnd",UIBase)

function UIMazeEnd:onInit()
	self.csbPath = 'res/ccs/UIMazeEnd.csb'
	self:createNode()
	AudioUtils.playEffect('win')

    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

    self.nodes.Panel_win_effect:removeAllChildren()
    local effect = GameEffect.createEffect(self,4,59, nil, nil, false, false)
    effect:setPosition(cc.p(self.nodes.Panel_win_effect:getContentSize().width / 2,self.nodes.Panel_win_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_win_effect)
end

return UIMazeEnd