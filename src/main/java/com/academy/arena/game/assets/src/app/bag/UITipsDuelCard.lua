local UITipsDuelCard = class('UITipsDuelCard', UIBase)

function UITipsDuelCard:onInit()
	self.csbPath = "res/ccs/UITipsDuelCard.csb"
	self:createNode()
end

return UITipsDuelCard