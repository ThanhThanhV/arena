local UIHookHunterShop = class("UIHookHunterShop",UIBase)

function UIHookHunterShop:onInit()
	self.csbPath = "res/ccs/UIHookHunterShop.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.limits = {
        1042,1688,1041,1920
    }
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_195.png",self)
    self.shopid = 40
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_cost, handler(self, self.clickTouch))
	self:addTouchEventListenerWithType(self.nodes.Button_gift, handler(self, self.clickTouch))
	if ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1051, 2) then
		local viewrule = {}
	    for i,v in ipairs(ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1051, 2).rule) do
	    	if v.ruletype == 4014 then
	    		table.insert(viewrule, v)
	    	end
	    end
	    table.sort(viewrule, function (a, b)
	    	if a.condition[1] ~= b.condition[1] then
	    		return a.condition[1] < b.condition[1]
	    	end
		end)
		if viewrule[1].condition[1] > viewrule[1].progress then
			self.nodes.Button_gift.openlevel = viewrule[1].condition[1]
        end
        
        if viewrule[1].progress >= g_tab('TAB_GlobleValue', 10335, 'Value') then
            self:clickTouch(self.nodes.Button_gift)
        else
            self:clickTouch(self.nodes.Button_cost)
        end
    end
    
end

function UIHookHunterShop:clickTouch(sender)
	for i,v in ipairs({self.nodes.Button_cost, self.nodes.Button_gift}) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
	if self.nodes.Button_gift.openlevel then
		self.nodes.Button_gift:setBright(false)
		self.nodes.Button_gift:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		self.nodes.Button_gift:getVirtualRenderer():setState(1)
	end
	if sender == self.nodes.Button_cost then
		self.pageindex = 1
		self:drawGoods()
	else
		if self.nodes.Button_gift.openlevel then
			g_openTips(string.format(g_getStrById(3815), self.nodes.Button_gift.openlevel))
		else
			self.pageindex = 2
			self:drawGifts()
		end
	end
end

function UIHookHunterShop:update()
	if self.pageindex == 2 and self.reader then
		local str,senconds = g_getTimeLoadString(self.reader.endtime)
	    if self.nodes.ListView_commodity.cells then
	        for i,v in ipairs(self.nodes.ListView_commodity.cells) do
	            if v ~= 'nil' and v.data then
	                if v.data.ruletype == 1002 then
	                    local str,senconds = g_getTimeLoadString(g_getAppointTimestamp(59, 59, 23))
	                    g_seekWidgetByName(v, 'Text_surplus'):setString('')
	                else
	                    -- local str,senconds = g_getTimeLoadString(v.data.end_time)
	                    -- if v.data.end_time + g_init_zone_time < g_server_time then
	                    -- 	g_seekWidgetByName(v, 'Text_surplus'):setString(g_getStrById(3814))
	                    -- 	g_gray(g_seekWidgetByName(v, 'Button_get'))
	                    -- else
	                    -- 	g_seekWidgetByName(v, 'Text_surplus'):setString(g_getStrById(2159)..str)
	                    -- end
	                end
	            end
	        end
	    end
	end
end

function UIHookHunterShop:initdata()
	local data = self.reader
    self.data = {}
    self.data.rule = {}
	self.data.des = data.des
    self.data.outside = data.outside
    self.data.inside = data.inside
    self.data.picture = data.picture
    self.data.gmid = data.gmid
    self.data.delayday = data.delayday
    self.data.activityid = data.activityid
    self.data.starttime = data.starttime
    self.data.endtime = data.endtime
    self.data.parameters = {}
	for i,v in ipairs(data.parameters) do
		table.insert( self.data.parameters, v )
	end	
    for i,v in ipairs(data.rule) do
        local data = {}
        data.index = v.index
        data.rewardstatus = v.rewardstatus
        data.award = {}
        data.rewardpool = {}
        
        for _i,_v in ipairs(v.award) do
            local award = {}
            award.rewardtype = _v.rewardtype
            award.configid = _v.configid
            award.count = _v.count
            table.insert( data.award, award )
        end
        data.ruletype = v.ruletype
        data.condition = {}
        for _i,_v in ipairs(v.condition) do
            local condition = _v    
            table.insert( data.condition, condition )
        end

        for _i,_v in ipairs(v.rewardpool) do
        	local rewardpool = {}
        	rewardpool.award = {}
        	for j,k in ipairs(_v.award) do
        		local award = {}
        		award.rewardtype = k.rewardtype
	            award.configid = k.configid
	            award.count = k.count
	            table.insert(rewardpool.award,award)
        	end
        	table.insert(data.rewardpool,rewardpool)
        end
		if	v.cost then
			data.cost = {}
			for _i,_v in ipairs(v.cost) do
				local cost = {}
				cost.configid = _v.configid  
				cost.count = _v.count
				cost.rewardtype = _v.rewardtype 
				table.insert( data.cost, cost )
			end
		end	

        data.progress = v.progress
        data.subid = v.subid
        data.describe = v.describe
        table.insert( self.data.rule, data )
    end
end

