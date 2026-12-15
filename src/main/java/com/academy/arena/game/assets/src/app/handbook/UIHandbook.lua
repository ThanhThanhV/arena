local UIHandbook = class("UIHandbook", UIBase)

function UIHandbook:onInit()
    self.csbPath = 'res/ccs/UIHandbook.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.closeUI))

    self.selectRaceType = self._args.selectRaceType
    self.allDatas = self._args.allDatas
    self.starMod = self._args.starMod
    self.isHide = self._args.isHide
    if GAME_NAME == "xiyou" then
		g_main_home:hide()
	else
		g_main_home_title:hide()
		g_main_home:show()
	end
    -- dump(self.starMod)
    self:intiTab()
    self:initUI()
    
    self:btnTouchHandler(self.Button_cultrue)
    self:drawUI()

    self.islooking = false
    self:addTouchEventListenerWithType(self.nodes.Button_look, handler(self, self.btnTouchHandler))
    self:addTouchEventListenerWithType(self.nodes.Image_draw, handler(self, self.btnTouchHandler))
    self.nodes.Panel_rare_effect:show()
    if self.nounique then
    elseif g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') then
        self.nodes.Panel_hero_unique:show()
    end
    self:addTouchEventListenerWithType(self.nodes.Image_unique_item, function()
        g_openDlgWithName("UITipsHeroUnique",DlgManager._tips,{item = self.execlitem, look = true})
    end)
    
    if self._args.single == true then  --查看单个介绍
        self.nodes.Button_left:hide()
        self.nodes.Button_right:hide()
    end
end

function UIHandbook:midnightRefresh()
    self:intiTab()
    self:initUI()
end

function UIHandbook:drawEeleExclusive()
    local Panel_item = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Panel_unique_item")
    local Image_4 = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_class")
    local Text_class = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Text_class_num")
    local Image_level_bg = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Image_unique_level")
    local Text_level = g_seekWidgetByName(self.nodes.Panel_hero_unique,"Text_level_num")
    local kok
    for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
        if v.Hero == self.starMod.HeroId then
            kok = true
        end
    end
    self.nounique = nil
    if not kok then
        self.nounique = true
        self.nodes.Panel_hero_unique:hide()
        return
    end
    self.nodes.Panel_hero_unique:show()
    if g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') then
        if self.starMod.Star >= g_tab('TAB_GlobleValue', 10296, 'Value') then
            self.nodes.Image_unique_lock:hide()
            -- self.nodes.Image_unique_open:show()
            -- self.nodes.Button_no_unique:show()
        else
            self.nodes.Image_unique_lock:show()
            -- self.nodes.Button_no_unique:hide()
            -- self.nodes.Image_unique_open:hide()
        end
        local gradecfg
        local levelcfg
        local excldata
        local getExclsGrade = function(config, grade)
            for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
                if v.Type == config and v.Grade == grade then
                    return v
                end
            end
        end
        local getExclsLevel = function(config, level)
            for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
                if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
                    return v
                end
            end
        end
        -- local gitem = g_itemnodes_cp['ItemShow']:clone()
        -- gitem:setPosition(cc.p(0,0))
        -- for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
        --     if  v:getName() == 'Image_icon' or v:getName() == 'eff_panel' then
        --     else
        --         v:hide()
        --     end
        -- end
        -- local eff_panel = g_seekWidgetByName(gitem,"eff_panel")
        -- eff_panel:removeAllChildren()

        -- self.nodes.Panel_unique_back_effect:removeAllChildren()
        local effect = GameEffect.createEffect(self,4, 212, nil, nil, false, true)
            effect:setPosition(cc.p(self.nodes.Panel_unique_bg_effect:getContentSize().width / 2, self.nodes.Panel_unique_bg_effect:getContentSize().height / 2))
            effect:setAnimation(0,"animation_1",true)
            effect:addTo(self.nodes.Panel_unique_bg_effect)
            self.nodes.Image_unique_lock_bg:hide()
            self.nodes.Image_unique_lock:hide()
       
        for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
            if v.Hero == self.starMod.HeroId then
                excldata = ExclusiveCache.getExclusive(0, i)
                excldata.heroid = self.starMod.HeroId
                for im,vm in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
                    if v.LvType == vm.LvType then
                        levelcfg = vm
                        excldata.level = vm.Level
                    elseif levelcfg then
                        break
                    end
                end
                local grade = 0
                for im,vm in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
                    if vm.Type == v.id then
                        if vm.Grade > grade then
                            grade = vm.Grade
                            gradecfg = vm
                            excldata.grade = vm.Grade
                        end
                    end
                end
                Image_4:show()
                Image_level_bg:show()
                -- g_disGray(g_seekWidgetByName(gitem, 'Image_bg'))
                -- g_disGray(g_seekWidgetByName(gitem, 'Image_icon'))
                break
            end
        end
        self.execlitem = excldata
           
        Text_level:setString(string.format(g_getStrById(361), excldata.level))
        Text_class:setString(excldata.grade)
        if excldata.grade > 0 then
            Image_4:show()
        else
            Image_4:hide()
        end
        -- Panel_item:removeAllChildren()
        -- Panel_item:addChild(gitem)
        -- Panel_item:show()
        -- g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. gradecfg.Quality .. ".png",1)
        g_loadTextureByCode(self.nodes.Image_unique_item,"res/icon/UIHeroUnique/herounique_r_"..g_tab('TAB_Exclusive', excldata.configid, 'Icon')..".png",self)
    else
        self.nodes.Panel_hero_unique:hide()
    end
    self:showReddot()
