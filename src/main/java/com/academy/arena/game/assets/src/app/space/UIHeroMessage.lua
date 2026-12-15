local UIHeroMessage = class("UIHeroMessage",UIBase)

function UIHeroMessage:onInit()
    self.csbPath = "res/ccs/UIHeroMessage.csb"
    self:createNode()
    if GAME_NAME == "xiyou" then
        self._root:hide()
    end
    print(debug.traceback())
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_102 = g_seekWidgetByName(self._root,"Panel_102")
    self.data = self._args.heroData
    -- self.nextLvData = LocalData.getElevateStarInfo(self.data.StarID,self.data.StarLevel )
    dump(self.data)
    self.hero = nil
    local nitem
    if self.data.StarID then
        self.hero = g_tab("TAB_Hero",self.data.StarID)
        self.data.star = self.data.StarLevel
        nitem = G_ItemAll:icon({configid = self.data.StarID,netData = self.data})
    else
        self.hero = g_tab("TAB_Hero",self.data.HeroId)
        self.data.star = self.data.Star
        nitem = G_ItemAll:icon({configid = self.data.HeroId,netData = self.data})    
    end
    self.nodes.Text_aptitude_num:setString(self.hero.s_ShowQuality)

    if not self.data.Level then
        self.data.Level = 145
    end
    self.Panel_102:addChild(nitem)
    self.nodes.Text_base:setString(g_getStrById(250))
    self.att = {}

    for i=2,5 do
        local att = g_seekWidgetByName(self._root,"Panel_att_"..i)
        local Image_att_icon = g_seekWidgetByName(att,"Image_att_icon")
        local Text_att_name = g_seekWidgetByName(att,"Text_att_name")
        local Text_att_num = g_seekWidgetByName(att,"Text_att_num")

        local att = g_tab("TAB_Attribute",i)
        local match = false
        if self.data.attribute then
            for k,p in ipairs(self.data.attribute) do
                if p[1] == i+16 then
                    Text_att_num:setString(p[2])
                    Text_att_name:setString(att.s_Describe)
                    g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
                end    
            end    
        else
            for k,p in ipairs(self.data.u_Attribute) do
                if p[1] == i+16 then
                    Text_att_num:setString(p[2])
                    Text_att_name:setString(att.s_Describe)
                    g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
                end    
            end        
        end
       
        table.insert( self.att,att )
    end
    self.HeroTypes = {
		"common_28.png",
		"common_29.png",
		"common_30.png",
		"common_31.png",
	}
    self.Text_culture_power = g_seekWidgetByName(self._root,"Text_culture_power")

    local tab = self.hero
    local eleStarTab = self.data
    self.starMod = nil
    if self.data.StarID then
        self.starMod = LocalData.getHeroBaseInfo(self.data.StarID,self.data.StarLevel)

    else
        self.starMod = LocalData.getHeroBaseInfo(self.data.HeroId,self.data.Star)

    end
    self.Text_culture_power:setString((function() --战力计算
        local power = 0
        local tabHero = tab
        local tabStrmod = self.starMod
        local tabElestar = eleStarTab
        for i,v in ipairs(tabStrmod.u_Attribute) do --图鉴属性
            local _int_attr = v[1]
            local _int_value = v[2]
            if _int_attr == 105 then --105命中-100% 102暴击-150%
                _int_value = -(_int_value - 10000) * 100 / 100
            elseif _int_attr == 106 then
                _int_value = _int_value - 15000
            elseif int_attr == 102 then
                _int_value = -_int_value * 150 / 100
            end
            power = power + _int_value * g_tab('TAB_Attribute', _int_attr, 'f_FightValue')
        end
        return math.floor(power)
    end)())
    if self._args.isreal then
        self.Text_culture_power:setString(self._args.realpower)
    end
    self.Image_culture_attribute = g_seekWidgetByName(self._root,"Image_culture_attribute")
    self.Image_culture_attribute:loadTexture(self.HeroTypes[self.hero.HeroType],1)
    self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
    self.Text_hero_name:setString(self.hero.s_Name)
    self.Button_culture_mark = g_seekWidgetByName(self._root,"Button_culture_mark",handler(self,self.mark)):hide()
    self.skill = {}
    for i=1,4 do
        local skill = g_seekWidgetByName(self._root,"Image_skill_bg_"..i):hide()
        table.insert( self.skill,skill )
        
    end

    for i,v in ipairs(self.hero.u_SkillID) do
        self.skill[i]:show()
        local skillNetInfo = v
		local Image_skill_icon = g_seekWidgetByName(self.skill[i],"Image_skill_icon")
        g_disGray(self.skill[i])
		g_disGray(Image_skill_icon)
		-- if v and v ~= 0 and skillNetInfo then
			local nowLv = 1
			if self.data.Level >145 then
                nowLv = 3
            elseif  self.data.Level >100 and self.data.Level <=145 then
                nowLv = 2
            end
            if self._args.isreal then
                for _i,_v in ipairs(g_tabSrc("TAB_ElevateStar")) do
                    if _v.StarID == self.data.HeroId and _v.StarLevel == self.data.star then
                        nowLv = _v.u_Unlock[i][2]
                    end
                end
            end
			local skillGroupId = v
			local skillInfo = LocalData.skillModel[skillGroupId][nowLv]
			local icon = skillInfo.Icon
			local Quality = skillInfo.Quality
			local Text_skill_lv = g_seekWidgetByName(self.skill[i],"Text_skill_lv")
			g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
                -- 自选礼包tips-tips-tips
                if #DlgManager[DlgManager._tips]:getChildren() > 0 then
                    g_openDlgWithName("UITipsSkill",DlgManager._tips,{skillGroupId,nowLv,1},9999)
                elseif #DlgManager[DlgManager._border]:getChildren() > 0 then
                    g_openDlgWithName("UITipsSkill",DlgManager._border,{skillGroupId,nowLv,1},9999)
                else
				    g_openDlgWithName("UITipsSkill",nil,{skillGroupId,nowLv,1})
                end
			end)
			self.skill[i]:loadTexture("quality_bg_" .. Quality .. ".png",1)
			Text_skill_lv:setString(nowLv)
		-- else
		-- 	skill:hide()
		-- end
    end
    self.Text_advanced_des = g_seekWidgetByName(self._root,"Text_advanced_des"):setString(g_getStrById(21))
    self.step = {}
    self.step_bg = {}
    -- if self.data.star == 4 then
    --     g_seekWidgetByName(self._root,"Image_step_".. 6):hide()
    --     g_seekWidgetByName(self._root,"Image_step_bg_".. 6):hide()
    -- end
    for i=1,6 do
        local step = g_seekWidgetByName(self._root,"Image_step_"..i)
        local step_bg = g_seekWidgetByName(self._root,"Image_step_bg_"..i)
        if self.data.star <i then
            step:hide()
            step_bg:hide()
        end
        table.insert( self.step,step )
        table.insert( self.step_bg,step_bg )
    end
    self.Button_comment = g_seekWidgetByName(self._root,"Button_comment",handler(self,self.comment)):hide()

end

function UIHeroMessage:mark( )
	-- g_showTipsById(161)
	-- g_openDlgWithName("UIMyHeroAttribute",nil,self.data)

end

function UIHeroMessage:comment( )
	g_showTipsById(161)
end
return UIHeroMessage