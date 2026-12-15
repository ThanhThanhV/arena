local UIHighCall = class("UIHighCall",UIBase)

function UIHighCall:onInit()
    self.csbPath = "res/ccs/UIHighCall.csb"
	self:createNode()
    self.Button_close = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_mark = g_seekWidgetByName(self._root,"Button_mark",handler(self,self.showTips))
    self.Button_mark_1 = g_seekWidgetByName(self._root,"Button_mark_1",handler(self,self.helpTips))

    self.Panel_call = g_seekWidgetByName(self._root,"Panel_call")
    self.Panel_change = g_seekWidgetByName(self._root,"Panel_change")
    self.Panel_exchange = g_seekWidgetByName(self._root,"Panel_exchange")

    -- self.Button_exchange = g_seekWidgetByName(self._root,"Button_exchange",handler(self,self.changeType),nil,1.0)
    -- g_gray(self.Button_exchange)
    local node = g_seekWidgetByName(self._root,"Panel_three_btn")
    self.Button_call = g_seekWidgetByName(node,"Button_call",handler(self,self.changeType),nil,1.0)
    self.Button_change = g_seekWidgetByName(node,"Button_change",handler(self,self.changeType),nil,1.0)
    self.Button_exchange = g_seekWidgetByName(node,"Button_exchange",handler(self,self.changeType),nil,1.0)
    self.Button_item = g_seekWidgetByName(self._root,"Button_item",handler(self,self.hightHero))
    self.panel = {self.Panel_call,self.Panel_change,self.Panel_exchange}
    self.btns = {self.Button_call,self.Button_change,self.Button_exchange}
    
    self.Image_highback = g_seekWidgetByName(self._root,"Image_highback")
    self.Image_highfront = g_seekWidgetByName(self._root,"Image_highfront")
    self.Panel_hero_item_show = g_seekWidgetByName(self._root,"Panel_hero_item_show")
    self.Panel_effect_open = g_seekWidgetByName(self._root,"Panel_effect_open")
    g_loadTextureByCode(self.nodes.Image_banner, 'res/icon/UIActivity/activtiy_pub_28.png',self)

    -- self.Panel_exchange = g_seekWidgetByName(self._root,"Panel_exchange")
    self.playSpeedScale = {1,1.4,1.8}
    self.playSpeed = 1
    for i=1,3 do
        self.panel[1].index = i
        self.btns[i].index = i
    end
    self.exchangeBtns = {}
    for i=1,6 do
        local Button =  g_seekWidgetByName(self._root,"Button_"..i,handler(self,self.drawexchange),nil,1.0)
        Button.index = i
        Button.Image_be = g_seekWidgetByName(Button,"Image_be")
        table.insert( self.exchangeBtns,Button )
    end
    self.raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    self:drawUI()
    self:panelChangeUI()

    self.isFirstIn = true
    self.selectPage = self._args.page or 1
    self.item = {1008,1009,8020}
    for i,v in ipairs(self.icons) do
        local Image_coin_icon = g_seekWidgetByName(v,"Image_coin_icon")
        g_loadTextureByCode(Image_coin_icon,"res/icon/Item/item_"..self.item[i]..".png",self)
        g_showItemTips(Image_coin_icon,{configid = self.item[i]})
    end
    self:changeType({index = self.selectPage})    
    AudioUtils.playEffect('highcallcharacter')

end

function UIHighCall:drawUI()
    self.icons = {}
   
    for i=1,3 do
        local icon = g_seekWidgetByName(self._root,"Image_coin_"..i)
        table.insert( self.icons,icon)
    end
    self.item = {1008,1009,8020}
   
    
    self.Button_change_hero = g_seekWidgetByName(self.Panel_change,"Button_change_hero",handler(self,self.change)):hide()
    self.Text_change_hero_0 = g_seekWidgetByName(self.Panel_change,"Text_change_hero_0")
    self.Panel_operation = g_seekWidgetByName(self.Panel_change,"Panel_operation"):hide()
    if self.selectHeroId then
        self.Panel_operation:show()
    end
    self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
    self:addReddot(self.__cname, self.nodes.Button_gift, -16, -16, PlayerCache.hCallShopReddot, 3)
    self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.openGift))
    self.Button_gift_1 = g_seekWidgetByName(self._root,"Button_gift_1",handler(self,self.openGift))

    self.Panel_effect_show = g_seekWidgetByName(self._root,"Panel_effect_show")
    self.Panel_effect_show:removeAllChildren()
    -- self.Panel_effect_show:hide()
    self.effect  = GameEffect.createEffect(self,4,119,nil,nil,false)
    self.effect:addTo(self.Panel_effect_show)
    self.effect:setPosition(self.Panel_effect_open:getContentSize().width/2,self.Panel_effect_open:getContentSize().height/2)
    self.effect:setAnimation(0,"holdon",true)
    
    self:showReddot()
