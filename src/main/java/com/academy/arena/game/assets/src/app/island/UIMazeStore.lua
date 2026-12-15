local UIMazeStore = class("UIMazeStore",UIBase)

function UIMazeStore:onInit()
	self.csbPath = 'res/ccs/UIMazeStore.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_84.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self.storeData = {}
	for i,v in ipairs(self._args.goods) do
		-- dump(v)
		if v.summon == 1 then
			table.insert(self.storeData,v)
		end
	end

	self.nodes.ListView_item:removeAllChildren()
	g_createListViewItem(self,self.nodes.ListView_item,2,self.storeData,self.nodes.Panel_myhero,handler(self,self.updateGoods))

end

function UIMazeStore:updateGoods( item )
	dump(item.data)
	local Panel_myhero_item = g_seekWidgetByName(item,"Panel_myhero_item")
	local Image_discount = g_seekWidgetByName(item,"Image_discount")
	local Text_discount = g_seekWidgetByName(item,"Text_discount")
	local Image_soldout = g_seekWidgetByName(item,"Image_soldout")
	local Text_soldout = g_seekWidgetByName(item,"Text_soldout"):setString(g_getStrById(894))
	local Button_costbuy = g_seekWidgetByName(item,"Button_costbuy",handler(self,self.buyItem))
	local Text_item_name = g_seekWidgetByName(item,"Text_item_name"):setString(g_tab("TAB_Item",item.data.itemid,"s_Name"))
	g_setLabelScale(g_seekWidgetByName(item,"Text_item_name"))
	
	local Image_coin = g_seekWidgetByName(item,"Image_coin")
	g_loadTextureByCode(Image_coin,"res/icon/Item/item_"..g_tab("TAB_Item",item.data.costid,"Icon")..".png",self)
	local Text_costbuy = g_seekWidgetByName(item,"Text_costbuy"):setString(g_getBigNumString(item.data.costnum))
	Button_costbuy.position = item.data.pos
	Button_costbuy.data = item.data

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
	
	Panel_myhero_item:addChild(nitem)
	g_showItemTips(Panel_myhero_item,{configid = item.data.itemid})

	if item.data.limitcount ~= 0 and item.data.limitcount - item.data.buycount <= 0 then
		Image_soldout:show()
		Button_costbuy:hide()
	else
		Image_soldout:hide()
		Button_costbuy:show()
	end
end

function UIMazeStore:buyItem(sender)
	if ItemCache.getItemCount(sender.data.costid) < sender.data.costnum then
		g_showItemNotEnough(sender.data.costid)
		return
	end
	local reader = maze_pb.MSG_MAZE_BUYSHOP_REQ()
	reader.pos = sender.position
	reader.num = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_BUYSHOP_REQ,reader)
end

function UIMazeStore:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_BUYSHOP_RESP then
		if reader.returncode == 0 then
			self.storeData = {}
			for i,v in ipairs(self.nodes.ListView_item.cells) do
				v.data.buycount = v.data.buycount + 1
				self:updateGoods(v)
			end
			g_openDlgWithName("UIReward",nil,reader.award)
		end
	end
end

return UIMazeStore