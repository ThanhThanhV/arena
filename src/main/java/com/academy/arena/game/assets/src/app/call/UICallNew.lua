local UICallNew = class("UICallNew",UIBase)

function UICallNew:onInit()
    self.csbPath = "res/ccs/UICallNew.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    -- print("====================",type(self._args))
    if type(self._args) == "number" then
        self.heroId = self._args
        self.data = g_tab("TAB_Hero",self.heroId)
        self.data.star =  self.data.InitialStar
    else
        self.heroId = self._args.HeroID
        self.data = g_tab("TAB_Hero",self.heroId)
        self.data.star = self._args.Star 
    end
    dump(self.heroId)
    -- self.heroId = 11001
    self.PictureID = nil
    for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
        if v.HeroId == self.heroId then
            self.PictureID = v.PictureID
            break
        end
    end
    self.nodes.Text_tips:hide()
    if type(self._args) ~= "number" and self._args.thousand then
        self.nodes.Text_tips:show()
        self.nodes.Text_tips:setString(string.format(g_getStrById(3467), self._args.thousand))
    end



    self.Image_rare = g_seekWidgetByName(self._root,"Image_rare")
    self.Image_rare:hide()
    self.Image_race = g_seekWidgetByName(self._root,"Image_race")
    self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")

    self.Panel_star = g_seekWidgetByName(self._root,"Panel_star")

    self.Button_share = g_seekWidgetByName(self._root,"Button_share",handler(self,self.heroShare)):hide()

    self.Button_commentary = g_seekWidgetByName(self._root,"Button_commentary",handler(self,self.heroIntroduce)):hide()
    self.Image_type = g_seekWidgetByName(self._root,"Image_type")
    self.Text_type_des = g_seekWidgetByName(self._root,"Text_type_des")
    self.Button_skill = g_seekWidgetByName(self._root,"Button_skill",handler(self,self.openSkillIntroduce))
    self.Text_skill_des = g_seekWidgetByName(self._root,"Text_skill_des")

    self.Image_new = g_seekWidgetByName(self._root,"Image_new")
    self.isNew = false
    for i,v in ipairs(HeroCache.heroInfo) do
        if v.configid == self.heroId then
            self.isNew = true
            break
        end
    end

    if  self.isNew then
        self.Image_new :hide()
    end

    AudioUtils.playEffect('ui_'..self.data.Voice)
    self.Image_hero_bg = g_seekWidgetByName(self._root,"Image_hero_bg")
    self.Panel_skill_four = g_seekWidgetByName(self._root,"Panel_skill_four"):hide()
    self.Panel_skill_three = g_seekWidgetByName(self._root,"Panel_skill_three"):hide()
    if #self.data.u_SkillID == 3 then
        self.Panel_skill_three:show()
        for i,v in ipairs(self.data.u_SkillID) do
            local skill = g_seekWidgetByName(self.Panel_skill_three,"Panel_skill_"..i)
            local skillInfo = LocalData.skillModel[v][1]
            local icon = skillInfo.Icon
            local Quality = skillInfo.Quality
            local Image_skill_icon = g_seekWidgetByName(skill,"Image_skill_icon")
            g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png")
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
				g_openDlgWithName("UITipsSkill",DlgManager._tips,{v,1,1})
			end)
        end
    else
        self.Panel_skill_four:show() 
        for i,v in ipairs(self.data.u_SkillID) do
            local skill = g_seekWidgetByName(self.Panel_skill_four,"Panel_skill_"..i)
            local skillInfo = LocalData.skillModel[v][1]
            local icon = skillInfo.Icon
            local Quality = skillInfo.Quality
            local Image_skill_icon = g_seekWidgetByName(skill,"Image_skill_icon")
            g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png")
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
				g_openDlgWithName("UITipsSkill",DlgManager._tips,{v,1,1})
			end)
        end  
    end
    self:drawHero()
end

function UICallNew:drawHero()
    if self.data.star >=5 then
        self.Image_rare:show()
    end

    self.Image_race:loadTexture("common_"..(self.data.HeroRace+32)..".png","1")

    self.Text_hero_name:setString(self.data.s_Name)

    -- self.Image_type
    self.Text_type_des:setString(self.data.s_HeroTypeInfo)
    -- if self.data.star >=4 then
       
    -- else
        self:setStar()
    -- end
    
    self.Image_type:loadTexture("common_"..(self.data.HeroType + 27)..".png",1)
    g_loadTextureByCode(self.Image_hero_bg,"res/icon/HeroDraw/herodraw_"..self.PictureID..".png",self)
    self.Text_skill_des:setString(g_getStrById(137))
end

function UICallNew:setStar()
    -- for i=1,5 do
    --     local star = g_seekWidgetByName(self._root,"Image_star_"..i)
    --     star:hide()
        
    --     if i <= self.data.star then
            local panel = g_seekWidgetByName(self._root,"Panel_effect_starshow")
            local effect = GameEffect.createEffect(self,4,107,nil,function(event)
                if self.data.star == 5 and self.data.IsCoreHero == 1  then
                    local effect6 = GameEffect.createEffect(self,4,107,nil,nil,false,true)
                    effect6:addTo(panel)
                    effect6:setScale(0.8)
                    effect6:setPosition(panel:getContentSize().width/2,panel:getContentSize().height/2)
                    effect6:setAnimation(0,"animation_7",true) 
                end
            end,false,false)
            effect:addTo(panel)
            effect:setScale(0.8)
            effect:setPosition(panel:getContentSize().width/2,panel:getContentSize().height/2)
            if self.data.star ==4 then
                effect:setAnimation(0,"animation_4",false)    
            elseif self.data.star == 5 then
                if self.data.IsCoreHero == 1 then
                    effect:setAnimation(0,"animation_6",false)    
                else
                    effect:setAnimation(0,"animation_5",false)  
                end
            end
            -- star:show()
        -- end
    -- end
end

function UICallNew:heroIntroduce()
    -- body
end

function UICallNew:openSkillIntroduce()
    local datas = {}
    for i,v in ipairs(HeroCache.heroInfo) do
        local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
        if HeroRace == self.data.HeroRace then
            table.insert(datas,v)
        end
       
    end

    for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
        local HeroRace = g_tab("TAB_Hero",v.HeroId)
        -- dump(HeroRace)
        if HeroRace.configid == self.data.configid and v.HandbookDisplay == 1 then
            self.starMod = v
        end
    end
    dump(self.starMod)
    g_openDlgWithName("UIHandbook",DlgManager._ui,{allDatas = datas,starMod = self.starMod,selectRaceType = self.data.HeroRace,isHide = true})
    -- self:close()
    -- if g_manager:find("UIObtain") then
    --     g_closeDlgWithName("UIObtain")
    -- end
end

function UICallNew:heroShare()
    local data = {}
    for i,v in ipairs(HeroCache.heroInfo) do
        if v.configid == self.heroId and v.lv == 1 then
            data = v
        end
    end
    g_openDlgWithName("UIVideoShareTips",DlgManager._tips,{data = data})
end

function UICallNew:closeUI()
    self:close()
    local jump = GameUserDefault.getString(g_player.id.."callAction")
    if g_manager:find('UIActivityThousand') then
        jump = GameUserDefault.getString('thousand_jp_'..g_player.id)
    end
    dump(jump)
    if jump == "1" then
        if g_manager:find("UIObtain") then
            g_manager:find("UIObtain"):showNewCall()
        end
    else
        if g_manager:find("UIObtain") then
            g_manager:find("UIObtain"):playCardAction()
        end
    end
end

function UICallNew:onExit( ... )
end

return UICallNew