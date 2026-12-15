--新年狂欢
local UIActivityNewYear = class('UIActivityNewYear', ActBase)

function UIActivityNewYear:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityNewYear.csb'
    self:createNode()

	-- self:addTouchEventListenerWithType(self.nodes.Button_back,handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_details,handler(self,self.rule))
	self:addTouchEventListenerWithType(self.nodes.Button_mission,handler(self,self.wish))
	self:addTouchEventListenerWithType(self.nodes.Button_loot,handler(self,self.add))
	print(self.gmid)

	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_MAKEWISH_REQ)

	self.Panel_reword = {}
	for i=1,5 do
		local item = g_seekWidgetByName(self._root,"Panel_reword_"..i)
		item.Panel_item = g_seekWidgetByName(item,"Panel_item_"..i)
		item.Image_mask = g_seekWidgetByName(item,"Image_mask_"..i):hide()
		item.Button_puls = g_seekWidgetByName(item,"Button_puls_"..i):hide()
		item.Text_item_name = g_seekWidgetByName(item,"Text_item_name_"..i)
		item.Text_num_name = g_seekWidgetByName(item,"Text_num_name_"..i)
		item.Panel_item_effect = g_seekWidgetByName(item,"Panel_item_effect_"..i)
		table.insert(self.Panel_reword,item)
	end


end

