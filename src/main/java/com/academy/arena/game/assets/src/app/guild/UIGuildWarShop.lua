--公会商店
local UIGuildWarShop = class('UIGuildWarShop', UIBase)

function UIGuildWarShop:onInit()
	self.csbPath = 'res/ccs/UIGuildWarShop.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_77.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.showdetail))
	self:addTouchEventListenerWithType(self.nodes.Button_week, handler(self, self.touchHandler), nil, 1.0)
	self:addTouchEventListenerWithType(self.nodes.Button_ever, handler(self, self.touchHandler), nil, 1.0)
	self.btns = {self.nodes.Button_week, self.nodes.Button_ever}
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_OPENSHOP_REQ)
end

function UIGuildWarShop:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_OPENSHOP_RESP and reader.returncode == 0 then
		self.shoplv = reader.shoplv
		self.shopexp = reader.shopexp
		self.shoplist = reader.shoplist
		self.maxshoplv = reader.maxshoplv
		if not self.historyLv then
			self.historyLv , self.calWidth = g_createRichLabelByCopy(self.nodes.Text_history,g_getStrById(3886)..self.maxshoplv)
		else
			self.historyLv:setString( g_getStrById(3886).. self.maxshoplv)
		end
		local dataCurmaxLv = GameUserDefault.getString("factionwar_shop_"..g_player.id)
		if (dataCurmaxLv == "" or tonumber(dataCurmaxLv) < self.maxshoplv ) and self.maxshoplv > 0 then
			GameUserDefault.setString("factionwar_shop_"..g_player.id,self.maxshoplv)
			g_showTipsById(4343)
		end
		self.nodes.Text_lv:setString(string.format(g_getStrById(1214), self.shoplv))
		if self.shoplv == #g_tabSrc('TAB_GuildWarShop') then
			self.nodes.Text_exp:setString(reader.shopexp..'/'..g_tab('TAB_GuildWarShop', self.shoplv, 'NeedExp'))
			self.nodes.LoadingBar_exp:setPercent(math.min(100, reader.shopexp / g_tab('TAB_GuildWarShop', self.shoplv, 'NeedExp') * 100))
		else
	 		self.nodes.Text_exp:setString(reader.shopexp..'/'..g_tab('TAB_GuildWarShop', self.shoplv + 1, 'NeedExp'))
			self.nodes.LoadingBar_exp:setPercent(math.min(100, reader.shopexp / g_tab('TAB_GuildWarShop', self.shoplv + 1, 'NeedExp') * 100))
		end
		self.nodes.Text_deposit:setString(ItemCache.getItemCount(8002))
		self:touchHandler(self.nodes.Button_week)
	elseif msgid == msg_pb.MSGID_FACTIONWAR_SHOPBUY_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.shoplist) do
			if v.id == reader.shop.id then
				self.shoplist[i] = reader.shop 
				break
			end
		end
		for i,v in ipairs(self.nodes.ListView_commodity.cells) do
			if v.data.id == reader.shop.id then
				v.data.buycount = reader.shop.buycount
				self:updateItem(v)
				break
			end
		end
		self.nodes.Text_deposit:setString(ItemCache.getItemCount(8002))
		g_award(reader)
	end
end

