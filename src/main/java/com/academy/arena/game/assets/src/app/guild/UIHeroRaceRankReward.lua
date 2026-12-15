local UIGuildBossReward = class("UIGuildBossReward", UIBase)

function UIGuildBossReward:onInit()
	self.csbPath = 'res/ccs/UIGuildBossReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
end

return UIGuildBossReward