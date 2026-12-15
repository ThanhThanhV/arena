local UIMyHeroHelpUpSuc = class("UIMyHeroHelpUpSuc",UIBase)

function UIMyHeroHelpUpSuc:onInit( ... )
	self.csbPath = "res/ccs/UIMyHeroHelpUpSuc.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level)

	local lastData = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level - 1)

	self.nodes.Text_before:setString(lastData.s_Name)
	self.nodes.Text_after:setString(data.s_Name)
	local heroLvUp  = GameEffect.createEffect(self,4,234,nil,nil,false,false)
	heroLvUp:addTo(self.nodes.Panel_advup_effect)
	heroLvUp:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2,self.nodes.Panel_advup_effect:getContentSize().height/2)
	heroLvUp:setAnimation(0,"animation",false)
	if lastData.ModelID ~= data.ModelID then
		local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,function (  )
			local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
			effect:addTo(self.nodes.Panel_help_effect)
			effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
			effect:setAnimation(0,"holdon",true)
			effect:setScale(0.5)	
		end,false,false)
		effect:addTo(self.nodes.Panel_help_effect)
		effect:setScale(0.5)
		effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
		effect:setAnimation(0,"in",false)	
	else
		local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
		effect:addTo(self.nodes.Panel_help_effect)
		effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
		effect:setAnimation(0,"holdon",true)	
		effect:setScale(0.5)
	end	
	
	local skill = Skill:create({skillId =data.u_Skill1[2],isHide = false,isLock = 0})
	self.nodes.Panel_skill:addChild(skill)

	 local effect = GameEffect.createEffect(self,4,133,nil,nil,false)
    effect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2,self.nodes.Panel_advup_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_advup_effect)

    self.nodes.Image_new:setLocalZOrder(1000)
    if supportVehicleCache.info.reform_level > 2 then
    	self.nodes.Image_new:hide()
    end	


end

return UIMyHeroHelpUpSuc