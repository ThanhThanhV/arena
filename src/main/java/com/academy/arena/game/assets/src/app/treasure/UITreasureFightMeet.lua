local UITreasureFightMeet = class('UITreasureFightMeet', UIBase)

function UITreasureFightMeet:onInit()
	self.csbPath = 'res/ccs/UITreasureFightMeet.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
end

return UITreasureFightMeet