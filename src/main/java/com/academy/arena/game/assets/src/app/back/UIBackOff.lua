local UIBackOff = class("UIBackOff",UIBase)

function UIBackOff:onInit()
    self.csbPath = "res/ccs/UIBackOff.csb"
    self:createNode()

    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))

    self.Button_details = g_seekWidgetByName(self._root,"Button_details",handler(self,self.showTips))
    self.Button_details_1 = g_seekWidgetByName(self._root,"Button_details_1",handler(self,self.helpTips))
    self.Button_details_2 = g_seekWidgetByName(self._root,"Button_details_2",handler(self,self.lookTips))
    
    self.selectItem = nil

    self.Button_hero_return = g_seekWidgetByName(self._root,"Button_hero_return",handler(self,self.changeType), nil, 1.0)
    self.Button_hero_return.index = 1
    self.Button_cont_conver = g_seekWidgetByName(self._root,"Button_cont_conver",handler(self,self.changeType), nil, 1.0)
    self.Button_cont_conver.index = 2
    self.Button_space_time_return = g_seekWidgetByName(self._root,"Button_space_time_return",handler(self,self.changeType), nil, 1.0)
    self.Button_space_time_return.index = 3
    
    self.btns = {
        self.Button_hero_return,
        self.Button_cont_conver,
        self.Button_space_time_return
    }
    self.raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    self.Text_hero_return = g_seekWidgetByName(self._root,"Text_hero_return")
    self.Text_hero_return.index = 1
    self.Text_cont_conver = g_seekWidgetByName(self._root,"Text_cont_conver")
    self.Text_cont_conver.index = 2
    self.Text_space_time_return = g_seekWidgetByName(self._root,"Text_space_time_return")
    self.Text_space_time_return.index = 3

    self.btnTexts = {
        self.Text_hero_return,
        self.Text_cont_conver,
        self.Text_space_time_return
    }

   
    self.isFrist = true
    self.selectPage = self._args.selectPage or 1

    self.Panel_hero_return = g_seekWidgetByName(self._root,"Panel_hero_return")
    self.Panel_cont_conver = g_seekWidgetByName(self._root,"Panel_cont_conver")
    self.Panel_space_time_return = g_seekWidgetByName(self._root,"Panel_space_time_return")

    self.panels = {
        self.Panel_hero_return,
        self.Panel_cont_conver,
        self.Panel_space_time_return
    }

    self.Image_big_bg = g_seekWidgetByName(self._root,"Image_big_bg")
    self.Panel_use_item = g_seekWidgetByName(self._root,"Panel_use_item")

    self.Panel_return_effect = g_seekWidgetByName(self._root,"Panel_return_effect")
    self.effect  = GameEffect.createEffect(self,4,114,nil,nil,false,false)
    self.effect:addTo(self.Panel_return_effect)
    self.effect:setPosition(self.Panel_return_effect:getContentSize().width/2,self.Panel_return_effect:getContentSize().height/2)
    self.effect.effect:setAnimation(0,"animation",true)
    -- self:initActivityData()
    self:panelHeroReturn()
    self:panelHeroConver()
    self:panelHeroSpace()
    self:changeType({index = self.selectPage})
end

function UIBackOff:panelHeroReturn()
    
    self.Text_tip = g_seekWidgetByName(self.Panel_hero_return,"Text_tip")
    self.Text_preview = g_seekWidgetByName(self.Panel_hero_return,"Text_preview")
    self.Panel_hero_item = g_seekWidgetByName(self.Panel_hero_return,"Panel_hero_item")
    self.Panel_shards_item = g_seekWidgetByName(self.Panel_hero_return,"Panel_shards_item")
    self.Text_noumenon = g_seekWidgetByName(self.Panel_hero_return,"Text_noumenon")
    self.Text_random = g_seekWidgetByName(self.Panel_hero_return,"Text_random")
    self.Text_random :setString(g_getStrById(1671))
    self.Panel_select_item = g_seekWidgetByName(self.Panel_hero_return,'Panel_select_item',handler(self,self.selectHero))
    self.Panel_hero_select = g_seekWidgetByName(self.Panel_hero_return,"Panel_hero_select")
    self.Button_select_plus = g_seekWidgetByName(self.Panel_hero_select,"Button_select_plus",handler(self,self.selectHero))
    self.Text_choice_1 = g_seekWidgetByName(self.Panel_hero_return,"Text_choice")
    self.Button_cost = g_seekWidgetByName(self.Panel_hero_return,"Button_cost",handler(self,self.heroreturn))
    self.Panel_material_science = g_seekWidgetByName(self.Panel_hero_return,"Panel_material_science")
    self.Image_race_type = g_seekWidgetByName(self.Panel_hero_return,"Image_race_type"):hide()
    --下
    self.Image_dan_back = g_seekWidgetByName(self.Button_cost ,"Image_dan_back")
    g_loadTextureByCode(self.Image_dan_back,"res/icon/Item/item_"..g_tab("TAB_Item",1020,"Icon")..".png",self)
    self.Text_coin_num = g_seekWidgetByName(self.Button_cost,"Text_coin_num")
    self.Text_coin_num:setString(0)

    self.Text_1_free = g_seekWidgetByName(self.Button_cost,"Text_1_free")
    self.Text_back_des = g_seekWidgetByName(self.Button_cost,"Text_back_des")
    self.Text_fuli = g_seekWidgetByName(self.Panel_hero_return,"Text_fuli")
    self.Text_once = g_seekWidgetByName(self.Panel_hero_return,"Text_once")
    
    -- self.Button_increase_1 = g_seekWidgetByName(self.Panel_hero_return,"Button_increase",handler(self,self.showItem))
    --上
    self.Image_dan = g_seekWidgetByName(self.Panel_material_science,"Image_dan")
    self.Text_num = g_seekWidgetByName(self.Panel_material_science,"Text_num")
    self.Text_num:setString(ItemCache.getItemCount(1020))
    g_loadTextureByCode(self.Image_dan,"res/icon/Item/item_"..g_tab("TAB_Item",1020,"Icon")..".png",self)

    self.Button_increase = g_seekWidgetByName(self.Panel_material_science ,"Button_increase",handler(self,self.buyItem))
