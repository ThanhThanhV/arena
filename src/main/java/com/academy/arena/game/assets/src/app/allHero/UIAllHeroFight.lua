local UIAllHeroFight = class("UIAllHeroFight",UIBase)

function UIAllHeroFight:onInit()
    self.csbPath = "ccs/UIAllHeroFight.csb"
    self:createNode()
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_instr = g_seekWidgetByName(self._root,"Button_instr",handler(self,self.openRule))
    self.Button_reward = g_seekWidgetByName(self._root,"Button_reward",handler(self,self.openDayReward))
    
    self.Text_your_level = g_seekWidgetByName(self._root,"Text_your_level")
    self.ListView_tower = g_seekWidgetByName(self._root,"ListView_tower")
    self.panel_level = {}
    for i = 1, 6 do
        local panel_level = g_seekWidgetByName(self._root,"Panel_level_"..i)
        panel_level.Image_level_bg = g_seekWidgetByName(panel_level,"Image_level_bg")
        panel_level.Image_bg_1 = g_seekWidgetByName(panel_level,"Image_bg_1")
        panel_level.Image_level = g_seekWidgetByName(panel_level,"Image_level")
        panel_level.Text_now_level = g_seekWidgetByName(panel_level,"Text_now_level")
        panel_level.Text_yours = g_seekWidgetByName(panel_level,"Text_yours")

        table.insert( self.panel_level, panel_level )
    end
    self.speed = 100
    self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
    self.LoadingBar_level = g_seekWidgetByName(self._root,"LoadingBar_level")
    self.Image_level_bg = g_seekWidgetByName(self._root,"Image_level_bg")
    self.Panel_your_level = g_seekWidgetByName(self._root,"Panel_your_level")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..g_tab("TAB_Item",8042,"Icon")..".png",self)
    self.Text_now = g_seekWidgetByName(self._root,"Text_now")
    self.Text_last_num_1 = g_seekWidgetByName(self._root,"Text_last_num_1")
    self.Text_last_num_2 = g_seekWidgetByName(self._root,"Text_last_num_2")
    self.Button_add_last = g_seekWidgetByName(self._root,"Button_add_last",handler(self,self.buyCost))

    self.Panel_button_1 = g_seekWidgetByName(self._root,"Button_1",handler(self,self.openFightLog))
    self.Panel_button_2 = g_seekWidgetByName(self._root,"Button_2",handler(self,self.openSetLine))
    self.Panel_button_3 = g_seekWidgetByName(self._root,"Button_3",handler(self,self.openAllHero))
    self.Panel_button_4 = g_seekWidgetByName(self._root,"Button_4",handler(self,self.openShowReward))
    self.Panel_tower = g_seekWidgetByName(self._root,"Panel_tower")
    self:addReddot(self.__cname, self.Panel_button_1, -20, -20,CompetitionCache.changeRed,1)

    g_seekWidgetByName(self._root,"Panel_buff",handler(self,self.openSkillTips))

    self.texts ={}
    -- local args = {
	--     parentUI = self, -- 父节点
	--     listView = self.ListView_tower, -- 列表
	--     num = 1, --每行多少列
	--     datas = newDatas, --所有数据
	--     item = self.Panel_friend_show, -- 需要多次创建的控件
	--     updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	--     maxNum = #newDatas, --最大数据  应该跟datas 长度 一样
	--     itemAction = nil, -- 控件效果 有默认的
	--     parentLayer = nil, -- 默认参数 可以不传
	--     boder = nil, -- 默认参数 可以不传 会自动计算
	--     index = nil, -- 默认参数 可以不传 默认从1 开始
	--     haveAction = nil, -- 是否要动画
	--     showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	-- }
	-- g_createListViewItemNew(args)
     if  not next(ActivityCache.gethandbookData()) then
        local reader = activity_pb.MSG_ACTIVITY_GETDATA_REQ()
        for i,v in ipairs(ActivityCache.actlist) do
            if v.activityid == 1059 then
                reader.gmid:append(v.gmid)
            end
        end
        NetWorkManager.sendMsg(ActivityCache.MsgidFromActid[1001], reader)
    end
    self:setCount()
    self:drawList()
    self:setBar()
    self:setFailSkill()
end

function UIAllHeroFight:onEnter()
    if g_manager:find("UIMainHome") then
        g_manager:find("UIMainHome"):hide()
    end
end

