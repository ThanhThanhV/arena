local UIShopCentre = class("UIShopCentre",UIBase)

function UIShopCentre:onInit( ... )
    self.csbPath = "res/ccs/UIShopCentre.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.selectPage = self._args[1] or 1
    self.selectPageType = self._args[2] or 1
    self.pageShopId = self._args[3] or 1
    -- self.selectPageType = 0
    -- self.selectPage = 1
    if self.pageShopId then
        self.shopScoreData = {}
        if self.selectPage == 2 then
            for i,v in ipairs(g_tabSrc("TAB_Shop")) do
                if v.ShopType == 3 then
                    table.insert(self.shopScoreData,v)
                end    
            end
            table.sort(self.shopScoreData,function ( a,b )
                return a.SubShopType <b.SubShopType
            end)

        end    
        if self.selectPage == 3 then
            for i,v in ipairs(g_tabSrc("TAB_Shop")) do
                if v.ShopType == 4 then
                    table.insert(self.shopScoreData,v)
                end    
            end
            table.sort(self.shopScoreData,function ( a,b )
                return a.SubShopType <b.SubShopType
            end)

        end

        for i,v in ipairs(self.shopScoreData) do
            -- print(i,v)
            if v.id == self.pageShopId then
                self.selectPageType = i
                break
            end    
        end
    end        
    self.btns = {}
    for i=1,5 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeType),nil,1.0)
        btn.index = i
        table.insert( self.btns, btn)
    end
    self.typeBtn = {}
    self.skinBtn = {}
    self.Panel_integral = g_seekWidgetByName(self._root,"Panel_integral")
    self.Panel_skin = g_seekWidgetByName(self._root,"Panel_skin")
    for i=1,5 do
        local btn = g_seekWidgetByName(self._root,"Image_btn_"..i,handler(self,self.changePageType))
        btn.selectPageType = i
        btn.initPosX = btn:getPositionX()
        g_seekWidgetByName(btn,"Text_btn")
        table.insert( self.typeBtn, btn)
        local sbtn = g_seekWidgetByName(self._root,"Image_skin_btn_"..i,handler(self,self.changePageType))
        sbtn.selectPageType = i
        table.insert( self.skinBtn, sbtn)
    end
    if self.selectPage > 4 then
        self.nodes.ListView_wide:jumpToPercentHorizontal(100)
    end
    -- if GuildCache.myGuildData.id > 0  then
    --     self.typeBtn[3]:getVirtualRenderer():setState(0)
    -- else
    --     self.typeBtn[3]:getVirtualRenderer():setState(1)     
    -- end
    self.limits = {
        1042,1688,1041
    }
    self.limitdesc = {
        3458,3460,3459
    }
    self.ListView_shop = g_seekWidgetByName(self._root,"ListView_shop")
    self.ListView_shop_integral = g_seekWidgetByName(self._root,"ListView_shop_integral")
    self.Panel_skin_show = g_seekWidgetByName(self._root,"Panel_skin_show")
    self.Panel_skill_show = g_seekWidgetByName(self._root,"Panel_skill_show")
    self.Panel_item_show = g_seekWidgetByName(self._root,"Panel_item_show")
    self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
    self.Panel_layers = g_seekWidgetByName(self._root,"Panel_layers")
    self.ListView_wide = g_seekWidgetByName(self._root,"ListView_wide")
    self.bottonPanel = {
        self.Panel_item_show,
        self.Panel_hero_show,
        self.Panel_item_show,
        self.Panel_skill_show,
        self.Panel_skin_show
    }

    self.Text_refresh_free_time = g_seekWidgetByName(self.Panel_skill_show,"Text_refresh_free_time")

    self:addTouchEventListenerWithType(self.nodes.Button_refresh,handler(self,self.goodsRefresh))
    self:addTouchEventListenerWithType(self.nodes.Button_refresh_free,handler(self,self.goodsRefresh))

    self.isFirstIn = true
    self.isFirstPageIn = true
    self.data = g_tabSrc("TAB_Goods")
    self.goodsData = {}
    self.shopData = g_tabSrc("TAB_Shop")
    -- NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_INIT_REQ)
    if g_is_ios_check then
    else
        self.Text_time = g_seekWidgetByName(self._root,"Text_time"):hide()
    end
    self:changeType({index = self.selectPage})
    self:showReddot()
    PushManager.push()

    if GAME_NAME == "xiyou" then
        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))


        self.Text_coins_num_2 = g_seekWidgetByName(self._root,"Text_coins_num_2")
        self.Text_coins_num_2:setString(g_getBigNumString(g_player.gold))
        self.Button_coins_add_2 = g_seekWidgetByName(self._root,"Button_coins_add_2",handler(self,self.openGoldUI))

    end

    --dump(ShopCache.getShopData(self.selectPage))
