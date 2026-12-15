local UISupremacyShop = class("UISupremacyShop",UIBase)

function UISupremacyShop:onInit()
	self.csbPath = "res/ccs/UISupremacyShop.csb"
	self:createNode()
	self.limits = {
        1042,1688,1041
    }
    self.limitdesc = {
        3458,3460,3459
    }
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Text_deposit = g_seekWidgetByName(self._root,"Text_deposit")
	self.goodsData = ShopCache.getShopData(41)
	-- dump(self.goodsData)
    -- g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_191.png",self)
	self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",41,"u_DisplayCost")[1])))
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Shop",41,"u_DisplayCost")[1]..".png",self)
	g_createListViewItem(self,self.nodes.ListView_rank,2,self.goodsData.goods,self.nodes.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)

end

function UISupremacyShop:updateItem(item)
	local data = item.data
    data.shopId = 41
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    local Panel_buy = g_seekWidgetByName(item,"Panel_buy",handler(self,self.goBuy))
    local Text_sale = g_seekWidgetByName(item,"Text_sale")
    local Text_week = g_seekWidgetByName(item,"Text_week")
    local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
    local Image_sale = g_seekWidgetByName(item,"Image_sale")
    Panel_buy.data = data
    local itemData ={}
    if data.limit == 2 then
        -- Text_week:setString(g_getStrById(1211))
    elseif data.limit == 3 then
        -- Text_week:setString(g_getStrById(3669))
    end
    -- print("=======data.itemId==",data.itemId)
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
        Image_sale:hide()
    else
        Text_sale:setString(data.discount/1000 ..g_getStrById(248))
    end
    --  if g_player.vipLv < data.buyvipmin then
    --     g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4235), v.buyvipmin),out)
    -- else
    --     if data.max_buy == 0  then
    --         Text_xian:hide()
    --     else
  

    --         if data.limit and  data.limit ~= 0 then
    --             if data.limit == 4 then
    --                 g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4236),data.buy_count,data.max_buy ),out)
    --             else
    --                 if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
    --                     g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(self.limitdesc[data.limit]),data.buy_count,data.max_buy ),out) 
    --                 else
    --                     g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4237),g_getStrById(self.limits[data.limit]),data.buy_count,data.max_buy ),out) 
    --                 end
    --             end
    --         else
    --             if data.limit == 0 then
    --                 if data.max_buy > 0 and data.limitshow == 1 then
    --                     g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4238),data.buy_count,data.max_buy ),out)
    --                 end
    --             else
    --                 Text_xian:hide()    
    --             end
    --         end
    --     end
    -- end
    -- dump(data.costid)
    local Text_num = g_seekWidgetByName(item,"Text_buy_num")
    -- Text_num:setString(data.buy_count.. "/"..data.max_buy)
    if data.buy_count >= data.max_buy then
        Image_over:show()
    end
    g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..data.costid..".png",self)
end

function UISupremacyShop:goBuy(sender)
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

function UISupremacyShop:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.ListView_rank:removeAllChildren()
        self.nodes.ListView_rank:stopAllActions()
        g_createListViewItem(self,self.nodes.ListView_rank,2,self.goodsData.goods,self.nodes.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)
	end
end

return UISupremacyShop