end

function UIBackOff:heroreturn( ... )
    -- MSG_HERO_BEREBORN_REQ

    
    if not self.Text_coin_num.cost or not self.returnHero then
        g_showListTips(1421)
        return 
    end
    if ActivityCache.isOpen1039 and self.returnProgress1.condition[1] > self.returnProgress1.progress then
    else
        if ItemCache.getItemCount(self.Text_coin_num.cost[1]) < self.Text_coin_num.cost[2] then
            g_showItemNotEnough(self.Text_coin_num.cost[1])
            return 
        end
    end
   

    -- self.Panel_return_effect:removeAllChildren()
    -- local effect  = GameEffect.createEffect(self,4,114,nil,function(  )
        local reader = hero_pb.MSG_HERO_BEREBORN_PREVIEW_REQ()
        reader.heroid = self.returnHero.id
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_PREVIEW_REQ,reader)
    -- end,false,false)
    -- effect:addTo(self.Panel_return_effect)
    -- effect:setPosition(self.Panel_return_effect:getContentSize().width/2,self.Panel_return_effect:getContentSize().height/2)
    -- effect.effect:setAnimation(0,"animation2",false)
    
    -- local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
    -- reader.heroid = self.returnHero.id
    -- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)
end

function UIBackOff:selectHero()
    if self.selectPage == 1 then
        g_openDlgWithName("UIBackOffChoice",nil,{_type = self.selectPage,data =self.returnHeroCostData ,datas = self.returnHero})
    elseif self.selectPage == 2 then
        dump(self.exchangeData)
        if  not self.exchangeData  then
            -- print("==============")
            g_showListTips(1672)
            return 
        end
        if self.selectExChangeHero and self.selectExChangeHero.data then
            g_openDlgWithName("UIBackOffChoice",nil,{_type = self.selectPage,data =self.exchangeData ,exchangeHero = self.selectExChangeHero.data,datas = self.costHero})
        end
    elseif self.selectPage == 3 then
        g_openDlgWithName("UIBackOffChoice",nil,{_type = self.selectPage,data =self.spaceData ,datas = self.spaceHero})
    end
end

function UIBackOff:showTips( ... )
    g_openDlgWithName("UIRule",nil,{29})
end

function UIBackOff:helpTips( ... )
    g_openDlgWithName("UIRule",nil,{30})
end

function UIBackOff:lookTips( ... )
    g_openDlgWithName("UIRule",nil,{31})
end

function UIBackOff:setReturnHero(hero)
    self.Panel_select_item:removeAllChildren()
    self.Panel_hero_item:removeAllChildren()
    self.Panel_shards_item:removeAllChildren()
    self.Image_race_type:hide()
    self.Button_select_plus:show()
    self.Text_random :setString(g_getStrById(1671))
    self.Text_choice_1:show()
    dump(hero)
    if not hero then
        self.returnHero  = nil
        return 
    end
    self.Text_choice_1:hide()
    print("---------------")

    self.returnHero = hero
    local skinId = 0
    for i,v in pairs(SkinCache.skinList) do
        if g_tab("TAB_Skin",v.configid,"HeroId") == hero.configid then
            skinId = v.configid
        end
    end
    if skinId > 0 then
        -- hero.skinid = skinId
    end
    local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
    local heroData = g_tab("TAB_Hero",hero.configid)
    self.Image_race_type:loadTexture(self.raceImgs[heroData.HeroRace],1)
    self.Image_race_type:show()
    self.Panel_select_item:addChild(nitem)
    

    self.Button_select_plus:hide()
    for i,v in ipairs(g_tabSrc("TAB_Return")) do
        if v.HeroStar == hero.star and heroData.HeroRace == v.RaceId  then
            local data = {}
            data.configid = v.u_ItemReturn[1][2]
            data.count = v.u_ItemReturn[1][2]
            data.star = 5
            local skinId = 0
            for i,v_ in pairs(SkinCache.skinList) do
                if g_tab("TAB_Skin",v_.configid,"HeroId") == v.u_ItemReturn[1][2] then
                    skinId = v_.configid
                end
            end
            if skinId > 0 then
                -- data.skinid = skinId
            end
            local nitem2 = G_ItemAll:icon({configid = v.u_ItemReturn[1][1],netData = data})
            g_showItemTips(self.Panel_shards_item,{configid = v.u_ItemReturn[1][1]})
            self.Panel_shards_item:addChild(nitem2)
            self.Text_coin_num:setString(v.u_Cost[2])
            self.Text_coin_num.cost = v.u_Cost
            self.returnHeroCostData = v 
            break
        end
    end
    self.Text_random:setString(g_tab("TAB_Item",self.returnHeroCostData.u_ItemReturn[1][1],"s_Name"))
    local hero2 = table.clone(hero)
    hero2.star = 5
    hero2.lv = nil
    hero2.count = self.returnHeroCostData.SelfNum
    local heroItem = G_ItemAll:icon({configid = hero2.configid,netData = hero2})
    g_showItemTips(self.Panel_hero_item,{configid = hero2.configid,star = 5})
    self.Panel_hero_item:addChild(heroItem)
