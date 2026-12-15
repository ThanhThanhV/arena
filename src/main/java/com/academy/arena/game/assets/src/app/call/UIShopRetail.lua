local UIShopRetail = class("UIShopRetail",UIBase)

function UIShopRetail:onInit()
    self.csbPath = "res/ccs/UIShopRetail.csb"
    self:createNode()
    self._type = self._args._type
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_103.png",self)
    self.Button_close = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.selectRaceTypeHero = 6
    self.isFirstInHero = true
    self.btns = {}
    for i=1,6 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeType))
        btn.index = i
        if self._type == 2 then
            btn:hide()
        end
        table.insert( self.btns,btn )
    end
    self.limits = {
        1042,1688,1041
    }
    self.ListView_shop = g_seekWidgetByName(self._root,"ListView_shop")
    self.Panel_layers = g_seekWidgetByName(self._root,"Panel_layers")
    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    self.Text_cost_coin = g_seekWidgetByName(self._root,"Text_cost_coin")
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
    self.Panel_shop_item = g_seekWidgetByName(self._root,"Panel_shop_item")
    self.Text_times = g_seekWidgetByName(self._root,"Text_times")
    self.goodsData = ShopCache.getShopData(20)

    if self._type == 2 then
        self.goodsData = ShopCache.getShopData(19)
    else
        self.Text_times:hide()    
    end
    self.Image_title = g_seekWidgetByName(self._root,"Image_title")
    if self._type == 1 then
        g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_75.png",self)
        g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_".."8020"..".png",self)

    else
        g_loadTextureByCode(self.Image_title,"res/icon/UITitle/title_103.png",self)
        g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_".."1009"..".png",self)

    end
    dump(self.goodsData)
    self:changeType({index = self.selectRaceTypeHero})
    self:setNumCoin()

end

function UIShopRetail:setNumCoin()
    if self._type == 1 then
        self.Text_cost_coin:setString(ItemCache.getItemCount(8020))
     else
        self.Text_cost_coin:setString(ItemCache.getItemCount(1009))
    end
end