end

function UIHighCall:showTips( ... )
    g_openDlgWithName("UIRule",nil,{38})
end

function UIHighCall:helpTips( ... )
    g_openDlgWithName("UIRule",nil,{39})
end

function UIHighCall:openShop()
    -- g_openDlgWithName("UIShopRetail",DlgManager._ui,{_type = 1})
    -- self:showReddot()
    PushManager.push()
    g_openDlgWithName("UIShopCentre",DlgManager._ui,{2,nil,19})
end

function UIHighCall:openGift()
    -- self:showReddot()
    PushManager.push()
    -- g_showTipsById(161)
    -- g_openDlgWithName("UIShopRetail",DlgManager._ui,{_type = 2})
    g_openDlgWithName("UIShopCentre",DlgManager._ui,{2,nil,19})
end

function UIHighCall:changeType(sender)
    dump("456789132")
    self:stopAllActions()
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end
    self.isFirstIn = false
	self.selectPage = sender.index 

    self:updatePageBtns()
    for i,v in ipairs(self.panel) do
        v:hide()
    end

    self.panel[self.selectPage]:show()
    dump(self.selectPage)
    for i,v in ipairs(self.icons) do
       v:show() 
       local Image_coin_icon = g_seekWidgetByName(v,"Image_coin_icon")
       local Image_coin_icon_num = g_seekWidgetByName(v,"Image_coin_icon_num")
       g_loadTextureByCode(Image_coin_icon,"res/icon/Item/item_"..self.item[i]..".png",self)
       Image_coin_icon_num:setString(ItemCache.getItemCount(self.item[i]))
       g_showItemTips(Image_coin_icon,{configid = self.item[i]})
    end
   
	if self.selectPage == 1 then
        self:drawCallUI()
        self.Button_gift_1:hide()
        self.Button_gift:show()
        self.Button_item:show()
        self.Panel_effect_open:show()
    elseif self.selectPage == 2 then
        self:drawChangeUI() 
        self.Button_gift_1:hide()
        self.Button_gift:show()
        NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_INIT_REQ)   
        self.Button_item:hide()
        self.Panel_effect_open:hide()
    else
        for i,v in ipairs(self.icons) do
            if i~= 1 then
                v:hide()
            else
                local Image_coin_icon = g_seekWidgetByName(v,"Image_coin_icon")
                local Image_coin_icon_num = g_seekWidgetByName(v,"Image_coin_icon_num")
                g_loadTextureByCode(Image_coin_icon,"res/icon/Item/item_"..self.item[3]..".png",self)
                Image_coin_icon_num:setString(ItemCache.getItemCount(self.item[3]))
                g_showItemTips(Image_coin_icon,{configid = self.item[3]})
            end
            
        end
        self.Button_gift_1:show()
        self.Button_gift:hide()
        self.Panel_effect_open:hide()
        self:drawexchange({index = 1})
    end
    g_loadTextureByCode(self.Image_highback,"res/images/UIHighCall/call_high_"..self.selectPage..".png",self)
end