end

function UIHandbook:intiTab()
    self.raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    self.HeroTypes = {
        "common_28.png",
        "common_29.png",
        "common_30.png",
        "common_31.png"
    }
    self.index = (function()
        for i,v in ipairs(self.allDatas) do
            if self.starMod.id == v.id then
                return i
            end
        end
    end)()
end

function UIHandbook:initUI()
    g_seekWidgetByName(self._root,"Text_life")
    g_seekWidgetByName(self._root,"Text_cul_attack")
    g_seekWidgetByName(self._root,"Text_defense")
    g_seekWidgetByName(self._root,"Text_speed")
    g_seekWidgetByName(self._root,"Text_advanced_des")
    g_seekWidgetByName(self._root,"Text_sound")
    g_seekWidgetByName(self._root,"Text_rewards")
    g_seekWidgetByName(self._root,"Text_daily")


    self.nodes.Button_rewards:hide()
    self.nodes.Button_comment:hide()

    self.Image_ground = g_seekWidgetByName(self._root,"Image_ground")
    self.Text_heroname = g_seekWidgetByName(self._root, 'Text_heroname')
    self.Image_camp = g_seekWidgetByName(self._root, 'Image_camp')
    self.Panel_main_star = g_seekWidgetByName(self._root,"Panel_main_star")
    self.Panel_main_star_high = g_seekWidgetByName(self._root,"Panel_main_star_high")
    self.Image_draw = g_seekWidgetByName(self._root,"Image_draw")
    self.Panel_culture = g_seekWidgetByName(self._root,"Panel_culture")
    self.Image_culture_attribute = g_seekWidgetByName(self.Panel_culture, 'Image_culture_attribute')
    self.Text_main_star_lv = g_seekWidgetByName(self.Panel_main_star_high,"Text_star_lv")   
    self.Text_culture_level = g_seekWidgetByName(self.Panel_culture, 'Text_culture_level')
    self.Text_culture_power = g_seekWidgetByName(self.Panel_culture, 'Text_culture_power')
    self.Image_aptitude = g_seekWidgetByName(self.Panel_culture,"Image_aptitude")
    self.Text_cul_attribute_des = g_seekWidgetByName(self.Panel_culture, 'Text_cul_attribute_des')
    self.Text_cul_attacknumber = g_seekWidgetByName(self.Panel_culture,"Text_cul_attacknumber")
    self.Text_lifenumber = g_seekWidgetByName(self.Panel_culture,"Text_lifenumber")
    self.Text_defensenumber = g_seekWidgetByName(self.Panel_culture,"Text_defensenumber")
    self.Text_speednumber = g_seekWidgetByName(self.Panel_culture,"Text_speednumber")

    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self, self.btnTouchHandler))
    self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self, self.btnTouchHandler))
    self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self, self.btnTouchHandler))
    self.Button_sound = g_seekWidgetByName(self._root,"Button_sound",handler(self,self.btnTouchHandler))
    
    self.Button_culture_mark = g_seekWidgetByName(self._root,"Button_culture_mark",handler(self, self.btnTouchHandler))
    self.Button_comment = g_seekWidgetByName(self._root,"Button_comment",handler(self, self.btnTouchHandler))
    self.Button_rewards = g_seekWidgetByName(self._root,"Button_rewards",handler(self,self.btnTouchHandler))
    self.Button_daily = g_seekWidgetByName(self._root,"Button_daily",handler(self,self.btnTouchHandler))
    self.Button_cultrue = g_seekWidgetByName(self._root,"Button_cultrue",handler(self,self.btnTouchHandler))
    self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
    self.Image_aptitude = g_seekWidgetByName(self._root,"Image_aptitude")
    self.Image_steps = {}
    self.Image_step_bgs = {}
    self.Image_skill_bgs = {}
    for i=1,6 do
        table.insert(self.Image_steps, g_seekWidgetByName(self.Panel_culture,"Image_step_"..i))
        table.insert(self.Image_step_bgs, g_seekWidgetByName(self.Panel_culture,"Image_step_bg_"..i))
        if(i <= 4) then
            table.insert(self.Image_skill_bgs, g_seekWidgetByName(self.Panel_culture,"Image_skill_bg_"..i))
        end
    end


    for i,v in ipairs(self.Image_skill_bgs) do
        v.initPos = cc.p(v:getPosition())
    end
        
    -- 按钮显隐
    if(self.index == 1) then
        self.Button_left:hide()
    else
        self.Button_left:show()
    end
    if(self.index == #self.allDatas) then
        self.Button_right:hide()
    else
        self.Button_right:show()
    end
    if self.isHide then
        self.Button_left:hide()
        self.Button_right:hide()
    end
end

function UIHandbook:drawUI()
    local tab = g_tab("TAB_Hero", self.starMod.HeroId)
    local eleStarTab = LocalData.getElevateStarInfo(self.starMod.HeroId,self.starMod.Star)
    if not eleStarTab then
        print('没有ElevateStar', self.starMod.HeroId,self.starMod.Star)
    end
    if GAME_NAME == "xiyou" then
        local effect  = GameEffect.createEffect(self,5,self.starMod.PictureID,nil,nil,false)
        self.Panel_hero_effect:removeAllChildren()
        effect:setPosition(self.Panel_hero_effect:getContentSize().width/2,self.Panel_hero_effect:getContentSize().height/2)
        effect:setAnimation(0,"animation",true)
        effect:addTo(self.Panel_hero_effect)
        g_loadTextureByCode(self.Image_ground,"res/images/UIMyHero/myhero_bg_" .. tab.HeroRace  .. ".png")

        self.nodes.Text_culture_lv_now:setString(self.starMod.Level)
    end

    
    -- 名字，星级
    self.Text_heroname:setString(tab.s_Name)
    -- print('------------tab.HeroRace:', tab.HeroRace)
    self.nodes.Image_camp:loadTexture(self.raceImgs[tab.HeroRace],1)
    g_loadTextureByCode(self.Image_draw,"res/icon/HeroDraw/herodraw_"..self.starMod.PictureID ..".png",self)

    if self.haveNoAllRes then
        return
    end

    g_setStar(self.Panel_main_star,self.Panel_main_star_high,self.starMod.Star)
    -- 属性详情
    self.Image_culture_attribute:loadTexture(self.HeroTypes[tab.HeroType],1)
    g_realease_cname_textures()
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
            elseif _int_attr == 102 then
                _int_value = -_int_value * 150 / 100
            end
            power = power + _int_value * g_tab('TAB_Attribute', _int_attr, 'f_FightValue')
        end
        return math.floor(power)
    end)())
    if GAME_NAME == "xiyou" then
        self.Text_culture_level:setString("/"..self.starMod.Level)
    else
        self.Text_culture_level:setString(g_getStrById(20).. self.starMod.Level.."/"..self.starMod.Level)
    end
    self.nodes.Text_aptitude_des:setString(g_getStrById(2918) ..tab.s_ShowQuality)
    self.nodes.Panel_rare_effect:removeAllChildren()
    if tab.IsCoreHero == 1 then
        local effect = GameEffect.createEffect(self,4,107,nil,nil,false,true)
        effect:setScale(0.8)
        effect:setPosition(cc.p(self.nodes.Panel_rare_effect:getContentSize().width / 2, self.nodes.Panel_rare_effect:getContentSize().height / 2))
        effect:setAnimation(0,"holdon",true)
        effect:addTo(self.nodes.Panel_rare_effect)
        g_loadTextureByCode(self.Image_aptitude,"res/icon/UIAttribute/attribute_1001"..".png",self)
    else
        g_loadTextureByCode(self.Image_aptitude,"res/icon/UIAttribute/attribute_1000"..".png",self)
    end
    self.Text_cul_attribute_des:setString(tab.s_HeroTypeInfo)
    self.Text_cul_attacknumber:setString(self:getValuebyAtrID(19))
    self.Text_lifenumber:setString(self:getValuebyAtrID(18))
    self.Text_defensenumber:setString(self:getValuebyAtrID(20))
    self.Text_speednumber:setString(self:getValuebyAtrID(21))
    for i,v in ipairs(self.Image_steps) do
        v:show()
        self.Image_step_bgs[i]:show()
        if i > eleStarTab.MaxBreakLv then
            v:hide()
            self.Image_step_bgs[i]:hide()
        end
    end
    -- 技能
    local skillNum = 0
    for i,v in ipairs(self.Image_skill_bgs) do
        local skillLocklv = eleStarTab.u_Unlock[i]
        if tab.u_SkillID[i] and tab.u_SkillID[i] ~= 0 and skillLocklv then
            local Image_skill_icon = g_seekWidgetByName(v,"Image_skill_icon")
            local skillInfo = LocalData.skillModel[tab.u_SkillID[i]][skillLocklv[2]]
            local Text_skill_lv = g_seekWidgetByName(v,"Text_skill_lv")
            g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..skillInfo.Icon ..".png",self)
            self:addTouchEventListenerWithType(Image_skill_icon,function() g_openDlgWithName("UITipsSkill",DlgManager._tips,{tab.u_SkillID[i], skillLocklv[2]},9999) end)
            Text_skill_lv:setString(skillLocklv[2])
            if GAME_NAME == "xiyou" then
            else
                v:loadTexture("quality_bg_" .. skillInfo.Quality .. ".png",1)
            end
            v:show()
            skillNum = skillNum  + 1
        else
            v:hide()
        end
    end

    if GAME_NAME == "xiyou" then
        if skillNum == 2 then
            self.Image_skill_bgs[1]:setPosition(self.Image_skill_bgs[2].initPos)
            self.Image_skill_bgs[2]:setPosition(self.Image_skill_bgs[3].initPos)
        elseif skillNum == 3 then
            self.Image_skill_bgs[1]:setPositionX(self.Image_skill_bgs[1].initPos.x + (self.Image_skill_bgs[2].initPos.x - self.Image_skill_bgs[1].initPos.x)/2)
            self.Image_skill_bgs[2]:setPositionX(self.Image_skill_bgs[2].initPos.x + (self.Image_skill_bgs[3].initPos.x - self.Image_skill_bgs[2].initPos.x)/2)
            self.Image_skill_bgs[3]:setPositionX(self.Image_skill_bgs[3].initPos.x + (self.Image_skill_bgs[4].initPos.x - self.Image_skill_bgs[3].initPos.x)/2)
        elseif skillNum == 4 then
            for i,v in ipairs(self.Image_skill_bgs) do
                v:setPosition(v.initPos)
            end
        end
    end

    --传记
    local biography = g_tab("TAB_Biography", self.starMod.HeroId)
    self.biography = biography
    self.nodes.Text_story:setString(biography.s_Biography)
    self.nodes.Text_sex_show:setString(biography.s_Describe1)
    self.nodes.Text_weapons_show:setString(biography.s_Describe2)
    g_setLabelScale(self.nodes.Text_weapons_show)
    self.nodes.Text_born_show:setString(biography.s_Describe3)
    -- print('--self.starMod.heroid:', self.starMod.HeroId)
    if HandbookCache.getBookvalueByKV(self.starMod.HeroId, 'getreward') == 0 then
        self.isStoryItem = true
        self:showStoryItem()
    else
        self.isStoryItem = false
        self:showStoryItem()
    end
    -- self._actions:play("windows_action_0",false)
    if g_tab('TAB_Hero', self.starMod.HeroId, 'Voice') == 0 then
        self.Button_sound:hide()
    else
        self.Button_sound:show()
    end
    AudioUtils.stopEffect()
    AudioUtils.playEffect('ui_'..g_tab('TAB_Hero', self.starMod.HeroId, 'Voice'), nil, true)
     self:addReddot(self.__cname, self.nodes.Button_daily, -15, -15, HandbookCache.reddotHandbookHero, 1, {HeroId = self.starMod.HeroId, Star = self.starMod.Star})
    self:showReddot()

    self:drawEeleExclusive()