end

function UIShopCentre:openGoldUI()
    g_openDlgWithName("UIGold")
end

function UIShopCentre:Recharge( )
    --todo 充值界面
    -- g_showTipsById(161)
    self:close()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end


function UIShopCentre:changeType(sender)
    local shopId = 1
    if sender.index <3 then
        shopId = sender.index +1
    elseif sender.index >3 then
        shopId = sender.index + 5
    end
    if sender.index ~= 3 then
        local socr =  g_tab("TAB_Shop",shopId,"SourceID")
        print(socr)
        print(g_tab("TAB_Source",socr,"NeedPlayerLv"),"=================")
        if socr ~= 0 and g_tab("TAB_Source",socr,"NeedPlayerLv") > g_player.lv then
            g_openTips(string.format( g_getStrById(1621),g_tab("TAB_Source",socr,"NeedPlayerLv") ))
            return 
        end
    end
    self.shopScoreData = {}
    self.isFirstPageIn = true
	if self.isFirstIn then
	else
        self.selectPageType = 1
		if self.selectPage == sender.index then
			return
		end
    end
    self.selectPage = sender.index 
    self.Panel_integral:hide()
    self.Panel_skin:hide()
    -- self.selectPageType = nil
    if sender.index <2  then
        self.goodsData = ShopCache.getShopData(sender.index +1)
        self.iconIndex = sender.index + 1
    elseif  sender.index == 2 then
        self.Panel_integral:show()
        for i,v in ipairs(g_tabSrc("TAB_Shop")) do
            if v.ShopType == 3 then
                table.insert(self.shopScoreData,v)
            end    
        end
        table.sort(self.shopScoreData,function ( a,b )
            return a.SubShopType <b.SubShopType
        end)
        self:changePageType({selectPageType = self.selectPageType})
        -- self:drawPageBtn()
    elseif sender.index == 3 then
       
        self.Panel_integral:show()
        for i,v in ipairs(g_tabSrc("TAB_Shop")) do
            if v.ShopType == 4 then
                table.insert(self.shopScoreData,v)
            end    
        end
        table.sort(self.shopScoreData,function ( a,b )
            return a.SubShopType <b.SubShopType
        end)
        self:changePageType({selectPageType = self.selectPageType})
        -- self:drawPageBtn()
    elseif sender.index == 5 then
        -- self.Panel_integral:show()
        -- self:changePageType({selectPageType = self.selectPageType})
        -- self.goodsData = ShopCache.getShopData(10)
        -- self.iconIndex = sender.index + 1
        self.Panel_skin:show()
        self:changePageType({selectPageType = self.selectPageType})
    elseif sender.index > 3 then
        self.iconIndex = sender.index + 5
        self.goodsData = ShopCache.getShopData(sender.index + 5)      
    end
    
	-- dump(self.shopScoreData)
   
    for i,v in ipairs(self.bottonPanel) do
        v:hide() 
    end
    self.bottonPanel[sender.index]:show()
    self:updatePageBtns()
    self:setList()
    self:setBottomPanel(sender.index)
		
    self.isFirstIn = false

    self:setBtnRefresh()
    
end

function UIShopCentre:drawBtngrag()
    for i,v in ipairs(self.typeBtn) do
        local shopData = self.shopScoreData[v.selectPageType]
        v:setPositionX(v.initPosX + v:getContentSize().width/2)
        if shopData then
            local shopId = shopData.id
            local socr =  g_tab("TAB_Shop",shopId,"SourceID")
            local text = g_seekWidgetByName(v,"Text_btn")
            if socr ~= 0 and g_tab("TAB_Source",socr,"NeedPlayerLv") > g_player.lv then
                print("----------------->",i)
                v:loadTexture("ui_shopcentre_5.png",1)
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(127,127,127 ))
                v:getVirtualRenderer():setState(1)
            else
                v:loadTexture("ui_shopcentre_5.png",1)
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
                v:getVirtualRenderer():setState(0)
            end
            if i == self.selectPageType then
                v:loadTexture("ui_shopcentre_4.png",1)
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
            end
            text:setString(shopData.s_SubShopName)
        else
            v:hide()
        end
    end
