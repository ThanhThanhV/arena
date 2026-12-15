local UICallShow = class("UICallShow",UIBase)

function UICallShow:onInit()
    self.csbPath = "res/ccs/UICallShow.csb"
    self:createNode()
    self.heroconfigIds = self._args.heroconfigIds
    self.callType = self._args.callType or 3 --1 单抽 2 十连 3 直接调用
    self.callIndex = self._args.callIndex -- 1普通抽 2高级抽 3 有情抽 4没有抽
    if self.callType == 3 then
		self.newHeroIds = self.heroconfigIds
	end
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    self.Panel_hero_info = g_seekWidgetByName(self._root,"Panel_hero_info"):hide()
    self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
    self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
    self.Image_race = g_seekWidgetByName(self._root,"Image_race")
    self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
    self.Image_type = g_seekWidgetByName(self._root,"Image_type")
    self.Panel_star = g_seekWidgetByName(self._root,"Panel_star")
    self.Image_new = g_seekWidgetByName(self._root,"Image_new")
    self.Image_big_bg = g_seekWidgetByName(self._root,"Image_big_bg")
    self.Panel_hero_black = g_seekWidgetByName(self._root,"Panel_hero_black"):hide()
    self.Panel_skills = {}
    for i=1,4 do
    	self.Panel_skills[i] = g_seekWidgetByName(self._root,"Panel_skill_"..i)
    end
    if self.callType == 3 then
    	self:drawHero()
    else
    	self:drawEffect()
    end
end

function UICallShow:drawEffect( ... )
	local effect = GameEffect.createEffect(self,4,83,nil,handler(self,self.endFunc))
	effect:setAnimation(0,"animation_1",false)
	effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,self.Panel_hero_effect:getContentSize().height/2)
	effect:addTo(self.Panel_hero_effect)
end

function UICallShow:endFunc( ... )
	local effect = GameEffect.createEffect(self,4,83,nil,handler(self,self.endFunc2))
	effect:setAnimation(0,"animation_2",false)
	effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,self.Panel_hero_effect:getContentSize().height/2)
	effect:addTo(self.Panel_hero_effect)
end

function UICallShow:endFunc2( ... )
	self.Panel_hero_black:show()
	if self.callType == 1 then
		local effect = GameEffect.createEffect(self,4,103,nil,handler(self,self.endFunc3))
		effect:setAnimation(0,"animation",false)
		effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,self.Panel_hero_effect:getContentSize().height/2)
		effect:addTo(self.Panel_hero_effect)
	elseif self.callType == 2 then
		local effect = GameEffect.createEffect(self,4,102,nil,handler(self,self.endFunc3))
		effect:setAnimation(0,"animation",false)
		effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,self.Panel_hero_effect:getContentSize().height/2)
		effect:addTo(self.Panel_hero_effect)
	end
end

function UICallShow:endFunc3( ... )
	self.newHeroIds = {}
	dump(self.heroconfigIds)
	for i,v in ipairs(self.heroconfigIds) do
		local isnotnew = false
	    for i,hero in ipairs(HeroCache.heroInfo) do
	        if hero.configid == v then
	        	isnotnew = true
	        	break
	        end
	    end
    	local InitialStar = g_tab("TAB_Hero",v,"InitialStar")
	    if not isnotnew or InitialStar >= 5 then
	    	table.insert(self.newHeroIds,v)
	    end
	end
	dump(self.newHeroIds,"self.newHeroIds")
	if #self.newHeroIds == 0 then
		self:hide()
		-- g_openDlgWithName("UIObtainNew",nil,{self.heroconfigIds})
		self:openRewardShow()
	else
		self:drawHero()
	end
end

function UICallShow:drawHero(index)
	self.Panel_hero_info:show()
	self.Panel_hero_effect:hide()
	self.index = self.index or 1
	local configid = self.newHeroIds[self.index]
	print("configid:",configid)
	self.data = g_tab("TAB_Hero",configid)
	print("self.data:",self.data)
    local PictureID = LocalData.starModel[configid][self.data.InitialStar].PictureID

	self.Image_race:loadTexture("common_"..(self.data.HeroRace+32)..".png","1")
	self.Text_hero_name:setString(self.data.s_Name)
    self.Image_type:loadTexture("common_"..(self.data.HeroType + 27)..".png",1)
    g_loadTextureByCode(self.Image_big_bg,"res/images/UIMyHero/myhero_bg_"..self.data.HeroRace..".png",self)

    local effect  = GameEffect.createEffect(self,5,PictureID,nil,nil,false)
	self.Panel_hero_show:removeAllChildren()
	effect:setPosition(self.Panel_hero_show:getContentSize().width/2,self.Panel_hero_show:getContentSize().height/2)
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.Panel_hero_show)
	local len = string.utf8len(self.data.s_Name)
	print("======self.Text_hero_name:getContentSize().height===",self.Text_hero_name:getContentSize().height)
	self.Image_type:setPositionY(self.Text_hero_name:getPositionY() - (self.Text_hero_name:getFontSize()+6) *len)

    local isnotnew = false
    for i,hero in ipairs(HeroCache.heroInfo) do
        if hero.configid == configid then
        	isnotnew = true
        	break
        end
    end
	if isnotnew then
		self.Image_new:hide()
	else
		self.Image_new:show()
	end
	for i=1,5 do
		local Image_star = g_seekWidgetByName(self.Panel_star,"Image_star_"..i)
		Image_star:loadTexture("star_1.png",1)
		if self.data.InitialStar >= i then
			Image_star:show()
		else
			Image_star:hide()
		end
	end	

	for i,v in ipairs(self.Panel_skills) do
		local skillid = self.data.u_SkillID[i]
		if skillid then
			local skillInfo = LocalData.skillModel[skillid][1]
	        local icon = skillInfo.Icon
	        local Quality = skillInfo.Quality
	        local Image_skill_icon = g_seekWidgetByName(v,"Image_skill_icon")
	        g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
				g_openDlgWithName("UITipsSkill",DlgManager._border,{skillid,1,1})
			end)
			v:show()
		else
			v:hide()
		end
	end


	self.index = self.index + 1
end

function UICallShow:openRewardShow( ... )
    g_openDlgWithName("UIObtainNew",nil,{heroconfigIds = self.heroconfigIds,callType = self.callType,callIndex = self.callIndex})
end

function UICallShow:closeUI( ... )
	if self.callType == 3 then
		self:close()
		return
	end
	if self.newHeroIds[self.index] then
		self:drawHero(self.index)
		return 
	end
	self:openRewardShow()
	self:close()
end

return UICallShow