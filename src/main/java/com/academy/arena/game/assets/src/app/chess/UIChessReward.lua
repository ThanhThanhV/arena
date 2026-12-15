local UIChessReward = class("UIChessReward",UIBase)

function UIChessReward:onInit()
	self.csbPath = "res/ccs/UIChessReward.csb"
	self:createNode()
end

return UIChessReward