end

function UIShopCentre:drawPageBtn()
    for i,v in ipairs(self.typeBtn) do
      
        local data = self.shopScoreData[i]
        local btn = v
        btn:setPositionX(btn.initPosX + btn:getContentSize().width/2)
        if data then
            btn:show()
            local text = g_seekWidgetByName(btn,"Text_btn")
            text:setString(data.s_SubShopName)
        else
            btn:hide()
        end    
    end
end

function UIShopCentre:setGoodsData()
    if self.selectPage <2  then
        self.goodsData = ShopCache.getShopData(self.selectPage +1)
    elseif self.selectPage == 2  then 
        self.goodsData = ShopCache.getShopData(self.shopScoreData[self.selectPageType].id )
    elseif self.selectPage == 3 then
        -- self.goodsData = ShopCache.getShopData(self.selectPageType +3)
        self.goodsData = ShopCache.getShopData(self.shopScoreData[self.selectPageType].id )
    elseif self.selectPage == 5 then
        self.goodsData = table.clone(ShopCache.getShopData(10))
        local goods = {}
        for i,v in ipairs(self.goodsData.goods) do
            if g_tab('TAB_Item', v.itemId, 'HeroRace') == self.selectPageType then
                table.insert(goods, v)
            end
        end
        self.goodsData.goods = goods
    elseif self.selectPage > 3 then
        self.goodsData = ShopCache.getShopData(self.selectPage + 5)      
    end
end

function UIShopCentre:setBtnRefresh(  )
 --刷新按钮
    self.nodes.Button_refresh:hide()
    self.nodes.Button_refresh_free:hide()
    print("++++++++++++++++++++++++++++++++",self.iconIndex)
     -- dump(self.goodsData.freecount)
     -- dump(self.goodsData.reset_count)
    -- dump(g_tab("TAB_Shop",self.iconIndex)) 
     if g_tab("TAB_Shop",self.iconIndex,"ManualRenovate") == 1 and self.iconIndex ~= 3 then
        -- if sender.type == 1 then
            if self.goodsData.reset_count >= g_tab("TAB_Shop",self.iconIndex,"RenovateLimit") and g_tab("TAB_Shop",self.iconIndex,"RenovateLimit") > 0 then
                self.nodes.Button_refresh:setBright(false)
                self.nodes.Button_refresh:setEnabled(false)
                -- Button_refresh_free:hide()
                -- self.nodes.Button_refresh:show()
            end
           
            -- local Button_refresh = g_seekWidgetByName(self.Panel_skill_show,"Button_refresh",handler(self,self.self.nodes.Button_refresh))
            local Text_refresh_free = g_seekWidgetByName(self.nodes.Button_refresh_free,"Text_refresh_free")
            Text_refresh_free:setString(g_getStrById(253).. string.format("(%s/%s)",self.goodsData.freecount,self.goodsData.maxfreecount))

            if g_tab("TAB_Shop",self.iconIndex,"ManualRenovate") == 1 then
                self.nodes.Button_refresh_free:show()
                self.nodes.Button_refresh:show()
            end    
            if self.goodsData.freecount == 0 then
                self.nodes.Button_refresh_free:hide()
                self.nodes.Button_refresh:show()
            else
                self.nodes.Button_refresh_free:show()
                self.nodes.Button_refresh:hide()
            end
            g_seekWidgetByName(self.nodes.Button_refresh,"Text_refresh")
            local Text_refresh_cost = g_seekWidgetByName(self.nodes.Button_refresh,"Text_refresh_cost")
            Text_refresh_cost:setString(g_tab("TAB_Shop",self.iconIndex,"CostBase"))
            local Image_coin = g_seekWidgetByName(self.nodes.Button_refresh,"Image_coin")
            g_loadTextureByCode(Image_coin,"res/icon/Item/item_"..g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]..".png",self)
        end
    -- end
end

function UIShopCentre:midnightRefresh()
    self:setList()
    self:setBottomPanel(self.selectPage)
end