end

function UIBackOff:panelHeroConver()
    self.Panel_model_left = g_seekWidgetByName(self.Panel_cont_conver,"Panel_model_left")
    self.Panel_model_right = g_seekWidgetByName(self.Panel_cont_conver,"Panel_model_right")
    self.Panel_effect_left = g_seekWidgetByName(self.Panel_cont_conver,"Panel_effect_left")
    self.Panel_effect_right = g_seekWidgetByName(self.Panel_cont_conver,"Panel_effect_right")
    self.Image_no_list_conver = g_seekWidgetByName(self.Panel_cont_conver,"Image_no_list")
    self.Image_dan_item = g_seekWidgetByName(self.Panel_cont_conver,"Image_dan_item")
    g_loadTextureByCode(self.Image_dan_item,"res/icon/Item/item_"..g_tab("TAB_Item",1021,"Icon")..".png",self)

    self.Button_add = g_seekWidgetByName(self.Panel_cont_conver,"Button_item_add",handler(self,self.buyItem))
    self.Text_items_num = g_seekWidgetByName(self.Panel_cont_conver,"Text_items_num")
    -- self.Panel_hero_add = g_seekWidgetByName(self.Panel_cont_conver,"Panel_hero_add",handler(self,self.selectHero))
    self.Button_plus = g_seekWidgetByName(self.Panel_cont_conver,"Button_plus",handler(self,self.selectHero))
    self.Button_change = g_seekWidgetByName(self.Panel_cont_conver,"Button_change",handler(self,self.heroconver))
    self.Image_change_dan = g_seekWidgetByName(self.Button_change,"Image_change_dan")
    g_loadTextureByCode(self.Image_change_dan,"res/icon/Item/item_"..g_tab("TAB_Item",1021,"Icon")..".png",self)
    self.Text_change_num = g_seekWidgetByName(self.Button_change,"Text_change_num")
    self.Text_switch_btn = g_seekWidgetByName(self.Button_change,"Text_switch")
    self.Panel_heroplus_item = g_seekWidgetByName(self.Panel_cont_conver,"Panel_heroplus_item",handler(self,self.selectHero))
    self.Text_num_hero = g_seekWidgetByName(self.Panel_cont_conver,"Text_num_hero"):hide()
    self.typeBtns = {}  
    for i=1,6 do
        local Button_type = g_seekWidgetByName(self.Panel_cont_conver,"Button_type_"..i)
        Button_type.index = i
        
        local Image_select = g_seekWidgetByName(Button_type,"Image_select"):hide()
        -- if i == 6 then
        --     Image_select:show()
        -- end
        UIBase:addTouchEventListenerWithType(Button_type,handler(self,self.changeRace))
        table.insert( self.typeBtns, Button_type)
    end
    self.ListView_list_hero = g_seekWidgetByName(self.Panel_cont_conver,"ListView_list_hero")
    self:setHeroConver()
end

function UIBackOff:setConver( ... )
    if self.selectExChangeHero then
        local data = self.selectExChangeHero.data
        dump(self.selectExChangeHero.data)
        data.configid = self.costHero[1].configid
        data.count = 1
        g_openDlgWithName("UIReward",nil,{data})

        self:changeRace({index = 6})
    end
    self.Panel_heroplus_item:removeAllChildren()
    self.Panel_model_right:removeAllChildren()
    self.Panel_model_left:removeAllChildren()
    self.Text_num_hero:hide()
    self.Button_plus:show()
    self.selectExChangeHero = nil
    self.costHero = nil
    self.exchangeData = nil
    
    
end

function UIBackOff:setHeroConver()
    self.Text_change_num:setString(0)
    self.Text_items_num:setString(g_getBigNumString(ItemCache.getItemCount(1021)))
    self.Panel_model_left:removeAllChildren()
    self.Panel_model_right:removeAllChildren()

    self:changeRace({index = 6})      
end

