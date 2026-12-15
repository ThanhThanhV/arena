local UIDuelRecharge = class('UIDuelRecharge', UIBase)

function UIDuelRecharge:onInit()
	self.csbPath = "res/ccs/UIDuelRecharge.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_go, function()
		self:close()
		g_openUIBySouceType(103)
	end)
	if RechargeCache.dueldisk then
		self.nodes.Text_go:setString(g_getStrById(690))
		g_gray(self.nodes.Button_go)
	end
end

return UIDuelRecharge