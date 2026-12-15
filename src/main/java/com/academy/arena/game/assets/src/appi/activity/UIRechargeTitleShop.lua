local UIRechargeTitleShop = class("UIRechargeTitleShop",ActBase)

function UIRechargeTitleShop:onInit()
    self.csbPath = 'res/ccs/UIRechargeTitleShop.csb'
    self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_106.png",self)
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.tabindex = 1
	self.data = self._args[1]
	dump(self.data)
	if #self.data == 0 then
	else
		self.nodes.Image_no_list:hide()	
	end
	g_loadTextureByCode(self.nodes.Image_diamond,'res/icon/Item/item_'.. g_tab('TAB_Item', self.data[1].cost[1].configid, 'Icon') ..'.png',self)
	g_showItemTips(self.nodes.Image_diamond,{configid = self.data[1].cost[1].configid})
	self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(self.data[1].cost[1].configid)))
	self:chooseShop()
end



function UIRechargeTitleShop:chooseShop()
	
	g_createListViewItem(self, self.nodes.ListView_commodity, 2, self.data, self.nodes.Panel_content, handler(self, self.drawItem), #self.data)
end

function UIRechargeTitleShop:drawItem(item)
	-- local Text_discount = g_seekWidgetByName(item, 'Text_discount')
	-- Text_discount:setString(g_getStrById(1395))
	local Image_discount = g_seekWidgetByName(item, 'Image_discount')
	-- if item.index > 5 then
	-- 	-- Text_discount:hide()
	-- 	Image_discount:hide()
	-- end
	g_seekWidgetByName(item,"Image_sale"):hide()
	local Text_race = g_seekWidgetByName(item, 'Text_race')
	Text_race:setString(item.data.cost[1].count)
	local Panel_commodity = g_seekWidgetByName(item, 'Panel_commodity')
	local Item = G_ItemAll:icon({configid = item.data.award[1].configid, netData = {count = item.data.award[1].count}})
	Panel_commodity:addChild(Item)
	g_showItemTips(Panel_commodity, {configid = item.data.award[1].configid, netData = {count = item.data.award[1].count}})
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(g_tab('TAB_Item', item.data.award[1].configid, 's_Name'))
	if GAME_NAME == "xiyou" then
		Text_name:setColor(g_getColor(g_tab('TAB_Item', item.data.award[1].configid, 'Quality')))
	end
	g_setLabelScale(Text_name)
	local Image_diamond = g_seekWidgetByName(item, 'Image_diamond')
	g_loadTextureByCode(Image_diamond, 'res/icon/Item/item_'.. g_tab('TAB_Item', item.data.cost[1].configid, 'Icon') ..'.png',self)
	local Image_over = g_seekWidgetByName(item,"Image_over")
	Image_over:hide()
	-- if item.data.progress >= item.data.condition[1] then
	-- 	item:setTouchEnabled(false)
	-- else
		self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
	-- end
end

function UIRechargeTitleShop:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(self.data[1].cost[1].configid)))
	end
end

function UIRechargeTitleShop:openBuy(sender)
	if ItemCache.getItemCount(sender.data.cost[1].configid )< sender.data.cost[1].count then
        g_showItemNotEnough(sender.data.cost[1].configid)
        return 
	end
	dump(self.data.gmid)
	g_openDlgWithName("UIShopBuy", nil, {
    	costid = sender.data.cost[1].configid,
    	s_Name = g_tab('TAB_Item', sender.data.award[1].configid, 's_Name'),
    	price =sender.data.cost[1].count,
    	buy_count = sender.data.progress,
    	max_buy = sender.data.condition[1],
    	itemId = sender.data.award[1].configid,
    	gmid = self._args[2],
    	index = sender.data.index,
    	num = sender.data.award[1].count,
    	_act_cointNum = self.data[1].cost[1].configid,
    	from = 'UIActivityShop'
    })
end

function UIRechargeTitleShop:update()
	if self.shopcache and #self.shopcache > 0 then
		self.nodes.Text_lasttime:setString(g_getStrById(1383)..g_getTimeLoadString(self.shopcache[1].endtime + self.shopcache[1].delayday * 86400, nil, true))
	end
end

return UIRechargeTitleShop