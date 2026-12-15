local UIDuelKingdomShop = class("UIDuelKingdomShop",UIBase)

function UIDuelKingdomShop:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomShop.csb"
	self:createNode()

	self.goodsData = ShopCache.getShopData(38)
	self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self:drawUI()
    -- dump(self.goodsData)
end

function UIDuelKingdomShop:drawUI()
    g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)
    g_showItemTips(self.nodes.Image_diamond,{configid = self.goodsData.goods[1].costid })
    self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
	local args = {
		parentUI = self, -- 父节点
		listView = self.nodes.ListView_rank, -- 列表
		num = 2, --每行多少列
		datas = self.goodsData.goods, --所有数据
		item = self.Panel_rank_show, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		maxNum = #self.goodsData.goods,
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIDuelKingdomShop:updateItem(item)
	local data = item.data
    data.shopId = 38
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    local Panel_buy = g_seekWidgetByName(item,"Panel_buy",handler(self,self.goBuy))
    local Text_sale = g_seekWidgetByName(item,"Text_sale")
    local Image_sale = g_seekWidgetByName(item,"Image_sale")
    local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
    local Text_19 = g_seekWidgetByName(item,"Text_19")
    Panel_buy.data = data
    local itemData ={}
    Text_item_name:setString(g_tab("TAB_Item",data.itemId,"s_Name"))
    g_setLabelScale(Text_item_name)
    Panel_item:removeAllChildren()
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
    if data.buy_count >= data.max_buy then
        Image_over:show()
    end
    if data.discount/1000 >=10 then
        Image_sale:hide()
    else
        g_price_sell2off(Text_sale, data.discount/1000)
    end
    dump(data.costid)

    Text_19:setString(data.buy_count.. "/"..data.max_buy)
    g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..data.costid..".png",self)
end

function UIDuelKingdomShop:goBuy(sender)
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

function UIDuelKingdomShop:onMessage(msgid,reader) 
    if msgid == msg_pb.MSGID_SHOP_BUY_GOODS_RESP  then
        self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.ListView_rank:removeAllChildren()
        self.nodes.ListView_rank:stopAllActions()
        g_createListViewItem(self,self.nodes.ListView_rank,2,self.goodsData.goods,self.nodes.Panel_rank_show,handler(self,self.updateItem),#self.goodsData.goods)
    end
end    

return UIDuelKingdomShop