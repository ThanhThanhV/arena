local UIChampionShop = class("UIChampionShop",UIBase)

function UIChampionShop:onInit()
	self.csbPath = "res/ccs/UIChampionShop.csb"
	self:createNode()
	self.position = self._args[1]
	
	g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
	g_seekWidgetByName(self._root,"Text_des")
	self.Text_go = g_seekWidgetByName(self._root,"Text_go")
	self.Text_relinquish = g_seekWidgetByName(self._root,"Text_relinquish")

	self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
	self.Panel_myhero = g_seekWidgetByName(self._root,"Panel_myhero")
	self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.toShop))
	self.Button_relinquish = g_seekWidgetByName(self._root,"Button_relinquish",handler(self,self.giveUp))
	self.endTime = g_now_time() + 3
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_84.png",self)
	self:drawList()
end

function UIChampionShop:drawList()
	self.mapData = ConquerCache.blocks[self.position]
	if not self.mapData.goods then
		return
	end
	
	if self.mapData.block_state == 2 then
		self.Button_go:hide()
		self.Text_go:setString(g_getStrById(2234))
		self.Button_relinquish:show()
		-- if GameUserDefault.getString(g_player.id.."isShopping","false") == "true" then
		-- 	self.Button_relinquish:show()
		-- else
		-- 	self.Button_relinquish:hide()
		-- end
	else
		self.Button_go:hide()
		self.Button_relinquish:hide()
	end
	self:stopAllActions()
	self.ListView_item:removeAllChildren()
	-- dump(self.mapData.goods)
	g_createListViewItem(self,self.ListView_item,2,self.mapData.goods,self.Panel_myhero,handler(self,self.updateDraw),#self.mapData.goods)
end

function UIChampionShop:update()
	if self.endTime - g_now_time() > 0 then
		g_gray(self.Button_relinquish)
		self.Text_relinquish:setString(g_getStrById(4059).."("..(self.endTime - g_now_time())..")")
	else
		self.Text_relinquish:setString(g_getStrById(4059))
		g_disGray(self.Button_relinquish)
	end
end


function UIChampionShop:updateDraw( item )
	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item")
	local Image_discount = g_seekWidgetByName(item,"Image_discount")
	local Text_discount = g_seekWidgetByName(item,"Text_discount")
	local Image_soldout = g_seekWidgetByName(item,"Image_soldout")
	local Text_soldout = g_seekWidgetByName(item,"Text_soldout")
	local Button_costbuy = g_seekWidgetByName(item,"Button_costbuy",handler(self,self.buyItem))
	local Text_item_name = g_seekWidgetByName(item,"Text_item_name"):setString(g_tab("TAB_Item",item.data.itemid,"s_Name"))
	g_setLabelScale(Text_item_name)
	if self.mapData.block_state == 2 then
		g_disGray(Button_costbuy)
	else
		g_gray(Button_costbuy)
	end
	local Image_coin = g_seekWidgetByName(item,"Image_coin")
	g_loadTextureByCode(Image_coin,"res/icon/Item/item_"..g_tab("TAB_Item",item.data.costid,"Icon")..".png",self)
	local Text_costbuy = g_seekWidgetByName(item,"Text_costbuy"):setString(g_getBigNumString(item.data.costnum))
	Button_costbuy.costid = item.data.costid
	Button_costbuy.position = item.data.pos
	Button_costbuy.price = item.data.costnum

	if item.data.discount/10000*10 == 10 then
		Image_discount:hide()
	else
		Image_discount:show()
		-- Text_discount:setString(item.data.discount/10000*10 .. g_getStrById(248))
		g_price_sell2off(Text_discount, item.data.discount/10000*10)
	end

	local itemData = g_tab("TAB_Item",item.data.itemid)--v.itemId
	itemData.count = item.data.itemnum
	local costData = g_tab("TAB_Item",item.data.costid)
	local nitem = G_ItemAll:icon({configid = item.data.itemid,netData = itemData,nogetway = true})
	g_showItemTips(Panel_myhero_item,{configid = item.data.itemid})
	
	Panel_myhero_item:addChild(nitem)

	if item.data.limitcount ~= 0 and item.data.limitcount - item.data.buycount <= 0 then
		Image_soldout:show()
		Button_costbuy:hide()
	else
		Image_soldout:hide()
		Button_costbuy:show()
	end

	dump(item.data)
	
	Button_costbuy.str = string.format(g_getStrById(266),itemData.s_Name,ItemCache.getItemCount(item.data.itemid))
end

function UIChampionShop:buyItem(sender)
	print("===========costid",sender.costid,sender.position,sender.price,ItemCache.getItemCount(sender.costid))
	if ItemCache.getItemCount(sender.costid) < sender.price then
		-- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.costid,"s_Name")))
		g_showItemNotEnough(sender.costid)
		return
	end
	self.propPos = sender.position
	g_openDlgWithName("UISureAgain"):setData(sender.str,function ()
		local reader = conquer_pb.MSG_CONQUER_BUY_REQ()
		reader.block_id = self.position
		reader.position = self.propPos
		NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_BUY_REQ,reader)
    end,nil,1)
end

function UIChampionShop:toShop( ... )
	-- local reader = planewar_pb.MSG_PLANEWAR_SELETE_REQ()
	-- reader.selectpos = self.position
	-- reader.param = #self.mapData.goods+1
	-- print("========",reader.param)
	-- NetWorkManager.sendMsg(msg_pb.MSGID_PLANEWAR_SELETE_REQ,reader)
	-- GameUserDefault.setString(g_player.id.."isShopping","true")
end

function UIChampionShop:giveUp( ... )
	local reader = conquer_pb.MSG_CONQUER_GIVE_UP_SHOP_REQ()
	reader.block_id = self.position
	NetWorkManager.sendMsg(msg_pb.MSGID_CONQUER_GIVE_UP_SHOP_REQ,reader)
	GameUserDefault.setString(g_player.id.."isShopping","false")
	self:close()
end

function UIChampionShop:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CONQUER_BUY_RESP then
		self:drawList()
		g_award(reader)
	end
end

return UIChampionShop