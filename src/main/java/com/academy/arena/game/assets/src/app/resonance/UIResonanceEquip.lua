local UIResonanceEquip = class("UIResonanceEquip",UIBase)

function UIResonanceEquip:onInit()
	self.csbPath = 'res/ccs/UIResonanceEquip.csb'
	self:createNode()

	self.lastHeroData = self._args.lastHeroData
	self.newHeroData = self._args.newHeroData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	g_seekWidgetByName(self._root,"Text_zhanli_num_1"):setString(self.lastHeroData.fight)
	g_seekWidgetByName(self._root,"Text_zhanli_num_2"):setString(self.newHeroData.fight)


	local Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
	local modelid = LocalData.getHeroBaseInfo(self.lastHeroData.configid,self.lastHeroData.star).RoleShapesID
	if self.lastHeroData.skinid > 0 then
		modelid = modelid..g_tab('TAB_Skin', self.lastHeroData.skinid, 's_ModelId')
		local effect = GameEffect.createEffect(self,0, modelid, nil, nil, false, true)
	    effect:setScale(0.3)
	    effect:setPosition(cc.p(Panel_hero_effect:getContentSize().width / 2, 0))
	    effect:setAnimation(0,"holdon",true)
	    effect:addTo(Panel_hero_effect)	
	else
		local effect = GameEffect.createEffect(self,0, g_Modelid(modelid), nil, nil, false, true)
	    effect:setScale(0.3)
	    effect:setPosition(cc.p(Panel_hero_effect:getContentSize().width / 2, 0))
	    effect:setAnimation(0,"holdon",true)
	    effect:addTo(Panel_hero_effect)	
	end	

	
	local attTypes = {
		18,
		19,
		20,
		21
	}
	for i,v in ipairs(attTypes) do
		local Panel_att = self.nodes["Panel_att_"..i]
		local Image_skill_later = self.nodes["Image_skill_later_"..i]
		local Text_att = g_seekWidgetByName(Panel_att,"Text_basic_name")
		local Text_att_now = g_seekWidgetByName(Image_skill_later,"Text_before")
		local Text_att_next = g_seekWidgetByName(Image_skill_later,"Text_after")
		local Image_icon = g_seekWidgetByName(Panel_att,"Image_att_type")

		local attData = g_tab("TAB_Attribute",v)
        g_loadTextureByCode(Image_icon,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
		Text_att:setString(attData.s_Describe)
		Text_att_now:setString(HeroCache.getHeroAttValue(self.lastHeroData,v))
		Text_att_next:setString(HeroCache.getHeroAttValue(self.newHeroData,v))
	end
end

return UIResonanceEquip