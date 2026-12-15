-- 急速养成
local UIActivityGift = class('UIActivityGift', UIBase)

function UIActivityGift:onInit()
	self.csbPath = 'res/ccs/UIActivityGift.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self.giftType = {}
	for i,v in ipairs(g_tabSrc('TAB_ExtraGift')) do
		self.giftType[v.Type] = v
	end
	self:hide()
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_BARGAINGIFT_REQ)
end

function UIActivityGift:onMessage(msgId, reader)
	if msgId == msg_pb.MSGID_RECHARGE_BARGAINGIFT_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.reader = reader
		for i,v in ipairs(reader.list) do
			local Panel_type 					= self.nodes.Panel_type:clone()
			local Text_type 					= g_seekWidgetByName(Panel_type, 'Text_type')
			local Image_type 					= g_seekWidgetByName(Panel_type, 'Image_type')
			local Button_crossing 				= g_seekWidgetByName(Panel_type, 'Button_crossing', handler(self, self.tabbuttonSelected))
			Panel_type.Panel_select_effect		= g_seekWidgetByName(Panel_type, 'Panel_select_effect')
			Panel_type.Image_select 			= g_seekWidgetByName(Panel_type, 'Image_select')
			Panel_type.tab 						= self.giftType[v.type]
			Button_crossing.type 				= v.type
			Panel_type.Button_crossing 			= Button_crossing
			Text_type:setString(self.giftType[v.type].s_TypeName)
			g_setLabelScale(Text_type)
			g_loadTextureByCode(Image_type, "res/icon/UIActivity/activity_"..self.giftType[v.type].TypeIcon..".png",self)
			if self.giftType[v.type].TypeLevel > g_player.lv then
				g_gray(Image_type)
			end
			self.nodes.ListView_activity:pushBackCustomItem(Panel_type)
			self:addReddot(self.__cname, Panel_type, -25, -45, RechargeCache.reddotBargainType, 1, v.type)
		end
		-- self:showReddot()
		self:tabbuttonSelected(self.nodes.ListView_activity:getItems()[1].Button_crossing)
		self:show()
	elseif msgId == msg_pb.MSGID_RECHARGE_BUYBARGAINGIFT_RESP and reader.returncode == 0 then
		print('reader.curlevel = ', reader.curlevel, 'reader.type = ', reader.type)
		for i,v in ipairs(self.reader.list) do
			if v.type == reader.type then
				v.curlevel = reader.curlevel
				break
			end
		end
		g_award(reader)
		-- self:showReddot()
		self:drawTypeView(self.Type)
	end
end

function UIActivityGift:tabbuttonSelected(sender)
	if self.giftType[sender.type].TypeLevel > g_player.lv then
		return g_openTips(string.format(g_getStrById(7), self.giftType[sender.type].TypeLevel))
	end
	for i,v in ipairs(self.nodes.ListView_activity:getItems()) do
		if v.tab.Type == sender.type then
			v.Image_select:show()
			v.Panel_select_effect:removeAllChildren()
		 	self:drawTypeView(v.tab.Type)
		else
			v.Image_select:hide()
			v.Panel_select_effect:removeAllChildren()
		end
	end
end

function UIActivityGift:drawTypeView(Type)
	self.Type = Type
	local curLv = nil
	for i,v in ipairs(self.reader.list) do
		if v.type == Type then
			curLv = v
		end
	end
	if curLv then
		local draw = nil
		for i,gift in ipairs(g_tabSrc('TAB_ExtraGift')) do
			if Type == gift.Type and gift.Level == curLv.curlevel then
				draw = gift
				break
			end
		end
		if not draw then --已购完显示最后一档
			draw = self.giftType[Type]
		end
		self.curLv = curLv
		self:drawGiftView(draw)
	end
end