function UIBackOff:selectCostHero(data)
    
    self.costHero = data
    if not data then
        self.Panel_heroplus_item:removeAllChildren()
        self.Text_num_hero:hide()
        self.Button_plus:show()
        self.Panel_model_right:removeAllChildren()
        self.Panel_model_left:removeAllChildren()
        self:changeRace({index = 6})
        self.Text_change_num:setString(0)
        return 
    end
    if not self.costHero[1] then 
        self.Panel_heroplus_item:removeAllChildren()
        self.Text_num_hero:setString(0 .."/"..self.exchangeData.HeroNumber)
        self.Button_plus:show()
        self.Panel_model_right:removeAllChildren()
        return 
    end
    
    self.Button_plus:hide()
    local skinId = 0
    for i,v in pairs(SkinCache.skinList) do
        if g_tab("TAB_Skin",v.configid,"HeroId") == self.costHero[1].configid  then
            skinId = v.configid
        end
    end
    if skinId > 0 then
        -- self.costHero[1].skinid = skinId
    end
    local nitem = G_ItemAll:icon({configid = self.costHero[1].configid , netData = self.costHero[1]})
    self.Panel_heroplus_item:addChild(nitem)
    g_seekWidgetByName(nitem,"Text_lv"):hide()
    self.Panel_model_right:removeAllChildren()
    -- self.text_hero_num:setString(#self.costHero.."/"..self.exchangeData.HeroNumber)
    self.Text_num_hero:show()
    self.Text_num_hero:setString(#self.costHero.."/"..self.exchangeData.HeroNumber)
    local modelid = LocalData.getHeroBaseInfo(self.costHero[1].configid, self.selectExChangeHero.data.star).RoleShapesID
    for i,v in pairs(SkinCache.skinList) do
        if g_tab("TAB_Skin",v.configid,"HeroId") == self.costHero[1].configid then
            -- modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
        end
    end
    local effect = GameEffect.createEffect(self,0, modelid, nil, nil, false, true)
    effect:setScale(0.45)
    effect:setPosition(cc.p(self.Panel_model_right:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_model_right)
end

function UIBackOff:heroconver()
    if not self.costHero or  #self.costHero < self.exchangeData.HeroNumber then
        g_showListTips(1561)
        return 
    end
    if ItemCache.getItemCount(self.exchangeData.u_Cost[1]) < self.exchangeData.u_Cost[2] then
        g_showItemNotEnough(self.exchangeData.u_Cost[1])
        return 
    end
    local str = string.format(g_getStrById(1674),g_tab("TAB_Item",self.exchangeData.u_Cost[1],"s_Name"),self.exchangeData.u_Cost[2])
    g_openDlgWithName("UISureAgain"):setData(str,function ()
        local reader = hero_pb.MSG_HERO_CHANGE_REQ()
        reader.heroid = self.selectExChangeHero.data.id
        for i,v in ipairs(self.costHero) do
            reader.changeid:append(v.id)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_CHANGE_REQ,reader)
    end)
    
    
end

function UIBackOff:changeRace(sender)
    self.selectExChangeHero = nil
    local data = {}
    local lockHero = {}
    print(sender.index)
    if sender.index == 6 then
        sender = self.typeBtns[6]
    end
    
    for i,v in ipairs(self.typeBtns) do
        print(sender.index , i) 
        if sender.index == i then
            print(sender.index == i)
            g_seekWidgetByName(v,"Image_select"):show()
        else
            g_seekWidgetByName(v,"Image_select"):hide()
        end
    end

    for i,v in ipairs(HeroCache.heroInfo) do
        if v.star >=10  then
            local hero = g_tab("TAB_Hero",v.configid)
            v.race = hero.HeroRace
            if v.race == 7 then
                v.race = 7
            elseif v.race == 4 then
                v.race = 5
            elseif v.race == 5 then
                v.race = 4
            elseif v.race == 1 then
                v.race = 3
            elseif v.race == 2 then
                v.race = 2
            elseif v.race == 3 then
                v.race = 1
            end
            if sender.index == 6 then
                if hero.HeroRace == 7 then
                else
                -- table.insert( data,v )
                    if v.lock == 1 or UISureAgainUnloads:GcheckSureAgain({v.id}, nil, true) then
                        table.insert(lockHero,v)
                    else
                        table.insert(data,v)
                    end
                end
            else
                if sender.index == hero.HeroRace  then
                    if v.lock == 1 or UISureAgainUnloads:GcheckSureAgain({v.id}, nil, true) then
                        table.insert(lockHero,v)
                    else
                        table.insert(data,v)
                    end
                end
            end    
        end
        
    end    
    table.sort(data,function(a,b)
        return g_sort_table_max(a,b,{"race","lv","fight"})
    end )
    table.sort(lockHero,function(a,b)
        return g_sort_table_max(a,b,{"race","lv","fight"})
    end )
    self.Image_no_list_conver:hide()
    for i,v in ipairs(lockHero) do
        local heroData = g_tab("TAB_Hero",v.configid)
        local HeroRace = heroData.HeroRace
        if sender.index  == HeroRace then
            table.insert(data,v)
        end
    end 
    if sender.index == 6 then
        for i,v in ipairs(lockHero) do
            table.insert( data,v)
        end
    end
    
    if #data == 0 then
        self.Image_no_list_conver:show()
    end
  --   self.ListView_list_hero:removeAllChildren()
  --   for i,v in ipairs(data) do
  --       local item = self.Panel_use_item:clone()
  --       local skinId = 0
  --       for i_,v_ in pairs(SkinCache.skinList) do
  --           if g_tab("TAB_Skin",v_.configid,"HeroId") == v.configid  then
  --               skinId = v_.configid
  --           end
  --       end
  --       if skinId > 0 then
  --           data.skinid = skinId
  --       end
  --       local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
  --       item:addChild(nitem)
  --       item.data = v
  --       item.nitem = nitem
  --       if UISureAgainUnloads:GcheckSureAgain({v.id})  then
        --  g_seekWidgetByName(nitem,"Image_lock_0"):show()
        -- end
  --       UIBase:addTouchEventListenerWithType(item,handler(self,self.setExchangeHero))
  --       self.ListView_list_hero:pushBackCustomItem(item)
  --   end
    self:stopAllActions()
    self.ListView_list_hero:removeAllChildren()
    g_createListViewItemWidth(self,self.ListView_list_hero,1,data,self.Panel_use_item,handler(self,self.updateHero),#data)

end

function UIBackOff:updateHero(item)
    local v = item.data
    local skinId = 0
    for i_,v_ in pairs(SkinCache.skinList) do
        if g_tab("TAB_Skin",v_.configid,"HeroId") == v.configid  then
            skinId = v_.configid
        end
    end
    if skinId > 0 then
        -- v.skinid = skinId
    end
    local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
    item:addChild(nitem)
    item.nitem = nitem
    if UISureAgainUnloads:GcheckSureAgain({v.id}, nil, true)  then
        g_seekWidgetByName(nitem,"Image_lock_0"):show()
    end
    UIBase:addTouchEventListenerWithType(item,handler(self,self.setExchangeHero))
end

function UIBackOff:setExchangeHero(sender)
    -- dump(sender.data)
    local func = function (  )
        g_seekWidgetByName(sender,"Image_lock_0"):hide()
        g_seekWidgetByName(sender.nitem,"Image_selected"):show()
        if self.selectExChangeHero and self.selectExChangeHero == sender then
            g_seekWidgetByName(self.selectExChangeHero.nitem,"Image_selected"):hide()
            self.selectExChangeHero = nil
            self:setConver()
        else
            if self.selectExChangeHero then
                g_seekWidgetByName(self.selectExChangeHero.nitem,"Image_selected"):hide()
            end
            g_seekWidgetByName(sender.nitem,"Image_selected"):show()
            self.selectExChangeHero = sender
            self.Panel_model_left:removeAllChildren()
            local modelid = LocalData.getHeroBaseInfo(sender.data.configid, sender.data.star).RoleShapesID
            for i,v in pairs(SkinCache.skinList) do
                if g_tab("TAB_Skin",v.configid,"HeroId") == sender.data.configid then
                    -- modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
                end
            end
            local effect = GameEffect.createEffect(self,0, modelid, nil, nil, false, true)
            effect:setScale(0.45)
            effect:setPosition(cc.p(self.Panel_model_left:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(self.Panel_model_left)
            local heroData = g_tab("TAB_Hero",sender.data.configid)
            self.exchangeData = {}
            -- if sender.data.star >= 13 then
            --     local stepbits = 0
            --     for i=1,4 do
            --         if g_isFinishByIndex(sender.data.stepbits,i) then
            --             stepbits = stepbits + 1
            --         end    
            --     end
            --     local costData1 = {}
            --     local costData2 = {}
            --     for i,v in ipairs(g_tabSrc("TAB_Exchange")) do
            --         if v.Star == 13 and heroData.HeroRace == v.HeroRace  then
            --             costData1 = v
            --             break
            --         end
            --     end
            --     local num = 0
            --     for i,v in ipairs(g_tabSrc("TAB_HeroLiberation")) do
            --         if v.StarID == sender.data.configid and sender.data.star > v.StarLevel and next(v.u_CostExchange)  then
            --             num = num + v.u_CostExchange[2]
            --             print("11111111111111",v.StarLevel,sender.data.star)
            --         end
            --         if v.StarID == sender.data.configid and sender.data.star == v.StarLevel and g_isFinishByIndex(sender.data.stepbits,v.StarStep) and next(v.u_CostExchange) then
            --             num = num + v.u_CostExchange[2]
            --         end
            --     end
            --     print(stepbits,sender.data.star)
            --     self.exchangeData = table.clone(costData1)
            --     self.exchangeData.u_Cost[2] = self.exchangeData.u_Cost[2] + num
            --     -- self.exchangeData.HeroNumber = self.exchangeData.HeroNumber + num
            -- else
                for i,v in ipairs(g_tabSrc("TAB_Exchange")) do
                    if v.Star == sender.data.star and heroData.HeroRace == v.HeroRace  then
                        self.exchangeData = v
                        break
                    end
                end
            -- end    
            self.Text_change_num:setString(self.exchangeData.u_Cost[2])
            self.Text_num_hero:show()
            self.Text_num_hero:setString(0 .."/"..self.exchangeData.HeroNumber)
        end
    end
    if UISureAgainUnloads:GcheckSureAgain({sender.data.id}, nil, true) then
        
        g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id}, allline = true,callfun = function ( ... )
            g_showListTips(1660)
            func()
        end})
    else
        func()    
    end
    
    

    
end

function UIBackOff:panelHeroSpace()

    self.Panel_star = g_seekWidgetByName(self.Panel_space_time_return,"Panel_star")
    self.Panel_star_high = g_seekWidgetByName(self.Panel_space_time_return,"Panel_star_high")
    self.Panel_star_next = g_seekWidgetByName(self.Panel_space_time_return,"Panel_star_next")
    self.Panel_star_high_next = g_seekWidgetByName(self.Panel_space_time_return,"Panel_star_high_next")
    self.Panel_name = g_seekWidgetByName(self.Panel_space_time_return,"Panel_name"):hide()
    self.Panel_model = g_seekWidgetByName(self.Panel_space_time_return,"Panel_model",handler(self,self.selectHero)):hide()
    self.Panel_up = g_seekWidgetByName(self.Panel_space_time_return,"Panel_up"):hide()
    self.Text_lv_now = g_seekWidgetByName(self.Panel_space_time_return,"Text_lv_now")
    self.Text_lv_next = g_seekWidgetByName(self.Panel_space_time_return,"Text_lv_next")
    self.Panel_hero_show = g_seekWidgetByName(self.Panel_space_time_return,"Panel_hero_show")
    self.Panel_hero = g_seekWidgetByName(self.Panel_space_time_return,"Panel_hero")
    self.Button_plus_space = g_seekWidgetByName(self.Panel_space_time_return,"Button_plus_space",handler(self,self.selectHero))
    self.Text_choice = g_seekWidgetByName(self.Panel_space_time_return,"Text_choice")
    self.Text_name = g_seekWidgetByName(self.Panel_space_time_return,"Text_name")
    self.Image_race = g_seekWidgetByName(self.Panel_space_time_return,"Image_race")
    self.Image_dan_3 = g_seekWidgetByName(self.Panel_space_time_return,"Image_dan")
    g_loadTextureByCode(self.Image_dan_3,"res/icon/Item/item_"..g_tab("TAB_Item",1021,"Icon")..".png",self)
    self.Text_num_3 = g_seekWidgetByName(self.Panel_space_time_return,"Text_num")
    self.Button_increase = g_seekWidgetByName(self.Panel_space_time_return,"Button_increase",handler(self,self.buyItem))
    g_seekWidgetByName(self.Panel_space_time_return,"Text_tip")
    self.Image_fallback_item = g_seekWidgetByName(self.Panel_space_time_return,"Image_fallback_item")
    g_loadTextureByCode(self.Image_fallback_item,"res/icon/Item/item_"..g_tab("TAB_Item",1021,"Icon")..".png",self)

    self.Text_fallback_num = g_seekWidgetByName(self.Panel_space_time_return,"Text_fallback_num")
    self.Text_fallback = g_seekWidgetByName(self.Panel_space_time_return,"Text_fallback")
    self.ListView_list = g_seekWidgetByName(self.Panel_space_time_return,"ListView_list")
    self.Text_choice = g_seekWidgetByName(self.Panel_space_time_return,"Text_choice")
    self.Button_fallback = g_seekWidgetByName(self.Panel_space_time_return,"Button_fallback",handler(self,self.fallback))

    self.Text_1_free_0 = g_seekWidgetByName(self.Button_fallback,"Text_1_free_0")
    self.Text_fallback = g_seekWidgetByName(self.Button_fallback,"Text_fallback")
    self.Text_fuli_0 = g_seekWidgetByName(self.Panel_space_time_return,"Text_fuli_0")
    self.Text_once_0 = g_seekWidgetByName(self.Panel_space_time_return,"Text_once_0")
    
    self:setSpaceOver()
    self:setSpaceList()
end
function UIBackOff:fallback()
    -- dump(self.returnHeromat)
    -- dump(self.spaceHero)
    local isFree = false
    if ActivityCache.isOpen1039 and  self.returnProgress2.condition[1] > self.returnProgress2.progress then
        isFree = true
    end
    print(isFree,"ssssss")

    if not self.returnHeromat or not self.spaceHero then
        g_showListTips(1421)
        return 
    end
    g_openDlgWithName("UITipsResolve",nil,{spaceHero = self.spaceHero,spaceData = self.spaceData,returnHeromat = self.returnHeromat,_type = 1,ifFree = isFree})
    -- local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
    -- reader.heroid = self.spaceHero.id
    -- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)
end

function UIBackOff:setSpaceOver( ... )
    self.Panel_hero_show:show()
    self.Panel_model:hide()
    self.Panel_model:removeAllChildren()
    self.Panel_up:hide()
    self.ListView_list:removeAllChildren()
    self.Text_choice:show()
    self.Panel_name:hide()
    self.Text_num_3:setString(g_getBigNumString(ItemCache.getItemCount(1021)))
end

function UIBackOff:setSpace(data)
    if not data then
        self:setSpaceOver()
        self:setSpaceList()
        self.spaceHero = nil
        return 
    end
    self.spaceHero = data
    -- self.Button_plus_space:hide()
    self.Panel_hero_show:hide()
    self.Text_choice:hide()
    self.Panel_model:removeAllChildren()
    local modelid = LocalData.getHeroBaseInfo(data.configid, data.star).RoleShapesID
    for i,v in pairs(SkinCache.skinList) do
        if g_tab("TAB_Skin",v.configid,"HeroId") == data.configid then
            -- modelid = modelid..g_tab("TAB_Skin",v.configid,"s_ModelId")
        end
    end
    local effect = GameEffect.createEffect(self,0, modelid, nil, nil, false, true)
    effect:setScale(0.45)
    effect:setPosition(cc.p(self.Panel_model:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_model)
    local herodata = g_tab("TAB_Hero",data.configid)
    self.Text_name:setString(herodata.s_Name)
    self.Image_race:loadTexture(self.raceImgs[herodata.HeroRace],1)
    self.Panel_name:show()
    self.Panel_model:show()
    self.Panel_up:show()
    self.spaceData = {}
    -- if data.star >= 13 then
    --     local stepbits = 0 
    --     for i=1,4 do
    --         if g_isFinishByIndex(data.stepbits,i) then
    --             stepbits = stepbits + 1
    --         end    
    --     end
    --     local spaceData = {}
    --     for i,v in ipairs(g_tabSrc("TAB_Return")) do
    --         if v.HeroStar == 13 and herodata.HeroRace == v.RaceId   then
    --             spaceData = v
    --             break
    --         end
    --     end
    --     local num = 0
    --     for i,v in ipairs(g_tabSrc("TAB_HeroLiberation")) do
    --         if v.StarID == data.configid and data.star > v.StarLevel and next(v.u_CostReturn) then
    --             num = num + v.u_CostReturn[2]
    --         end
    --         if v.StarID == data.configid and data.star == v.StarLevel and g_isFinishByIndex(data.stepbits,v.StarStep) and next(v.u_CostReturn) then
    --             num = num + v.u_CostReturn[2]
    --         end
    --     end
    --     self.spaceData = table.clone(spaceData)
    --     self.spaceData.u_Cost[2] = self.spaceData.u_Cost[2] + num
    -- else    
        for i,v in ipairs(g_tabSrc("TAB_Return")) do
            if v.HeroStar == data.star and herodata.HeroRace == v.RaceId  then
                self.spaceData = v
                break
            end
        end
    -- end    
    self.Text_fallback_num:setString(self.spaceData.u_Cost[2])

    g_setStar(self.Panel_star,self.Panel_star_high,data.star)
    g_setStar(self.Panel_star_next,self.Panel_star_high_next,self.spaceData.ReturnStar)
    self.Text_lv_now:setString(data.lv)
    if data.lv >=205 then
        self.Text_lv_next:setString(205)
    else
        self.Text_lv_next:setString(data.lv)
    end
    local reader = hero_pb.MSG_HERO_BEREBORN_PREVIEW_REQ()
    reader.heroid = data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_PREVIEW_REQ,reader)


end

function UIBackOff:initActivityData()
    self.returnProgress1 = {}
    self.returnProgress2 = {}
    if ActivityCache.isOpen1039 then
        for i,v in ipairs(ActivityCache.parameters1039.rule) do
            if v.ruletype == 9017 then
                if v.condition[2] == 2 then
                    self.returnProgress2 = v
                else
                    self.returnProgress1 = v    
                end
            end
        end
    end
end

function UIBackOff:setActivityUI( ... )
    --高级
    -- printLog(self.returnProgress2)
    -- printLog(self.returnProgress1)
    self.Text_once_0:hide()
    self.Text_fuli_0:hide()
    self.Text_1_free_0:hide()
    self.Image_fallback_item:show()
    self.Text_fallback_num:show()
    self.Text_fallback:show()
    if ActivityCache.isOpen1039   then
        if self.returnProgress2.condition[1] > self.returnProgress2.progress then
            self.Text_1_free_0:show()
            self.Image_fallback_item:hide()
            self.Text_fallback_num:hide()
            self.Text_fallback:hide()
        end
        self.Text_fuli_0:show()
        self.Text_once_0:show()
        local count = self.returnProgress2.condition[1] - self.returnProgress2.progress
        if count < 0 then
            count = 0
        end
        self.Text_once_0:setString(g_getStrById(2469)..count)
    end
    --低级
    self.Text_once:hide()
    self.Text_fuli:hide()
    self.Text_1_free:hide()
    self.Image_dan_back:show()
    self.Text_coin_num:show()
    self.Text_back_des:show()
    if ActivityCache.isOpen1039   then
        if self.returnProgress1.condition[1] > self.returnProgress1.progress then
            self.Text_1_free:show()
            self.Image_dan_back:hide()
            self.Text_coin_num:hide()
            self.Text_back_des:hide()
        end
        self.Text_fuli:show()
        self.Text_once:show()
        local count = self.returnProgress1.condition[1] - self.returnProgress1.progress
        if count < 0 then
            count = 0
        end
        self.Text_once:setString(g_getStrById(2469)..count)
    end
end

function UIBackOff:changeType(sender)
    self:initActivityData()
    self:setActivityUI()
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end

    self.selectPage = sender.index

    g_loadTextureByCode(self.Image_big_bg,"res/images/UIBackOff/backoff_bg_"..self.selectPage..".png",self)
    self:updateBtns()
    if self.selectPage == 1 then
        self.Panel_return_effect :show()
    else
        self.Panel_return_effect :hide()    
    end
    self:setSpace()
    self:setReturnHero()
    self:selectCostHero()
    for i,v in ipairs(self.panels) do
        v:hide()
    end
    self.panels[self.selectPage]:show()

end

function UIBackOff:openTips()
    -- body
end

function UIBackOff:choseLockHero()
    -- body
end

function UIBackOff:updateBtns()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            self.btnTexts[i]:setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            self.btnTexts[i]:setColor(cc.c3b(242,226,176 ))
		end
    end
end



function UIBackOff:buyItem( ... )
    if self.selectPage == 1 then
        g_showItemNotEnough(1020)
        -- g_showItemNotEnough(8001)
    else
        g_showItemNotEnough(1021)
    end

end

function UIBackOff:onMessage(msgId,reader)
    self.Text_items_num:setString(g_getBigNumString(ItemCache.getItemCount(1021)))
    self.Text_num_3:setString(g_getBigNumString(ItemCache.getItemCount(1021)))
    self.Text_num:setString(ItemCache.getItemCount(1020))
    if msgId == msg_pb.MSGID_HERO_BEREBORN_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            if self.selectPage == 1 then
                self:setReturnHero()
                self.Text_num:setString(ItemCache.getItemCount(1020))
                self.Panel_return_effect:removeAllChildren()
                local effect  = GameEffect.createEffect(self,4,114,nil,nil,false,false)
                effect:addTo(self.Panel_return_effect)
                effect:setPosition(self.Panel_return_effect:getContentSize().width/2,self.Panel_return_effect:getContentSize().height/2)
                effect.effect:setAnimation(0,"animation",false)

            else
                self:setSpaceOver()
                self:setSpaceList()
                self.spaceHero = nil
                self.returnHeromat = nil
            end
            
            if ActivityCache.isOpen1039 then
                if self.selectPage == 1 then
                    self.returnProgress1.progress = self.returnProgress1.progress + 1
                elseif self.selectPage == 3 then
                    self.returnProgress2.progress = self.returnProgress2.progress + 1
                end
            end
            self:setActivityUI()
            
        end
       
    elseif msgId == msg_pb.MSGID_HERO_CHANGE_RESP then  
        if reader.returncode == 0 then
            printLog(reader)
            g_award(reader)
            self:setConver()
        end
    elseif msgId == msg_pb.MSGID_HERO_BEREBORN_PREVIEW_RESP then
        if  reader.returncode == 0 then
            printLog(reader)
            local datas = {}
            local hero = {}

            if self.selectPage == 3 then
                hero.configid = self.spaceHero.configid
                hero.star = 9
                hero.count = 1
                hero.lv = math.min(self.spaceHero.lv,205)
                

            else
               
            end
            
            local itemid = {}
            local itemnum = {}
            local itemstar = {}
            for i,v in ipairs(reader.itemid) do
                table.insert( itemid,v )
            end
            for i,v in ipairs(reader.itemnum) do
                table.insert( itemnum,v )
            end
            for i,v in ipairs(reader.itemstar) do
                table.insert( itemstar,v )
            end
            for i,v in ipairs(itemid) do
                local data = {}
                data.configid = v
                data.count = itemnum[i]
                if itemstar[i] ~= 0 then
                    data.star = itemstar[i]
                else
                    data.star = g_tab('TAB_Item', data.configid, 'Star')
                end
                local HeroID = g_tab('TAB_Item', data.configid, 'HeroID')
                local skinid = 0
                if HeroID > 0 then
                    for m,n in pairs(SkinCache.skinList) do
                        if g_tab("TAB_Skin",n.configid,"HeroId") == HeroID  then
                            skinid = n.configid
                        end
                    end
                end
                -- data.skinid = skinid
                table.insert( datas, data)
            end
            self.returnHeromat = datas
            if self.selectPage == 3 then
                -- dump(datas)
                table.insert( datas, hero)
                self:setSpaceList(datas)
            else
                local isFree = false
                if self.selectPage == 1 then
                    if ActivityCache.isOpen1039 and  self.returnProgress1.condition[1] > self.returnProgress1.progress then
                        isFree = true
                    end
                end
               
                print(isFree,"ssssss")
                g_openDlgWithName("UITipsResolve",nil,{spaceHero = self.returnHero,spaceData = self.returnHeroCostData,returnHeromat = self.returnHeromat,_type = 3,ifFree = isFree})   
            end
            
        end        
    elseif msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if  reader.returncode == 0 then
            self.spaceHero = nil
            self.returnHeromat = nil
            if ActivityCache.isOpen1039 then
                if self.selectPage == 1 then
                    self.returnProgress1.progress = self.returnProgress1.progress + 1
                elseif self.selectPage == 3 then
                    self.returnProgress2.progress = self.returnProgress2.progress + 1
                end
            end
            self:setActivityUI()
        end    
    end
end

function UIBackOff:heroReturnEff()
    self.Panel_return_effect:removeAllChildren()
    -- print("====================99999999")
    g_closeDlgWithName("UITipsResolve")
    local effect  = GameEffect.createEffect(self,4,114,nil,function(  )
        local reader = hero_pb.MSG_HERO_BEREBORN_REQ()
        reader.heroid = self.returnHero.id
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BEREBORN_REQ,reader)
    end,false,false)
    effect:addTo(self.Panel_return_effect)
    effect:setPosition(self.Panel_return_effect:getContentSize().width/2,self.Panel_return_effect:getContentSize().height/2)
    effect.effect:setAnimation(0,"animation2",false)