function UIHighCall:drawexchange(sender)
    self.Image_highfront:hide()
    self.Panel_effect_show:hide()
    g_seekWidgetByName(self.Image_highfront,"res/images/UIUighCall/call_high_3.png",self)
    self.data = {}
    self.selectRaceTypeHero = sender.index
    self.goodsData = ShopCache.getShopData(20)
    if self.selectRaceTypeHero == 1 then
        self.data = self.goodsData.goods
    else
        for i,v in ipairs(self.goodsData.goods) do
            local itemData = g_tab("TAB_Item",v.itemId)
            if itemData.HeroRace == self.selectRaceTypeHero - 1 then
                table.insert(self.data,v)
            end
        end
    end
    for i,v in ipairs(self.exchangeBtns) do
        if v.index == sender.index then
            v.Image_be:show()
        else
            v.Image_be:hide()
        end
    end
    local dalist = {}
    ActivityCache.gethandbookData()
    for i,v in ipairs(self.data) do
        if not table.indexOf(ActBase.delayedConfigs, g_tab("TAB_Item",v.itemId,"u_ComposeID")[1]) then
            table.insert(dalist, v)
        end
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_heros, -- 列表
        num = 4, --每行多少列
        datas = dalist, --所有数据
        item = self.nodes.Panel_hero, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIHighCall:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    
    -- HeroRace
    dump(item.data)
    item.data.shopId = 20
    local Image_bg = g_seekWidgetByName(item,"Image_bg")
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Image_camp  =g_seekWidgetByName(item,"Image_camp")
    local configid = g_tab("TAB_Item",item.data.itemId,"u_ComposeID")[1]
    Image_camp:loadTexture(self.raceImgs[g_tab("TAB_Item",configid,"HeroRace")],1)
    local Image_hero = g_seekWidgetByName(item,"Image_hero")
    local localData = g_tab("TAB_Hero",configid)
    local baseInfo = LocalData.getHeroBaseInfo(configid,localData.InitialStar)
    g_loadTextureByCode(Image_bg,"res/icon/HeroQuality/quality_"..baseInfo.Quality..".png",self)
    g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_"..baseInfo.Icon..".png",self)
    Text_name:setString(localData.s_Name)
    g_setLabelScale(Text_name)
    local Image_item = g_seekWidgetByName(item,"Image_item")
    g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",item.data.costid,"Icon")..".png",self)
    local Text_num = g_seekWidgetByName(item,"Text_num")
    Text_num:setString(item.data.price)
    local Text_qua = g_seekWidgetByName(item,"Text_qua")
    Text_qua:setString(g_getStrById(2918)..g_tab("TAB_Hero", configid, 's_ShowQuality'))
    UIBase:addTouchEventListenerWithType(item,handler(self,self.goBuy))

end
function UIHighCall:goBuy(sender)
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.costid,"s_Name")))
        return 
    end
    -- local Image_soldout = g_seekWidgetByName(sender,"Image_soldout")
    -- if Image_soldout:isVisible() then
    --     g_showTipsById(894)
    -- else
        g_openDlgWithName("UIShopBuy",nil,sender.data)
    -- end
end
function UIHighCall:drawCallUI()
    self.Image_highfront:show()
    self.Panel_effect_show:show()
    g_seekWidgetByName(self.Image_highfront,"res/images/UIUighCall/call_high_2.png",self)

    self.cardPanel = {}
    self.effectPanel = {}
    self.checkBtns = {}
    self.Image_card = {}
    for i=1,4 do
        local card = g_seekWidgetByName(self._root,"Panel_card_"..i,handler(self,self.selectCard))
        card.index = i
        table.insert( self.cardPanel,card )

        local effect = g_seekWidgetByName(self._root,"Panel_effect_"..i)
        effect.index = i
        table.insert( self.effectPanel,effect )

        local Panel_btn = g_seekWidgetByName(self._root,"Panel_btn_"..i,handler(self,self.lookHero))
        Panel_btn.index = i
        table.insert( self.checkBtns,Panel_btn )

        local Image_card = g_seekWidgetByName(self._root,"Image_card_"..i)
        Image_card.index = i
        table.insert( self.Image_card,Image_card )
    end

    self.Button_call_hero = g_seekWidgetByName(self._root,"Button_call_hero",handler(self,self.callHero))
    
    -- g_seekWidgetByName(self.Panel_change,"Button_item"):hide()

    -- g_seekWidgetByName(self.Panel_call,"Text_use_item_num"):setString(ItemCache.getItemCount(g_tab("TAB_ProphetCards",1,"u_Demand")[1]))
    
    -- g_loadTextureByCode(g_seekWidgetByName(self.Panel_call,"Image_use_item"),"res/icon/Item/item_"..g_tab("TAB_ProphetCards",1,"u_Demand")[1]..".png")
end

