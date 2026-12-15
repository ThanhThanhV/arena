local UIBagSellTreasure = class('UIBagSellTreasure', UIBase)

function UIBagSellTreasure:onInit()
	self.csbPath = 'res/ccs/UIBagSellTreasure.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_5.png",self)
end

return UIBagSellTreasure