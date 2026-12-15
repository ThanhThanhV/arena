local UIShop = class("UIShop",UIBase)

function UIShop:onInit()
    self.csbPath = "res/ccs/UIShop.csb"
    self:createNode()
    self.autodatas = GameUserDefault.getLocalData(g_player.id.."autodatas")
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	g_seekWidgetByName(self._root,"Text_count")
    self.Text_count_time = g_seekWidgetByName(self._root,"Text_count_time")
    g_seekWidgetByName(self._root,"Text_bubble")
    self.rush = false
	if g_is_ios_check then
		self.nodes.Image_draw:hide()
	end
    self.ListView_shop = g_seekWidgetByName(self._root,"ListView_shop")
    self.Items = {}
	for i=1,6 do
		self.Items[i] = g_seekWidgetByName(self._root,"Panel_shop_item_"..i)
		self.Items[i].Panel_item = g_seekWidgetByName(self.Items[i],"Panel_item")
		self.Items[i].Text_item_name = g_seekWidgetByName(self.Items[i],"Text_item_name")
		self.Items[i].Image_item_icon = g_seekWidgetByName(self.Items[i],"Image_item_icon")
		self.Items[i].Text_cost_num = g_seekWidgetByName(self.Items[i],"Text_cost_num")
		self.Items[i].Image_off = g_seekWidgetByName(self.Items[i],"Image_off")
		self.Items[i].Text_off = g_seekWidgetByName(self.Items[i],"Text_off")
		self.Items[i].Image_soldout = g_seekWidgetByName(self.Items[i],"Image_soldout")
		self.Items[i].Image_infor = g_seekWidgetByName(self.Items[i],"Image_infor_"..i)
		UIBase:addTouchEventListenerWithType(self.Items[i],handler(self,self.buyItems))
	end

	
	self.Button_automatic = g_seekWidgetByName(self._root,"Button_automatic",handler(self,self.openAutobuy))
	self.CheckBox_automatic = g_seekWidgetByName(self._root,"CheckBox_automatic",handler(self,self.selectAutoBuy))
	self.isAutoBuySelect = GameUserDefault.getString(g_player.id.."autoshopbuy") == "true"
	self.CheckBox_automatic:setSelected(self.isAutoBuySelect)
	self.CheckBox_automatic:setVisible(g_player.lv >= g_tab("TAB_GlobleValue", 10345, 'Value'))
	self.Button_automatic:setVisible(g_player.lv >= g_tab("TAB_GlobleValue", 10345, 'Value'))
	self.Button_refresh_free = g_seekWidgetByName(self._root,"Button_refresh_free",handler(self,self.updateShop))
	self.Text_refresh_free = g_seekWidgetByName(self._root,"Text_refresh_free")
	self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.updateShop))
	self.Text_refresh_cost = g_seekWidgetByName(self._root,"Text_refresh_cost")
	g_seekWidgetByName(self._root,"Text_refresh")

    self.Text_refresh_0 =  g_seekWidgetByName(self._root,"Text_refresh_0")
    self.Text_refresh_times = g_seekWidgetByName(self._root,"Text_refresh_times")
    self:drawListView()
    self:addReddot(self.__cname, self.nodes.Button_refresh_free, -6, -6, ShopCache.reddotShopFree, 1)
    self:showReddot()
    if string.find(FAXINGNAME,"moya") and (g_language == "gr" or g_language == "fr") and g_player.lv < g_tab("TAB_GlobleValue", 10345, 'Value') then
    	self.Button_refresh_free:setPositionX(self.Button_refresh_free:getPositionX() + 75)
    	self.Button_refresh:setPositionX(self.Button_refresh:getPositionX() + 75)
    	self.Text_refresh_times:setPositionX(self.Text_refresh_times:getPositionX() + 100)
    	self.Text_refresh_0:setPositionX(self.Text_refresh_0:getPositionX() + 100)
    end

    if GAME_NAME == "xiyou" then
    	self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))


        self.Text_coins_num_2 = g_seekWidgetByName(self._root,"Text_coins_num_2")
        self.Text_coins_num_2:setString(g_getBigNumString(g_player.gold))
        self.Button_coins_add_2 = g_seekWidgetByName(self._root,"Button_coins_add_2",handler(self,self.openGoldUI))

    end
end