function UIHighCall:lookHero(sender)
    if self.call then
        return 
    end
    g_openDlgWithName("UICallShowTips",nil,{_type = sender.index})
end

function UIHighCall:selectCard(sender)
    if self.call then
        return 
    end
    self.selectCardIndex = sender.index
    for i,v in ipairs(self.effectPanel) do
        v:removeAllChildren()
        if v.index == sender.index then
            local effect  = GameEffect.createEffect(self,4,89,nil,nil,false,false)
            effect:addTo(v)
            effect:setPosition(v:getContentSize().width/2,v:getContentSize().height/2)
            effect.effect:setAnimation(0,"animation_"..v.index,true)
            self.Image_card[v.index]:hide()
            g_seekWidgetByName(self.checkBtns[v.index],"Text_des_"..v.index):hide()
        else
            v:removeAllChildren()
            self.Image_card[v.index]:show()
            g_seekWidgetByName(self.checkBtns[v.index],"Text_des_"..v.index):show()
        end
    end
    if g_manager:find("UIGuildTask") then
        print("---------------------------------")
        g_checkLearnTaskEnd(true)
    end
end

function UIHighCall:callHero(isShowEff)
    if self.call then
        return 
    end
    if not self.selectCardIndex then
        g_showTipsById(646)
        return 
    end
    if ItemCache.getItemCount(self.item[1]) <1 then
        g_showItemNotEnough(self.item[1])
        return 
    end
    if isShowEff == true then
        local reader = prophet_pb.MSG_PROPHET_CRYSTAL_REQ()
        reader.configid = self.selectCardIndex
        NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_CRYSTAL_REQ,reader)
        self.call = false
    else
        self.Panel_effect_show:hide()
        local effect  = GameEffect.createEffect(self,4,119,function ( eventName ) 
            if eventName == "back" then
                if g_manager:find("UIGuildTask") then
                    g_closeDlgWithName("UIGuildTask")
                end
                local reader = prophet_pb.MSG_PROPHET_CRYSTAL_REQ()
                reader.configid = self.selectCardIndex
                NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_CRYSTAL_REQ,reader)
                self.call = false
                if self.selectPage == 1 then
                    self.Panel_effect_show:show()
                end
            end
        end)    
        self.call = true
        effect:addTo(self.Panel_effect_open)
        effect:setPosition(self.Panel_effect_open:getContentSize().width/2,self.Panel_effect_open:getContentSize().height/2)
        effect.effect:setAnimation(0,"StartDraw",false)
        AudioUtils.playEffect('highfirst')
    end
    

end

function UIHighCall:hightHero()
    g_openDlgWithName("UIHighCallCard")
end

function UIHighCall:panelChangeUI( ... )
   

    self.Panel_my_hero = g_seekWidgetByName(self._root,"Panel_my_hero"):hide()

    self.Panel_hero_model = g_seekWidgetByName(self.Panel_my_hero,"Panel_hero_model")
    self.Panel_star = g_seekWidgetByName(self.Panel_my_hero,"Panel_star")
    self.Image_race_type = g_seekWidgetByName(self.Panel_my_hero,"Image_race_type")
    self.Text_lv = g_seekWidgetByName(self.Panel_my_hero,"Text_lv")
    self.Text_hero_name = g_seekWidgetByName(self.Panel_my_hero,"Text_hero_name")
    self.Image_enigma = g_seekWidgetByName(self.Panel_my_hero,"Image_enigma")
    self.Panel_effect_show_1 = g_seekWidgetByName(self._root,"Panel_effect_show_1")
    self.Panel_effect_show_2 = g_seekWidgetByName(self._root,"Panel_effect_show_2")

    self.Panel_change_hero = g_seekWidgetByName(self._root,"Panel_change_hero"):hide()
    self.Panel_hero_model_c = g_seekWidgetByName(self.Panel_change_hero,"Panel_hero_model")
    self.Panel_star_c = g_seekWidgetByName(self.Panel_change_hero,"Panel_star")
    self.Image_race_type_c = g_seekWidgetByName(self.Panel_change_hero,"Image_race_type")
    self.Text_lv_c = g_seekWidgetByName(self.Panel_change_hero,"Text_lv")
    self.Text_hero_name_c = g_seekWidgetByName(self.Panel_change_hero,"Text_hero_name")
    self.Image_enigma_c = g_seekWidgetByName(self.Panel_change_hero,"Image_enigma")
    self.Panel_effect_arrow = g_seekWidgetByName(self._root,"Panel_effect_arrow")
    -- self.currData = nil
    self.Panel_show_black = g_seekWidgetByName(self._root,"Panel_show_black")
    self.Panel_operation = g_seekWidgetByName(self._root,"Panel_operation")
    self.Button_cancels = g_seekWidgetByName(self._root,"Button_cancels",handler(self,self.cancelsChangeHero))
    self.Button_save = g_seekWidgetByName(self._root,"Button_save",handler(self,self.saveChangeHero))
    self.selectRaceTypeHero = 4
    self.typeBtns = {}
    for i=1,3 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.selectType))
        btn.index = i
        table.insert( self.typeBtns,btn )
    end
    self.Button_type_all = g_seekWidgetByName(self._root,"Button_type_all",handler(self,self.selectType))
    self.Button_type_all.index = 4
    table.insert( self.typeBtns,self.Button_type_all )
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.isFirstInHero = true
    