function UIActivityNewYear:DrawUI( ... )
	self.sumStatus = 0
	self.nodes.Text_tip:setString(string.format(g_getStrById(1949),g_tab("TAB_Item",self.data.itemid,"s_Name")))
	-- if self.data.sinfo.picture >3 then
		g_loadTextureByCode(self.nodes.Image_big_bg, 'res/images/UIActivityNewYear/activitynewyear_bg_'..self.data.sinfo.picture..'.png',self)
		g_loadTextureByCode(self.nodes.Image_right, 'res/icon/UINewYear/newyear_title_'..self.data.sinfo.picture..'.png',self)
		g_loadTextureByCode(self.nodes.Image_2, 'res/icon/UINewYear/newyear_bg_'..self.data.sinfo.picture..'.png',self)
		g_loadTextureByCode(self.nodes.LoadingBar_1, 'res/icon/UINewYear/newyear_bar_'..self.data.sinfo.picture..'.png',self)
		g_loadTextureByCode(self.nodes.Image_activity_show, 'res/icon/UINewYear/newyear_hero_'..self.data.sinfo.picture..'.png',self)
		g_loadTextureByCode(self.nodes.Image_tip, 'res/icon/UINewYear/newyear_lbg_'..self.data.sinfo.picture..'.png',self)
		for i=1,5 do
			g_loadTextureByCode(g_seekWidgetByName(self._root, 'Image_frame_'..i), 'res/icon/UINewYear/newyear_frame_'..self.data.sinfo.picture..'.png',self)
			g_loadTextureByCode(g_seekWidgetByName(self._root, 'Image_name_'..i), 'res/icon/UINewYear/newyear_sbg_'..self.data.sinfo.picture..'.png',self)
		end
	-- end
	g_loadTextureByCode(self.nodes.Image_star, 'res/icon/Item/item_'..self.data.itemid..'.png',self)
	g_loadTextureByCode(self.nodes.Image_puls_star, 'res/icon/Item/item_'..self.data.itemid..'.png',self)
	g_showItemTips(self.nodes.Image_puls_star, {configid = self.data.itemid})
	self.nodes.Text_star:setString(g_tab("TAB_Item",self.data.itemid,"s_Name"))
	self.nodes.Text_star_tip:setString(string.format(g_getStrById(1950),g_tab("TAB_Item",self.data.itemid,"s_Name")))
	self.nodes.Text_num_star:setString(ItemCache.getItemCount(self.data.itemid))

	self.nodes.LoadingBar_1:setPercent(math.min(ItemCache.getItemCount(self.data.itemid) / self.data.list[5].needcount * 100, 100))
	self.nodes.Text_progress_num:setString(ItemCache.getItemCount(self.data.itemid)..'/'..self.data.list[5].needcount)

	local chooseNum = 0
	for i,v in ipairs(self.Panel_reword) do
		v.Panel_item_effect:removeAllChildren()
		if self.data.wishstatus  == 1 then
			self.nodes.Image_wish:hide()--loadTexture('ui_activitynewyear_'..11 ..'.png',1)
			self.nodes.Image_over:show()
			self.nodes.Button_mission:setTouchEnabled(false)
			self.nodes.Text_buy:hide()
			if self.data.list[i].status == 1 then
				self.sumStatus = self.sumStatus + 1
				v.Image_mask:show()
				g_showItemTips(v.Panel_item,{configid = self.data.list[i].itemid,netData = {count = self.data.list[i].itemnum}})
			else
				if ItemCache.getItemCount(self.data.itemid) < self.data.list[i].needcount then
					g_showItemTips(v.Panel_item,{configid = self.data.list[i].itemid,netData = {count = self.data.list[i].itemnum}})
				else
					local effect = GameEffect.createEffect(self,4,39,nil,nil,false, true)
				    effect:setPosition(v.Panel_item_effect:getContentSize().width/2,v.Panel_item_effect:getContentSize().height/2)
				    effect:setAnimation(0,"animation",true)
				    effect:addTo(v.Panel_item_effect)
					self:addTouchEventListenerWithType(v.Panel_item,handler(self,self.getReward))
				end
			end
		else
			self.nodes.Image_wish:show()--loadTexture('ui_activitynewyear_'..10 ..'.png',1)
			self.nodes.Image_over:hide()
			self.nodes.Button_mission:setTouchEnabled(true)
			self.nodes.Text_buy:hide()
			self:addTouchEventListenerWithType(v.Panel_item,handler(self,self.chooseReward))
		end

		if self.sumStatus == #self.Panel_reword then
			self.nodes.Image_wish:hide()
			self.nodes.Image_over:hide()
			self.nodes.Text_buy:show()
			local payData = RechargeCache.getRechargeDataByChargeid(self.data.activityrecharge)
		    self.nodes.Button_mission.data = payData

		    self.nodes.Text_buy:setString(string.format(g_getStrById(2105),payData.price,self.data.buygift))
		end
		v.Panel_item.list = self.data.list[i]

		if self.data.list[i].itemid == 0 then
			if #self.data.list[i].list == 1 then
				local reader = activity_pb.MSG_ACTIVITY_SETWISH_REQ() 
				reader.index = self.data.list[i].index
				reader.itemid = self.data.list[i].list[1].configid
				reader.itemnum = self.data.list[i].list[1].count
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_SETWISH_REQ,reader)
			else
				v.Button_puls:show()
				v.Panel_item:removeAllChildren()
				v.Button_puls.list = self.data.list[i]
				self:addTouchEventListenerWithType(v.Button_puls,handler(self,self.chooseReward))
			end
		else
			chooseNum = chooseNum + 1
			v.Button_puls:hide()
			v.Panel_item:removeAllChildren()
			local nitem = G_ItemAll:icon({configid = self.data.list[i].itemid,netData = {count = self.data.list[i].itemnum}})
			v.Panel_item:addChild(nitem)
		end

		v.Text_item_name:setString(g_str_i188n(self.data.list[i].des))
		v.Text_num_name:setString(self.data.list[i].needcount)

		if self.data.rechargestatus ~= 0 then
			self.nodes.Text_buy:setString(string.format(g_getStrById(2106),self.data.buygift))
		end
	end
	if chooseNum < #self.Panel_reword then
		g_gray(self.nodes.Button_mission)
	else
		g_disGray(self.nodes.Button_mission)
	end
	if self.data.wishstatus  == 1 then
		if self.nodes.Text_buy:isVisible() then
			self.nodes.Button_mission:setTouchEnabled(true)
		else
			self.nodes.Button_mission:setTouchEnabled(false)
		end
	end
	if self.data.rechargestatus ~= 0 then
		g_gray(self.nodes.Button_mission)
	end
	if self.wished then
		local GameEffect = GameEffect.createEffect(self,4, 150)
	 	GameEffect:setPosition(self.nodes.Panel_wish_effect:getContentSize().width/2,self.nodes.Panel_wish_effect:getContentSize().height/2)
	    GameEffect:setAnimation(0,"animation",true)
	    GameEffect:addTo(self.nodes.Panel_wish_effect)
	end
	self.wished = false
