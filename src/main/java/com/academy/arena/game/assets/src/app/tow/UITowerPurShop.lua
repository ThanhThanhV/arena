local UITowerPurShop = class("UITowerPurShop",UIBase)

function UITowerPurShop:onInit( )
    self.csbPath = "res/ccs/UITowerPurShop.csb"
    self:createNode()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_66.png",self)
    -- self.Button_back = g_seekWidgetByName(self._root,"Button_10",handler(self,self.close))
    self.Button_week = g_seekWidgetByName(self._root,"Button_week",handler(self,self.changeType))
    self.Button_week.index = 1
    self.Button_ever = g_seekWidgetByName(self._root,"Button_ever",handler(self,self.changeType))
    self.Button_ever.index = 2
    self.btns = {
        self.Button_week,self.Button_ever
    }
    self.texts = {
        self.nodes.Text_week,self.nodes.Text_ever
    }
    for i,v in ipairs(self.btns) do
        v.index = i
    end
    self.Image_diamond = g_seekWidgetByName(self._root,"Image_diamond_1")
    self.Text_deposit = g_seekWidgetByName(self._root,"Text_deposit")

    self.isFrist = true
    self.selectPage = 2
    self.limits = {
        1042,1688,1041
    }
    self.nodes.Text_6:setString(g_getStrById(2055)..TowerPurgatoryCache.allStar)
    local openDay = GameUserDefault.getString('UITowerPurgatory'..'_'..'Button_rewards'..'_'..g_player.id)
    if openDay == '' then
        GameUserDefault.setString('UITowerPurgatory'..'_'..'Button_rewards'..'_'..g_player.id,os.date("%j",g_now_time()))
    else
        if tonumber(openDay) ~= tonumber(os.date("%j",g_now_time())) then
            GameUserDefault.setString('UITowerPurgatory'..'_'..'Button_rewards'..'_'..g_player.id,os.date("%j",g_now_time()))
        end
    end
    if self:getCurPageIndex() then
        self.selectPage = 1
    end
    self:changeType({index = self.selectPage})
end


function UITowerPurShop:onExit()
    if g_manager:find("UITowerPurgatory") then
       g_manager:find("UITowerPurgatory"):updateRed()
    end
end

function UITowerPurShop:changeType(sender)
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end
    self.isFrist = false
    self.selectPage = sender.index
    if self.selectPage == 1 then
        self.shopData = ShopCache.getShopData(22)
    else
        self.shopData = ShopCache.getShopData(21)
    end
    
    self:setList()
    self:updatePageBtns()
end

