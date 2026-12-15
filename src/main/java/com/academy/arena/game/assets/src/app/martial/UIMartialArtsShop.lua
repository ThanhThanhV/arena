local UIMartialArtsShop = class("UIMartialArtsShop",UIBase)

function UIMartialArtsShop:onInit()
    self.csbPath = "res/ccs/UIMartialArtsShop.csb"
    self:createNode()
    self.limits = {
        1042,1688,1041
    }
    self.limitdesc = {
        3458,3460,3459
    }
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_78.png",self)
    self.ListView_rank = g_seekWidgetByName(self._root,"ListView_rank")
    self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
    -- self.data = ShopCache.getShopData(8)
    self.goodsData = ShopCache.getShopData(14)
    dump(self.goodsData.goods)
    g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)
    g_showItemTips(self.nodes.Image_diamond,{configid = self.goodsData.goods[1].costid })
    self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(self.goodsData.goods[1].costid)))
    g_createListViewItem(self,self.ListView_rank,2,self.goodsData.goods,self.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)
end

function UIMartialArtsShop:updateItem(item)
    local data = item.data
    dump(data)
    data.shopId = 14
    v = data
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    local Panel_buy = g_seekWidgetByName(item,"Panel_buy",handler(self,self.goBuy))
    local Text_sale = g_seekWidgetByName(item,"Text_sale")
    local Image_sale = g_seekWidgetByName(item,"Image_sale")
    local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
    local Text_xian = g_seekWidgetByName(item,"Text_xian")
    local Text_19 = g_seekWidgetByName(item,"Text_19"):hide()
    Panel_buy.data = data
    local itemData ={}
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
        -- Text_sale:setString(data.discount/1000 ..g_getStrById(248))
        g_price_sell2off(Text_sale, data.discount/1000)
    end

    if g_player.vipLv < data.buyvipmin then
        g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4235), v.buyvipmin),out)
    else
        if data.max_buy == 0  then
            Text_xian:hide()
        else
  

            if data.limit and  data.limit ~= 0 then
                if data.limit == 4 then
                    g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4236),data.buy_count,data.max_buy ),out)
                else
                    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
                        g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(self.limitdesc[data.limit]),data.buy_count,data.max_buy ),out) 
                    else
                        g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4237),g_getStrById(self.limits[data.limit]),data.buy_count,data.max_buy ),out) 
                    end
                end
            else
                if data.limit == 0 then
                    if data.max_buy > 0 and data.limitshow == 1 then
                        g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4238),data.buy_count,data.max_buy ),out)
                    end
                else
                    Text_xian:hide()    
                end
            end
        end
    end
    if data.buy_count >= data.max_buy and  data.max_buy ~= 0 then
        Image_over:show()
    end    
    dump(data.costid)
    g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..data.costid..".png",self)
end
function UIMartialArtsShop:goBuy(sender)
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
function UIMartialArtsShop:onMessage(msgid,reader) 
    if msgid == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        self.nodes.Text_deposit:setString(g_getBigNumString( ItemCache.getItemCount(self.goodsData.goods[1].costid)))
        self.nodes.ListView_rank:stopAllActions()
        self.nodes.ListView_rank:removeAllChildren()
        g_createListViewItem(self,self.ListView_rank,2,self.goodsData.goods,self.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)
    end
end    

return UIMartialArtsShop