end

function UIHighCall:drawChangeUI()
    self.Image_highfront:hide()
    self.Panel_effect_show:hide()
    self.Panel_my_hero:hide()
    self.Panel_change_hero:hide()
    self.changeData = nil
    self.isFirstInHero = true
    self:selectType({index = self.selectRaceTypeHero})
    self:myHero()
    -- self:changeHero()
end

function UIHighCall:change()
    if ItemCache.getItemCount(self.selectChangeData.u_Demand[1]) <self.selectChangeData.u_Demand[2] then
        g_showItemNotEnough(self.selectChangeData.u_Demand[1])
        return 
    end
    if not self.currData or self.isChange then
        return 
    end
    self.isChange = true
    local reader = prophet_pb.MSG_PROPHET_EXCHANGE_REQ()
    reader.heroid = self.selectHeroId
    NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_EXCHANGE_REQ,reader)
end

function UIHighCall:drawList()
    self:stopAllActions()
    self.ListView_hero:removeAllItems()
    self.isShow = false
    local datas = {}
    local lockHero = {}
    for i,v in ipairs(HeroCache.heroInfo) do
        local heroData = g_tab("TAB_Hero",v.configid)
        local HeroRace = heroData.HeroRace
        local star = v.star
        local lockSort 
        
        if star >=4 and star <=5  then
            if HeroRace == 1 or HeroRace == 2 or HeroRace == 3 then
                if v.lock == 1 or UISureAgainUnloads:GcheckSureAgain({v.id}, nil, true) then
                    table.insert(lockHero,v)
                else
                    table.insert(datas,v)
                end
                
            end    
        end
    end
    
    local typeData = {}
    if self.selectRaceTypeHero == 4 then
        typeData = datas
    else
        for i,v in ipairs(datas) do
            local heroData = g_tab("TAB_Hero",v.configid)
            local HeroRace = heroData.HeroRace
            if self.selectRaceTypeHero == HeroRace then
                table.insert(typeData,v)
            end
        end    
    end
    -- dump(typeData)
    table.sort( typeData,function(a,b)
        -- return  g_sort_table_min(a,b,{"star","configid","id","fight","lv"})
        if a.star ~= b.star then
           return  a.star >b.star
        end
        if a.configid ~= b.configid then
            return  a.configid >b.configid
         end
         if a.id ~= b.id then
            return  a.id <b.id
         end
         if a.fight ~= b.fight then
            return  a.fight <b.fight
         end
         if a.lv ~= b.lv then
            return  a.lv <b.lv
         end
    end )
    table.sort( lockHero,function(a,b)
        -- return  g_sort_table_max(a,b,{"star","configid","id","fight","lv"})
        if a.star ~= b.star then
            return  a.star >b.star
         end
         if a.configid ~= b.configid then
             return  a.configid >b.configid
          end
          if a.id ~= b.id then
             return  a.id <b.id
          end
          if a.fight ~= b.fight then
             return  a.fight <b.fight
          end
          if a.lv ~= b.lv then
             return  a.lv <b.lv
          end
    end )
    for i,v in ipairs(lockHero) do
        local heroData = g_tab("TAB_Hero",v.configid)
        local HeroRace = heroData.HeroRace
        if self.selectRaceTypeHero == HeroRace then
            table.insert(typeData,v)
        end
    end 
    if self.selectRaceTypeHero == 4 then
        for i,v in ipairs(lockHero) do
            table.insert( typeData,v)
        end
    end
    g_createListViewItemWidth(self,self.ListView_hero,1,typeData,self.Panel_hero_item_show,handler(self,self.updateHero),#typeData,nil,nil,nil,nil)

end

function UIHighCall:updateHero(item)
    local data = {}
   
    data.configid = item.data.configid
    local nitem = G_ItemAll:icon({configid = data.configid,netData = item.data})
    if UISureAgainUnloads:GcheckSureAgain({item.data.id}, nil, true) or item.data.lock == 1 then
        g_seekWidgetByName(nitem,"Image_lock_0"):show()
        print("4444444444444444444444444444",item.data.id)

    end
    local Panel_hero_item = g_seekWidgetByName(item,"Panel_hero_item")
    Panel_hero_item:addChild(nitem)
    local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()
    if self.selectHeroId == item.data.id then
        g_seekWidgetByName(item,"Image_mask"):show()
        self.selectItem = item
        self.selectData = item.data
        self.currData = item.data  
        self.isShow = true
    end
    -- if item.data.lock == 1 then
    --     g_seekWidgetByName(nitem,"Image_lock_0"):show()
    -- end
    UIBase:addTouchEventListenerWithType(item,function()
        if item.data.lock == 1 then
            g_showListTips(1724)
            return 
        end
        local func = function (  )
            if self.selectItem   then
                -- if condition then
                --     -- body
                -- end
                g_seekWidgetByName(self.selectItem,"Image_mask"):hide()
            end
            self.selectHeroId = item.data.id
            self.selectData = item.data
            if Image_mask:isVisible() then
                Image_mask:hide()
                self.currData = nil
                self.changeData = nil
            else
                Image_mask:show()  
                self.currData = item.data  
            end
            if not self.selectItem then
                self.currData = item.data
            end
            g_seekWidgetByName(nitem,"Image_lock_0"):hide()
            self.selectItem = item
            self.selectItemPage = self.selectRaceTypeHero
            dump(self.selectItem.data)

            self.changeData = nil
            -- self.selectHeroId = nil
            self:myHero()
            self:changeHero()
            
        end
        if UISureAgainUnloads:GcheckSureAgain({item.data.id}, nil, true) then
           
            g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {item.data.id}, allline = true, callfun = function ( ... )
               func()
               g_showListTips(1660)
            end})
            return 
        end
        func()

    end)