end

function UIHandbook:showStoryItem()
    if HandbookCache.getBookvalueByKV(self.starMod.HeroId, 'getreward') == 0 then
        self.isStoryItem = true
    else
        self.isStoryItem = false
    end
    if self.isStoryItem and not self.nodes.Button_daily:isBright() then
        self.nodes.Panel_item:show()
        -- self:addTouchEventListenerWithType(self.nodes.Panel_item, handler(self, self.rewardItem))
        self:rewardItem()
        local nitem = G_ItemAll:icon({configid = self.biography.u_Reward[1][1], netData = {count =self.biography.u_Reward[1][2]} })
        self.nodes.Panel_item:removeAllChildren()
        self.nodes.Panel_item:addChild(nitem)
        local effect = GameEffect.createEffect(self,4,26,nil,nil,false)
        self.nodes.Panel_item_effect:show()
        self.nodes.Panel_item_effect:removeAllChildren()
        effect:addTo(self.nodes.Panel_item_effect)
        effect:setPosition(self.nodes.Panel_item_effect:getContentSize().width/2,self.nodes.Panel_item_effect:getContentSize().height/2)
        effect:setAnimation(0,"animation",true)
        self:addReddot(self.__cname, self.nodes.Panel_item, -7, -7, nil, 1, nil, nil, 'noinsert')
    else
        self:remReddot(self.nodes.Panel_item)
        self.nodes.Panel_item:hide()
        self.nodes.Panel_item:removeAllChildren()
        self.nodes.Panel_item_effect:hide()
        self.nodes.Panel_item_effect:removeAllChildren()
    end