function UIShopCentre:setList()
    self.data = self.goodsData.goods
    self.shopId = self.goodsData.configid
    -- dump(self.goodsData)
    local list 
    if self.selectPage == 3 or self.selectPage == 2 then
        list = self.ListView_shop_integral
        self.ListView_shop_integral:show()
        self.ListView_shop    :hide()
    elseif self.selectPage == 5 then
        list = self.ListView_shop_integral
        self.ListView_shop_integral:show()
        self.ListView_shop    :hide()
    else
        list = self.ListView_shop    
        self.ListView_shop_integral:hide()
        self.ListView_shop    :show()
    end
    self.ListView_shop_integral:removeAllChildren()
    self.ListView_shop:removeAllChildren()

    local item 
    local colnum = 3
    if GAME_NAME == "xiyou" then
        colnum = 2
    end
    for i,v in ipairs(self.data) do
        --dump(v)
        if i%colnum == 1 then
            item = self.Panel_layers:clone()
            for i=1,colnum do
                g_seekWidgetByName(item,"Panel_shop_item_"..i):hide()
            end
            list:pushBackCustomItem(item)
        end
        -- for i=1,3 do
        local k = i%colnum
        if k==0 then
            k = colnum
        end
            local goodItem = g_seekWidgetByName(item,"Panel_shop_item_"..k,handler(self,self.goBuy))
            self:itemAction(goodItem)
            goodItem:show()
            goodItem.data = v
            local itemPanel = g_seekWidgetByName(goodItem,"Panel_item")
            local itemData ={}
            if g_tab("TAB_Item",v.itemId,"ButtonType") == 5 or g_tab("TAB_Item",v.itemId,"ButtonType") == 3 or g_tab("TAB_Item",v.itemId,"ButtonType") == 1 then
                itemData.configid = v.itemId
                itemData.count = v.num
                itemData.star =  g_tab("TAB_Item",v.itemId,"Star")
                local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
                g_showItemTips(itemPanel,{configid = itemData.configid,netData = itemData,nogetway = true})
                itemPanel:addChild(nitem)
            else
                itemData.configid = v.itemId
                itemData.count = v.num
                --dump(itemData)
                local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
                g_showItemTips(itemPanel,{configid = itemData.configid,netData = itemData,nogetway = true})
                itemPanel:addChild(nitem)    
            end
            
            local Image_soldout = g_seekWidgetByName(goodItem,"Image_soldout")
            local Image_off = g_seekWidgetByName(goodItem,"Image_off")
            local Image_infor = g_seekWidgetByName(goodItem,"Image_infor")
            local Image_exclusive = g_seekWidgetByName(goodItem,"Image_exclusive"):hide()
            Image_soldout:hide()
            g_disGray(Image_off)
            g_disGray(Image_infor)
            if v.max_buy - v.buy_count <=0 and v.max_buy ~= 0 then
                g_gray(Image_off)
                g_gray(Image_infor)
                Image_soldout:show()
            end
            
            local Text_off = g_seekWidgetByName(goodItem,"Text_off")
            if v.discount == 10000 then
                Image_off:hide()
            else
                if GAME_NAME == "xiyou" then
                    Text_off:setString(v.discount/1000)    
                else
                    -- Text_off:setString(v.discount/1000 ..g_getStrById(248))  
                    if FAXINGNAME == "obt" then
                        g_price_sell2off(Text_off, v.discount/1000 .. "0%")  
                    else
                        g_price_sell2off(Text_off, v.discount/1000)
                    end
                end
            end

            local Image_grasp  = g_seekWidgetByName(goodItem,"Image_grasp")
            Image_grasp:hide()

            local Text_purchase = g_seekWidgetByName(goodItem,"Text_purchase")
            print(v.buyvipmin)
            local out = OUTLINE_FLAG
            if GAME_NAME == "xiyou" then
                out = nil
            end
            if g_player.vipLv < v.buyvipmin then
                -- Text_purchase:setString(string.format(g_getStrById(2239),v.buyvipmin))
                g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2239), v.buyvipmin),out)
            else
                if v.max_buy == 0  then
                    Text_purchase:hide()
                else
                    ---- dump(v.limit)
                    --dump(self.limits[v.limit])
    
                    if v.limit and  v.limit ~= 0 then
                        if v.limit == 4 then
                            g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2466),v.buy_count,v.max_buy ),out)
                        else
                            if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
                                g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(self.limitdesc[v.limit]),v.buy_count,v.max_buy ),out) 
                            else
                                g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(252),g_getStrById(self.limits[v.limit]),v.buy_count,v.max_buy ),out) 
                            end
                        end
                    else
                        if v.limit == 0 then
                            if v.max_buy > 0 and v.limitshow == 1 then
                                g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2180),v.buy_count,v.max_buy ),out)
                            end
                        else
                            Text_purchase:hide()    
                        end
                    end
                end
            end
            

            local Text_item_name = g_seekWidgetByName(goodItem,"Text_item_name")
            Text_item_name:setString(g_tab("TAB_Item",v.itemId,"s_Name"))
            g_setLabelScale(Text_item_name)

            if GAME_NAME == "xiyou" then
                Text_item_name:setColor(g_getColor(g_tab("TAB_Item",v.itemId,"Quality") + 1))
            end
            local Text_cost_num = g_seekWidgetByName(goodItem,"Text_cost_num")
            Text_cost_num:setString(v.price)

            local Image_item_icon = g_seekWidgetByName(goodItem,"Image_item_icon")
            g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..v.costid..".png",self)
        -- end
            if v.label == 1 then
                Image_exclusive:show()
            end
            if self.goodsData.configid == 9  then
                for i_,v_ in ipairs(g_tabSrc("TAB_LearnSkill")) do
                if v_.ItemId == v.itemId and v_.Lv ~= 4 then
                        -- Image_exclusive:show()
                        if table.indexOf(HeroCache.allLearn_skill,v_.SkillId) then

                            Image_grasp:show()
                            Image_grasp:loadTexture("common_118.png",1)
                            break
                            -- Image_grasp:show()
                            -- Image_grasp:loadTexture("common_217.png",1) 
                            -- break
                        end
                        -- break
                    end
                end
                
                -- for i_,v_ in ipairs(ItemCache.itemInfo) do
                --     if v_.configid == v.itemId then
                --         Image_grasp:show()
                --         Image_grasp:loadTexture("common_184.png",1)
                --         break
                --     end
                -- end
            end

    end