function UIGuildWarShop:updatePageBtns(sender)
	for i,v in ipairs(self.btns) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIGuildWarShop:touchHandler(sender)
	self:updatePageBtns(sender)
	local LimitType = 2  --1永久限购 2周限购
	if sender == self.nodes.Button_ever then
		LimitType = 1
	end
	self.LimitType = LimitType
	local goodslist = {}
	for i,v in ipairs(g_tabSrc('TAB_GuildWarGoods')) do
		if v.LimitType == LimitType then
			v.id = v.id
			v.buycount = self:getGoodsBuycount(v.id)
			if v.NeedLv <= self.maxshoplv + 1 then
				table.insert(goodslist, v)
			end
		end
	end
	table.sort( goodslist, function(a,b)
		local asold = 0
		if a.buycount >= a.BuyLimit then
			asold = 1
		end
		local bsold = 0
		if b.buycount >= b.BuyLimit then
			bsold = 1
		end
		if asold ~= bsold then
			return asold < bsold
		end
		if a.NeedLv ~= b.NeedLv then
			return a.NeedLv < b.NeedLv
		end
	end )
	
	self:stopAllActions()
	if self.nodes.ListView_commodity.cells then
		for i,v in ipairs(self.nodes.ListView_commodity.cells) do
			if self['copy_'..i] then
				self['copy_'..i] = nil
			end
		end
	end
	self.nodes.ListView_commodity:removeAllChildren()
	g_createListViewItem(self,self.nodes.ListView_commodity,2,goodslist,self.nodes.Panel_content,handler(self,self.updateItem),#goodslist)
end

function UIGuildWarShop:getGoodsBuycount(id)
	for i,v in ipairs(self.shoplist) do
		if v.id == id then
			return v.buycount
		end
	end
end

function UIGuildWarShop:updateItem(item)
	local Text_discount = g_seekWidgetByName(item, 'Text_discount')
	local Image_discount = g_seekWidgetByName(item, 'Image_discount')
	local Text_race = g_seekWidgetByName(item, 'Text_race')
	if item.data.Discount == 10000 then
		Text_discount:setString('')
		Image_discount:hide()
	else
		Image_discount:show()
		if FAXINGNAME == "moya" or string.find(FAXINGNAME,"moya") then
			Text_discount:setString(100 - (item.data.Discount/100).."%"..g_getStrById(248))
		else
			Text_discount:setString((item.data.Discount/1000)..g_getStrById(248))
		end
	end
	Text_race:setString(item.data.u_Price[2])
	local Panel_commodity = g_seekWidgetByName(item, 'Panel_commodity')
	local Item = G_ItemAll:icon({configid = item.data.ItemID, netData = {count = item.data.Num}})
	Item:hideUse()
	g_showItemTips(Panel_commodity, {configid = item.data.ItemID, netData = {count = item.data.Num}})
	Panel_commodity:addChild(Item)
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(g_tab('TAB_Item', item.data.ItemID, 's_Name'))
	g_setLabelScale(Text_name)
	local Image_diamond = g_seekWidgetByName(item, 'Image_diamond')
	g_loadTextureByCode(Image_diamond, 'res/icon/ItemSmall/itemsmall_'.. item.data.u_Price[1] ..'.png',self)
	local Image_mask = g_seekWidgetByName(item, 'Image_mask')
	Image_mask:hide()
	local Text_lock = g_seekWidgetByName(item, 'Text_lock')
	item.locklv = 0
	if self['copy_'..item.index] then
		self['copy_'..item.index]:hide()
	end
	if self.LimitType == 2 then --周
		self['copy_'..item.index], self.calWidth = g_createRichLabelByCopy(Text_lock, string.format(g_getStrById(261), item.data.buycount, item.data.BuyLimit))
	else
		self['copy_'..item.index], self.calWidth = g_createRichLabelByCopy(Text_lock, string.format(g_getStrById(263), item.data.buycount, item.data.BuyLimit))
	end
	print(item.data.buycount ,item.data.BuyLimit,item.data.id)
	if item.data.buycount >= item.data.BuyLimit then
		Image_mask:show()
		Image_mask:setLocalZOrder(999)
		Text_discount:setString(g_getStrById(1212))
		Image_discount:show()
		item:setTouchEnabled(false)
	else
		item:setTouchEnabled(true)
		self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
	end
	if item.data.NeedLv > self.maxshoplv then
		self['copy_'..item.index]:setString(string.format(g_getStrById(1768), item.data.NeedLv))
		item.locklv = item.data.NeedLv
	end
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
	 	local width = math.min(Text_lock:getContentSize().width + 70,self.calWidth + 20)
	    self['copy_'..item.index]:setContentSize(width,0)
	    self['copy_'..item.index]:ignoreContentAdaptWithSize(false)
	    self['copy_'..item.index]:formatText()
	end
end

function UIGuildWarShop:openBuy(sender)
	if sender.locklv > 0 then
		return g_openTips(string.format(g_getStrById(1209), sender.locklv))
	end
	if ItemCache.getItemCount(sender.data.u_Price[1]) < sender.data.u_Price[2] then
        g_showItemNotEnough(sender.data.u_Price[1])
        g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.u_Price[1],"s_Name")))
        return 
    end
	g_openDlgWithName("UIShopBuy", nil, {
    	costid = sender.data.u_Price[1],
    	s_Name = g_tab('TAB_Item', sender.data.ItemID, 's_Name'),
    	price = sender.data.u_Price[2],
    	buy_count = sender.data.buycount,
    	max_buy = sender.data.BuyLimit,
    	itemId = sender.data.ItemID,
    	num = sender.data.Num,
    	id = sender.data.id,
    	from = 'UIGuildWarShop'
    })
end

function UIGuildWarShop:showdetail()
	g_openDlgWithName("UIRule",nil,{24})
end

return UIGuildWarShop