end

function UIHighCall:selectType(sender)
    if self.isFirstInHero then
    else
        if self.selectRaceTypeHero == sender.index then
            return
        end
    end
    self.isFirstInHero = false
    self.selectRaceTypeHero = sender.index 
    self.selectItem = nil
    self:updateTypeBtns()
    
    self:drawList()

end
function UIHighCall:updateTypeBtns()
    for i,v in ipairs(self.typeBtns) do
		if i == self.selectRaceTypeHero then
            -- v:setBright(false)
            g_seekWidgetByName(v,"Image_select"):show()
		else
            -- v:setBright(true)
            g_seekWidgetByName(v,"Image_select"):hide()
		end
	end
end
function UIHighCall:cancelsChangeHero()
    NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_EXCHANGE_CANCEL_REQ)
    self.changeData = nil
    self:changeHero()
    -- self.Panel_show_black:show()
    -- self.Panel_operation:hide()
    -- self.Button_change_hero:show()
end
function UIHighCall:saveChangeHero()
    NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_EXCHANGE_SURE_REQ)
    self.Panel_show_black:show()
    self.Panel_operation:hide()
    self.Button_change_hero:show()
end

function UIHighCall:myHero()
    self.Panel_effect_show_1:removeAllChildren()
    if self.currData then
        self.Panel_my_hero:show()
    else
        self.Panel_my_hero:hide()
        local effect  = GameEffect.createEffect(self,4,87,nil,nil,false,false)
        effect:addTo(self.Panel_effect_show_1)
        effect:setPosition(self.Panel_effect_show_1:getContentSize().width/2,self.Panel_effect_show_1:getContentSize().height/2)
        effect.effect:setAnimation(0,"animation",true)
        return 
    end
    
    local heroData = g_tab("TAB_Hero",self.currData.configid)
    for i=1,5 do
        local star = g_seekWidgetByName(self.Panel_star,"Image_star_"..i):hide()
        if i<= self.currData.star then
            star:show()
        end
    end
    local image = {
        "common_33.png",
        "common_34.png",
        "common_35.png"
    }
    self.Image_enigma:hide()
    
    -- local hero = Hero:create({heroData = heroData,isFlipX = 1,parentPos = cc.p(self.myPanelHeros[pos]:getPosition()),initOrder = pos*10,fightUI = self})
    self.Panel_hero_model:removeAllChildren()
    -- local hero = Hero:create({heroData = self.currData,isFlipX = 1,parentPos = cc.p( self.Panel_effect_show_1:getContentSize().width/2,self.Panel_hero_model:getPositionY() ),fightUI = self})
    local RoleShapesID = LocalData.getHeroBaseInfo(self.currData.configid, self.currData.star).RoleShapesID
    dump(RoleShapesID)
    local hero = GameEffect.createEffect(self,0,RoleShapesID,nil,nil,false)
    hero:setScale(0.5)
    hero:setAnimation(0,"holdon",true)
    hero:setPosition(self.Panel_hero_model:getContentSize().width/2,0)
    hero:addTo(self.Panel_hero_model)
    self.Image_race_type:loadTexture(image[heroData.HeroRace],1)
    -- dump(self.currData)
    self.Text_lv:setString(self.currData.lv)
    self.Text_hero_name:setString(heroData.s_Name)