function UIShopRetail:changeType(sender)
    self:stopAllActions()
    if self._type == 1 then
        if self.isFirstInHero then
        else
            if self.selectRaceTypeHero == sender.index then
                return
            end
        end
        
        self.selectRaceTypeHero = sender.index 
        self:updateTypeBtns()
        self.ListView_shop:removeAllChildren()
        self.data = {}
        if self.selectRaceTypeHero == 6 then
            self.data = self.goodsData.goods
        else
            for i,v in ipairs(self.goodsData.goods) do
                local itemData = g_tab("TAB_Item",v.itemId)
                if itemData.HeroRace == self.selectRaceTypeHero then
                    table.insert(self.data,v)
                end
            end
        end
        if #self.data == 0 then
            self.Image_no_list:show()
        else
            self.Image_no_list:hide()    
        end
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_shop, -- 列表
            num = 2, --每行多少列
            datas = self.data, --所有数据
            item = self.nodes.Panel_shop_item, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
        -- g_createListViewItem(self,self.ListView_shop,2,self.data,self.Panel_shop_item,handler(self,self.updateItem),#self.data)
    else
        if  self.goodsData then
            self.data = self.goodsData.goods
            if #self.data == 0 then
                self.Image_no_list:show()
            else
                self.Image_no_list:hide()    
            end
            g_createListViewItem(self,self.ListView_shop,2,self.data,self.Panel_shop_item,handler(self,self.updateItem),#self.data)
        else
            self.Image_no_list:show()
        end
        
    end
    
    -- self:drawList()
end

function UIShopRetail:updateItem(item)
    local v = item.data
    if self._type == 2 then
        item.data.shopId = 19
    else
        item.data.shopId = 20
    end
    local goodItem = item
    local itemPanel = g_seekWidgetByName(goodItem,"Panel_item")
    local itemData ={}
    if g_tab("TAB_Item",v.itemId,"ButtonType") == 5 then
        itemData.configid = v.itemId
        itemData.count = v.num
        itemData.star =  g_tab("TAB_Hero",v.itemId,"InitialStar")
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
        itemPanel:addChild(nitem)
        g_showItemTips(item,{configid = itemData.configid,netData = itemData})
    else
        itemData.configid = v.itemId
        itemData.count = v.num
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
        itemPanel:addChild(nitem)   
        -- if #itemData ~= 0 then
            g_showItemTips(item,{configid = v.itemId,netData = itemData}) 
        -- end
    end
    g_showItemTips(itemPanel,{configid = v.itemId}) 
    local Image_soldout = g_seekWidgetByName(goodItem,"Image_soldout")
    Image_soldout:hide()
    Image_soldout:setLocalZOrder(888)
    if  v.max_buy ~= 0 then

         if v.max_buy - v.buy_count <=0 then
            Image_soldout:show()
        end
     end   
   
    local Text_off = g_seekWidgetByName(goodItem,"Text_off")
    if v.ishot == 0 then
        g_seekWidgetByName(goodItem,"Image_off"):hide()
    else
        -- Text_off:setString(v.ishot..g_getStrById(248))  
        g_price_sell2off(Text_off, v.ishot)  
    end

    local Image_grasp  = g_seekWidgetByName(goodItem,"Image_grasp")
    Image_grasp:hide()
    local Text_purchase = g_seekWidgetByName(goodItem,"Text_purchase"):hide()

    if g_player.vipLv < v.buyvipmin then
        if item.copytxt then
            item.copytxt:setString(string.format(g_getStrById(2239), v.buyvipmin))
        else
            item.copytxt = g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2239), v.buyvipmin))
        end
    else
        -- if  v.max_buy ~= 0 then
        --     Text_purchase:show()
        --     g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(252),g_getStrById(1042),v.buy_count,v.max_buy ),OUTLINE_FLAG)
        -- end   
        if v.max_buy == 0  then
            Text_purchase:hide()
        else
            -- dump(v.limit)
            -- dump(self.limits[v.limit])

            if v.limit and  v.limit ~= 0 then
                if item.copytxt then
                    item.copytxt:setString(string.format(g_getStrById(2258),g_getStrById(self.limits[v.limit]),v.buy_count,v.max_buy ))
                else
                    item.copytxt = g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2258),g_getStrById(self.limits[v.limit]),v.buy_count,v.max_buy ))
                end
            else
                if v.limit == 0 then
                    if v.max_buy > 0 and v.limitshow == 1 then
                        if item.copytxt then
                            item.copytxt:setString(string.format(g_getStrById(2180),v.buy_count,v.max_buy ))
                        else
                            item.copytxt = g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2180),v.buy_count,v.max_buy ))
                        end
                    end
                else
                    Text_purchase:hide()    
                end
            end
        end
    end
    if (FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya")) and item.copytxt then
        item.copytxt:setContentSize(140,0)
        item.copytxt:ignoreContentAdaptWithSize(false)
        item.copytxt:formatText()
    end
    if (FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2")and item.copytxt  then
         item.copytxt:setContentSize(130,0)
        item.copytxt:ignoreContentAdaptWithSize(false)
        item.copytxt:formatText()
    end
    local Text_item_name = g_seekWidgetByName(goodItem,"Text_item_name")
    Text_item_name:setString(g_tab("TAB_Item",v.itemId,"s_Name"))
    g_setLabelScale(Text_item_name)

    local Text_cost_num = g_seekWidgetByName(goodItem,"Text_cost_num")
    Text_cost_num:setString(v.price)

    local Image_item_icon = g_seekWidgetByName(goodItem,"Image_item_icon")
    g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..v.costid..".png",self)

    UIBase:addTouchEventListenerWithType(item,handler(self,self.goBuy))
end

-- function UIShopRetail:drawList()
--     self.data = self.goodsData.goods
--     dump(self.data)
--     -- local list 
--     -- if self.selectPage == 3 then
--     --     list = self.ListView_shop_integral
--     --     self.ListView_shop_integral:show()
--     --     self.ListView_shop    :hide()
--     -- else
--     --     list = self.ListView_shop    
--     --     self.ListView_shop_integral:hide()
--     --     self.ListView_shop    :show()
--     -- end
--     -- self.ListView_shop_integral:removeAllChildren()
--     self.ListView_shop:removeAllChildren()

--     local item 
--     for i,v in ipairs(self.data) do
--         -- dump(v)
--         if i%3 == 1 then
--             item = self.Panel_layers:clone()
--             for i=1,3 do
--                 g_seekWidgetByName(item,"Panel_shop_item_"..i):hide()
--             end
--             self.ListView_shop:pushBackCustomItem(item)
--         end
--         -- for i=1,3 do
--         local k = i%3
--         if k==0 then
--             k = 3
--         end
--             local goodItem = g_seekWidgetByName(item,"Panel_shop_item_"..k,handler(self,self.goBuy))
--             if self.isFirstInHero then
--                 self:itemAction(goodItem)
--             end
            
--             goodItem:show()
--             goodItem.data = v
--             local itemPanel = g_seekWidgetByName(goodItem,"Panel_item")
--             local itemData ={}
--             if g_tab("TAB_Item",v.itemId,"ButtonType") == 5 then
--                 itemData.configid = v.itemId
--                 itemData.count = v.num
--                 itemData.star =  g_tab("TAB_Hero",v.itemId,"InitialStar")
--                 local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
--                 itemPanel:addChild(nitem)
--                 g_showItemTips(goodItem,{configid = itemData.configid,netData = itemData})
--             else
--                 itemData.configid = v.itemId
--                 itemData.count = v.num
--                 local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
--                 itemPanel:addChild(nitem)   
--                 if #itemData ~= 0 then
--                     g_showItemTips(goodItem,{configid = itemData.configid,netData = itemData}) 
--                 end
--             end
            
--             local Image_soldout = g_seekWidgetByName(goodItem,"Image_soldout")
--             Image_soldout:hide()
--             if v.max_buy - v.buy_count <=0 then
--                 Image_soldout:show()
--             end
--             local Text_off = g_seekWidgetByName(goodItem,"Text_off")
--             if v.ishot == 0 then
--                 g_seekWidgetByName(goodItem,"Image_off"):hide()
--             else
--                 Text_off:setString(v.ishot..g_getStrById(248))    
--             end

--             local Image_grasp  = g_seekWidgetByName(goodItem,"Image_grasp")
--             Image_grasp:hide()

--             local Text_purchase = g_seekWidgetByName(goodItem,"Text_purchase")
--             g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(252),v.buy_count,v.max_buy ),OUTLINE_FLAG)