function UIHookHunterShop:drawGifts()
	self.reader = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1051, 2)
	if not self.reader then
		return
	end
	self:initdata()
	self.viewrule = {}
	local minlevel = nil
    for i,v in ipairs(self.data.rule) do
    	if v.ruletype == 4014 then
    		if v.progress < v.condition[1] then
    			if minlevel then
    				minlevel = math.min(minlevel, v.condition[1] - v.progress)
    			else
    				minlevel  = v.condition[1] - v.progress
    			end
    		end
    	end
        if v.condition[7] > 0 then
            for j,ru in ipairs(self.data.rule) do
                if v.condition[7] == ru.index and ru.progress >= ru.condition[1] then
                    if  v.ruletype == 1002    then
                        if v.rewardstatus == 0 then
                            v.sort = -1
                        else
                            v.sort = 100 
                        end
                    else
                        if  v.condition[1] - v.progress >0  then    
                            v.sort = 10
                        else
                            v.sort = 100
                        end    
                    end
                    v.end_time = ru.condition[8]
                    table.insert(self.viewrule, v)
                end
            end
        end
    end
    dump(minlevel)
    table.sort( self.viewrule, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_commodity, -- 列表
        num = 1, --每行多少列
        datas = self.viewrule, --所有数据
        item = self.nodes.Panel_rally, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateGift), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.viewrule, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    if minlevel then
    	self.nodes.Text_tips:setString(string.format(g_getStrById(3791), minlevel))
    else
    	self.nodes.Text_tips:setString(g_getStrById(3792))
    end
end

function UIHookHunterShop:updateGift(item)
	 if item == 'nil' then
        return
    end
    local v = item.data
    local prep
    print('v.condition[7]', v.condition[7])
    for i,ru in ipairs(self.reader.rule) do
        if v.condition[7] == ru.index then
            prep = ru
        end
    end
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Button_go = g_seekWidgetByName(item,"Button_go"):hide()
    local Button_get = g_seekWidgetByName(item,"Button_get")
    local Text_surplus = g_seekWidgetByName(item,"Text_surplus")
    Text_surplus:setString('')
    local Text_progress = g_seekWidgetByName(item,"Text_progress")
    local Text_go = g_seekWidgetByName(item,"Text_go")
    local Text_get = g_seekWidgetByName(item,"Text_get")
    local Text_mission = g_seekWidgetByName(item,"Text_mission")
    Text_mission:setString(v.describe)
    local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
    Button_get.data = payData
    Button_get.buydata = v
    print('v.ruletype, v.index', v.ruletype, v.index)
    Button_get.prep = prep
    Text_get:setString(g_getChannelPaypriceByPaydata(payData) )
    Text_progress:setString(string.format(g_getStrById(1213),v.condition[1] - v.progress ))
    UIBase:addTouchEventListenerWithType(Button_get,handler(self,self.goPay))
    Button_get.index = item.index
    if v.ruletype == 1002  then
        Text_get:setString(g_getStrById(2813))
         if v.rewardstatus >0 then
            g_gray(Button_get)
        end
        -- Text_progress:setString(string.format( g_getStrById(969),math.max( 0,v.condition[1] - v.progress ) ))
        Text_progress:setString('')
    else
        if v.condition[1] <= v.progress then
            g_gray(Button_get)
        end
    end
    ListView_item:removeAllItems()
    for i_,v_ in ipairs(v.award) do
        local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
        local item = self.nodes.Panel_item:clone()
        item:addChild(nitem)
        g_showItemTips(item,{configid = v_.configid})
        ListView_item:pushBackCustomItem(item)
    end
end

function UIHookHunterShop:goPay(sender)
    if sender.buydata.ruletype == 1002 then
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.data.gmid
        reader.index = sender.buydata.index
        print('sender.buydata.index', sender.buydata.index)
        reader.count = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
    else
        local info = sender.data
        self.index = sender.index
        local args = {
                recharId = info.product, --商品id
                productName =info.title, --商品名
                productDes =info.describe, --商品描述
                price = info.price, -- 价格
                currency =info.currency, --币种 cyn  usd
                rechargeproduct = info.rechargeproduct,
                commodityid     = info.commodityid,
            }
        g_payFunc(args)
        self.buyData = sender.buydata
    end
end

function UIHookHunterShop:drawGoods()
	self.nodes.Text_tips:setString('')
	self.goodsData = ShopCache.getShopData(self.shopid)
	table.sort(self.goodsData.goods, function(a, b)	
		local sella = 0
		local sellb = 0
		if a.max_buy == 0 then
	    	
	    elseif a.buy_count >= a.max_buy then
	    	sella = 1
	    end
	    if b.max_buy == 0 then
	    	
	    elseif b.buy_count >= b.max_buy then
	    	sellb = 1
	    end
	    if sella ~= sellb then
	    	return sella < sellb
	    end
	    if a.configid ~= b.configid then
	    	return a.configid < b.configid
	    end
	end)
	self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.shopid,"u_DisplayCost")[1])))
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Shop",self.shopid,"u_DisplayCost")[1]..".png",self)
	-- g_createListViewItem(self,self.nodes.ListView_commodity,2,self.goodsData.goods,self.nodes.Panel_content,handler(self,self.updateItem),12)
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
		    showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
