local UILoginNotice = class('UILoginNotice', UIBase)

function UILoginNotice:onInit()
	self.csbPath = 'res/ccs/UILoginNotice.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.close))
end

return UILoginNotice