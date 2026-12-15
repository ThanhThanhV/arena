
local UIMyHeroStarUP = class("UIMyHeroStarUP",UIBase)

function UIMyHeroStarUP:onInit()
	self.csbPath = "res/ccs/UIMyHeroStarUP.csb"
	self:createNode()
	self.lastHeroData = self._args.lastHeroData
	self.newHeroData = self._args.newHeroData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Image_arrow_3 = g_seekWidgetByName(self._root,"Image_arrow_3"):hide()
	self.Panel_starup_effect = g_seekWidgetByName(self._root,"Panel_starup_effect")
	self.effect = GameEffect.createEffect(self,4,10,nil,nil,false)
	self.effect:setPosition(self.Panel_starup_effect:getContentSize().width/2,self.Panel_starup_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation_1",false)
	self.effect:addTo(self.Panel_starup_effect)


	self.Panel_hero_now = g_seekWidgetByName(self._root,"Panel_hero_now")
	self.Panel_hero_next = g_seekWidgetByName(self._root,"Panel_hero_next")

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

	self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
	self.Text_no_change = g_seekWidgetByName(self._root,"Text_no_change")
	self.Panel_skill_allup = g_seekWidgetByName(self._root,"Panel_skill_allup")
	self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")

	self.Panel_skill_item = g_seekWidgetByName(self._root,"Panel_skill_item")

	local datas = self:getSkillUp()
	print("#",#datas)
	dump(datas)
	if #datas == 0 then
		self.Text_no_change:show()
		self.Image_arrow_3:hide()
		self.Panel_skill_allup:hide()
		self.Panel_skill:hide()
		self.Text_des_2:hide()
	elseif #datas == 4 then
		self.Panel_skill:hide()
		self.Text_des_2:show()
		self.Image_arrow_3:show()
		self.Text_no_change:hide()
		self.Panel_skill_allup:show()

		for i,v in ipairs(datas) do
			local Panel_skill_up = g_seekWidgetByName(self.Panel_skill_allup,"Panel_skill_up_"..i)
			local localHeroData = g_tab("TAB_Hero",self.newHeroData.configid)
			if i <= #localHeroData.u_SkillID then
				local Panel_skill_item = self.Panel_skill_item:clone()
				Panel_skill_item:setPosition(0,0)
				Panel_skill_up:addChild(Panel_skill_item)
				
				local Image_bg = g_seekWidgetByName(Panel_skill_item,"Image_bg")
				local Image_icon = g_seekWidgetByName(Panel_skill_item,"Image_icon")
				local Text_lv = g_seekWidgetByName(Panel_skill_item,"Text_lv")
				
				local skillGroupId = localHeroData.u_SkillID[v.index]
				local skillInfo = LocalData.skillModel[skillGroupId][v._next]
				local icon = skillInfo.Icon
				local Quality = skillInfo.Quality
				g_loadTextureByCode(Image_icon,"res/icon/Skill/skill_"..icon ..".png",self)
				Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
				Text_lv:setString(v._next)
				Panel_skill_up:show()
			else
				Panel_skill_up:hide()
			end
		end
	elseif #datas == 1 then
		self.Panel_skill_allup:hide()
		self.Text_des_2:show()
		self.Text_no_change:hide()
		self.Image_arrow_3:show()
		self.Panel_skill:show()

		local Panel_skill_now = g_seekWidgetByName(self._root,"Panel_skill_now",handler(self,self.openSkill))
		local Panel_skill_item1 = self.Panel_skill_item:clone()
		Panel_skill_item1:setPosition(0,0)
		Panel_skill_now:addChild(Panel_skill_item1)
		
		local Image_bg = g_seekWidgetByName(Panel_skill_item1,"Image_bg")
		local Image_icon = g_seekWidgetByName(Panel_skill_item1,"Image_icon")
		local Text_lv = g_seekWidgetByName(Panel_skill_item1,"Text_lv")
		
		local localHeroData = g_tab("TAB_Hero",self.newHeroData.configid)
		local skillGroupId = localHeroData.u_SkillID[datas[1].index]
		Panel_skill_now.skillGroupId = skillGroupId
		local skillInfo = LocalData.skillModel[skillGroupId][datas[1]._next]
		local icon = skillInfo.Icon
		local Quality = skillInfo.Quality
		g_loadTextureByCode(Image_icon,"res/icon/Skill/skill_"..icon ..".png",self)
		Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
		Text_lv:setString(datas[1]._now)
		Panel_skill_now.nowLv = datas[1]._now
		Panel_skill_now.lock = 1
		local Panel_skill_next = g_seekWidgetByName(self._root,"Panel_skill_next",handler(self,self.openSkill))
		local Panel_skill_item2 = self.Panel_skill_item:clone()
		Panel_skill_item2:setPosition(0,0)
		Panel_skill_next:addChild(Panel_skill_item2)

		local Image_bg = g_seekWidgetByName(Panel_skill_item2,"Image_bg")
		local Image_icon = g_seekWidgetByName(Panel_skill_item2,"Image_icon")
		local Text_lv = g_seekWidgetByName(Panel_skill_item2,"Text_lv")
		local localHeroData = g_tab("TAB_Hero",self.newHeroData.configid)
		local skillGroupId = localHeroData.u_SkillID[datas[1].index]
		Panel_skill_next.skillGroupId = skillGroupId
		local skillInfo = LocalData.skillModel[skillGroupId][datas[1]._next]
		local icon = skillInfo.Icon
		local Quality = skillInfo.Quality
		g_loadTextureByCode(Image_icon,"res/icon/Skill/skill_"..icon ..".png",self)
		Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
		Text_lv:setString(datas[1]._next)
		Panel_skill_next.nowLv = datas[1]._next
		Panel_skill_next.lock = 1
	end
end

function UIMyHeroStarUP:closeUI()
	self:releaseChildren()
	self:close()
end

function UIMyHeroStarUP:releaseChildren()
    if self.effect then
        self.effect:destroy()
        self.effect = nil
    end
    g_realease_heroup_uieffect()
end

function UIMyHeroStarUP:openSkill(sender)
	g_openDlgWithName("UITipsSkill",nil,{sender.skillGroupId,sender.nowLv,sender.lock})
end

function UIMyHeroStarUP:getSkillUp()
	local localHeroData = g_tab("TAB_Hero",self.lastHeroData.configid)
	local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.lastHeroData.star)
	local nextStarData = LocalData.getElevateStarInfo(localHeroData.StarID,self.newHeroData.star)


	local datas = {}
	for i,v in ipairs(nextStarData.u_Unlock) do
		for k,m in ipairs(nowStarData.u_Unlock) do
			if m[1]	== v[1] then
				if v[2] > m[2] then
					local data = {
						index = k,
						_now = m[2],
						_next = v[2]
					}
					table.insert(datas,data)
				end
			end
		end
	end
	-- dump(datas)
	return datas
end

return UIMyHeroStarUP