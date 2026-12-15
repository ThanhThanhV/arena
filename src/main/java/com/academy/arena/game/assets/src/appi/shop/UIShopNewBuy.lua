local UIShopNewBuy = class("UIShopNewBuy",UIBase)

function UIShopNewBuy:onInit()
	self.csbPath = "ccs/UIShopNewBuy.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	dump(self._args)
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Text_item_name = g_seekWidgetByName(self._root,"Text_item_name")
	self.Image_coin = g_seekWidgetByName(self._root,"Image_coin")
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.buyItems))
	self.Text_buy_num = g_seekWidgetByName(self._root,"Text_buy_num")
	g_setString(self.Text_buy_num,ItemCache.getItemCount(self._args.itemId))
	local itemData = g_tab("TAB_Item",self._args.itemId)--v.itemId
	itemData.star = itemData.Star
	itemData.count = self._args.count
	self.Text_item_name:setString(itemData.s_Name)
	self.Text_item_name:setColor(g_getColor(itemData.Quality + 1))
	local nitem = G_ItemAll:icon({configid = self._args.itemId,nogetway = true,netData = itemData,count = self._args.count})
	self.Panel_item:addChild(nitem)
	self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
	g_loadTextureByCode(self.Image_coin,"res/icon/Item/item_"..self._args.costid..".png")
	g_setString(self.Text_coin_num,self._args.price)
end

  -- "costid"   = 8001
  -- "itemId"   = 1001
  -- "num"      = 1
  -- "position" = 3

function UIShopNewBuy:buyItems( ... )
	local reader = shop_pb.MSG_SHOP_BUY_GOODS_REQ()
	reader.configid = self._args.configid
	reader.position = self._args.position
	reader.count = self._args.num
	reader.guidid = 0
	reader.guidid2 = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_BUY_GOODS_REQ,reader)
	self:close()
end

return UIShopNewBuy