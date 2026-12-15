local UITreasureShop = class('UITreasureShop', UIBase)

function UITreasureShop:onInit()
	self.csbPath = 'res/ccs/UITreasureShop.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_136.png",self)
	-- self.shopData = ShopCache.getShopData(25)
	self.shopId = {26,27,28,29,30,31,32,33,34,35,36,37}
	self.title = {2630,2631,2632,2633,2634,2635,2636,2637,2638,2639,2640,2641}
	self.limits = {
        1042,1688,1041
    }
	self.isFirstIn = true
	self.selectPage = 1
	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addItem))
	self.Button_week = g_seekWidgetByName(self._root,"Button_week",handler(self,self.changeType))
    g_createRichLabelByCopy(self.nodes.Text_tips, g_getStrById(2483))
	self:drawUI()
end

function UITreasureShop:addItem()
	g_showItemNotEnough(self.costId)
end

function UITreasureShop:drawUI(  )
	self.btns = {}
	for i,v in ipairs(self.shopId) do
		local Button_week = self.nodes.Button_week:clone()
		local Text_week = g_seekWidgetByName(Button_week,"Text_week")

		Button_week.index = i
		Button_week.shopId = v
		Text_week:setString(g_getStrById(self.title[i]))
		table.insert( self.btns,Button_week )

		self.nodes.ListView_star_level:pushBackCustomItem(Button_week)
	end
	self:changeType({shopId = 26,index = 1})

end

function UITreasureShop:changeType(sender)
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
	end
	self.isFirstIn = false
	self.selectPage = sender.index 
	self:updatePageBtns()
	self.shopData = ShopCache.getShopData(sender.shopId)
	dump(self.shopData)
    self.shopId = sender.shopId
	self.costId = g_tab("TAB_Shop",sender.shopId,"u_DisplayCost")[1]
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Item",self.costId,"Icon")..".png",self)
	self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.costId))
	self:drawList()
end
function UITreasureShop:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
			v:setBright(false)
			g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(113,49,11))
		else
			-- self.selectPage = v.index
			v:setBright(true)
			g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(242,226,176))
		end
	end
