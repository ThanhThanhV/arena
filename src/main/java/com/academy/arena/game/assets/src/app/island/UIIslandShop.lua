local UIIslandShop = class("UIIslandShop",UIBase)

function UIIslandShop:onInit()
	self.csbPath = "res/ccs/UIIslandShop.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.data = {}
	self.selectPage = self._args.selectPage or 1
	self.shopId = self._args.shopId
	for i,v in ipairs(g_tabSrc("TAB_Shop")) do
		if v.PageType == 2 then
			local jump, open = g_checkCanJump(v.SourceID,true)
			if jump then
				table.insert(self.data,v)
			end	
		end	
	end
	table.sort(self.data,function ( a,b )
		return a.SubShopType < b.SubShopType
	end)
	self.limits = {
        1042,1688,1041
    }
    self.limitdesc = {
        3458,3460,3459
    }
	self.isFrist = true
    self.nodes.ListView_star_level:stopAllActions()
    self.nodes.ListView_star_level:removeAllChildren()
	for i,v in ipairs(self.data) do
		local item = self.nodes.Panel_star_level:clone()
		local Button_week = g_seekWidgetByName(item,"Button_week",handler(self,self.updateShop))
		local Text_week = g_seekWidgetByName(item,"Text_week")
        Text_week:setTag(0)
		Text_week:setString(v.s_SubShopName)
		Button_week.shopId = v.id
		Button_week.page = i
        item.data = v
		item.shopId = v.id
		item.page = i
		if self.shopId and self.shopId == v.id then
			self.selectPage = i
		end	
		self.nodes.ListView_star_level:pushBackCustomItem(item)
	end
	g_seekWidgetByName(self._root,"Button_add",handler(self,self.showEnough))
	self:updateShop(self.nodes.ListView_star_level:getItems()[self.selectPage])
	self:updateBtns()
	if self.selectPage > 4 then
		self.nodes.ListView_star_level:jumpToItem(self.selectPage-1, cc.p(0.5,0.5), cc.p(0,0)) 
	end	
end

function UIIslandShop:updateBtns(  )
	for i,v in ipairs(self.nodes.ListView_star_level:getItems()) do
		if i == self.selectPage then
			g_seekWidgetByName(v,"Button_week"):setBright(false)
			g_seekWidgetByName(v,"Text_week"):setColor(g_convertColor('#71310b'))
		else
			g_seekWidgetByName(v,"Button_week"):setBright(true)
			g_seekWidgetByName(v,"Text_week"):setColor(g_convertColor('#f2e2b0'))
		end	
	end
end

function UIIslandShop:showEnough( ... )
	g_showItemNotEnough(self.goodsData.goods[1].costid)
end

function UIIslandShop:updateShop(sender)
	if self.isFrist then
	else
		if self.selectPage == sender.page then
            return
        end	
    end
    self.nodes.ListView_commodity:stopAllActions()
    self.nodes.ListView_commodity:removeAllChildren()
     self.goodsData = ShopCache.getShopData(sender.shopId) 
    if sender.shopId == 42 then
        self.star = ThreeWaysCache.getStar()
        self.nodes.Text_discrible:setString(string.format(g_getStrById(4513),self.star))
        self.nodes.Text_discrible:show()
        self.nodes.Button_add:hide()
    else
        self.nodes.Text_discrible:hide()
        self.nodes.Button_add:show()
    end
    self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
    g_showItemTips(self.nodes.Image_diamond,{configid = self.goodsData.goods[1].costid})
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)
    self.selectPage =   sender.page
    self.shopId = sender.shopId
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_commodity, -- 列表
        num = 2, --每行多少列
        datas = self.goodsData.goods, --所有数据
        item = self.nodes.Panel_content, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.goodsData.goods, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    self:updateBtns()
end