end

function UIShopCentre:goBuy(sender)
    
    if g_player.vipLv < sender.data.buyvipmin then
        g_openTips(string.format(g_getStrById(1685),g_checkShowSvip( sender.data.buyvipmin) ))
        return 
    end
    if sender.data.max_buy - sender.data.buy_count <=0 and sender.data.max_buy ~= 0 then
        g_showListTips(g_getStrById(894))
        return 
    end
    ---- dump(sender.data.costid)
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.costid,"s_Name")))
        return 
    end
    sender.data.shopId = self.shopId
    g_openDlgWithName("UIShopBuy",nil,sender.data)
end

function UIShopCentre:setBottomPanel(index)
    
    local Image_cost_coin = g_seekWidgetByName(self.Panel_item_show,"Image_cost_coin")
    local Text_cost_coin = g_seekWidgetByName(self.Panel_item_show,"Text_cost_coin")
    --dump(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost"))
    if index == 1 then
        -- g_loadTextureByCode(Image_cost_coin,"res/icon/Item/item_"..g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1] ..".png")
        Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])))
        g_createClickIcon(Image_cost_coin, g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1],self)
    elseif index == 3 then
        --dump(self.goodsData.goods[1])
       -- if self.selectPageType then
            -- g_loadTextureByCode(Image_cost_coin,"res/icon/Item/item_"..self.goodsData.goods[1].costid ..".png")
            g_createClickIcon(Image_cost_coin, self.goodsData.goods[1].costid,self)
            Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(self.goodsData.goods[1].costid)))
       -- end
    elseif index == 2 then
        if self.selectPageType == 1 then
            self:setHeroPanel()   
            self.nodes.Panel_hero_show:show()  
        else
            self.Panel_item_show:show()
            self.nodes.Panel_hero_show:hide()  
            g_createClickIcon(Image_cost_coin, self.goodsData.goods[1].costid,self)
            Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(self.goodsData.goods[1].costid)))  
        end    
    elseif index == 4 then
        self:skillPanel()  
    elseif index == 5 then
        self:skinPanel()         
    end
end

function UIShopCentre:setHeroPanel()
    g_seekWidgetByName(self.Panel_hero_show,"Button_account",handler(self,self.heroRule))
    self.Text_des10 = g_seekWidgetByName(self.Panel_hero_show,"Text_des10"):hide()
    local heroRefresh = g_seekWidgetByName(self.Panel_hero_show,"Button_reset",handler(self,self.heroRefresh))
    if ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]) < self.goodsData.reset_count then
        -- heroRefresh:setBright(false)
        -- heroRefresh:setEnabled(false)
    end
    g_seekWidgetByName(self.Panel_hero_show,"Text_reset")
    local Image_reset_coin =  g_seekWidgetByName(self.Panel_hero_show,"Image_reset_coin")
    g_loadTextureByCode(Image_reset_coin,"res/icon/Item/item_"..(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])..".png",self)
    local Text_reset_cost = g_seekWidgetByName(self.Panel_hero_show,"Text_reset_cost")
    Text_reset_cost:setString(g_getBigNumString(self.goodsData.reset_cost))
    local Image_cost_coin = g_seekWidgetByName(self.Panel_hero_show,"Image_cost_coin")
    local Text_cost_coin = g_seekWidgetByName(self.Panel_hero_show,"Text_cost_coin")
    -- g_loadTextureByCode(Image_cost_coin,"res/icon/Item/item_"..g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]..".png")
    g_createClickIcon(Image_cost_coin, g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1],self)
    Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])))
