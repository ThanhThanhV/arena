local UIThreeWaysShop = class('UIThreeWaysShop', UIBase)

function UIThreeWaysShop:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysShop.csb'
	self:createNode()
	self.shopId = 42
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.goodsData = ShopCache.getShopData(self.shopId) 
	self.limits = {
        1042,1688,1041
    }
    self.limitdesc = {
        3458,3460,3459
    }
    self.star = ThreeWaysCache.getStar()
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
    self.nodes.Text_star_1:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
     self.nodes.Text_deposit:setString(string.format(g_getStrById(4513),self.star))
     g_seekWidgetByName(self._root,"Button_add",handler(self,self.addNum))
    g_showItemTips(self.nodes.Image_diamond,{configid = self.goodsData.goods[1].costid})
     g_createClickIcon(self.nodes.Image_star_1,8048,self)
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)
    self.nodes.Image_no_list:hide()
    g_createListViewItemNew(args)
end

function UIThreeWaysShop:addNum()
    g_showItemNotEnough(8048)
end

function UIThreeWaysShop:updateItem(item)
	local data = item.data
    data.shopId = self.shopId
   	local Text_discount = g_seekWidgetByName(item,"Text_sale")
   	local Image_discount = g_seekWidgetByName(item,"Image_sale"):hide()
   	local Panel_item = g_seekWidgetByName(item,"Panel_commodity")
   	local Text_name = g_seekWidgetByName(item,"Text_name")
   	local Text_xian = g_seekWidgetByName(item,"Text_xian")
   	local Text_star_num = g_seekWidgetByName(item,"Text_star_num")
   	local Text_star_unlock = g_seekWidgetByName(item,"Text_star_unlock")
   	local Text_race = g_seekWidgetByName(item,"Text_race")
   	local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
    local Text_19 = g_seekWidgetByName(item,"Text_19")
   	local Image_over = g_seekWidgetByName(item,"Image_over"):hide()
   	local Image_star = g_seekWidgetByName(item,"Image_star"):hide()
    -- Image_star:
    -- g_loadTextureByCode(Image_star,"res/icon/Item/item_8048.png",self)
   	local Panel_buy = g_seekWidgetByName(item,"Image_racebg",handler(self,self.goBuy))
   	Panel_buy.data = data
   	
   	-- local Text_discount = g_seekWidgetByName(item,"Text_discount")
   	Text_name:setString(g_tab("TAB_Item",data.itemId,"s_Name"))
    g_setLabelScale(Text_name)

    if self.star >= data.buystarmin then
    	-- Image_star:show()

    	Text_star_num:hide()
    	Text_star_unlock:hide()
    	Text_star_num:setString( data.buy_count .."/".. data.max_buy)
        Text_star_num:setColor(g_convertColor("#272628"))
    else
        Text_xian:hide()
    	-- Image_star:show()
    	Text_star_num:show()
    	Text_star_unlock:show()
    	Text_star_unlock:setString(string.format( g_getStrById(23),data.buystarmin))
        Text_star_num:setColor(g_getColorOfRGB("FF0000"))
        Text_star_unlock:setColor(g_getColorOfRGB("FF0000"))
    end	
    if data.max_buy <= 0 then
    	Text_xian:hide()
    	Text_19:hide()
    else	
	    Text_19:setString(data.buy_count.. "/"..data.max_buy)
	    if data.buy_count >= data.max_buy then
	        Text_discount:show()
	        Image_discount:show()
	        Image_over:show()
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
        -- Text_week:setString(g_getStrById(3821))
            Panel_buy.noTouch = true
            nitem:setGray()

        end
    else
        itemData.configid = data.itemId
        itemData.count = data.num
        -- dump(itemData)
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData,nogetway = true})
        g_showItemTips(Panel_item,{configid = itemData.configid,netData = itemData,nogetway = true})
        Panel_item:addChild(nitem)   
        if BuyLvMin and g_player.lv < BuyLvMin then
        -- Text_week:setString(g_getStrById(3821))
            nitem:setGray()
            Panel_buy.noTouch = true
        end

    end
    Text_19:hide()
    if data.discount/1000 >=10 or data.discount== 0 then
        Text_discount:hide()
	    Image_discount:hide()
    else
    	Text_discount:show()
	    Image_discount:show()
        Text_discount:setString(data.discount/1000 ..g_getStrById(248))
    end
    local Text_xian_rich = nil
    -- if g_player.vipLv < data.buyvipmin then
    --     -- g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4235), v.buyvipmin),out)
    -- else
        if data.max_buy == 0  then
            Text_xian:hide()
        else
            if data.limit and  data.limit ~= 0 then
                if data.limit == 4 then
                   Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4236),data.buy_count,data.max_buy ))
                else
                    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
                        Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(self.limitdesc[data.limit]),data.buy_count,data.max_buy )) 
                    else
                        Text_xian_rich = g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4237),g_getStrById(self.limits[data.limit]),data.buy_count,data.max_buy )) 
                    end
                end
            else
                if data.limit == 0 then
                    if data.max_buy > 0 and data.limitshow == 1 then
                       Text_xian_rich =  g_createRichLabelByCopy(Text_xian,string.format(g_getStrById(4238),data.buy_count,data.max_buy ))
                    else
                    	Text_xian:hide()     
                    end
                else
                    Text_xian:hide()    
                end
            end
        end
        if Text_xian_rich then
            Text_xian_rich:setVisible(not Text_star_num:isVisible())
        end
        if string.find(FAXINGNAME,"xmttw") or string.find(FAXINGNAME,"obt") then
            g_setLabelScale(Text_xian_rich)
        end
    -- end
    -- print(data.max_buy,data.limit,"data.limit")
    -- dump(data)
    Text_race:setString(data.price)
    g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..self.goodsData.goods[1].costid..".png",self)


end

function UIThreeWaysShop:goBuy(sender)
    if sender.data.buylvmin and g_player.lv < sender.data.buylvmin then
           return 
    end
    if sender.data.buystarmin > self.star then
    	return  g_showTipsById(3785)
    end	 
	if g_player.vipLv < sender.data.buyvipmin then
        g_openTips(string.format(g_getStrById(1685),g_checkShowSvip( sender.data.buyvipmin)))
        return 
    end
	 if sender.data.max_buy - sender.data.buy_count <=0 and sender.data.max_buy ~= 0 then
        -- g_showFloatText(g_getStrById(894))
        g_showTipsById(894)
        return 
    end
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        return 
    end
    -- sender.data.shopId = self.shopId
    g_openDlgWithName("UIShopBuy",nil,sender.data)
end

function UIThreeWaysShop:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        -- self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.Text_star_1:setString(ItemCache.getItemCount(self.goodsData.goods[1].costid))
        self.nodes.ListView_commodity:stopAllActions()
        self.nodes.ListView_commodity:removeAllChildren()
        g_createListViewItem(self,self.nodes.ListView_commodity,2,self.goodsData.goods,self.nodes.Panel_content,handler(self,self.updateItem),#self.goodsData.goods)
	end
end
return UIThreeWaysShop	