end

function UIActivityNewYear:update( ... )
	if self.data then
		local str,senconds = g_getTimeLoadString(self.data.sinfo.endimte)
		self.nodes.Text_residuals:setString(str)
	end
	-- body
end

function UIActivityNewYear:chooseReward( sender )
	if self.data.wishstatus == 1 then
		if ItemCache.getItemCount(self.data.itemid) >= sender.list.needcount then
			local reader = activity_pb.MSG_ACTIVITY_GETWISH_REQ() 
			reader.index = sender.list.index
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETWISH_REQ,reader)
		else
			g_showItemNotEnough(self.data.itemid)
			return 
		end
	else
		g_openDlgWithName("UIActivityNewYearTip",DlgManager._border,sender.list)
	end
end

function UIActivityNewYear:getReward( sender )
	local reader = activity_pb.MSG_ACTIVITY_GETWISH_REQ() 
	reader.index = sender.list.index
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETWISH_REQ,reader)
end

function UIActivityNewYear:rule( ... )
	g_openDlgWithName("UIRule",nil,{49, self.reader.sinfo.des})
end

function UIActivityNewYear:wish( sender )
	if self.sumStatus == #self.Panel_reword then
		if self.data.rechargestatus ~= 0 then
			return
		end
		local info = sender.data
	    local args = {
	            recharId = info.product, --商品id
	            productName =info.title, --商品名
	            productDes =info.describe, --商品描述
	            price = info.price, -- 价格
	            currency =info.currency, --币种 cyn  usd
	            rechargeproduct = info.rechargeproduct,
	            commodityid     = info.commodityid,
	        }
	        -- dump(args)
	    g_payFunc(args)
	    return
	end

	local wishItem = 0
	for i,v in ipairs(self.data.list) do
		if v.itemid ~= 0 then
			wishItem = wishItem + 1
		end
	end
	if self.data.wishstatus == 1 then
		g_showTipsById(2125)
	else
		if wishItem == #self.data.list then
			g_openDlgWithName("UISureAgain"):setData(g_getStrById(2157), function()
				self.wished = true
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_LOCKWISH_REQ,reader)
			end)
		else
			g_showTipsById(2051)
		end
	end
end

function UIActivityNewYear:add( ... )
	if self.data.endday == 0 then
		print(self.data.list[#self.data.list].needcount)
		if math.floor( g_player.diamond/g_tab("TAB_SimpleShop", self.data.itemid, 'u_CostID')[2] ) <=0 then
			g_showItemNotEnough(g_tab("TAB_SimpleShop", self.data.itemid, 'u_CostID')[1])
			return 
		end
		if ItemCache.getItemCount(self.data.itemid) >= self.data.list[#self.data.list].needcount then
			g_showTipsById(2166)
		else
			g_openDlgWithName("UIArenaBuy", nil, {buyid = self.data.itemid, canbuynum = self.data.list[#self.data.list].needcount - ItemCache.getItemCount(self.data.itemid)})
		end
	else
		local Jumpid = 1
		if g_checkCanJump(Jumpid) then
				g_closeActivityView()
			g_openUIBySouceType(Jumpid)
		end
	end
end

function UIActivityNewYear:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_SETWISH_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(self.data.list) do
				if v.index == reader.index then
					v.itemid = reader.itemid
					v.itemnum = reader.itemnum
				end
			end
			self:DrawUI()
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_LOCKWISH_RESP then
		if reader.returncode == 0 then
			self.data.wishstatus = reader.wishStatus
			self:DrawUI()
			-- self:showReddot()
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_GETWISH_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_MAKEWISH_REQ)
			
		end
	elseif msgid == msg_pb.MSGID_RECHARGE_BUY_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			-- g_gray(self.nodes.Button_charge)
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_MAKEWISH_REQ)
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_MAKEWISH_RESP then
		if reader.returncode == 0 then
			self.data = reader
			printLog(self.data)
			self:DrawUI()
			-- self:showReddot()
		end
	elseif msgid == msg_pb.MSGID_SHOP_SIMPLE_BUY_RESP and reader.returncode == 0 then
		self:DrawUI()
	end
end

return UIActivityNewYear