function UIIslandShop:updateItem(item)
	local data = item.data
    data.shopId = self.shopId
   	local Text_discount = g_seekWidgetByName(item,"Text_sale"):hide()
   	local Image_discount = g_seekWidgetByName(item,"Image_sale"):hide()
   	local Panel_item = g_seekWidgetByName(item,"Panel_commodity")
   	local Text_name = g_seekWidgetByName(item,"Text_name")
   	local Text_xian = g_seekWidgetByName(item,"Text_xian")
   	local Text_19 = g_seekWidgetByName(item,"Text_19"):hide()
   	local Text_race = g_seekWidgetByName(item,"Text_race")
    local Text_star_num = g_seekWidgetByName(item,"Text_star_num")
   	local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
   	local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()
    local Text_star_unlock = g_seekWidgetByName(item,"Text_star_unlock"):hide()
   	local Panel_buy = g_seekWidgetByName(item,"Image_racebg",handler(self,self.goBuy))
    local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
   	Panel_buy.data = data
   	Text_name:setString(g_tab("TAB_Item",data.itemId,"s_Name"))
    g_setLabelScale(Text_name)
    if self.shopId == 42 then
        if self.star >= data.buystarmin then
            Text_star_num:hide()
            Text_star_unlock:hide()
            Text_star_num:setString( data.buy_count .."/".. data.max_buy)
            Text_star_num:setColor(g_convertColor("#272628"))
        else
            Text_xian:hide()
            Text_star_num:show()
            Text_star_unlock:show()
            Text_star_unlock:setString(string.format( g_getStrById(23),data.buystarmin))
            Text_star_num:setColor(g_getColorOfRGB("FF0000"))
            Text_star_unlock:setColor(g_getColorOfRGB("FF0000"))
        end 
    end
    if data.max_buy <= 0 then
        Text_xian:hide()
        Text_19:hide()
    else    
        Text_19:setString(data.buy_count.. "/"..data.max_buy)
        if data.buy_count >= data.max_buy then
            Text_discount:show()
            Image_discount:show()
            Image_mask:show()
            Panel_buy.isNotBuy = true
        end
    end    
	local BuyLvMin = g_tab("TAB_Goods",data.configid,"BuyLvMin")
	local itemData ={}
	if g_tab("TAB_Item",data.itemId,"ButtonType") == 5 then
        itemData.configid = data.itemId
        itemData.count = data.num
        itemData.star =  g_tab("TAB_Hero",data.itemId,"InitialStar")
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
        g_showItemTips(Panel_item,{configid = itemData.configid,netData = itemData,nogetway = true})
        Panel_item:addChild(nitem)
        if BuyLvMin and g_player.lv < BuyLvMin then
            Panel_buy.noTouch = true
            nitem:setGray()
        end
    else
        itemData.configid = data.itemId
        itemData.count = data.num
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
        g_showItemTips(Panel_item,{configid = itemData.configid,netData = itemData,nogetway = true})
        Panel_item:addChild(nitem)   
        if BuyLvMin and g_player.lv < BuyLvMin then
            nitem:setGray()
            Panel_buy.noTouch = true
        end
    end
    if data.discount/1000 >=10 or data.discount== 0 then
        Text_discount:hide()
	    Image_discount:hide()
    else
    	Text_discount:show()
	    Image_discount:show()
        g_price_sell2off(Text_discount,data.discount/1000)
    end
    local Text_xian_rich = nil
    if g_player.vipLv < data.buyvipmin then
        g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4235), data.buyvipmin),out)
    else
        if data.max_buy == 0  then
            Text_xian:hide()
        else
            if data.limit and  data.limit ~= 0 then
                if data.limit == 4 then
                   Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4236),data.buy_count,data.max_buy ),out)
                else
                    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
                        Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(self.limitdesc[data.limit]),data.buy_count,data.max_buy ),out) 
                    else
                        Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4237),g_getStrById(self.limits[data.limit]),data.buy_count,data.max_buy ),out) 
                    end
                end
            else
                if data.limit == 0 then
                    if data.max_buy > 0 and data.limitshow == 1 then
                        Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4238),data.buy_count,data.max_buy ),out)
                    else
                    	Text_xian:hide()     
                    end
                else
                    Text_xian:hide()    
                end
            end
        end
    end
    if Text_xian_rich and self.shopId == 42 then
        Text_xian_rich:setVisible(not Text_star_num:isVisible())
    end
    g_setLabelScale(Text_xian_rich)
    Text_race:setString(data.price)
    g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)
end

function UIIslandShop:goBuy(sender)
    if sender.data.buylvmin and g_player.lv < sender.data.buylvmin then
           return 
    end
    if  sender.data.shopId == 42 and sender.data.buystarmin > self.star then
        return  g_showTipsById(3785)
    end  
	if g_player.vipLv < sender.data.buyvipmin then
        g_openTips(string.format(g_getStrById(1685),g_checkShowSvip( sender.data.buyvipmin)))
        return 
    end
	 if sender.data.max_buy - sender.data.buy_count <=0 and sender.data.max_buy ~= 0 then
        g_showTipsById(894)
        return 
    end
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        return 
    end
    g_openDlgWithName("UIShopBuy",nil,sender.data)
end

function UIIslandShop:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.ListView_commodity:stopAllActions()
        self.nodes.ListView_commodity:removeAllChildren()
        g_createListViewItem(self,self.nodes.ListView_commodity,2,self.goodsData.goods,self.nodes.Panel_content,handler(self,self.updateItem),#self.goodsData.goods)
	end
end

return UIIslandShop