function UITowerPurShop:setList()
    local goods = self.shopData.goods
    g_loadTextureByCode(self.Image_diamond,"res/icon/Item/item_"..goods[1].costid..".png",self)
    self.Text_deposit:setString(ItemCache.getItemCount(goods[1].costid))
    self.nodes.ListView_commodity:stopAllActions()
    self.nodes.ListView_commodity:removeAllChildren()

    table.sort(goods, function(a, b)
        local astate = 0
        if a.max_buy - a.buy_count == 0 then
            astate = 1
        end
        local bstate = 0
        if b.max_buy - b.buy_count == 0 then
            bstate = 1
        end
        if astate ~= bstate then
            return astate < bstate
        end
        if a.position ~= b.position then
            return a.position < b.position
        end
    end)
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_commodity, -- 列表
        num = 2, --每行多少列
        datas = goods, --所有数据
        item = self.nodes.Panel_content, -- 需要多次创建的控件
        updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #goods, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 14 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)

    -- g_createListViewItem(self.nodes.ListView_commodity, self.nodes.ListView_commodity, 2, goods, self.nodes.Panel_content, handler(self, self.drawItem), #goods)
end

function UITowerPurShop:updatePageBtns(index)
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
			v:setBright(false)
			self.texts[i]:setColor(cc.c3b(113,49,11))
		else
			v:setBright(true)
			self.texts[i]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UITowerPurShop:getCurPageIndex()
    local goods = ShopCache.getShopData(21).goods
    local ishasGoods = true
    for i,v in ipairs(goods) do
        if v.max_buy ~= 0 and v.max_buy - v.buy_count <= 0 then
            
        else
            ishasGoods = false
            break
        end
    end
    return ishasGoods
end

function UITowerPurShop:drawItem(item)
	local v = item.data
    if self.selectPage == 2 then
        item.data.shopId = 21
    else
        item.data.shopId = 22
    end
    local goodItem = item
    -- g_seekWidgetByName(goodItem,"Image_mask"):hide()
    local itemPanel = g_seekWidgetByName(goodItem,"Panel_commodity")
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
    if  v.max_buy ~= 0 then

         if v.max_buy - v.buy_count <=0 then
            Image_soldout:show()
        end
    end   
 
    
    local Text_off = g_seekWidgetByName(goodItem,"Text_discount")
    if v.ishot == 0 then
        g_seekWidgetByName(goodItem,"Image_discount"):hide()
    else
        -- Text_off:setString(v.ishot..g_getStrById(248))   
        g_price_sell2off(Text_off, v.ishot)   
    end

    local Text_limit  = g_seekWidgetByName(goodItem,"Text_limit")
    Text_limit:hide()

    -- local Text_purchase = g_seekWidgetByName(goodItem,"Text_purchase"):hide()
    --  if  v.max_buy ~= 0 then
    --     Text_purchase:show()
    --         g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(252),g_getStrById(1042),v.buy_count,v.max_buy ),OUTLINE_FLAG)
    --  end   
    local Text_lock = g_seekWidgetByName(goodItem,"Text_lock")

    local cpText_lock
    local calWidth
    Text_lock:setString(string.format( g_getStrById(1935),v.buystarmin ))
    if TowerPurgatoryCache.allStar >= v.buystarmin then
        -- Text_lock:hide()
        if v.limit and  v.limit ~= 0 then
            Text_lock:removeAllChildren()
            cpText_lock, calWidth = g_createRichLabelByCopy(Text_lock,string.format(g_getStrById(252),g_getStrById(self.limits[v.limit]),v.buy_count,v.max_buy ),OUTLINE_FLAG)
        else
            if v.limit == 0 then
                if v.max_buy > 0 and v.limitshow == 1 then
                    Text_lock:removeAllChildren()
                    cpText_lock, calWidth = g_createRichLabelByCopy(Text_lock,string.format(g_getStrById(2180),v.buy_count,v.max_buy ),OUTLINE_FLAG)
                end
            else
                Text_lock:hide()    
            end
        end
    end
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") or FAXINGNAME == 'xmttw' or FAXINGNAME == "xmttw2" then
        if cpText_lock then
            local width = math.min(Text_lock:getContentSize().width, calWidth)
            width = 120
            cpText_lock:setContentSize(width,0)
            cpText_lock:ignoreContentAdaptWithSize(false)
            cpText_lock:formatText()
        else
            g_setLabelScale(Text_lock)
        end
    end
    local Text_item_name = g_seekWidgetByName(goodItem,"Text_name")
    Text_item_name:setString(g_tab("TAB_Item",v.itemId,"s_Name"))
    g_setLabelScale(Text_item_name)

    local Text_cost_num = g_seekWidgetByName(goodItem,"Text_race")
    
    if v.price <= 99999 then
        Text_cost_num:setString(v.price)
    elseif v.price <= 99999999 then
        Text_cost_num:setString(math.floor(v.price/10000 + 0.5)..g_getStrById(1577))
    else
        Text_cost_num:setString(math.floor(v.price/100000000 + 0.5)..g_getStrById(1578))
    end

    local Image_item_icon = g_seekWidgetByName(goodItem,"Image_diamond")
    g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..v.costid..".png",self)

    UIBase:addTouchEventListenerWithType(item,handler(self,self.goBuy))
	
end

function UITowerPurShop:goBuy(sender)
    
    if TowerPurgatoryCache.allStar < sender.data.buystarmin then
        g_openTips(string.format( g_getStrById(1935),sender.data.buystarmin ))
        return 
    end
    if sender.data.max_buy ~= 0 and sender.data.max_buy - sender.data.buy_count <=0  then
        g_showTipsById(894)
        return 
    end
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        return 
    end
   
    self.buyItem = sender
    g_openDlgWithName("UIShopBuy",nil,sender.data)
end

function UITowerPurShop:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        if reader.returncode == 0 then
            -- if self.selectPage == 1 then
                self.Text_deposit:setString(ItemCache.getItemCount(self.shopData.goods[1].costid))
            --  else
            --     self.Text_deposit:setString(ItemCache.getItemCount(1009))
            -- end
            dump(self.buyItem.index)
            if self.selectPage == 1 then
                self.buyItem.data = ShopCache.getShopData(22).goods[self.buyItem.index]
                self:drawItem(self.buyItem)
            else
                -- self.shopData = ShopCache.getShopData(21)
                self.buyItem.data = ShopCache.getShopData(21).goods[self.buyItem.index]
                self:drawItem(self.buyItem)
            end
        end
    end   
end
return UITowerPurShop