end

function UIHighCall:changeHero()
    self.Panel_effect_show_2:removeAllChildren()
    if self.currData then
        if not self.changeData then
            local effect  = GameEffect.createEffect(self,4,87,nil,nil,false,false)
            effect:addTo(self.Panel_effect_show_2)
            effect:setPosition(self.Panel_effect_show_2:getContentSize().width/2,self.Panel_effect_show_1:getContentSize().height/2)
            effect.effect:setAnimation(0,"animation",true)
        end
        self.Panel_change_hero:show()
        self.Button_change_hero:show()
        self.Panel_operation:hide()
        if not self.changeData then
            self.Panel_show_black:show()
            self.Panel_operation:hide()
            self.Button_change_hero:show()
        end
    else
        self.Panel_change_hero:hide()
       
        return 
    end
    
    local heroData = g_tab("TAB_Hero",self.currData.configid)
    for i=1,5 do
        local star = g_seekWidgetByName(self.Panel_star_c,"Image_star_"..i):hide()
        if i<= self.currData.star then
            star:show()
        end
    end
    local image = {
        "common_33.png",
        "common_34.png",
        "common_35.png"
    }
    self.Image_enigma_c:show()
    self.Panel_hero_model_c:removeAllChildren()
    self.Image_race_type_c:loadTexture(image[heroData.HeroRace],1)
    if self.changeData and self.changeData.lv then
        self.Text_lv_c:setString(self.changeData.lv)
    else
        self.Text_lv_c:setString(self.currData.lv)    
    end
    self.Text_hero_name_c:setString("???")
   
    -- if self.selectHeroId then
    --     self.Panel_operation:show()
    -- end
    dump(self.changeData)
    if self.changeData then
        self.Button_change_hero:show()
        self.Panel_operation:hide()
        local RoleShapesID = LocalData.getHeroBaseInfo(self.changeData.configid, self.changeData.InitialStar).RoleShapesID
        dump(RoleShapesID)
        local hero = GameEffect.createEffect(self,0,RoleShapesID,nil,nil,false)
        print(tolua.isnull(hero))
        local changeHeroData = g_tab("TAB_Hero",self.changeData.configid)
        hero:setScale(0.5)
        hero:setAnimation(0,"holdon",true)
        hero:setPosition(self.Panel_hero_model_c:getContentSize().width/2,0)
        hero:addTo(self.Panel_hero_model_c)
        self.Text_hero_name_c:setString(changeHeroData.s_Name)
        self.Image_enigma_c:hide()
        self.Button_change_hero:hide()
        self.Panel_operation:show()
    else
        self.Panel_show_black:show()
        self.Panel_operation:hide()
        self.Button_change_hero:show()
    end
    self.selectChangeData = {}
    for i,v in ipairs(g_tabSrc("TAB_ProphetExchange")) do
        local data = g_tab("TAB_Hero",self.selectData.configid)
        if data.HeroRace == v.Race and self.selectData.star == v.Star  then
            self.selectChangeData = v
        end
    end
    g_loadTextureByCode(g_seekWidgetByName(self.Button_change_hero,"Image_98"),"res/icon/Item/item_1009.png",self)
    self.Text_change_hero_0:setString(self.selectChangeData.u_Demand[2])
