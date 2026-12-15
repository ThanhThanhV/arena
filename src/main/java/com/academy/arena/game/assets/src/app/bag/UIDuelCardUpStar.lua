local UIDuelCardUpStar = class('UIDuelCardUpStar', UIBase)

function UIDuelCardUpStar:onInit()
	self.csbPath = "res/ccs/UIDuelCardUpStar.csb"
	self:createNode()
end

return UIDuelCardUpStar