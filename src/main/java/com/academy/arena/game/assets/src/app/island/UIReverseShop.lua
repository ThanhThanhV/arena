local UIReverseShop = class('UIReverseShop', UIBase)

function UIReverseShop:onInit()
	self.csbPath = 'res/ccs/UIReverseShop.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.limits = {
        1042,1688,1041
    }
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_87.png",self)
    self.shopid = 23
	self.goodsData = ShopCache.getShopData(self.shopid)
	self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.shopid,"u_DisplayCost")[1])))
	g_loadTextureByCode(self.nodes.Image_diamond,"res/icon/Item/item_"..g_tab("TAB_Shop",self.shopid,"u_DisplayCost")[1]..".png",self)
	g_createListViewItem(self,self.nodes.ListView_commodity,2,self.goodsData.goods,self.nodes.Panel_content,handler(self,self.updateItem),#self.goodsData.goods)
end

function UIReverseShop:updateItem(item)
	local Text_discount = g_seekWidgetByName(item, 'Text_discount')
	local Image_discount = g_seekWidgetByName(item, 'Image_discount')
	local Text_race = g_seekWidgetByName(item, 'Text_race')
	if item.data.discount == 10000 then
		Text_discount:setString('')
		Image_discount:hide()
	else
		Image_discount:show()
		Text_discount:setString((item.data.discount/1000)..g_getStrById(248))
	end
	Text_race:setString(item.data.price)
	local Panel_commodity = g_seekWidgetByName(item, 'Panel_commodity')
	Panel_commodity:removeAllChildren()
	Panel_commodity:addChild(G_ItemAll:icon({configid = item.data.itemId, netData = {count = item.data.num, star = g_tab("TAB_Item", item.data.itemId, 'Star')}}))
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
	if self['copy'..item.index] then
		self['copy'..item.index]:hide()
	end
 	if item.data.max_buy == 0 or item.data.limit == 0 then
        Text_lock:hide()
    else
        self['copy'..item.index] = g_createRichLabelByCopy(Text_lock,string.format(g_getStrById(1951),g_getStrById(self.limits[item.data.limit]),item.data.buy_count,item.data.max_buy ))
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
	else
		self:addTouchEventListenerWithType(item, handler(self, self.openBuy))
	end
	if (FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") or string.find(FAXINGNAME,"obt")) and self['copy'..item.index] then
        self['copy'..item.index]:setContentSize(140,0)
        self['copy'..item.index]:ignoreContentAdaptWithSize(false)
        self['copy'..item.index]:formatText()
	end
end

function UIReverseShop:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP and reader.returncode == 0 then
		if self.senderindex then
			for i,v in ipairs(self.nodes.ListView_commodity.cells) do
				if v.index == self.senderindex then
					self.senderindex = nil
					self.nodes.Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(g_tab("TAB_Shop",self.shopid,"u_DisplayCost")[1])))
					self:updateItem(v)
					break
				end
			end
		end
	end
end

function UIReverseShop:openBuy(sender)
	self.senderindex = sender.index
	if ItemCache.getItemCount(sender.data.costid) < sender.data.price then
        g_showItemNotEnough(sender.data.costid)
        -- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.data.costid,"s_Name")))
        return 
    end
    sender.data.shopId = self.shopid
    --dump(sender.data)
	g_openDlgWithName("UIShopBuy", nil, sender.data)
end

return UIReverseShop