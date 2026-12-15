local UIMyHeroNextUp = class("UIMyHeroNextUp",UIBase)

function UIMyHeroNextUp:onInit()
	self.csbPath = "res/ccs/UIMyHeroNextUp.csb"
	self:createNode()
	self.lastHeroData = self._args.lastHeroData
	self.newHeroData = self._args.newHeroData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	-- self.Image_arrow_3 = g_seekWidgetByName(self._root,"Image_arrow_3"):hide()
	self.Panel_starup_effect = g_seekWidgetByName(self._root,"Panel_starup_effect")
	self.effect = GameEffect.createEffect(self,4,253,nil,nil,false)
	self.effect:setPosition(self.Panel_starup_effect:getContentSize().width/2,self.Panel_starup_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation",false)
	self.effect:addTo(self.Panel_starup_effect)


	self.Panel_hero_now = g_seekWidgetByName(self._root,"Panel_hero_now")
	self.Panel_hero_next = g_seekWidgetByName(self._root,"Panel_hero_next")
	if self.newHeroData.configid == 61503 then
		self.isChangepng = true
		self.nodes.Image_next_skill_2:loadTexture('common_402.png',1)
	end

	local item = G_ItemAll:icon({configid = self.lastHeroData.configid,netData = self.lastHeroData})
	self.Panel_hero_now:addChild(item)
	local item = G_ItemAll:icon({configid = self.newHeroData.configid,netData = self.newHeroData})
	self.Panel_hero_next:addChild(item)

	g_seekWidgetByName(self._root,"Text_fight_name")

	g_seekWidgetByName(self._root,"Text_fight_now"):setString(self.lastHeroData.fight)
	g_seekWidgetByName(self._root,"Text_fight_next"):setString(self.newHeroData.fight)


	self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")

	local attTypes = {
		18,
		19,
		20,
		21
	}
	for i,v in ipairs(attTypes) do
		local Panel_att = self.Panel_att:clone()
		local Text_att = g_seekWidgetByName(Panel_att,"Text_att")
		local Text_att_now = g_seekWidgetByName(Panel_att,"Text_att_now")
		local Text_att_next = g_seekWidgetByName(Panel_att,"Text_att_next")
		local Image_icon = g_seekWidgetByName(Panel_att,"Image_att_icon")

		local attData = g_tab("TAB_Attribute",v)
        g_loadTextureByCode(Image_icon,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
		Text_att:setString(attData.s_Describe)
		print("HeroCache.getHeroAttValue(self.lastHeroData,v)",v,HeroCache.getHeroAttValue(self.lastHeroData,v))
		Text_att_now:setString(HeroCache.getHeroAttValue(self.lastHeroData,v))
		Text_att_next:setString(HeroCache.getHeroAttValue(self.newHeroData,v))
		self.ListView_att:pushBackCustomItem(Panel_att)
	end
	self.nodes.Text_des_2:hide()

	local data = LocalData.getElevateStarInfo(self.newHeroData.configid,self.newHeroData.star)
	
	for i=1,2 do
		local skill = g_seekWidgetByName(self._root,"Image_next_skill_"..i):hide()
		if data.u_Rune[i] then
			skill:show()
			self.nodes.Text_des_2:hide()
		end	
	end
	if #data.u_Rune ==1 then
		g_seekWidgetByName(self._root,"Image_next_skill_1"):setPositionX(360)
	end	
	-- self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
	-- self.Text_no_change = g_seekWidgetByName(self._root,"Text_no_change")
	-- self.Panel_skill_allup = g_seekWidgetByName(self._root,"Panel_skill_allup")
	-- self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")

	-- self.Panel_skill_item = g_seekWidgetByName(self._root,"Panel_skill_item")

	
end

function UIMyHeroNextUp:closeUI()
	self:releaseChildren()
	self:close()
end

function UIMyHeroNextUp:releaseChildren()
    if self.effect then
        self.effect:destroy()
        self.effect = nil
    end
end


return UIMyHeroNextUp