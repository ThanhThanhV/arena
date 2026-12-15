local UIChessShop = class("UIChessShop",UIBase)

function UIChessShop:onInit()
	self.csbPath = "res/ccs/UIHeroRaceShop.csb"
	self:createNode()
	
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_deposit = g_seekWidgetByName(self._root,"Text_deposit")
	self.goodsData = ShopCache.getShopData(39)
	dump(self.goodsData)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_191.png",self)
	self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",39,"u_DisplayCost")[1])))
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Shop",39,"u_DisplayCost")[1]..".png",self)
	g_createListViewItem(self,self.nodes.ListView_rank,2,self.goodsData.goods,self.nodes.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)

end

function UIChessShop:updateItem(item)
	local data = item.data
    data.shopId = 39
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    local Panel_buy = g_seekWidgetByName(item,"Image_1",handler(self,self.goBuy))
    local Text_sale = g_seekWidgetByName(item,"Text_sale")
    local Text_week = g_seekWidgetByName(item,"Text_week")
    local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
    Panel_buy.data = data
    local itemData ={}
    if data.limit == 2 then
        Text_week:setString(g_getStrById(1211))
    elseif data.limit == 3 then
        Text_week:setString(g_getStrById(3669))
    end
    Text_week:getVirtualRenderer():setMaxLineWidth(Text_week:getContentSize().width)
    Text_week:ignoreContentAdaptWithSize(true)
    print("=======data.itemId==",data.itemId)
    Text_item_name:setString(g_tab("TAB_Item",data.itemId,"s_Name"))
    g_setLabelScale(Text_item_name)
    if g_tab("TAB_Item",data.itemId,"ButtonType") == 5 then
        itemData.configid = data.itemId
        itemData.count = data.num
        itemData.star =  g_tab("TAB_Hero",data.itemId,"InitialStar")
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
        g_showItemTips(Panel_item,{configid = itemData.configid,netData = itemData,nogetway = true})
        Panel_item:addChild(nitem)
    else
        itemData.configid = data.itemId
        itemData.count = data.num
        -- dump(itemData)
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
        g_showItemTips(Panel_item,{configid = itemData.configid,netData = itemData,nogetway = true})
        Panel_item:addChild(nitem)    
    end
    Text_cost_num:setString(data.price)
    if data.discount/1000 >=10 then
        -- Image_sale:hide()
    else
        Text_sale:setString(data.discount/1000 ..g_getStrById(248))
    end
    dump(data.costid)
    local Text_num = g_seekWidgetByName(item,"Text_buy_num")
    Text_num:setString(data.buy_count.. "/"..data.max_buy)
    if data.buy_count >= data.max_buy then
        Image_over:show()
    end
    g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..data.costid..".png",self)
end

function UIChessShop:goBuy(sender)
	 if sender.data.max_buy - sender.data.buy_count <=0 and sender.data.max_buy ~= 0 then
        -- g_showFloatText(g_getStrById(894))
        g_showTipsById(894)
        return 
    end
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.costid,"s_Name")))
        return 
    end
    -- sender.data.shopId = self.shopId
    g_openDlgWithName("UIShopBuy",nil,sender.data)
end

function UIChessShop:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.ListView_rank:removeAllChildren()
        self.nodes.ListView_rank:stopAllActions()
        g_createListViewItem(self,self.nodes.ListView_rank,2,self.goodsData.goods,self.nodes.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)
	end
end

return UIChessShop