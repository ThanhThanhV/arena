local UIStandActivate = class("UIStandActivate",UIBase)

function UIStandActivate:onInit()
	self.csbPath = "res/ccs/UIStandActivate.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.standData = self._args.standData
	self.nodes.Text_name:setString(self.standData.s_Name)
	local effect = GameEffect.createEffect(self,4,260,nil,nil,false)
    effect:setPosition(self.nodes.Panel_up_effect:getContentSize().width/2,self.nodes.Panel_up_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_up_effect)
	local str = string.format(g_getStrById(4344),g_tab("TAB_Hero",self._args.heroData.configid,"s_Name"),self.standData.s_Name)
	g_createRichLabelByCopy(self.nodes.Text_herosuccess,str)
	self:drawEffect()
end

function UIStandActivate:drawEffect()
	self.nodes.Panel_hero_effect:stopAllActions()
	self.nodes.Panel_hero_effect:removeAllChildren()
	local standEffect = GameEffect.createEffect(self,1, self.standData.Hero, nil, nil, false, true)
   	standEffect:setScale(0.45)
   	standEffect:setPosition(self.nodes.Panel_hero_effect:getContentSize().width / 2, -50)
   	standEffect:addTo(self.nodes.Panel_hero_effect)
   	standEffect:setAnimation(0, 'holdon', true)
   	AudioUtils.playEffect('ui_getgoodsmall')

end

function UIStandActivate:closeUI()
	g_closeDlgWithName("UIStandActive")
	self:close()
end


return UIStandActivate