end

function UIShopCentre:heroRule( ... )
    g_openDlgWithName("UIRule",nil,{12})
end

function UIShopCentre:heroRefresh()
    if ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]) < self.goodsData.reset_cost then
        g_showItemNotEnough(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1],"s_Name")))
       return 
    end
    self:refresh()
end

function UIShopCentre:refresh()
    
   
    local reader = shop_pb.MSG_SHOP_RENOVATE_REQ()
	reader.configid = self.goodsData.configid
    NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_RENOVATE_REQ,reader)
end

function UIShopCentre:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_SHOP_RENOVATE_RESP then
        if reader.returncode == 0 then
            self:setList()
            self:setBottomPanel(self.selectPage)
        else
            -- g_showTipsById(reader.returncode)     
        end
    elseif msgId == msg_pb.MSGID_SHOP_UPDATE_RESP then
        if reader.returncode == 0 then
            self:setGoodsData()
            self:setList()
            self:setBottomPanel(self.selectPage) 
        end   
    elseif msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        if reader.returncode == 0 then
            self:setList()
            self:setBottomPanel(self.selectPage)
        end    
    elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
            self.Text_coins_num_2:setString(g_getBigNumString(g_player.gold))
        end
    end
end    


function UIShopCentre:skillPanel()
    g_seekWidgetByName(self.Panel_skill_show,"Text_refresh_free")
    g_seekWidgetByName(self.Panel_skill_show,"Text_refresh")
    local Text_refresh_times = g_seekWidgetByName(self.Panel_skill_show,"Text_refresh_times")
    --dump(self.goodsData)
    
    Text_refresh_times:setString(self.goodsData.reset_count.."/".. g_tab("TAB_Shop",self.iconIndex,"RenovateLimit"))
    local Image_cost_coin_1 = g_seekWidgetByName(self.Panel_skill_show,"Image_cost_coin_1")
    local Text_cost_coin_1 = g_seekWidgetByName(self.Panel_skill_show,"Text_cost_coin_1")
    local Image_cost_coin_2 = g_seekWidgetByName(self.Panel_skill_show,"Image_cost_coin_2")
    local Text_cost_coin_2 = g_seekWidgetByName(self.Panel_skill_show,"Text_cost_coin_2")
    -- g_loadTextureByCode(Image_cost_coin_1,"res/icon/Item/item_"..g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]..".png")
    g_createClickIcon(Image_cost_coin_1, g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1],self)
    -- g_tab("TAB_Item",configid,"Icon")
    -- g_tab()[1]
    ---- dump(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])
    print("==============================")
    Text_cost_coin_1:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])))
    -- g_loadTextureByCode(Image_cost_coin_2,"res/icon/Item/item_"..g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[2]..".png")
    g_createClickIcon(Image_cost_coin_2, g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[2],self)
    ---- dump(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[2])
    Text_cost_coin_2:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[2])))
    local Button_refresh_free = self.nodes.Button_refresh_free
    local skillRefresh =  self.nodes.Button_refresh
    skillRefresh:hide()
    if self.goodsData.reset_count >= g_tab("TAB_Shop",self.iconIndex,"RenovateLimit") then
        skillRefresh:setBright(false)
        skillRefresh:setEnabled(false)
        -- Button_refresh_free:hide()
        -- skillRefresh:show()
    end
   
    -- local Button_refresh = g_seekWidgetByName(self.Panel_skill_show,"Button_refresh",handler(self,self.skillRefresh))
    local Text_refresh_free = g_seekWidgetByName(self.nodes.Button_refresh_free,"Text_refresh_free")
    Text_refresh_free:setString(g_getStrById(253).. string.format("(%s/%s)",self.goodsData.freecount,self.goodsData.maxfreecount))
    if self.goodsData.freecount == 0 then
        Button_refresh_free:hide()
        skillRefresh:show()
    else
        Button_refresh_free:show()
        skillRefresh:hide()
    end
    dump(g_tab("TAB_Shop",self.iconIndex))
    -- if g_tab("TAB_Shop",self.iconIndex,"RenovateLimit") == 0  then
    --      Button_refresh_free:hide()
    --     skillRefresh:show()
    -- else
    --       Button_refresh_free:show()
    --     skillRefresh:hide()
    -- end      
    g_seekWidgetByName(self.nodes.Button_refresh,"Text_refresh")
    local Text_refresh_cost = g_seekWidgetByName(self.nodes.Button_refresh,"Text_refresh_cost")
    Text_refresh_cost:setString(g_tab("TAB_Shop",self.iconIndex,"CostBase"))
    local Image_coin = g_seekWidgetByName(self.nodes.Button_refresh,"Image_coin")
    g_loadTextureByCode(Image_coin,"res/icon/Item/item_"..g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]..".png",self)