function UIShop:selectAutoBuy()
	if self.CheckBox_automatic:isSelected() then
		-- self.CheckBox_automatic:setSelected(true)
		self.isAutoBuySelect = false
		GameUserDefault.setString(g_player.id.."autoshopbuy","false")
	else
		-- self.CheckBox_automatic:setSelected(false)
		self.isAutoBuySelect = true
		GameUserDefault.setString(g_player.id.."autoshopbuy","true")
	end
end

function UIShop:openAutobuy( ... )
	g_openDlgWithName("UIShopAuto")
end

function UIShop:openGoldUI()
	g_openDlgWithName("UIGold")
end

function UIShop:Recharge( )
    --todo 充值界面
    -- g_showTipsById(161)
    self:close()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end


function UIShop:drawListView(index)
	self.rush = false
	self.shopLocalData = g_tab("TAB_Shop",1)
	self.nowShopdata = ShopCache.getShopData(1) or {}
	dump(self.nowShopdata.freecount)
	if self.nowShopdata.freecount > 0 then
		self.Button_refresh_free:show()
		self.Text_refresh_free:setString(g_getStrById(253) .. string.format("(%s/%s)",self.nowShopdata.freecount,self.shopLocalData.u_Param[1]))
		self.Button_refresh:hide()
	else
		self.Button_refresh_free:hide()
		self.Button_refresh:show()
	end
	if self.nowShopdata.reset_count >= self.shopLocalData.RenovateLimit then
		self.Button_refresh:setBright(false)
	else
		self.Button_refresh:setBright(true)
	end
	self.Text_refresh_times:setString(string.format("%s/%s",self.nowShopdata.reset_count,self.shopLocalData.RenovateLimit))
	-- dump(self.nowShopdata)
	self.ListView_shop:removeAllChildren()

	for i,v in ipairs(self.nowShopdata.goods) do
		if index then
			if index == v.position then
				self:updateGoods(index,v)
			end
		else
			self:updateGoods(v.position,v)
		end
	end
	if not self.isFrist then
		self.isFrist = true
	end
end

function UIShop:updateGoods( i,v )
	self.Items[i].Panel_item:removeAllChildren()

	local itemData = g_tab("TAB_Item",v.itemId)--v.itemId
	itemData.star = itemData.Star
	itemData.count = v.num
	local costData = g_tab("TAB_Item",v.costid)
	-- dump(v)
	v.configid = v.itemId
	local nitem = G_ItemAll:icon({configid = v.itemId,netData = itemData,nogetway = true})
	
	self.Items[i].Panel_item:addChild(nitem)

	g_showItemTips(self.Items[i].Panel_item,{configid = v.itemId,netData = itemData,nogetway = true})
	self:itemAction(self.Items[i])
	self.Items[i].Text_item_name:setString(itemData.s_Name)
	g_setLabelScale(self.Items[i].Text_item_name)
	g_loadTextureByCode(self.Items[i].Image_item_icon,"res/icon/Item/item_"..costData.Icon..".png",self)
	if GAME_NAME == "xiyou" then
		self.Items[i].Text_item_name:setColor(g_getColor(itemData.Quality + 1))
	end
		
	local Image_auto = g_seekWidgetByName(self.Items[i],"Image_auto")
	if self:haveAuto(v.itemId,v.costid,v.price) then
		Image_auto:show()
	else
		Image_auto:hide()
	end

	local discount = v.discount/10000 * 10
	if discount == 10 then
		self.Items[i].Image_off:hide()
		self.Items[i].Text_cost_num:setString(g_getBigNumString(v.price))
	else
		self.Items[i].Image_off:show()
		if GAME_NAME == "xiyou" then
			self.Items[i].Text_off:setString(v.discount/10000*10)
		else
			-- self.Items[i].Text_off:setString(v.discount/10000*10 .. g_getStrById(248))
			g_price_sell2off(self.Items[i].Text_off, v.discount/10000*10)
		end
		-- print("----------------------------------",v.price)
		self.Items[i].Text_cost_num:setString(g_getBigNumString(v.price))
	end
	print(v.price,g_getBigNumString(v.price))
	self.Items[i].configid = self.nowShopdata.configid
	self.Items[i].itemId = v.itemId
	self.Items[i].position = v.position
	self.Items[i].num = 1
	self.Items[i].count = v.num
	self.Items[i].canbuy = v.max_buy - v.buy_count
	self.Items[i].costid = v.costid
	self.Items[i].price = v.price
	self.Items[i].str = string.format(g_getStrById(266),itemData.s_Name,ItemCache.getItemCount(v.itemId))
	if v.max_buy - v.buy_count == 0 then
		self.Items[i].Image_soldout:show()
		g_gray(self.Items[i].Image_off)
		g_gray(self.Items[i].Image_infor)
	else
		-- print("",self.Items[i]:getScaleX(),self.Items[i]:getScaleY(),self.Items[i]:getName())
		self.Items[i].Image_soldout:hide()
		g_disGray(self.Items[i].Image_off)
		g_disGray(self.Items[i].Image_infor)
	end
