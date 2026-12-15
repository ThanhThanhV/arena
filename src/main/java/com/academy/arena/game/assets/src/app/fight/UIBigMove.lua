local UIBigMove = class('UIBigMove', UIBase)

function UIBigMove:onInit()
	self.csbPath = 'res/ccs/UIBigMove.csb'
	self:createNode()

end

function UIBigMove:showBigheroByid(PictureID, timescale,position)
	if not self:isVisible() then
		local effect55 = GameEffect:create(self,4, 55)
		effect55:setAnimation(0,"animation",false)
		effect55:setPosition(cc.p(520, 0))
		effect55:setTimeScale(timescale)
		effect55:addTo(self.nodes.Panel_effect_up)

		local effect56 = GameEffect:create(self,4, 56)
		effect56:setAnimation(0,"animation",false)
		effect56:setPosition(cc.p(520, 0))
		effect56:setTimeScale(timescale)
		effect56:addTo(self.nodes.Panel_effect_down)

		g_loadTextureByCode(self.nodes.Image_hero_icon, "res/icon/BigMove/bigmove_".. PictureID ..".png",self)

		self._actions:play('animation0', false)
		self:show()
	end
end

function UIBigMove:actionsCallBackEventBase(frame)
	if frame:getEvent() == 'hide' then
		self:hide()
	end
end

return UIBigMove