end

function UIHighCall:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIHighCall:onMessage(msgId,reader)
    -- self:drawUI()
	if msgId == msg_pb.MSGID_PROPHET_CRYSTAL_RESP then
		printLog(reader)
        if reader.returncode == 0 then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                data.award_type = v.award_type
                data.id = v.id
                table.insert( award,data )
            end
            g_openDlgWithName("UIReward",nil,{award = award,isShow = true})
        end
    elseif msgId == msg_pb.MSGID_PROPHET_EXCHANGE_RESP then  
        if reader.returncode == 0 then
            if self.currData then
               local heroid = reader.heroid
               self.changeData = g_tab("TAB_Hero",heroid)
               self.changeData.star = self.currData.Star
               self.changeData.configid = heroid
            --    cc.UserDefault:getInstance():setStringForKey(g_player.id.."highCall",)
                g_player.ready_prophet_heroid = self.currData.id
               
               self.Panel_show_black:hide()


                local effect  = GameEffect.createEffect(self,4,51,nil,function ( ... )
                    self.isChange = false
                    self:changeHero()
                end,true,false)
                effect:addTo(self.Panel_effect_arrow)
                effect:setPosition(self.Panel_effect_arrow:getContentSize().width/2,self.Panel_effect_arrow:getContentSize().height/2)
                effect.effect:setAnimation(0,"animation",false)
            end
        end
    elseif msgId == msg_pb.MSGID_PROPHET_EXCHANGE_SURE_RESP then    
        printLog(reader)
        if reader.returncode == 0 then
            --heroid
            g_player.ready_prophet_heroid = reader.heroid
            self.currData = HeroCache.getHeroInfo(reader.heroid)
            self.changeData = nil
            self.selectHeroId = reader.heroid
            self:myHero()
            self:changeHero()
            self:drawList()
        end
    elseif msgId == msg_pb.MSGID_PROPHET_INIT_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            self.currData = nil
            self.changeData = nil
            if reader.heroid ~= 0 then
                local currId = g_player.ready_prophet_heroid
                if currId and currId ~= "" then
                    self.currData = HeroCache.getHeroInfo(tonumber(currId))
                    if self.currData then
                        self.changeData = g_tab("TAB_Hero",reader.heroid)
                        self.changeData.star = reader.star
                        self.changeData.lv = reader.lv
                        self.changeData.configid = reader.heroid
                        self.selectData = self.currData
                        self.selectHeroId = self.currData.id
                        self:myHero()
                        self:changeHero()
                        self.Panel_show_black:hide()
                    end
                    
                end
            end
            

        end
    elseif msgId == msg_pb.MSGID_PROPHET_EXCHANGE_CANCEL_RESP then
        if reader.returncode == 0 then
            g_player.ready_prophet_heroid = 0
        end   
    end	
    
    self.item = {1008,1009,8020}
    if self.selectPage == 3 then
        local Image_coin_icon_num = g_seekWidgetByName(self.icons[1],"Image_coin_icon_num")
        Image_coin_icon_num:setString(ItemCache.getItemCount(self.item[3]))
    else
        for i,v in ipairs(self.icons) do
            local Image_coin_icon_num = g_seekWidgetByName(v,"Image_coin_icon_num")
            Image_coin_icon_num:setString(ItemCache.getItemCount(self.item[i]))
        end
    end
   
end

function UIHighCall:onExit( ... )
    if not g_manager:find("UICity") then
        g_openDlgWithName("UICity",DlgManager._view)
    end
end

return UIHighCall