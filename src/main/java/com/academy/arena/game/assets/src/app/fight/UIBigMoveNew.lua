local UIBigMoveNew = class('UIBigMoveNew', UIBase)

function UIBigMoveNew:onInit()
	self.csbPath = 'res/ccs/UIBigMoveNew.csb'
	self:createNode()

end

function UIBigMoveNew:showBigheroByid(PictureID, timescale, isFlipX, callFunc)
	if not self:isVisible() then
		self.callFunc = callFunc
		if isFlipX == 1 then
			self.nodes.Panel_hero_show:show()
			self.nodes.Panel_enemy_show:hide()
			g_loadTextureByCode(g_seekWidgetByName(self.nodes.Panel_hero_show, 'Image_hero_icon'), "res/icon/BigMove/bigmove_".. PictureID ..".png",self)
		else
			self.nodes.Panel_hero_show:hide()
			self.nodes.Panel_enemy_show:show()
			g_loadTextureByCode(g_seekWidgetByName(self.nodes.Panel_enemy_show, 'Image_hero_icon'), "res/icon/BigMove/bigmove_".. PictureID ..".png",self)
		end

		self._actions:play('animation0', false)
		self:show()
	end
end

function UIBigMoveNew:actionsCallBackEventBase(frame)
	if frame:getEvent() == 'hide' then
		self:hide()
		if self.callFunc then
			self:callFunc()
		end
	end
end

return UIBigMoveNew