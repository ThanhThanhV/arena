local UIMagicWishShop = class("UIMagicWishShop",UIBase)

function UIMagicWishShop:initUI()
	self.csbPath = "UI/Prefabs/UIMagicWishShop.prefab"
	self:createNode()

	self.goodsData = ShopCache.getShopData(44)
	self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self:drawUI()
    -- dump(self.goodsData)
end

function UIMagicWishShop:drawUI()
    g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)
    g_showItemTips(self.nodes.Image_diamond,{configid = self.goodsData.goods[1].costid })
    self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
    self.nodes.ListView_rank = self.nodes.ListView_rank:GetComponent("LoopGridView")
    self.nodes.ListView_rank:InitGridView(0,function(gridView, index, row, colum)
        if index < 0  then
			return nil
		end

		local objItem = gridView:NewListViewItem("Panel_rank_show")
		self:updateItem(objItem,self.goodsData.goods[index+1])

		return objItem
    end)
    self.nodes.ListView_rank:SetListItemCount(#self.goodsData.goods)
end

function UIMagicWishShop:updateItem(item,itemData)
	local data = itemData
    data.shopId = 44
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    local Panel_buy = g_seekWidgetByName(item,"Panel_buy",handler(self,self.goBuy),nil, 1, nil, self.nodes.ListView_rank.gameObject)
    local Text_sale = g_seekWidgetByName(item,"Text_sale")
    local Image_sale = g_seekWidgetByName(item,"Image_sale")
    local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
    local Text_19 = g_seekWidgetByName(item,"Text_19")
    ExtendGameObject(Panel_buy)
    Panel_buy.data = data
    local itemData ={}
    Text_item_name:setString(g_tab("TAB_Item",data.itemId,"s_Name"))
    g_setLabelScale(Text_item_name)
    G_ItemAll:recyclePoolObject(Panel_item)
    if g_tab("TAB_Item",data.itemId,"ButtonType") == 5 then
        itemData.configid = data.itemId
        itemData.count = data.num
        itemData.star =  g_tab("TAB_Hero",data.itemId,"InitialStar")
    else
        itemData.configid = data.itemId
        itemData.count = data.num
        -- dump(itemData)
    end
    local nitem = G_ItemAll:getPoolObject({configid = itemData.configid,netData = itemData}).gameObject
    g_showItemTips(nitem,{configid = itemData.configid,netData = itemData,nogetway = true},1,self.nodes.ListView_rank.gameObject)
    Panel_item:pushBackCustomItem(nitem)
    Text_cost_num:setString(data.price)
    if data.buy_count >= data.max_buy then
        Image_over:show()
    end
    if data.discount/1000 >=10 then
        Image_sale:hide()
    else
        g_price_sell2off(Text_sale, data.discount/1000)
    end
    -- dump(data.costid)

    Text_19:setString(string.format(g_getStrById(261),data.buy_count,data.max_buy))
    g_setLabelScale(Text_19)
    g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..data.costid..".png",self)
end

function UIMagicWishShop:goBuy(sender)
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

function UIMagicWishShop:onMessage(msgid,reader) 
    if msgid == msg_pb.MSGID_SHOP_BUY_GOODS_RESP  then
        self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.ListView_rank:SetListItemCount(#self.goodsData.goods)
    end
end    

return UIMagicWishShop