--道具兑换商城
local UIActivityShop = class('UIActivityShop', UIBase)

function UIActivityShop:onInit()
	self.csbPath = 'res/ccs/UIActivityShop.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.tabindex = 1
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_66.png",self)
	self:updateShopList()
end

function UIActivityShop:updateShopList()
	self.shopcache = {}
	for k,reader in pairs(ActivityCache.datacaches) do
		if reader.rule and #reader.rule > 0 and reader.rule[1].ruletype == ActBase.EXCHANGE_1023 then
			if reader.activityid == self._args.activityid then
				table.insert(self.shopcache, reader)
			end
		end
	end
	self.shoptab = {}
	self.nodes.ListView_3:removeAllChildren()
	local index = self.tabindex 
	for i,reader in ipairs(self.shopcache) do
		if reader.gmid == self._args.gmid then
			index = i
		end
		local Button_btn = self.nodes.Button_btn:clone()
		local Text_btn = g_seekWidgetByName(Button_btn, 'Text_btn')
		Button_btn.index = i
		Button_btn.gmid = reader.gmid
		table.insert(self.shoptab, Button_btn)
		self:addTouchEventListenerWithType(Button_btn, handler(self, self.chooseShop))
		Text_btn:setString(reader.activityname)
		self.nodes.ListView_3:addChild(Button_btn)
	end
	if #self.shoptab > 0 then
		self:chooseShop({index = index})
	end
end

function UIActivityShop:updatePageBtns(index)
	for i,v in ipairs(self.shoptab) do
		if i == index then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIActivityShop:chooseShop(sender)
	self.tabindex = sender.index
	self:updatePageBtns(sender.index)
	self.shopdata = self.shopcache[sender.index]
	local str,senconds = g_getTimeLoadString(self.shopdata.endtime - g_now_time())
	self.nodes.Text_lasttime:setString(string.format(g_getStrById(1405), str))
	self:stopAllActions()
	self.nodes.ListView_commodity:removeAllChildren()
	if g_tab('TAB_Item', self.shopdata.rule[1].cost[1].configid, 'Icon') then
		g_loadTextureByCode(self.nodes.Image_diamond, 'res/icon/Item/item_'.. g_tab('TAB_Item', self.shopdata.rule[1].cost[1].configid, 'Icon') ..'.png',self)
	else
		print('展示奖励配置不存在')
		dump(self.shopdata.rule[1])
		return
	end
	-- dump(g_player.active_money)
	-- dump(self.shopdata.rule[1].condition[2])
	self.nodes.Text_deposit:setString(self:getMoneyCount(self.shopdata.rule[1].cost[1].configid))
	g_createListViewItem(self, self.nodes.ListView_commodity, 2, self.shopdata.rule, self.nodes.Panel_content, handler(self, self.drawItem), #self.shopdata.rule)
end

function UIActivityShop:drawItem(item)
	local Text_discount = g_seekWidgetByName(item, 'Text_discount')
	Text_discount:setString(g_getStrById(1395))
	local Image_discount = g_seekWidgetByName(item, 'Image_discount')
	if item.index > 5 then
		Text_discount:hide()
		Image_discount:hide()
	end
	local Text_race = g_seekWidgetByName(item, 'Text_race')
	Text_race:setString(item.data.cost[1].count)
	local Panel_commodity = g_seekWidgetByName(item, 'Panel_commodity')
	local Item = G_ItemAll:icon({configid = item.data.award[1].configid, netData = {count = item.data.award[1].count}})
	Panel_commodity:addChild(Item)
	g_showItemTips(Panel_commodity, {configid = item.data.award[1].configid, netData = {count = item.data.award[1].count}})
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(g_tab('TAB_Item', item.data.award[1].configid, 's_Name'))
	g_setLabelScale(Text_name)
	local Image_diamond = g_seekWidgetByName(item, 'Image_diamond')
	g_loadTextureByCode(Image_diamond, 'res/icon/Item/item_'.. g_tab('TAB_Item', item.data.cost[1].configid, 'Icon') ..'.png',self)
	local Image_mask = g_seekWidgetByName(item, 'Image_mask')
	Image_mask:hide()
	local Text_lock = g_seekWidgetByName(item, 'Text_lock')
	item.locklv = 0
	Text_lock:setString(string.format(g_getStrById(1213), item.data.progress..'/'..item.data.condition[1]))
	if item.data.progress >= item.data.condition[1] then
		Image_mask:show()
		item:setTouchEnabled(false)
	else
		self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
	end
end

function UIActivityShop:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		if self.shopdata then
			self.nodes.Text_deposit:setString(self:getMoneyCount(self.shopdata.rule[1].cost[1].configid))
		end
	end
end

function UIActivityShop:openBuy(sender)
	if self:getMoneyCount(sender.data.cost[1].configid) < sender.data.cost[1].count then
        g_showItemNotEnough(sender.data.cost[1].configid)
        return 
    end
	g_openDlgWithName("UIShopBuy", nil, {
    	costid = sender.data.cost[1].configid,
    	s_Name = g_tab('TAB_Item', sender.data.award[1].configid, 's_Name'),
    	price =sender.data.cost[1].count,
    	buy_count = sender.data.progress,
    	max_buy = sender.data.condition[1],
    	itemId = sender.data.award[1].configid,
    	gmid = self.shopdata.gmid,
    	index = sender.data.index,
    	num = sender.data.award[1].count,
    	_act_cointNum = self:getMoneyCount(sender.data.cost[1].configid),
    	from = 'UIActivityShop'
    })
end

function UIActivityShop:getMoneyCount(configid)
	if not g_player.active_money[configid - 80030] then
		return ItemCache.getItemCount(configid)
	end
	return g_player.active_money[configid - 80030]
end

function UIActivityShop:update()
	if self.shopcache and #self.shopcache > 0 then
		self.nodes.Text_lasttime:setString(g_getStrById(1383)..g_getTimeLoadString(self.shopcache[1].endtime + self.shopcache[1].delayday * 86400, nil, true))
	end
end

return UIActivityShop