end

function UIBackOff:setSpaceList(data)
    self.ListView_list:removeAllChildren()
    if not data then
        data = {10031,1001,8005}
        for i,v in ipairs(data) do
            local item = self.Panel_use_item:clone()
            local itemData = g_tab("TAB_Item",v)
            local data = {}
            data.configid = v
            -- if  itemData.Star == 5 then
                data.star = itemData.Star
            -- end
            local skinId = 0
            for i,v in pairs(SkinCache.skinList) do
                if g_tab("TAB_Skin",v.configid,"HeroId") == v  then
                    skinId = v.configid
                end
            end
            if skinId > 0 then
                -- v.skinid = skinId
            end
            local nitem = G_ItemAll:icon({configid = v,netData = data})
            item:addChild(nitem)
            g_showItemTips(item,{configid = v})
            self.ListView_list:pushBackCustomItem(item)
        end    
    else
        dump(data)
       --  for i,v in ipairs(data) do
       --     local item = self.Panel_use_item:clone()
       --     local itemData = g_tab("TAB_Item",v.configid)
           
       --     if not v.star and itemData.Star == 5 then
       --         v.star = itemData.Star
       --     end
           
       --     local skinId = 0
       --      for i_,v_ in pairs(SkinCache.skinList) do
       --          if g_tab("TAB_Skin",v_.configid,"HeroId") == v.configid  then
       --              skinId = v_.configid
       --          end
       --      end
       --      if skinId > 0 then
       --          v.skinid = skinId
       --      end
       --     local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
       --     item:addChild(nitem)
       --     g_showItemTips(item,{configid = v.configid})
       --     self.ListView_list:pushBackCustomItem(item)
       -- end    

       self:stopAllActions()
       self.ListView_list:removeAllChildren()
       g_createListViewItemWidth(self,self.ListView_list,1,data,self.Panel_use_item,handler(self,self.updateHero2),#data)
    end
  
end

function UIBackOff:updateHero2(item)
   local v = item.data
   local itemData = g_tab("TAB_Item",v.configid)
   
   if not v.star and itemData.Star == 5 then
       v.star = itemData.Star
   end
   
   local skinId = 0
    for i_,v_ in pairs(SkinCache.skinList) do
        if g_tab("TAB_Skin",v_.configid,"HeroId") == v.configid  then
            skinId = v_.configid
        end
    end
    if skinId > 0 then
        -- v.skinid = skinId
    end
   local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
   item:addChild(nitem)
   g_showItemTips(item,{configid = v.configid})
end

return UIBackOff