end

function UIHookHunterShop:updateItem(item)
	local Text_70 = g_seekWidgetByName(item, 'Text_hunter_lock')
	local limitid = 0
	-- print('item.data.configid', item.data.configid)
	if g_tab('TAB_Goods', item.data.configid, 'GoodsLimitid') > 0 then
		limitid = g_tab('TAB_Goods', item.data.configid, 'GoodsLimitid')
		limitid = g_tab('TAB_GoodsLimit', limitid, 'u_TypeParameter')[1]
	end
	local Text_discount = g_seekWidgetByName(item, 'Text_discount')
	local Image_discount = g_seekWidgetByName(item, 'Image_discount')
	local Text_race = g_seekWidgetByName(item, 'Text_race')
	if item.data.discount == 10000 then
		Text_discount:setString('')
		Image_discount:hide()
	else
		Image_discount:show()
		if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
			Text_discount:setString(100 - (item.data.discount/100).."%"..g_getStrById(248))
		else
			Text_discount:setString((item.data.discount/1000)..g_getStrById(248))
		end
	end
	Text_race:setString(item.data.price)
	local Panel_commodity = g_seekWidgetByName(item, 'Panel_commodity')
	Panel_commodity:removeAllChildren()
	local gitem = G_ItemAll:icon({configid = item.data.itemId, netData = {count = item.data.num, star = g_tab("TAB_Item", item.data.itemId, 'Star')}})
	Panel_commodity:addChild(gitem)
	if PlayerCache.htrialRecord.floor - 1 >= limitid then
		Text_70:setString('')
	else
		gitem:setGray()
		self:addTouchEventListenerWithType(item, function()
			g_showTipsById(3785)
		end)
		Text_70:setString('')
		-- Text_70:setString(string.format(g_getStrById(3769), g_tab('TAB_HunterTrialGoods', item.data.configid, 'HunterTrailLevel')))
	end
	g_showItemTips(Panel_commodity, {configid = item.data.itemId, netData = {count = item.data.num}})
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(g_tab('TAB_Item', item.data.itemId, 's_Name'))
	if GAME_NAME == "xiyou" then
		Text_name:setColor(g_getColor(g_tab('TAB_Item', item.data.itemId, 'Quality')+ 1))
	end
	g_setLabelScale(Text_name)
	local Image_diamond = g_seekWidgetByName(item, 'Image_diamond')
	g_loadTextureByCode(Image_diamond, 'res/icon/Item/item_'.. item.data.costid ..'.png',self)
	local Image_mask = g_seekWidgetByName(item, 'Image_mask')
	Image_mask:hide()
	local Text_lock = g_seekWidgetByName(item, 'Text_lock')
	item.locklv = 0
	-- dump(item.index)
	-- if self['copy'..item.index] then
	-- 	self['copy'..item.index]:hide()
	-- end
	-- if not self['copy'..item.index] then
		local copytext = g_createRichLabelByCopy(Text_lock,string.format(g_getStrById(1951),g_getStrById(self.limits[item.data.limit]),item.data.buy_count,item.data.max_buy ))
	-- end
 	-- if item.data.max_buy == 0 or item.data.limit == 0 then
  --       Text_lock:hide()
  --   else
    	if item.data.limit == 4 then
			copytext:setString(string.format(g_getStrById(3784),g_getStrById(self.limits[item.data.limit]),item.data.buy_count,item.data.max_buy ))
    	else
    		copytext:setString(string.format(g_getStrById(1951),g_getStrById(self.limits[item.data.limit]),item.data.buy_count,item.data.max_buy ))
        end
    -- end
    if PlayerCache.htrialRecord.floor - 1 >= limitid then
    	-- self['copy'..item.index]:show()
    else
    	copytext:setString(string.format(g_getStrById(3769), limitid))
    end
    if item.data.max_buy == 0 then
    	self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
    elseif item.data.buy_count >= item.data.max_buy then
		Image_mask:show()
		Image_mask:setLocalZOrder(888)
		Text_discount:setString(g_getStrById(1212))
		Image_discount:show()
		Text_discount:setLocalZOrder(999)
		Image_discount:setLocalZOrder(998)
	elseif PlayerCache.htrialRecord.floor - 1 >= limitid then
		self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
	end
	if (FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")) and copytext then
        copytext:setContentSize(140,0)
        copytext:ignoreContentAdaptWithSize(false)
        copytext:formatText()
	end
end

function UIHookHunterShop:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP and reader.returncode == 0 then
		self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.shopid,"u_DisplayCost")[1])))
		self:drawGoods()
	elseif msgId == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and reader.returncode == 0 then
		if self.reader then
	        for i,v in ipairs(reader.list) do
	        	if v.gmid == self.reader.gmid then
		            self:drawGifts()
		            break
		        end
	        end
	    end
	end
end

function UIHookHunterShop:openBuy(sender)
	self.senderindex = sender.index
	if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        return 
    end
    sender.data.shopId = self.shopid
	g_openDlgWithName("UIShopBuy", nil, sender.data)
end

return UIHookHunterShop