end
function UITreasureShop:drawList()
	self.nodes.ListView_commodity:removeAllItems()
	local args = {
		parentUI = self, -- 父节点
		listView = self.nodes.ListView_commodity, -- 列表
		num = 2, --每行多少列
		datas = self.shopData.goods, --所有数据
		item = self.nodes.Panel_content, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UITreasureShop:updateItem(item)
	local v = item.data
	local goodItem = item
    local itemPanel = g_seekWidgetByName(goodItem,"Panel_commodity")
    local itemData ={}
    -- if g_tab("TAB_Item",v.itemId,"ButtonType") == 5 then
    --     itemData.configid = v.itemId
    --     itemData.count = v.num
    --     itemData.star =  g_tab("TAB_Hero",v.itemId,"InitialStar")
    --     local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
    --     itemPanel:addChild(nitem)
    --     g_showItemTips(item,{configid = itemData.configid,netData = itemData})
    -- else
        itemData.configid = v.itemId
        if v.num ~= 0 then
            itemData.count = v.num

        end
        if v.itemId == 0 then
            itemData.configid = v.showid
        end
        local ButtonType = g_tab("TAB_Item",itemData.configid ,"ButtonType")
        local nitem = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
        itemPanel:addChild(nitem)   
        -- if #itemData ~= 0 then
            -- g_showItemTips(item,{configid = v.showid,netData = itemData}) 
        -- end
    -- end
    UIBase:addTouchEventListenerWithType(itemPanel,function()
        dump(v)
        if v.showid == 0 then
            
            if ButtonType ~= 6 then
                g_showItemTips(itemPanel,{configid = v.itemId}) 
            else
                g_openDlgWithName("UITipsTreasure",DlgManager._tips,{uiFrom = "no",configid = v.itemId, data = {
                    prop = {},
                        
                    configid		= v.itemId,	
                    count			= 0	,	
                    heroid			= 0	,	
                    washcount		= 0	,	
                }})        
            end
           
        elseif v.showid ~= 0 then
           g_openDlgWithName("UITipsTreasureDetail",DlgManager._tips,{ configid = v.showid})
        end
    end)
    -- local Image_soldout = g_seekWidgetByName(goodItem,"Image_soldout")
    -- Image_soldout:hide()
    -- Image_soldout:setLocalZOrder(888)
    -- if  v.max_buy ~= 0 then

    --      if v.max_buy - v.buy_count <=0 then
    --         Image_soldout:show()
    --     end
    --  end   
	local Image_mask = g_seekWidgetByName(goodItem,"Image_mask"):hide()
	local Image_discount = g_seekWidgetByName(goodItem,"Image_discount"):hide()
	local Text_discount = g_seekWidgetByName(goodItem,"Text_discount"):hide()
	if v.buy_count>=v.max_buy and v.max_buy ~= 0 then
		Image_mask:show()
		Image_discount:show()
		Text_discount:show()
	end
    local Text_off = g_seekWidgetByName(goodItem,"Text_off")
    -- if v.ishot == 0 then
    --     g_seekWidgetByName(goodItem,"Image_off"):hide()
    -- else
    --     Text_off:setString(v.ishot..g_getStrById(248))    
    -- end

    -- local Image_grasp  = g_seekWidgetByName(goodItem,"Image_grasp")
    -- Image_grasp:hide()
    local Text_purchase = g_seekWidgetByName(goodItem,"Text_lock"):hide()
    if v.itemId == 0 then
        v.itemId = v.showid
    end
    v.shopId = self.shopId
    if g_player.vipLv < v.buyvipmin then
        if item.copytxt then
            item.copytxt:setString(string.format(g_getStrById(2239), v.buyvipmin))
        else
            item.copytxt = g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2239), v.buyvipmin))
            item.copytxt:setContentSize(Text_purchase:getContentSize().width,0)
             item.copytxt:ignoreContentAdaptWithSize(false)
             item.copytxt:formatText()
        end
    else
       
        if v.max_buy == 0  then
            Text_purchase:hide()
        else
            
            if v.limit and  v.limit ~= 0 then
                if item.copytxt then
                    item.copytxt:setString(string.format(g_getStrById(2258),g_getStrById(self.limits[v.limit]),v.buy_count,v.max_buy ))
                else
                    item.copytxt = g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2258),g_getStrById(self.limits[v.limit]),v.buy_count,v.max_buy ))
                    item.copytxt:setContentSize(Text_purchase:getContentSize().width,0)
                     item.copytxt:ignoreContentAdaptWithSize(false)
                     item.copytxt:formatText()
                end
            else
                if v.limit == 0 then
                    if v.max_buy > 0 and v.limitshow == 1 then
                        if item.copytxt then
                            item.copytxt:setString(string.format(g_getStrById(2180),v.buy_count,v.max_buy ))
                        else
                            item.copytxt = g_createRichLabelByCopy(Text_purchase,string.format(g_getStrById(2180),v.buy_count,v.max_buy ))
                            item.copytxt:setContentSize(Text_purchase:getContentSize().width,0)
                             item.copytxt:ignoreContentAdaptWithSize(false)
                             item.copytxt:formatText()
                        end
                    end
                else
                    Text_purchase:hide()    
                end
            end
        end
    end
    local Text_item_name = g_seekWidgetByName(goodItem,"Text_name")
    
    Text_item_name:setString(g_tab("TAB_Item",itemData.configid,"s_Name"))
    if  ButtonType == 6 then
        g_setBaoWuName(Text_item_name,itemData.configid)
    end
    g_setLabelScale(Text_item_name)

    local Text_cost_num = g_seekWidgetByName(goodItem,"Text_race")
    Text_cost_num:setString(v.price)

    local Image_item_icon = g_seekWidgetByName(goodItem,"Image_diamond")
    g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..v.costid..".png",self)

    UIBase:addTouchEventListenerWithType(item,handler(self,self.goBuy))
end

function UITreasureShop:getWigthForFont(str,font)
    local fontSize = font
    local lenInByte = #str
    local width = 0
    for i=1,lenInByte do
        local curByte = string.byte(str, i)
        local byteCount = 1;
        if curByte>0 and curByte<=127 then
            byteCount = 1
        elseif curByte>=192 and curByte<223 then
            byteCount = 2
        elseif curByte>=224 and curByte<239 then
            byteCount = 3
        elseif curByte>=240 and curByte<=247 then
            byteCount = 4
        end    
        local char = string.sub(str, i, i+byteCount-1)
        i = i + byteCount -1
        if byteCount == 1 then
            width = width + fontSize * 0.2
        else
            width = width + fontSize
        end
    end
    return width
    
end

function UITreasureShop:goBuy(sender)
    if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.costid,"s_Name")))
        return 
    end
    local Image_soldout = g_seekWidgetByName(sender,"Image_discount")
    if Image_soldout:isVisible() then
        g_showTipsById(894)
    else
        g_openDlgWithName("UIShopBuy",nil,sender.data)
    end
end

function UITreasureShop:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
        if reader.returncode == 0 then
			self.nodes.Text_deposit:setString(ItemCache.getItemCount(self.costId))

            for i,cell in ipairs(self.nodes.ListView_commodity.cells) do
                if cell and cell.data and cell.data.id == reader.goods.id then
                    self:updateItem(cell)
                    break
                end
            end
        end
    end   
end
return UITreasureShop