end

function UIHandbook:rewardItem(sender)
    if HandbookCache.getBookvalueByKV(self.starMod.HeroId, 'getreward') == 0 then
        local reader = hero_pb.MSG_HERO_HANDBOOKREWARD_REQ()
        reader.configid = self.starMod.HeroId
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_HANDBOOKREWARD_REQ,reader)
    end
end

function UIHandbook:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_HERO_HANDBOOKREWARD_RESP and reader.returncode == 0 then
        self.nodes.Panel_item:hide()
        self.nodes.Panel_item_effect:hide()
        HandbookCache.setBookvalueByKV(self.starMod.HeroId, 'getreward', 1)
        g_openDlgWithName("UIReward", DlgManager._tips, {{configid = self.biography.u_Reward[1][1], count = self.biography.u_Reward[1][2]}},10000)
        -- self:showReddot()
    end
end

function UIHandbook:getValuebyAtrID(id)
    for i,v in ipairs(self.starMod.u_Attribute) do
        if v[1] == id then --2:hp 3:atk 4:def 5:speed
            return v[2]
        end
    end
    return 0
end

function UIHandbook:btnTouchHandler(sender)
    if sender == self.Button_left or sender == self.Button_right then --左右翻页
        -- index，按钮处理
        if(sender == self.Button_left and self.index > 1) then
            self.index = self.index - 1
        end
        if(sender == self.Button_right and self.index < #self.allDatas) then
            self.index = self.index + 1
        end
        if(self.index == 1) then
            self.Button_left:hide()
        else
            self.Button_left:show()
        end
        if(self.index == #self.allDatas) then
            self.Button_right:hide()
        else
            self.Button_right:show()
        end
        -- 英雄
        self.starMod = (function()
            for i,v in ipairs(self.allDatas) do
                if i == self.index then
                    return v
                end
            end
        end)()
        self:drawUI()
        self:showReddot()
    elseif sender == self.Button_sound then --音频
        AudioUtils.stopEffect()
        AudioUtils.playEffect('ui_'..g_tab('TAB_Hero', self.starMod.HeroId, 'Voice'), nil, true)
    elseif sender == self.Button_culture_mark then --属性详情
        local attribute = {}
        for i,v in ipairs(self.starMod.u_Attribute) do
            table.insert(attribute, {id=v[1], value=v[2]})
        end
        g_openDlgWithName("UIMyHeroAttribute",DlgManager._tips, {attribute = attribute,configid = self.starMod.HeroId, ishandbook = true})
    elseif sender == self.Button_comment then  --英雄评论
        g_showTipsById(161)
    elseif sender == self.Button_rewards then --分享英雄
        g_showTipsById(161)
    elseif sender == self.Button_daily then --传记
        -- if GAME_NAME == "xiyou" then
        --     self.nodes.Panel_story:hide()
        --     self.nodes.Panel_culture:show()
        --     self._actions:play("windows_action_0",false)
        -- else
            self.nodes.Panel_story:show()
            self.nodes.Panel_culture:hide()
            self._actions:play("windows_action_1",false)
        -- end
        -- self.nodes.Button_sound:hide()
        self.nodes.Button_cultrue:setBright(true)
        self.nodes.Button_daily:setBright(false)
        self:showStoryItem()
    elseif sender == self.Button_cultrue then --属性
        -- if GAME_NAME == "xiyou" then
        --     self.nodes.Panel_story:show()
        --     self.nodes.Panel_culture:hide()
        --     self._actions:play("windows_action_1",false)
        -- else
            self.nodes.Panel_story:hide()
            self.nodes.Panel_culture:show()
            self._actions:play("windows_action_0",false)
        -- end
        -- self.nodes.Button_sound:hide()
        self.nodes.Button_cultrue:setBright(false)
        self.nodes.Button_daily:setBright(true)
        self:showStoryItem()

    elseif sender == self.Button_back then --返回
        -- g_openDlgWithName("UIMyHeroBag",DlgManager._ui,{selectPage = 2,selectRaceTypeHero = self.selectRaceType ,selectRaceTypeBook = 1})   
        self:close()

    elseif sender == self.nodes.Button_look then --查看立绘
        self.islooking = true
        self._actions:play("move",false)
        g_main_home:hide()
        self.nodes.Panel_title_show:hide()
        g_main_chat:hide()
        self.nodes.Panel_rare_effect:hide()
        self.nodes.Panel_hero_unique:hide()
        if g_manager:find("UIMainHome") then
            g_manager:find("UIMainHome")._root:hide()
        end
           
    elseif sender == self.nodes.Image_draw then 
        if self.islooking == true then
            self.islooking = false
            self._actions:play("back",false)
            self.nodes.Panel_title_show:show()
            g_main_home:show()
            g_main_chat:show()
            self.nodes.Panel_rare_effect:show()
            if self.nounique then
            elseif g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') then
                self.nodes.Panel_hero_unique:show()
            end
            if g_manager:find("UIMainHome") then
                g_manager:find("UIMainHome")._root:show()
            end
        end
    end
end

function UIHandbook:closeUI()
    
    self:close()
end

function UIHandbook:onExit()
    if self._args.aviewbase then
        g_openDlgWithName(self._args.aviewbase.__cname, DlgManager._ui, {outside = self._args.aviewbase.__outside,gmid = self._args.aviewbase.__gmid}, 9999)
    end
    if GAME_NAME == "xiyou" then
		g_main_home:show()
	else
		if g_main_home_title then
			g_main_home_title:show()
		end
	end
end

return UIHandbook