function UIActivityGift:drawGiftView(gift)
	-- dump(gift)
	g_loadTextureByCode(self.nodes.Image_activity_show, 'res/icon/UIActivity/activity_gift_'..self.Type..'.png',self)
	self.nodes.ListView_rally:removeAllChildren()
	for j,k in ipairs(gift.u_Gift) do
		local Panel_rally = self.nodes.Panel_rally:clone()
		local Panel_item = g_seekWidgetByName(Panel_rally, 'Panel_item')
		Panel_item:addChild(G_ItemAll:icon({configid = k[1]}))
		g_showItemTips(Panel_item, {configid = k[1], netData = {count = k[2]}})
		local Text_item_name = g_seekWidgetByName(Panel_rally, 'Text_item_name')
		Text_item_name:setString(g_tab("TAB_Item", k[1], 's_Name'))
		local Text_item_num = g_seekWidgetByName(Panel_rally, 'Text_item_num')
		Text_item_num:setString('X'..k[2])
		self.nodes.ListView_rally:pushBackCustomItem(Panel_rally)
	end
	if self.copyoriginal then
		self.copyoriginal:setString(string.format(g_getStrById(2075), gift.u_Cost[3]))
	else
		self.copyoriginal = g_createRichLabelByCopy(self.nodes.Text_original, string.format(g_getStrById(2075), gift.u_Cost[3]))
	end
	self:remReddot(self.nodes.Button_free)
	self.center = true
	if gift.Discount == 0 then
		self.nodes.Button_buy:hide()
		self.nodes.Button_free:show()
		self.nodes.Text_limit:setString('')
		if self.copytext then
			self.copytext:setString('')
		end
		self:addReddot(self.__cname, self.nodes.Button_free, -10, -5, nil, 1, nil, nil, 'noinsert')
	else
		self.nodes.Text_buy_num:setString(gift.u_Cost[2])
		self.costNum = gift.u_Cost[2]
		self.costConfigid = gift.u_Cost[1]
		self.nodes.Button_buy:show()
		self.nodes.Button_free:hide()
		if gift.IsValue == 1 then --稀有
			if self.copytext then
				self.copytext:removeFromParent()
		        self.copytext = nil
		    end
			self.copytext, self.calWidth = g_createRichLabelByCopy(self.nodes.Text_limit, string.format(g_getStrById(2004), self.curLv.curlevel - 1, self.giftType[gift.Type].Level))
		else
			local nxtValue = 0
			for m,n in ipairs(g_tabSrc('TAB_ExtraGift')) do
				if n.Type == gift.Type and n.Level > gift.Level and n.IsValue == 1 then  --下个稀有
					nxtValue = n.Level - gift.Level
					break
				end
			end
			if nxtValue > 0 then
				local desid = 2000
				if gift.Type == 4 then
					desid = 3021
				elseif gift.Type == 5 then
					desid = 3455
				elseif gift.Type == 6 then
					desid = 4341
				end
			if self.copytext then
				self.copytext:removeFromParent()
		        self.copytext = nil
			end
				self.copytext, self.calWidth = g_createRichLabelByCopy(self.nodes.Text_limit, string.format(g_getStrById(desid), self.curLv.curlevel - 1, self.giftType[gift.Type].Level, nxtValue))
				self.center = false
			else
				if self.copytext then
				 self.copytext:removeFromParent()
		         self.copytext = nil
			    end 
				 self.copytext, self.calWidth = g_createRichLabelByCopy(self.nodes.Text_limit, string.format(g_getStrById(2004), self.curLv.curlevel - 1, self.giftType[gift.Type].Level))
			end
		end
	end
	self.nodes.Image_red:setZOrder(1) --高于富文本icon
	if self.curLv.curlevel > gift.Level then
		g_gray(self.nodes.Button_buy)
		g_gray(self.nodes.Button_free)
	else
		g_disGray(self.nodes.Button_buy)
		g_disGray(self.nodes.Button_free)
		self:addTouchEventListenerWithType(self.nodes.Button_buy, handler(self, self.buyType))
		self:addTouchEventListenerWithType(self.nodes.Button_free, handler(self, self.buyType))
	end
	if (FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya")) and self.copytext then
	 	local width = math.min(self.nodes.Text_limit:getContentSize().width + 170,self.calWidth + 170)
	 	width = 330
	    self.copytext:setContentSize(width,0)
	    self.copytext:ignoreContentAdaptWithSize(false)
	    self.copytext:formatText()
	end
	if FAXINGNAME == "obt" and self.copytext then
		local width = math.min(self.nodes.Text_limit:getContentSize().width + 170,self.calWidth + 170)
	 	width = 400
	 	if self.copytext:getContentSize().width >= 400 then 
		    self.copytext:setContentSize(width,0)
		    self.copytext:ignoreContentAdaptWithSize(false)
		    self.copytext:formatText()
	 	end 
	end
	if self.copytext and not self.copytext.initx then
		self.copytext.initx = self.copytext:getPositionX()
	end
	if gift.Discount ~= 0 then
		if self.center then
			self.copytext:setPositionX(self.copytext.initx)
			if string.find(FAXINGNAME,"moya") then
				self.copytext:setPositionX(self.copytext.initx + 130)
			end
		else
			self.copytext:setPositionX(self.copytext.initx + 20)
		end
	end
end

function UIActivityGift:buyType()
	if self.nodes.Button_buy:isVisible() and ItemCache.getItemCount(self.costConfigid) < self.costNum then
		g_showItemNotEnough(self.costConfigid)
		return 
	end
	local reader = recharge_pb.MSG_RECHARGE_BUYBARGAINGIFT_REQ()
	reader.type = self.Type
	NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_BUYBARGAINGIFT_REQ, reader)
end

return UIActivityGift