--             local Text_item_name = g_seekWidgetByName(goodItem,"Text_item_name")
--             Text_item_name:setString(g_tab("TAB_Item",v.itemId,"s_Name"))

--             local Text_cost_num = g_seekWidgetByName(goodItem,"Text_cost_num")
--             Text_cost_num:setString(v.price)

--             local Image_item_icon = g_seekWidgetByName(goodItem,"Image_item_icon")
--             g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..v.costid..".png")
--         -- end

--     end
-- end

function UIShopRetail:goBuy(sender)
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.costid,"s_Name")))
        return 
    end
    local Image_soldout = g_seekWidgetByName(sender,"Image_soldout")
    if Image_soldout:isVisible() then
        g_showTipsById(894)
    else
        g_openDlgWithName("UIShopBuy",nil,sender.data)
    end
end

function UIShopRetail:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        if reader.returncode == 0 then
            if self._type == 1 then
                self.Text_cost_coin:setString(ItemCache.getItemCount(8020))
             else
                self.Text_cost_coin:setString(ItemCache.getItemCount(1009))
            end
            for i,cell in ipairs(self.ListView_shop.cells) do
                if cell and cell.data and cell.data.id == reader.goods.id then
                    self:updateItem(cell)
                    break
                end
            end
        end
    end   
end

function UIShopRetail:updateTypeBtns()
    for i,v in ipairs(self.btns) do
		if i == self.selectRaceTypeHero then
            -- v:setBright(false)
            g_seekWidgetByName(v,"Image_select"):show()
		else
            -- v:setBright(true)
            g_seekWidgetByName(v,"Image_select"):hide()
		end
	end
end



return UIShopRetail