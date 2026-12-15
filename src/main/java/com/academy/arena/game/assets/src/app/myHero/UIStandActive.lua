local UIStandActive = class("UIStandActive",UIBase)

function UIStandActive:onInit()
	self.csbPath = "res/ccs/UIStandActive.csb"
	self:createNode()
	self.standData = self._args.standData 
	self._actions:play("animation0",false)
	self:drawUI()
end

function UIStandActive:drawUI()
	-- local RoleShapesID = LocalData.getHeroBaseInfo(self._args.heroData.configid, g_tab("TAB_Hero",self._args.heroData.configid, 'InitialStar')).RoleShapesID
	-- self.nodes.Panel_effect:stopAllActions()
	-- self.nodes.Panel_effect:removeAllChildren()
	-- local standEffect = GameEffect.createEffect(self,0, RoleShapesID, nil, nil, false, true)
   	-- standEffect:setScale(0.45)
   	-- standEffect:setPosition(self.nodes.Panel_effect:getContentSize().width / 2, -50)
   	-- standEffect:addTo(self.nodes.Panel_effect)
   	-- standEffect:setAnimation(0, 'holdon', true)
   	g_loadTextureByCode(self.nodes.Image_disk_5,"res/icon/Item/item_"..self.standData.Icon..".png",self)
end

function UIStandActive:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()
	if eventName == "begin" then
		self.nodes.Panel_effect:removeAllChildren()
		self.nodes.Panel_effect:stopAllActions()
		local effect = GameEffect.createEffect(self,4,265,nil,function()
			self:hide()
			g_openDlgWithName("UIStandActivate",nil,{standData = self.standData,heroData = self._args.heroData})
		end,false)
	    effect:setPosition(self.standData.u_Pos[1],self.standData.u_Pos[2])
	    effect:setAnimation(0,"animation",false)
	    effect:addTo(self.nodes.Panel_effect)
	    effect:setTimeScale(0.5)
	  elseif eventName == "close" then
	  	
	end
end

return UIStandActive