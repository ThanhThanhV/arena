local UIMazeRiddles = class("UIMazeRiddles",UIBase)

function UIMazeRiddles:onInit()
	self.csbPath = 'res/ccs/UIMazeRiddles.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_84.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self.RiddlesData = {}
	dump(MazeCache.MazeData.shoplist)
	for i,v in ipairs(MazeCache.MazeData.shoplist) do
		-- dump(v)
		-- print("===",v.coordinates,v.coordinates - (MazeCache.MazeData.curlayer - 1) * 25,self._args.pos)
		if (v.coordinates - (MazeCache.MazeData.curlayer - 1) * 25) == self._args.pos then
			table.insert(self.RiddlesData,v)
		end
	end

	if #self.RiddlesData > 0 then
		self.nodes.ListView_item:stopAllActions()
		self.nodes.ListView_item:removeAllChildren()
		g_createListViewItem(self.nodes.ListView_item,self.nodes.ListView_item,2,self.RiddlesData,self.nodes.Panel_myhero,handler(self,self.updateGoods))
	else
		dump(self._args.pos)
		local reader = maze_pb.MSG_MAZE_AUTOSELECTPOS_REQ()
		reader.openpos:append(self._args.pos)
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_AUTOSELECTPOS_REQ,reader)
	end

end

function UIMazeRiddles:updateGoods( item )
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

function UIMazeRiddles:buyItem(sender)
	if ItemCache.getItemCount(sender.data.costid) < sender.data.costnum then
		g_showItemNotEnough(sender.data.costid)
		return
	end
	local reader = maze_pb.MSG_MAZE_BUYSHOP_REQ()
	reader.pos = sender.position
	reader.num = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_BUYSHOP_REQ,reader)
end

function UIMazeRiddles:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_BUYSHOP_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			g_openDlgWithName("UIReward",nil,reader.award)

			for i,v in ipairs(reader.goods) do
				if (v.coordinates - (MazeCache.MazeData.curlayer - 1) * 25) == self._args.pos then
					table.insert(self.RiddlesData,v)
				end
			end
			for i,v in ipairs(self.RiddlesData) do
				if v.coordinates == reader.goods.coordinates and v.pos == reader.goods.pos then
					v.pos         = reader.goods.pos
					v.itemid      = reader.goods.itemid
					v.itemnum     = reader.goods.itemnum
					v.costid      = reader.goods.costid
					v.costnum     = reader.goods.costnum
					v.buycount    = reader.goods.buycount
					v.limitcount  = reader.goods.limitcount
					v.discount    = reader.goods.discount
					v.coordinates = reader.goods.coordinates
				end
			end
			self.nodes.ListView_item:stopAllActions()
			self.nodes.ListView_item:removeAllChildren()
			g_createListViewItem(self.nodes.ListView_item,self.nodes.ListView_item,2,self.RiddlesData,self.nodes.Panel_myhero,handler(self,self.updateGoods))
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
			-- self:close()
		end
	elseif msgId == msg_pb.MSGID_MAZE_AUTOSELECTPOS_RESP then
		if reader.returncode == 0 then
			if #reader.shoplist > 0 then
				for i,v in ipairs(reader.shoplist) do
					if (v.coordinates - (MazeCache.MazeData.curlayer - 1) * 25) == self._args.pos then
						local data = {}
						data.pos = v.pos
						data.itemid = v.itemid
						data.itemnum = v.itemnum
						data.costid = v.costid
						data.costnum = v.costnum
						data.buycount = v.buycount
						data.limitcount = v.limitcount
						data.discount = v.discount
						data.coordinates = v.coordinates
						data.summon = v.summon

						table.insert(self.RiddlesData,data)
					end
				end
				self.nodes.ListView_item:stopAllActions()
				self.nodes.ListView_item:removeAllChildren()
				g_createListViewItem(self.nodes.ListView_item,self.nodes.ListView_item,2,self.RiddlesData,self.nodes.Panel_myhero,handler(self,self.updateGoods))
			end
		end
	end
end

return UIMazeRiddles