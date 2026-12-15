local UIActivitySupportShop = class("UIActivitySupportShop",UIBase)

function UIActivitySupportShop:onInit()
    self.csbPath = 'res/ccs/UIActivitySupportShop.csb'
	self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.ListView_3 = g_seekWidgetByName(self._root,"ListView_3")
    self.Button_btn = g_seekWidgetByName(self._root,"Button_btn",handler(self,self.changeType))
    self.Panel_content = g_seekWidgetByName(self._root,"Panel_content")
    self.ListView_commodity = g_seekWidgetByName(self._root,"ListView_commodity")
    self.Image_diamond = g_seekWidgetByName(self._root,"Image_diamond_w")
    self.Text_deposit = g_seekWidgetByName(self._root,"Text_deposit")
    self.Image_1 = g_seekWidgetByName(self._root,"Image_1")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_116.png",self)
    self.selectPage = 1
    self.isFrist = true
    -- self.data = self._args.shopData
    self.endtime = self._args.endTime
    self.shopData = {}
    for i,v in ipairs(self._args.shopData) do
        self.shopData[v.condition[3]] = self.shopData[v.condition[3]] or {}
        table.insert( self.shopData[v.condition[3]],v )
    end
    dump(self.shopData)
    self.btns = {}
    local layout = nil
    local num = #self.shopData
    local boder = 0 
    local rewardDataNum = #self.shopData
    local margin = self.ListView_3:getItemsMargin()
    self.ListView_3:setTouchEnabled(false)
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_3:getContentSize().width - allMargin - self.Button_btn:getContentSize().width*rewardDataNum)/2
    for i,v in ipairs(self.shopData) do
        local item = self.Button_btn:clone()
        local Text_btn = g_seekWidgetByName(item,"Text_btn")
        Text_btn:setString(v[1].describe)
        table.insert( self.btns,item )
        item.index = i
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.ListView_3:getContentSize().width,self.Button_btn:getContentSize().height)
            self.ListView_3:addChild(layout)
        end
        local x = (i)*(item:getContentSize().width + margin ) + boder - item:getContentSize().width/2
        item:setPosition(cc.p(x,25))
        layout:addChild(item)
    end
    for i,v in ipairs(self.shopData) do
        if self.shopData[i][1].cost[1].configid then
            self:addReddot(self.__cname, self.btns[i], -6, -6, handler(self,self.shopRedDot), 1)
            self:showReddot()
        end
       
    end
    self:changeType({index = self.selectPage})
end

function UIActivitySupportShop:shopRedDot()
    if g_server_time >= self.endtime and ItemCache.getItemCount(3099) >=1 then
        return true
    end	
end

function UIActivitySupportShop:initData( data)
    self.shopData = {}
  
    for i,v in ipairs(data) do
        self.shopData[v.condition[3]] = self.shopData[v.condition[3]] or {}
        table.insert( self.shopData[v.condition[3]],v )
    end
    if self.buyItem and self.buyItem.data.condition[1] ~= 0  then
        self.buyItem.data = self.shopData[self.selectPage][self.buyItem.index]
        self:setItem(self.buyItem)
    end
    self.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(self.shopData[self.selectPage][1].cost[1].configid)))
    -- self.isFrist = true
    -- self:changeType({index = self.selectPage})
end

function UIActivitySupportShop:changeType(sender)
    if self.isFrist then
    else
        if sender.index == self.selectPage then
            return 
        end
    end
    self.isFrist = false
    self.selectPage = sender.index
    self:updateBtnState()

    self.ListView_commodity:removeAllItems()
    local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_commodity, -- 列表
	    num = 2, --每行多少列
	    datas = self.shopData[self.selectPage], --所有数据
	    item = self.Panel_content, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.shopData[self.selectPage], --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
    g_loadTextureByCode(self.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Item",self.shopData[self.selectPage][1].cost[1].configid,"Icon")..".png",self) 
    self.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(self.shopData[self.selectPage][1].cost[1].configid)))
    g_loadTextureByCode(self.Image_1,"res/icon/UIActivity/activtiy_pub_"..self.shopData[self.selectPage][1].condition[4]..".png",self) 
    g_createClickIcon(self.Image_diamond,self.shopData[self.selectPage][1].cost[1].configid,self)
end

function UIActivitySupportShop:setItem(item)
    local data = item.data
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
    local Text_race = g_seekWidgetByName(item,"Text_race")
    local Panel_commodity = g_seekWidgetByName(item,"Panel_commodity")
    local Image_discount = g_seekWidgetByName(item,"Image_discount"):hide()
    local Text_discount = g_seekWidgetByName(item,"Text_discount"):hide()
    local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()

    local nitem = G_ItemAll:icon({configid = data.award[1].configid,netData = data.award[1]})
    Panel_commodity:addChild(nitem)
    g_showItemTips(Panel_commodity,{configid =data.award[1].configid })
    if data.condition[1] - data.progress <= 0 and item.data.condition[1] ~= 0 then
        -- Image_discount:show()
        -- Text_discount:show()
        Image_mask:show()
    end
    local Text_lock = g_seekWidgetByName(item, 'Text_lock')
	Text_lock:setString(string.format(g_getStrById(1213), item.data.progress..'/'..item.data.condition[1]))
    Text_name:setString(g_tab("TAB_Item",data.award[1].configid,"s_Name"))
    g_setLabelScale(Text_name)
    g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Item",data.cost[1].configid,"Icon")..".png",self)
    Text_race:setString(data.cost[1].count)
    local shopBuy = {

    }
    if item.data.condition[1] == 0 then
        Text_lock:hide()
    end
    if item.data.progress >= item.data.condition[1] and item.data.condition[1] ~= 0 then
		Image_mask:show()
		item:setTouchEnabled(false)
	else
		self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
	end
end

function UIActivitySupportShop:openBuy(sender)
    if ItemCache.getItemCount(sender.data.cost[1].configid) < sender.data.cost[1].count then
        g_showItemNotEnough(sender.data.cost[1].configid)
        return 
    end
    self.buyItem = sender
	g_openDlgWithName("UIShopBuy", nil, {
    	costid = sender.data.cost[1].configid,
    	s_Name = g_tab('TAB_Item', sender.data.award[1].configid, 's_Name'),
    	price =sender.data.cost[1].count,
    	buy_count = sender.data.progress,
    	max_buy = sender.data.condition[1],
    	itemId = sender.data.award[1].configid,
    	gmid = self._args.gmid,
    	index = sender.data.index,
    	num = sender.data.award[1].count,
    	_act_cointNum = ItemCache.getItemCount(sender.data.cost[1].configid),
    	from = 'UIActivitySupportShop'
    })
end

function UIActivitySupportShop:updateItem(count)
  
end

function UIActivitySupportShop:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		-- for i,v in ipairs(self.shopData[self.selectPage]) do
		-- 	if v.index == reader.index then
		-- 		v.rewardstatus = reader.rewardstatus
                -- self.isFrist = true
				-- self:changeType({index = self.selectPage})
		-- 		break
		-- 	end
		-- end
    -- elseif msgid ==     
	end
end

function UIActivitySupportShop:updateBtnState()
    for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
        else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
           
		end
	end
end

return UIActivitySupportShop