end

function UIShopCentre:goodsRefresh()
    
    if self.goodsData.freecount == 0 and  ItemCache.getItemCount(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1]) < g_tab("TAB_Shop",self.iconIndex,"CostBase") then
        g_showItemNotEnough(g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1])
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",g_tab("TAB_Shop",self.iconIndex,"u_DisplayCost")[1],"s_Name")))
       return 
    end
    self:refresh()
end

function UIShopCentre:skinPanel()
    g_seekWidgetByName(self.Panel_skin_show,"Button_skin_shop",handler(self,self.skinShop))
    g_seekWidgetByName(self.Panel_skin_show,"Text_skin_shop")
    local Image_cost_coin = g_seekWidgetByName(self.Panel_skin_show,"Image_cost_coin")
    g_seekWidgetByName(Image_cost_coin,"res/icon/Item/item_".."8002"..".png")
    local Text_cost_coin = g_seekWidgetByName(self.Panel_skin_show,"Text_cost_coin")
    Text_cost_coin:setString(g_getBigNumString(g_player.diamond))
    ---- dump(self.iconIndex)
    -- g_loadTextureByCode(Image_cost_coin,"res/icon/Item/item_"..g_tab("TAB_Item",g_tab("TAB_Shop",10,"u_DisplayCost")[1],"Icon")..".png",self)
    g_createClickIcon(Image_cost_coin, g_tab("TAB_Shop",10,"u_DisplayCost")[1],self)
    Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",10,"u_DisplayCost")[1])))
end

function UIShopCentre:skinShop()
    
end

function UIShopCentre:updatePageBtns()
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
function UIShopCentre:update()
    if self.selectPage == 4 then
        self.Text_refresh_free_time:setString(self:getLeaveTimeH(self.goodsData.nextfreetime + g_init_zone_time + g_tab("TAB_Shop",self.iconIndex,"u_Param")[2] - g_server_time))
    end
end

function UIShopCentre:getLeaveTimeH(leaveSecond)
	local newHour = math.floor(leaveSecond/3600)
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60

	if leaveSecond < 0 then
		newHour = 0
		newMin = 0
		newSecond = 0
	end

	local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
	return str
end