function UIAllHeroFight:drawList()
    local tower10 = self.nodes.Panel_tower_1:clone()
    for i,v in ipairs(tower10:getChildren()) do
        v:hide()
    end
    local Image_tower = g_seekWidgetByName(tower10,"Image_tower"):show()
    g_loadTextureByCode(Image_tower,"res/icon/UIAllHeroFight/allherofight_floor_10"..".png",self)
    self.ListView_tower:pushBackCustomItem(tower10)

    local data = g_tabSrc("TAB_NationalArena")
    table.sort( data,function(a,b)
        return a.id > b.id
    end )
    self.index = #data +1
    for i,v in ipairs(data) do
        local Panel_tower
        if i%2 == 0 then
            Panel_tower = self.nodes.Panel_tower_2:clone()
        else
            Panel_tower = self.nodes.Panel_tower_1:clone()
        end
        Panel_tower.index = i
        Panel_tower.data = v
        if  v.u_RankLv[1] <= CompetitionCache.score and CompetitionCache.score <= v.u_RankLv[2] then
            self.index = i + 1
        end    
        self:setItems(Panel_tower)
        self.ListView_tower:pushBackCustomItem(Panel_tower)
    end
    -- self.ListView_tower:jumpToItem(self.index, cc.p(0.5,0.5), cc.p(self.nodes.Panel_tower_2:getAnchorPoint()))
    if self.index > 3 and self.index < 7 then
        self.ListView_tower:jumpToPercentVertical(((self.index-2)/(#data + 1))*100 + 5)
    elseif self.index >= 7 then
        self.ListView_tower:jumpToPercentVertical(((self.index)/(#data + 1))*100)
    end
    -- self.ListView_tower:scrollToItem(self.index, cc.p(0,0), cc.p(self.nodes.Panel_tower_2:getAnchorPoint()),5)
    self:addReddot(self.__cname, self.Button_reward, -20, -20, ActivityCache.allHeroBox, 1)
    self:showReddot()

end

function UIAllHeroFight:midnightRefresh( ... )
    self:setCount()
end

function UIAllHeroFight:removeRewardRed()
    self:remReddot(self.Button_reward)
    self:addReddot(self.__cname, self.Button_reward, -20, -20, ActivityCache.allHeroBox, 1)
    self:showReddot()
end

function UIAllHeroFight:setItems(item)
    local data = item.data
    local Image_tower_1 = g_seekWidgetByName(item,"Image_tower_1")
    local Image_tower_2 = g_seekWidgetByName(item,"Image_tower_2")
    local Image_tower_3 = g_seekWidgetByName(item,"Image_tower_3")
    local Image_tower = g_seekWidgetByName(item,"Image_tower")
    local Image_stone = g_seekWidgetByName(item,"Image_stone")
    local Text_Status = g_seekWidgetByName(item,"Text_Status")
    local Image_level_icon = g_seekWidgetByName(item,"Image_level_icon")
    Text_Status:setString(g_getStrById(2853))
    if FightCache.battleData[GameConst.FIGHT_TYPE_10002] then
        Text_Status:setString(g_getStrById(2853))
    end	
    if CompetitionCache.RivalInfo and CompetitionCache.RivalInfo.lineup and next(CompetitionCache.RivalInfo.lineup) then
        Text_Status:setString(g_getStrById(2854))
    end
    g_loadTextureByCode(Image_tower,"res/icon/UIAllHeroFight/allherofight_floor_"..data.id..".png",self)
    g_loadTextureByCode(Image_level_icon,"res/icon/UIAllHeroFight/allherofight_side_"..data.ShowPic..".png",self)

    local Button_box = g_seekWidgetByName(item,"Button_box",handler(self,self.openBox))
    -- dump(data)
    Button_box.data = data
    local Panel_box_effect = g_seekWidgetByName(item,"Panel_box_effect",handler(self,self.openBox))
    Panel_box_effect.data = data
    local Panel_your_effect = g_seekWidgetByName(item,"Panel_your_effect")
    Panel_your_effect.intX = Panel_your_effect:getPositionX()
    local Button_enemy = g_seekWidgetByName(item,"Button_enemy",handler(self,self.openRank))
    Button_enemy.data = data

    Button_enemy:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_chair_"..data.ShowBox..".png"),0)
    Button_enemy:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_chair_"..data.ShowBox..".png"),0)
    local Button_fight = g_seekWidgetByName(item,"Button_fight",handler(self,self.fight)):hide()
    Button_fight:setEnabled(true)
    local Panel_fight_effect = g_seekWidgetByName(item,"Panel_fight_effect")
    local Image_icon_1 = g_seekWidgetByName(item,"Image_icon_1")
    g_loadTextureByCode(Image_icon_1,"res/icon/Item/item_"..g_tab("TAB_Item",8042,"Icon")..".png",self)

    local Text_num_1 = g_seekWidgetByName(item,"Text_num_1")
    local Text_num_2 = g_seekWidgetByName(item,"Text_num_2")
    if data.RankDropid == 0 then
        Button_box:hide()
        Image_stone:hide()
        Panel_box_effect:hide()
    end
    Text_num_1:setString(data.u_RankLv[1].."~"..data.u_RankLv[2])
    Text_num_2:setString(CompetitionCache.scoreInfo[data.id].num)

    -- if g_isFinishByIndex(CompetitionCache.scoremark,data.id) then
    -- else
        
    -- end
    Text_num_2.id = data.id
    table.insert( self.texts,Text_num_2 )
    Panel_box_effect.box = Button_box
    if g_isFinishByIndex(CompetitionCache.scoremark,item.data.id) then
        Button_box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_open_"..data.ShowBox..".png"),0)
        Button_box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_open_"..data.ShowBox..".png"),0)
    else
        if CompetitionCache.score <data.u_RankLv[1]   then
            Button_box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)
            Button_box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)  
        else
            if data.RankDropid ~= 0 then
                Button_box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)
                Button_box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)  
                local effect = GameEffect.createEffect(self,4, 172, nil, nil, false, true)
                effect:setPosition(cc.p(Panel_box_effect:getContentSize().width / 2, Panel_box_effect:getContentSize().height / 2))
                effect:setAnimation(0,"box_"..data.ShowBox,true)
                effect:addTo(Panel_box_effect)
                
                Button_box.effect = effect
                Panel_box_effect.data = data
                Button_box:hide()
            end
           
        end
         
    end
    self:addReddot(self.__cname, Button_fight, -8, -8, ActivityCache.allHerocount, 1)
    if  data.u_RankLv[1] <= CompetitionCache.score and CompetitionCache.score <= data.u_RankLv[2] then
        Button_fight:show()
        local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
        Panel_fight_effect:removeAllChildren()
        gameEffect:setPosition(Panel_fight_effect:getContentSize().width/2, Panel_fight_effect:getContentSize().height/2)
        gameEffect:addTo(Panel_fight_effect)
        gameEffect:setAnimation(0,'animation',true)
        self:moveAction(item) 
    end

    
end

function UIAllHeroFight:setPeopleNum()
    for i,v in ipairs(self.texts) do
        v:setString(CompetitionCache.scoreInfo[v.id].num)
    end
end
function UIAllHeroFight:scrollList(index)
    print("111111111111")
    self.ListView_tower:scrollToItem(index, cc.p(0,0), cc.p(self.nodes.Panel_tower_2:getAnchorPoint()),5)
    -- self.ListView_tower:scrollToPercentBothDirection(cc.p(perx,100-pery),self.scrollSpeed,false)
    -- self.ListView_tower:getInnerContainer():setPositionY(500)
    self.index = index
end

function UIAllHeroFight:scrollByIndex(isUp)
    self:delayFunc(function ( ... )
        if isUp then
        --     if self.index+1 > 3 and self.index+1 < 7 then
        --         self.ListView_tower:jumpToPercentVertical(((self.index-1)/(#g_tabSrc("TAB_NationalArena") + 1))*100)
        --     elseif self.index+1 >= 7 then
        --         self.ListView_tower:jumpToPercentVertical(((self.index+1)/(#g_tabSrc("TAB_NationalArena") + 1))*100)
        --     end
        -- else
        --     if self.index-1 > 3 and self.index-1 < 7 then
        --         self.ListView_tower:jumpToPercentVertical(((self.index-3)/(#g_tabSrc("TAB_NationalArena") + 1))*100)
        --     elseif self.index-1 >= 7 then
        --         self.ListView_tower:jumpToPercentVertical(((self.index-1)/(#g_tabSrc("TAB_NationalArena") + 1))*100)
        --     end
        -- end
            if self.index > 3 and self.index < 7 then
                self.ListView_tower:jumpToPercentVertical(((self.index-2)/(#g_tabSrc("TAB_NationalArena") + 1))*100)
            elseif self.index >= 7 then
                self.ListView_tower:jumpToPercentVertical(((self.index)/(#g_tabSrc("TAB_NationalArena") + 1))*100)
            end
        end
    end,0.5)
    
end

function UIAllHeroFight:setActionPos( isUp )
    if self.index == 2 and not isUp  then
        return 
    end
    local item1 = self.ListView_tower:getItems()[self.index]
    local Panel_your_effect = g_seekWidgetByName(item1,"Panel_your_effect")
    Panel_your_effect:stopAllActions()
    Panel_your_effect:setPositionX(Panel_your_effect.intX)
    local Panel_fight_effect = g_seekWidgetByName(item1,"Panel_fight_effect")
    Panel_fight_effect:removeAllChildren()
    if isUp then       
        self.hero:removeFromParent()
        local index = self.index +1
      
        self.index = index
        local item2 = self.ListView_tower:getItems()[index]  
        local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
        local Panel_fight_effect = g_seekWidgetByName(item2,"Panel_fight_effect")
        Panel_fight_effect:removeAllChildren()
        gameEffect:setPosition(Panel_fight_effect:getContentSize().width/2, Panel_fight_effect:getContentSize().height/2)
        gameEffect:addTo(Panel_fight_effect)
        gameEffect:setAnimation(0,'animation',true)
        local Button_fight = g_seekWidgetByName(item2,"Button_fight"):show()
        local Button_fight = g_seekWidgetByName(item1,"Button_fight"):hide()
        self.hero = nil
        self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
        self:moveAction(item2)
    else
        self.hero:removeFromParent()
        local index = self.index -1
        
        self.index = index
        local item2 = self.ListView_tower:getItems()[index]  
        self.hero = nil
        self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
        local Panel_fight_effect = g_seekWidgetByName(item2,"Panel_fight_effect")
        local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
        Panel_fight_effect:removeAllChildren()
        gameEffect:setPosition(Panel_fight_effect:getContentSize().width/2, Panel_fight_effect:getContentSize().height/2)
        gameEffect:addTo(Panel_fight_effect)
        gameEffect:setAnimation(0,'animation',true)
        local Button_fight = g_seekWidgetByName(item2,"Button_fight"):show()
        local Button_fight = g_seekWidgetByName(item1,"Button_fight"):hide()
        self:moveAction(item2)   
    end
    -- self.hero:setAnimation(0,"holdon",true)
end

function UIAllHeroFight:jumpAction(isUp)
    local item1 = self.ListView_tower:getItems()[self.index]
    local Panel_your_effect = g_seekWidgetByName(item1,"Panel_your_effect")
    Panel_your_effect:stopAllActions()
    Panel_your_effect:setPositionX(Panel_your_effect.intX)
    local Panel_fight_effect = g_seekWidgetByName(item1,"Panel_fight_effect")
    
    self.hero:setAnimation(0,"holdon",true)
    if isUp then
        local index = self.index - 1
        if index == 1 then
            return 
        end
        local item2 = self.ListView_tower:getItems()[index]  
        if item2 then
            local gameEffect = GameEffect.createEffect(self,4,171,nil,function ( ... )
                Panel_fight_effect:removeAllChildren()
                g_seekWidgetByName(item1,"Button_fight"):hide()
                local Panel_fight_effect = g_seekWidgetByName(item2,"Panel_fight_effect")
                Panel_fight_effect:removeAllChildren()
                local Panel_your_effect2 = g_seekWidgetByName(item2,"Panel_your_effect")
                local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
                gameEffect:setPosition(Panel_fight_effect:getContentSize().width/2, Panel_fight_effect:getContentSize().height/2)
                gameEffect:addTo(Panel_fight_effect)
                gameEffect:setAnimation(0,'animation',true)
                g_seekWidgetByName(item2,"Button_fight"):show()

                local Panel_box_effect2 = g_seekWidgetByName(item2,"Panel_box_effect")
                local Button_box = g_seekWidgetByName(item2,"Button_box")
                if not Panel_box_effect2:isVisible() then
                    Panel_box_effect2:show()
                    local effect = GameEffect.createEffect(self,4, 172, nil, nil, false, true)
                    effect:setPosition(cc.p(Panel_box_effect2:getContentSize().width / 2, Panel_box_effect2:getContentSize().height / 2))
                    effect:setAnimation(0,"box_"..item2.data.ShowBox,true)
                    effect:addTo(Panel_box_effect2)
                    
                    Button_box.effect = effect
                    Button_box:hide()
                end
                local gameEffect2 = GameEffect.createEffect(self,4,171,nil,function ( ... )
                    self.hero:removeFromParent()
                    self.hero = nil
                    self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
                    self:moveAction(item2)
                    self:scrollList(index)
                end,false,false)
                gameEffect2:setPosition(Panel_your_effect2:getContentSize().width/2, 0)
                gameEffect2:addTo(Panel_your_effect2)
                gameEffect2:setAnimation(0,'animation_1',false)
            end,false,false)
            gameEffect:setPosition(Panel_your_effect:getContentSize().width/2, 0)
            gameEffect:addTo(Panel_your_effect)
            gameEffect:setAnimation(0,'animation',false)
        end
        
    else
        local index = self.index + 1
        local item2 = self.ListView_tower:getItems()[index]  
        if item2 then
            local gameEffect = GameEffect.createEffect(self,4,171,nil,function ()
                Panel_fight_effect:removeAllChildren()
                g_seekWidgetByName(item1,"Button_fight"):hide()
                local Panel_fight_effect = g_seekWidgetByName(item2,"Panel_fight_effect")
                Panel_fight_effect:removeAllChildren()
                local Panel_your_effect2 = g_seekWidgetByName(item2,"Panel_your_effect")
                local gameEffect = GameEffect.createEffect(self,4,127,nil,nil,false,true)
                gameEffect:setPosition(Panel_fight_effect:getContentSize().width/2, Panel_fight_effect:getContentSize().height/2)
                gameEffect:addTo(Panel_fight_effect)
                gameEffect:setAnimation(0,'animation',true)
                g_seekWidgetByName(item2,"Button_fight"):show()
                local gameEffect2 = GameEffect.createEffect(self,4,171,nil,function ()
                    self.hero:removeFromParent()
                    self.hero = nil
                    self.hero = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false)
                    self:moveAction(item2)
                    self:scrollList(index)
                end,false,false)
                gameEffect2:setPosition(Panel_your_effect2:getContentSize().width/2, 0)
                gameEffect2:addTo(Panel_your_effect2)
                gameEffect2:setAnimation(0,'animation_1',false)

            end,false,false)
            gameEffect:setPosition(Panel_your_effect:getContentSize().width/2, 0)
            gameEffect:addTo(Panel_your_effect)
            gameEffect:setAnimation(0,'animation',false)
        end
       
    end

end

function UIAllHeroFight:setplayed()
    self:setBar()
    self:setCount()
    g_showTipsById(2873)
    local id = CompetitionCache.getMyRank(CompetitionCache.score)
    local oldId = CompetitionCache.getMyRank(CompetitionCache.oldScore)
    if id ~= oldId then
        local changeScore = CompetitionCache.score -CompetitionCache.oldScore
        if changeScore > 0 then
            self:jumpAction(true)
        elseif changeScore == 0 then

        elseif changeScore < 0 then
            self:jumpAction(false)
        end
    else
        
    end
end

function UIAllHeroFight:setBar()
	if CompetitionCache.score <= 1200 then
        self.LoadingBar_level:setPercent(0)
    elseif CompetitionCache.score >= 6000 then
        self.LoadingBar_level:setPercent(100)
    else
        local scor = CompetitionCache.score-1200
        local cell = 20
        local activeNum = 0 
        if scor <=1799 then
            activeNum =  cell  *(scor/1800) 
        elseif scor <=2999 and scor > 1799 then
            activeNum = cell  + cell  *((scor - 1800)/1200) 
        elseif scor >=3000  and scor < 3600 then
            activeNum = cell * 2 + cell  *((scor - 3000)/600)
        elseif scor >= 3600 and scor < 4200 then
            activeNum = cell * 3 + cell  *((scor - 3600)/600)    
        elseif  scor >= 4200 and scor < 4800 then 
            activeNum = cell * 4 + cell  *((scor - 4200)/600) 
        end
        self.LoadingBar_level:setPercent(activeNum)
    end
    local d = {}
    for i,v in ipairs(g_tabSrc("TAB_NationalHero")) do
        if v.Rank == CompetitionCache.getMyRank() then
            d = v
            break
        end
    end
    dump(CompetitionCache.getMyRank())
    for i,v in ipairs(self.panel_level) do
        v.Image_level_bg:hide()
        v.Text_now_level:hide()
        v.Text_yours:hide()
        if i == 1 and CompetitionCache.getMyRank() <= 3 then
            v.Text_yours:setString(g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"s_Name"))
            v.Image_level_bg:show()
            v.Text_now_level:show()
            v.Text_yours:show()
        elseif i == 2 and CompetitionCache.getMyRank() > 3  and CompetitionCache.getMyRank() <= 5 then
            v.Text_yours:setString(g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"s_Name"))
            v.Image_level_bg:show()
            v.Text_now_level:show()
            v.Text_yours:show()
        elseif CompetitionCache.getMyRank() > 5 and i+3 ==CompetitionCache.getMyRank()  then
            v.Text_yours:setString(g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"s_Name"))    
            v.Image_level_bg:show()
            v.Text_now_level:show()
            v.Text_yours:show()
        end
        if i == 1  then
            UIBase:addTouchEventListenerWithType(v.Image_level,function()
                if CompetitionCache.getMyRank() <= 3 then
                    g_openTips(g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"s_Name"))
                else
                    g_openTips(g_tab("TAB_NationalArena",i,"s_Name"))
                end
            end)
        elseif i ==2 then
            UIBase:addTouchEventListenerWithType(v.Image_level,function()
                -- g_openTips(g_tab("TAB_NationalArena",4,"s_Name"))
                if CompetitionCache.getMyRank() <= 5 and CompetitionCache.getMyRank() > 3 then
                    g_openTips(g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"s_Name"))
                else
                    g_openTips(g_tab("TAB_NationalArena",4,"s_Name"))
                end
            end)
        else
            UIBase:addTouchEventListenerWithType(v.Image_level,function()
                g_openTips(g_tab("TAB_NationalArena",i+3,"s_Name"))
            end)    
        end
    end

    self.Text_now:setString(string.format(g_getStrById(2794),d.HeroStar,d.HeroLv))
    self.Text_your_level:setString(g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"s_Name"))
    g_loadTextureByCode(self.Panel_your_level,"res/icon/UIAllHeroFight/allherofight_"..g_tab("TAB_NationalArena",CompetitionCache.getMyRank(),"ShowPic")..".png",self)
end

function UIAllHeroFight:openRank(sender)
    local reader = competition_pb.MSG_COMPETITION_RANK_REQ()
    reader.rank = sender.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_RANK_REQ,reader)
end

function UIAllHeroFight:openBox(sender)
    -- dump(sender.data)
    self.box = sender
    if sender.box then
        self.box = sender.box
    end
    print("----sender.data.id------",sender.data.id)
    if g_isFinishByIndex(CompetitionCache.scoremark,sender.data.id) then
        self:showRewardsFunc(sender.data)
    else
        if CompetitionCache.score <sender.data.u_RankLv[1]   then
            self:showRewardsFunc(sender.data)
        else
            if sender.box then
                sender.box:show()
                sender:removeAllChildren()
            end
            
            local reader = competition_pb.MSG_COMPETITION_GETSCOREREWARD_REQ()
            reader.rank = sender.data.id
            NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_GETSCOREREWARD_REQ,reader)
            CompetitionCache.scoremark = g_setFinishByIndex(CompetitionCache.scoremark,sender.data.id)
        end
    end
    
end

function UIAllHeroFight:showRewardsFunc(data)
    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == data.RankDropid then
            -- dataValue = p
            -- break
            table.insert( dataValue,p )
        end
    end
    local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end
    g_openDlgWithName("UIRewardBox",nil,{award,string.format(g_getStrById(2847), data.s_Name )})
end
function UIAllHeroFight:moveAction(item)
    local Panel_your_effect = g_seekWidgetByName(item,"Panel_your_effect")
    self.hero:addTo(Panel_your_effect)
    self.hero:setAnimation(0,"move",true)
    self.hero:setScale(0.3)
    self.hero:setPosition(Panel_your_effect:getContentSize().width/2,0)

    local move = function (  )
        local x = Panel_your_effect:getPositionX()
        local y = Panel_your_effect:getPositionY()
        local action1 = cc.MoveTo:create(1,cc.p(x+200,y))
        local callfunc = cc.CallFunc:create(function (  )
            Panel_your_effect:setScaleX(-1)
        end)
        local action2 = cc.MoveTo:create(2,cc.p(x-200,y))
        local callfunc2 = cc.CallFunc:create(function (  )
            Panel_your_effect:setScaleX(1)
        end)
        local action3 = cc.MoveTo:create(1,cc.p(x,y))
        local seq = cc.Sequence:create(action1,callfunc,action2,callfunc2,action3)
        local RepeatForever = cc.RepeatForever:create(seq)
        
        Panel_your_effect:stopAllActions()
        Panel_your_effect:runAction(RepeatForever)
    end

    -- if true then
    --     local item2 = self.ListView_tower:getItems()[item.index+1]
    --     if item2 then
    --         -- local node2 = g_seekWidgetByName(item2,"Panel_your_effect")
    --         -- local x = node2:getPositionX()
    --         -- local y = node2:getPositionY()
    --         -- local action1 = cc.MoveTo:create(1,cc.p(x,y))

    --     end
    -- else
        move()
    -- end
    
end

function UIAllHeroFight:fight(sender)

    if FightCache.battleData[GameConst.FIGHT_TYPE_10002] then
        if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_10002) then
            return
        end
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_10002,line_type = 18,uifrom = "UIAllHeroFight",
        uifromZOrder = DlgManager._ui,
        uifromZedOrder = 9999,})
        self:close()
        return
    end	
    local isCanFight = false
    local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
    for i,v in ipairs(CompetitionCache.def_line) do
        if v.index < NationalArena.TeamNum then
            for i_,v_ in ipairs(v.heroid) do
                if v_ ~= 0 then
                    isCanFight = true
                    break
                end
            end
        end
    end
    if not isCanFight then
        return  g_showListTips(2841)
    end
    if CompetitionCache.endimte < g_server_time then
        -- self.nodes.Text_time:setString( g_getStrById(1841))
        return g_showTipsById(1841)
    end
    if CompetitionCache.RivalInfo and CompetitionCache.RivalInfo.lineup and next(CompetitionCache.RivalInfo.lineup) then
        g_closeDlgWithName("UIAllHeroFightNow")
        g_openDlgWithName('UIAllHeroFightNow')
        return 
    end
    local Text_Status = g_seekWidgetByName(sender,"Text_Status")
    if CompetitionCache.count == 0 then
        local buyCost = g_tab("TAB_PurchaseTimes",17,"u_Price")       
        g_openDlgWithName("UISureAgain",DlgManager._tips):setData(string.format( g_getStrById(2433),8002,buyCost[CompetitionCache.buyCount+1]),function( ... )
            if CompetitionCache.canBuyCount > 0 then
                if ItemCache.getItemCount(8002) >= buyCost[CompetitionCache.buyCount+1] then
                    self.isFight = true
                    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_BUY_REQ)
                    Text_Status:setString(g_getStrById(2854))
                    g_openDlgWithName('UIAllHeroFightLoading')
                else
                    g_showItemNotEnough(8002)
                end
            else
                g_showTipsById(1731)    
            end
            
        end,nil,1)
    else
        Text_Status:setString(g_getStrById(2854))
        g_openDlgWithName('UIAllHeroFightLoading')
    end
end

function UIAllHeroFight:action( ... )
    -- body
end
function UIAllHeroFight:openRule( ... )
    g_openDlgWithName("UIRule",DlgManager._tips,{78})
end

function UIAllHeroFight:openDayReward( ... )
    g_openDlgWithName("UIAllHeroReward",DlgManager._border)
end

function UIAllHeroFight:setCount()
    self.Text_last_num_1:setString(CompetitionCache.count)
    self.Text_last_num_2:setString(CompetitionCache.canBuyCount)

    self.Text_num:setString(CompetitionCache.score)

end

function UIAllHeroFight:openFightLog()
    g_openDlgWithName("UIAllHeroVideo")
    -- NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_WARRECORD_REQ)
end
function UIAllHeroFight:openSetLine()
    g_openDlgWithNameMore("UILine",DlgManager._ui,{
        _type = GameConst.FIGHT_TYPE_10002,
        line_type = 18,
        linein = true,
        uifrom = 'UIAllHeroFight',
        uifromZOrder = DlgManager._ui
    })
    self:close()
end
function UIAllHeroFight:openAllHero()
    g_openDlgWithName("UIAllHeroList",DlgManager._border)
end
function UIAllHeroFight:openShowReward()
    g_openDlgWithName("UIAllHeroRewardList",DlgManager._border)
end

function UIAllHeroFight:buyCost()
    if CompetitionCache.canBuyCount <= 0 then
        g_showTipsById(1731)   
        return 
    end
    local buyCost = g_tab("TAB_PurchaseTimes",17,"u_Price")
    -- print(#buyCost - CompetitionCache.buyCount+1,CompetitionCache.buyCount,#buyCost)
    g_openDlgWithName("UISureAgain",DlgManager._tips):setData(string.format( g_getStrById(2433),8002,buyCost[CompetitionCache.buyCount+1]),function( ... )
        if CompetitionCache.canBuyCount > 0 then
            if ItemCache.getItemCount(8002) >= buyCost[CompetitionCache.buyCount+1] then
                NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_BUY_REQ)
            else
                g_showItemNotEnough(8002)
            end
        else
            g_showTipsById(1731)    
        end
    end,nil,1)
end

function UIAllHeroFight:update()
    local str,senconds = g_getTimeLoadString(CompetitionCache.endimte)
    if g_server_time < CompetitionCache.endimte then
	   self.nodes.Text_time:setString( str)
    else
        self.nodes.Text_time:setString(g_getStrById(1841))
    end
    -- self.nodes.Text_time:setString(g_getLeaveTimeH(CompetitionCache.endimte ))
    -- if g_manager:find("UIMainHome") then
    --     if g_manager:find("UIFight") or g_manager:findMoreAny('UILine') then
    --         g_manager:find("UIMainHome"):show()
    --     else
    --         g_manager:find("UIMainHome"):hide()
    --     end
        
    -- end
end

function UIAllHeroFight:onExit()
    if g_manager:find("UIMainHome") then
        g_manager:find("UIMainHome"):show()
    end
end

function UIAllHeroFight:openSkillTips( ... )
    local skillId = g_tab("TAB_GlobleValue",10231,"Value")
    local skillData = g_tab("TAB_Buffer",skillId)

    g_openTips( g_getStrById(2848))
end

function UIAllHeroFight:setFailSkill( ... )
    if CompetitionCache.failCount and CompetitionCache.failCount >= (g_tab("TAB_GlobleValue",10239,"Value") or 0)  then
        self.nodes.Panel_buff:show()
        local skillId = g_tab("TAB_GlobleValue",10231,"Value")
        local skillData = g_tab("TAB_Buffer",skillId)
        local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. skillData.BuffIcon .. ".png")
        if not frame then
            display.loadSpriteFrames("res/plist/buff.plist","res/plist/buff.png")
        end
        if not cc.SpriteFrameCache:getInstance():getSpriteFrame("buff_" .. skillData.BuffIcon .. ".png") then
            print("没有找到buffIcon图片", 'buff.configid = ', skillId)
        else
            self.nodes.Panel_buffs:loadTexture("buff_" .. skillData.BuffIcon .. ".png",1)
        end
    else
        self.nodes.Panel_buff:hide()
    end
end

function UIAllHeroFight:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_COMPETITION_BUY_RESP then
        if reader.returncode == 0 then
            CompetitionCache.fightcount =  CompetitionCache.fightcount + 1
            self:setCount()
            if self.isFight then
                self.isFight = false
            end
        end
    elseif msgId == msg_pb.MSGID_COMPETITION_GETSCOREREWARD_RESP then  
        if reader.returncode == 0 then
            g_award(reader)
            self.box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_open_"..self.box.data.ShowBox..".png"),0)
            self.box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_open_"..self.box.data.ShowBox..".png"),0)
            -- if self.box.effect then
            --     self.box.effect:removeFromParent()
            --     self.box.effect = nil
            -- end
            
            
        end   
    elseif msgId == msg_pb.MSGID_COMPETITION_RANK_RESP then
        if  reader.returncode == 0 then
            g_openDlgWithName("UIAllHeroLevel")
            self:setPeopleNum()
        end    
    elseif msgId == msg_pb.MSGID_COMPETITION_WARRECORD_RESP then
        if  reader.returncode == 0 then
            self:remReddot(self.Panel_button_1)
            -- g_openDlgWithName("UIAllHeroVideo")
        end  
    elseif msgId == msg_pb.MSGID_COMPETITION_CHALLENGE_RESP then
        if  reader.returncode == 0 then
            CompetitionCache.failCount = reader.failcount
            self:setPeopleNum()
            self:setFailSkill()
            local Text_Status  = g_seekWidgetByName(self.ListView_tower:getItems()[self.index],"Text_Status")
            Text_Status:setString(g_getStrById(2853))    
        end 
    elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_UPDATE_RESP then
        if  reader.returncode == 0 then
            self:setCount()
        end 
    elseif msgId == msg_pb.MSGID_COMPETITION_SCORECHANGE_RESP then     
        if  reader.returncode then 
            self:setplayed()
            self:setPeopleNum()
        end  
    elseif msgId == msg_pb.MSGID_COMPETITION_UPDATESCOREMARK_RESP then
        if    reader.returncode == 0 then
           for i,v in ipairs(self.ListView_tower:getItems()) do
                local item = v
                local data = item.data
                local Image_tower_1 = g_seekWidgetByName(item,"Image_tower_1")
                local Image_tower_2 = g_seekWidgetByName(item,"Image_tower_2")
                local Image_tower_3 = g_seekWidgetByName(item,"Image_tower_3")
                local Image_tower = g_seekWidgetByName(item,"Image_tower")
                local Image_stone = g_seekWidgetByName(item,"Image_stone")
                local Text_Status = g_seekWidgetByName(item,"Text_Status")
                local Image_level_icon = g_seekWidgetByName(item,"Image_level_icon")
                local Button_box = g_seekWidgetByName(item,"Button_box",handler(self,self.openBox))
                dump(data)
                if data then
                    Button_box.data = data
                    local Panel_box_effect = g_seekWidgetByName(item,"Panel_box_effect",handler(self,self.openBox))
                    Panel_box_effect.data = data
                    if data.RankDropid == 0 then
                        Button_box:hide()
                        Image_stone:hide()
                        Panel_box_effect:hide()
                    end
                    Panel_box_effect.box = Button_box
                    if g_isFinishByIndex(CompetitionCache.scoremark,item.data.id) then
                        Button_box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_open_"..data.ShowBox..".png"),0)
                        Button_box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_open_"..data.ShowBox..".png"),0)
                    else
                        if CompetitionCache.score <data.u_RankLv[1]   then
                            Button_box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)
                            Button_box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)  
                        else
                            if data.RankDropid ~= 0 then
                                Button_box:loadTextureNormal(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)
                                Button_box:loadTexturePressed(g_getdecode("res/icon/UIAllHeroFight/allherofight_box_"..data.ShowBox..".png"),0)  
                                local effect = GameEffect.createEffect(self,4, 172, nil, nil, false, true)
                                Panel_box_effect:removeAllChildren()
                                effect:setPosition(cc.p(Panel_box_effect:getContentSize().width / 2, Panel_box_effect:getContentSize().height / 2))
                                effect:setAnimation(0,"box_"..data.ShowBox,true)
                                effect:addTo(Panel_box_effect)
                                Button_box.effect = effect
                                Panel_box_effect.data = data
                                Button_box:hide()
                            end
                           
                        end
                         
                    end
                end
           end
        end        
    end
end

return UIAllHeroFight