end

function UIShop:buyItems(sender)
	if sender.canbuy == 0 then
		return 
	end
	if ItemCache.getItemCount(sender.costid) < sender.price then
		-- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.costid,"s_Name")))
		g_showItemNotEnough(sender.costid)
		return
	end
	self.configid = sender.costid
	self.price = sender.price
	if sender.canbuy > 0 then
		self.index = sender.position
		-- print("==============",sender.configid,sender.position,sender.num)
		if GAME_NAME == "xiyou" then
			g_openDlgWithName("UIShopNewBuy",nil,{price = sender.price,configid = sender.configid,costid = sender.costid,position = sender.position,num = sender.num,itemId = sender.itemId,count = sender.count})
		else

			g_openDlgWithName("UISureAgain"):setData(sender.str,function ()
		        local reader = shop_pb.MSG_SHOP_BUY_GOODS_REQ()
		        print("======>>>>>=====",sender.configid,sender.position,sender.num)
				reader.configid = sender.configid
				reader.position = sender.position
				reader.count = sender.num
				reader.guidid = 0
				reader.guidid2 = 0
				NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_BUY_GOODS_REQ,reader)
				g_checkLearnTaskEnd(true)
		    end,nil,1)
		end
	else
	end
end

function UIShop:updateShop()
	-- if g_learn_id and  g_learn_id <1033 then
 --        return 
 --    end
 	if self.refresh then
 		return
 	end
 	self.refresh = true
    if self.nowShopdata.freecount == 0 and self.nowShopdata.reset_count >= self.shopLocalData.RenovateLimit then
    	print("刷新上限")
    	g_showTipsById(308)
    	return
    end

	if ItemCache.getItemCount(self.shopLocalData.CostType) < self.nowShopdata.reset_cost and self.nowShopdata.freecount == 0 then 
		g_showItemNotEnough(self.shopLocalData.CostType)
		return
	end
	-- if not self.isAutoBuySelect  then
		self.onclikeTime = g_server_time
		local reader = shop_pb.MSG_SHOP_RENOVATE_REQ()
		reader.configid = self.nowShopdata.configid
		NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_RENOVATE_REQ,reader)
	-- end
end

function UIShop:update()
	if self.shopLocalData and self.nowShopdata then
		if self.shopLocalData.RenovateType == 3 then
			if self.nowShopdata.nextfreetime ~= 0 then
				local leaveSecond = self.nowShopdata.nextfreetime + g_init_zone_time + self.shopLocalData.u_Param[2] - g_server_time --self.shopLocalData.u_Param[2] + 

				if leaveSecond == 0 then
					self.rush = true
				end
				local newHour = math.floor(leaveSecond/3600)
				local newMin = math.floor(leaveSecond%3600/60)
				local newSecond = leaveSecond%60

				if leaveSecond < 0 then
					newHour = 0
					newMin = 0
					newSecond = 0
				end

				local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
				self.Text_count_time:setString(str)
				-- print(str,leaveSecond)
			else
				if self.rush == true then
					self:drawListView()
				end
			end
		end
	end
	-- if self.isAutoBuySelect then
	-- 	if self.onclikeTime and g_now_time() - self.onclikeTime > 0.5 then
	-- 		self.isBuying = nil
	-- 		g_disGray(self.Button_refresh_free)
	-- 		g_disGray(self.Button_refresh)
	-- 	elseif self.onclikeTime and (g_now_time() - self.onclikeTime < 0.5) then
	-- 		g_gray(self.Button_refresh_free)
	-- 		g_gray(self.Button_refresh)
	-- 	end
	-- end