function UIShopCentre:changePageType(sender)
    if self.isFirstPageIn then
        
    else 
        if self.selectPageType == sender.selectPageType then
            return
        end
    end
    if  self.shopScoreData[sender.selectPageType] then
        if self.shopScoreData[sender.selectPageType].id == 6 then
            if GuildCache.myGuildData.id > 0  then
            else
                g_showTipsById(324)
                return    
            end
        end
    end
    print('self.selectPage', self.selectPage)
    if self.selectPage == 3 then
        local shopId = self.shopScoreData[sender.selectPageType].id
        
        local socr =  g_tab("TAB_Shop",shopId,"SourceID")
        if socr ~= 0 and g_tab("TAB_Source",socr,"NeedPlayerLv") > g_player.lv then
            g_openTips(string.format( g_getStrById(1621),g_tab("TAB_Source",socr,"NeedPlayerLv") ))
            return 
        end
        print(self.shopScoreData[sender.selectPageType].id,"self.shopScoreData[self.selectPageType].id")
        self.goodsData = ShopCache.getShopData(self.shopScoreData[sender.selectPageType].id)
        --dump(ShopCache.getShopData)
        self.iconIndex = self.shopScoreData[sender.selectPageType].id
    	self.selectPageType = sender.selectPageType 
    	self.isFirstPageIn = false
        -- self:updatePageTypeBtns()
        self:drawBtngrag()
        self:setBottomPanel(3)
        self:setList()
        self:setBtnRefresh()
    elseif self.selectPage == 2 then 
         local shopId = self.shopScoreData[sender.selectPageType].id
        
        local socr =  g_tab("TAB_Shop",shopId,"SourceID")
        if socr ~= 0 and g_tab("TAB_Source",socr,"NeedPlayerLv") > g_player.lv then
            g_openTips(string.format( g_getStrById(1621),g_tab("TAB_Source",socr,"NeedPlayerLv") ))
            return 
        end
        self.goodsData = ShopCache.getShopData(self.shopScoreData[sender.selectPageType].id)
        --dump(ShopCache.getShopData)
        self.iconIndex = self.shopScoreData[sender.selectPageType].id
        self.selectPageType = sender.selectPageType 
        self.isFirstPageIn = false
        self:updatePageTypeBtns()
        self:setBottomPanel(2)
        self:setList()
        self:setBtnRefresh()
    elseif self.selectPage == 5 then
        self.goodsData = table.clone(ShopCache.getShopData(10))
        local goods = {}
        for i,v in ipairs(self.goodsData.goods) do
            if g_tab('TAB_Item', v.itemId, 'HeroRace') == sender.selectPageType then
                table.insert(goods, v)
            end
        end
        self.goodsData.goods = goods
        self.iconIndex =self.selectPage + 1
        self.selectPageType = sender.selectPageType 
        self.isFirstPageIn = false
        self:updatePageSkinBtns()
        self:setBottomPanel(5)
        self:setList()
        self:setBtnRefresh()
    end
end

function UIShopCentre:updatePageSkinBtns( ... )
     for i,v in ipairs(self.skinBtn) do
        if i == self.selectPageType then
            v:loadTexture("ui_shopcentre_4.png",1)
            g_seekWidgetByName(v,"Text_skin_btn"):setColor(cc.c3b(113,49,11 ))
        else
            v:loadTexture("ui_shopcentre_5.png",1)
            g_seekWidgetByName(v,"Text_skin_btn"):setColor(cc.c3b(242,226,176 ))
        end
    end
end

function UIShopCentre:updatePageTypeBtns( ... )
    for i,v in ipairs(self.typeBtn) do
		if i == self.selectPageType then
            v:loadTexture("ui_shopcentre_4.png",1)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
		else
            if self.shopScoreData[i] and self.shopScoreData[i].id == 6 and GuildCache.myGuildData.id <= 0 then
                v:loadTexture("ui_shopcentre_5.png",1)
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(127,127,127 ))
                v:getVirtualRenderer():setState(1)
            else
                local shopData = self.shopScoreData[v.selectPageType]
                if shopData then
                    local shopId = shopData.id
                    local socr =  g_tab("TAB_Shop",shopId,"SourceID")
                    if socr ~= 0 and g_tab("TAB_Source",socr,"NeedPlayerLv") > g_player.lv then
                        print("----------------->",i)
                        v:loadTexture("ui_shopcentre_5.png",1)
                        g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(127,127,127 ))
                        v:getVirtualRenderer():setState(1)
                    else
                        v:loadTexture("ui_shopcentre_5.png",1)
                        g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
                        v:getVirtualRenderer():setState(0)
                    end
                else
                    v:hide()
                end
            end
		end
	end
   

    -- if GAME_NAME == "xiyou" then
    --     if GuildCache.myGuildData.id == 0  then
    --         g_seekWidgetByName(self.typeBtn[3],"Text_btn"):setColor(cc.c3b(255,255,255))
    --     end
    -- end

    self:drawPageBtn()
end

function UIShopCentre:onExit( ... )
    if g_main_home and g_manager:find("UIChampion") then
        g_main_home:hide()
    end
end


function UIShopCentre:itemAction(node)
    if not self.isFirstIn then
        return 
    end
    node:setScaleX(0)
    local delay = cc.DelayTime:create(0.5)
    -- local action1 =  cc.ScaleTo:create(0.5,1.1)
    local action2 = cc.ScaleTo:create(0.3,1.0)
    -- local action1 = cc.ScaleBy:create(0.5, 1.1, 0.1)  
    -- local action2 = cc.ScaleBy:create(0.2, 1.0, 1.1) 
    local seq = cc.Sequence:create(action2)
    node:runAction(seq)
end

return UIShopCentre