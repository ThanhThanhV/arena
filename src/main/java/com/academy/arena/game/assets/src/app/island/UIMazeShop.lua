local UIMazeShop = class("UIMazeShop",UIBase)

function UIMazeShop:onInit()
	self.csbPath = 'res/ccs/UIMazeShop.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_101.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.ListView_rank:removeAllChildren()
	if #MazeCache.MazeData.shoplist <= 0 then
		self.nodes.Image_no_list:show()
	else
		self.nodes.Image_no_list:hide()
		table.sort(MazeCache.MazeData.shoplist, function(a, b)
			local overA = a.limitcount ~= 0 and a.limitcount - a.buycount <= 0
			if overA then
				overA = 1
			else
				overA = 0
			end
			local overB = b.limitcount ~= 0 and b.limitcount - b.buycount <= 0
			if overB then
				overB = 1
			else
				overB = 0
			end
			if overA ~= overB then
				return overA < overB
			end
		end)
		g_createListViewItem(self,self.nodes.ListView_rank,2,MazeCache.MazeData.shoplist,self.nodes.Panel_rank_show,handler(self,self.updateGoods))
	end

end

function UIMazeShop:updateGoods( item )
	dump(item.data)
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	Panel_item:removeAllChildren()
	local Text_sale = g_seekWidgetByName(item,"Text_sale")

	local Image_sale = g_seekWidgetByName(item,"Image_sale")
	local Image_over = g_seekWidgetByName(item,"Image_over")

	local Text_item_name = g_seekWidgetByName(item,"Text_item_name"):setString(g_tab("TAB_Item",item.data.itemid,"s_Name"))
	g_setLabelScale(g_seekWidgetByName(item,"Text_item_name"))

	local Image_icon = g_seekWidgetByName(item,"Image_icon")
	g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..g_tab("TAB_Item",item.data.costid,"Icon")..".png")
	local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num"):setString(g_getBigNumString(item.data.costnum))


	if item.data.discount/10000*10 == 10 then
		Image_sale:hide()
	else
		Image_sale:show()
		-- Text_sale:setString(item.data.discount/10000*10 .. g_getStrById(248))
		if FAXINGNAME == "obt" then
            g_price_sell2off(Text_sale, item.data.discount/1000 .. "0%")  
        else
            g_price_sell2off(Text_sale, item.data.discount/1000)
        end
	end

	local itemData = g_tab("TAB_Item",item.data.itemid)--v.itemId
	itemData.count = item.data.itemnum
	local costData = g_tab("TAB_Item",item.data.costid)
	local nitem = G_ItemAll:icon({configid = item.data.itemid,netData = itemData,nogetway = true})

	-- print("======",item.data.limitcount - item.data.buycount)
	if item.data.coordinates ~= 0 then
		-- dump(item.data)
	end
	if item.data.limitcount ~= 0 and item.data.limitcount - item.data.buycount <= 0 then
		g_gray(Panel_item)
		Image_over:show()
		item:setTouchEnabled(false)
		-- item.over = 1
	else
		-- g_disGray(Panel_item)
		Image_over:hide()
		item:setTouchEnabled(true)
		self:addTouchEventListenerWithType(item, handler(self, self.buyItems))
		-- item.over = 0
	end
	
	Panel_item:addChild(nitem)
	g_showItemTips(Panel_item,{configid = item.data.itemid})
	item.str = string.format(g_getStrById(266),itemData.s_Name,ItemCache.getItemCount(item.data.itemid))
end

function UIMazeShop:buyItems(sender)
	if not sender.data then
		return
	end
	if ItemCache.getItemCount(sender.data.costid) >= sender.data.costnum then
		g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(266),g_tab("TAB_Item",sender.data.itemid, 's_Name'),ItemCache.getItemCount(sender.data.itemid)),function ()
	       	local reader = maze_pb.MSG_MAZE_BUYSHOP_REQ()
			reader.pos = sender.data.pos
			reader.num = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_BUYSHOP_REQ,reader)
	    end,nil,1)
	else
		g_showItemNotEnough(sender.data.costid)
	end
end

function UIMazeShop:update( ... )
	local time = string.format(g_getStrById(1331),g_getLeaveTimeH(MazeCache.MazeData.resettime-g_server_time + g_init_zone_time))
	-- self.nodes.Text_4:setString(time)
	if self.time then
		self.time:removeFromParent()
	end
	-- print(time)
	self.time = g_createRichLabelByCopy(self.nodes.Text_4,time,OUTLINE_FLAG)
end

function UIMazeShop:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_BUYSHOP_RESP then
		if reader.returncode == 0 then
			-- printLog(reader.award)
			g_openDlgWithName("UIReward",nil,reader.award)
			-- NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_OPEN_REQ)
			-- self:close()
			for i,v in ipairs(MazeCache.MazeData.shoplist) do
				if v.coordinates == reader.award.coordinates then
					v = reader.award
				end
			end
			for i,v in ipairs(self.nodes.ListView_rank.cells) do
				if v.data.pos == reader.goods.pos then
					v.data = reader.goods
					self:updateGoods(v)
					break
				end
			end
		end
	elseif msgId == msg_pb.MSGID_MAZE_AUTOSELECTPOS_RESP then
		if reader.returncode == 0 then
			if #reader.shoplist > 0 then
				self:stopAllActions()
				self.nodes.ListView_rank:removeAllChildren()
				if #MazeCache.MazeData.shoplist <= 0 then
					self.nodes.Image_no_list:show()
				else
					self.nodes.Image_no_list:hide()
					table.sort(MazeCache.MazeData.shoplist, function(a, b)
						local overA = a.limitcount ~= 0 and a.limitcount - a.buycount <= 0
						if overA then
							overA = 1
						else
							overA = 0
						end
						local overB = b.limitcount ~= 0 and b.limitcount - b.buycount <= 0
						if overB then
							overB = 1
						else
							overB = 0
						end
						if overA ~= overB then
							return overA < overB
						end
					end)
					g_createListViewItem(self,self.nodes.ListView_rank,2,MazeCache.MazeData.shoplist,self.nodes.Panel_rank_show,handler(self,self.updateGoods))
				end
			end
		end
	end
end

return UIMazeShop