end

function UIShop:itemAction(node)
	if  not self.isFrist then
		return
	end
	node:stopAllActions()
    node:setScaleX(0)
	g_gray(self.Button_refresh_free)
	g_gray(self.Button_refresh)
    local delay = cc.DelayTime:create(0.5)
    -- local action1 =  cc.ScaleTo:create(0.5,1.1)
    local action2 = cc.ScaleTo:create(0.15,1.0)
    -- local action1 = cc.ScaleBy:create(0.5, 1.1, 0.1)  
    -- local action2 = cc.ScaleBy:create(0.2, 1.0, 1.1) 
    local callfunc = cc.CallFunc:create(function ()
    	g_disGray(self.Button_refresh_free)
		g_disGray(self.Button_refresh)
	end)
    local seq = cc.Sequence:create(action2,delay,callfunc)
    node:runAction(seq)
end

function UIShop:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_SHOP_RENOVATE_RESP then
		if reader.returncode == 0 then
			self:drawListView()
			if self.isAutoBuySelect then
				self.autodatas = GameUserDefault.getLocalData(g_player.id.."autodatas")
				self:autoBuyBegin()
			end
			self.refresh = nil
			-- self:showReddot()
		end
	elseif msgId == msg_pb.MSGID_SHOP_UPDATE_RESP then
		if reader.returncode == 0 then
			self:drawListView()
		end
	elseif msgId == msg_pb.MSGID_SHOP_BUY_GOODS_RESP then
		if reader.returncode == 0 then

			-- dump(award)
			-- g_openDlgWithName("UIReward",DlgManager._border,award) 
			if not self.isAutoBuySelect then
				self:drawListView(self.index)
				local award = {}
				for i,v in ipairs(reader.award) do
					local data = {}
					data.configid = v.configid
					data.count = v.count
					data.id = v.id
					table.insert( award,data )
					local item = g_tab("TAB_Item",v.configid)
					local str = string.format( g_getStrById(1571),self.configid,self.price,g_tab("TAB_Color",item.Quality+1,"s_Color"),item.s_Name )
	                g_showListTips(str,2)
				end
				g_award(reader)
			else
				for i,v in ipairs(reader.award) do
					local goods = g_tab("TAB_Item",v.configid)
					local str
					if v.configid == 8001 then
						str = string.format(g_getStrById(1647),v.count)
					else
						str = string.format(g_getStrById(1646),goods.s_Name,v.count)
					end
					print("_+_+_+_+_+_+_+__+_+-=-=-=-=-=-=-=-=-材料",str)
					g_openDlgWithName("UITipsList"):addMsg(str,nil,0)
				end
				self:drawListView()
			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
            self.Text_coins_num_2:setString(g_getBigNumString(g_player.gold))
        end
	end
end

function UIShop:haveAuto(id,cost,num)
	for i=1,#self.autodatas do
		local data = self.autodatas[i]
		if data and data.ItemID == id and data.price == num and cost == data.costtype then
			return true
		end
	end
end


function UIShop:autoBuyBegin()
	local audonum = {}
	for i,v in ipairs(self.nowShopdata.goods) do

		if self:haveAuto(v.itemId,v.costid,v.price) then
			-- if sender.canbuy == 0 then
			-- 	return 
			-- end
			if not audonum[v.costid] then
				audonum[v.costid] = ItemCache.getItemCount(v.costid)
			end
			if audonum[v.costid] >= v.price then
				audonum[v.costid] = audonum[v.costid] - v.price
				-- g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.costid,"s_Name")))
				-- g_showItemNotEnough(sender.costid)
					local reader = shop_pb.MSG_SHOP_BUY_GOODS_REQ()
					reader.configid = self.nowShopdata.configid
					reader.position = v.position
					reader.count = 1
					reader.guidid = 0
					reader.guidid2 = 0
					NetWorkManager.sendMsg(msg_pb.MSGID_SHOP_BUY_GOODS_REQ,reader)
				print("===========",v.configid,v.position,v.num)
			else
				g_showTipsById(3879)
				GameUserDefault.setString(g_player.id.."autoshopbuy", 'false')
				self.isAutoBuySelect = false
				self.CheckBox_automatic:setSelected(self.isAutoBuySelect)
				break
			end
		end
	end
end
return UIShop