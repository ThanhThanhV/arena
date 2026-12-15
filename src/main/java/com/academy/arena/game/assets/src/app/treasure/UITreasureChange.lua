local UITreasureChange = class('UITreasureChange', UIBase)

function UITreasureChange:onInit()
	self.csbPath = 'res/ccs/UITreasureChange.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_159.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.tredata = self._args.tredata
	self.nodes.Panel_item:addChild(G_ItemAll:icon({configid = self.tredata.configid, netData = self.tredata}))
	g_showItemTips(self.nodes.Panel_item, {configid = self.tredata.configid, netData = self.tredata})
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_change, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Text_tips, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_save, handler(self, self.touchHandler))
	self.nodes.Image_use:hide()
	self.nodes.Image_use_1:hide()
	self.nodes.Image_use_0:hide()
	self.nodes.Text_tips:hide()
end

function UITreasureChange:touchHandler(sender)
	if sender == self.nodes.Button_add or sender == self.nodes.Text_tips then
		g_openDlgWithName('UITreasureChoose', nil, {tredata = self.tredata, callBack = handler(self, self.selectTarget)})
	elseif sender == self.nodes.Button_change then
		self:close()
	elseif sender == self.nodes.Button_save then
		if self.treTrans then
			if not self.touchsender then
				self.touchsender = true
				for i,v in ipairs(self.costitem) do
					if ItemCache.getItemCount(v[1]) < v[2] then
						return g_showItemNotEnough(v[1])
					end
				end
				local reader = treasure_pb.MSG_TREASURE_EXCHANGE_REQ()
				reader.itemid = self._args.tredata.id
				reader.treasureid = self.treTrans.id
				NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_EXCHANGE_REQ, reader)
				
				for i,v in ipairs(TreasureCache.schemelist) do
					if table.indexOf(v.itemid, self._args.tredata.id) then
						NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_LIST_REQ)
						break
					end
				end
			end
		else
			g_showTipsById(2785)
		end
	end
end

function UITreasureChange:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TREASURE_EXCHANGE_RESP and reader.returncode == 0 then
		local gameEffect = GameEffect.createEffect(self,4,50,nil,function()
			self:delayFunc(function ()
				g_award({award = {{configid = self.treTrans.id}}})
				self:close()
			end)
		end)
		gameEffect:setPosition(cc.p(self.nodes.Panel_change_effect:getContentSize().width / 2, self.nodes.Panel_change_effect:getContentSize().height / 2))
		gameEffect:addTo(self.nodes.Panel_change_effect)
		gameEffect:setAnimation(0,"animation",false)
	end
end

function UITreasureChange:selectTarget(tre)
	if tre then
		self.nodes.Text_tips:show()
		self.nodes.Button_add:hide()
		self.treTrans = tre
		self.nodes.Panel_item_1:removeAllChildren()
		self.nodes.Panel_item_1:addChild(G_ItemAll:icon({configid = tre.id}))
		g_showItemTips(self.nodes.Panel_item_1, {configid = tre.id})
		self.nodes.Image_use:hide()
		self.nodes.Image_use_1:hide()
		self.nodes.Image_use_0:hide()
		self.costitem = {}
		if #self.treTrans.u_Exchange > 0  then
			local baseTre = g_tab("TAB_Treasure", self.tredata.configid)
			if baseTre.ExchangeBase < self.treTrans.ExchangeBase then
				local Image_item = g_seekWidgetByName(self.nodes.Image_use_1, 'Image_item')
				local Text_num = g_seekWidgetByName(self.nodes.Image_use_1, 'Text_num')
				g_createClickIcon(Image_item, self.treTrans.u_Exchange[1][1],self)
				Text_num:setString(g_getBigNumString(ItemCache.getItemCount(self.treTrans.u_Exchange[1][1]))..'/'..g_getBigNumString(self.treTrans.u_Exchange[1][2]))
				Text_num:setColor(cc.c3b(0,255,5))
				if ItemCache.getItemCount(self.treTrans.u_Exchange[1][1]) < self.treTrans.u_Exchange[1][2] then
					Text_num:setColor(g_convertColor('#FF221D'))
				end
				table.insert(self.costitem, {self.treTrans.u_Exchange[1][1], self.treTrans.u_Exchange[1][2]})
				self.nodes.Image_use_1:show()
				local Image_item = g_seekWidgetByName(self.nodes.Image_use_0, 'Image_item')
				local Text_num = g_seekWidgetByName(self.nodes.Image_use_0, 'Text_num')
				local ExchangeItem = g_tab("TAB_TreasureRule", 1, 'ExchangeItem')
				g_createClickIcon(Image_item, ExchangeItem,self)
				Text_num:setString(g_getBigNumString(ItemCache.getItemCount(ExchangeItem))..'/'..g_getBigNumString(self.treTrans.ExchangeBase - baseTre.ExchangeBase))
				Text_num:setColor(cc.c3b(0,255,5))
				if ItemCache.getItemCount(ExchangeItem) < (self.treTrans.ExchangeBase - baseTre.ExchangeBase) then
					Text_num:setColor(g_convertColor('#FF221D'))
				end
				table.insert(self.costitem, {ExchangeItem, self.treTrans.ExchangeBase - baseTre.ExchangeBase})
				self.nodes.Image_use_0:show()
			else
				local Image_item = g_seekWidgetByName(self.nodes.Image_use, 'Image_item')
				local Text_num = g_seekWidgetByName(self.nodes.Image_use, 'Text_num')
				g_createClickIcon(Image_item, self.treTrans.u_Exchange[1][1],self)
				Text_num:setString(g_getBigNumString(ItemCache.getItemCount(self.treTrans.u_Exchange[1][1]))..'/'..g_getBigNumString(self.treTrans.u_Exchange[1][2]))
				Text_num:setColor(cc.c3b(0,255,5))
				if ItemCache.getItemCount(self.treTrans.u_Exchange[1][1]) < self.treTrans.u_Exchange[1][2] then
					Text_num:setColor(g_convertColor('#FF221D'))
				end
				self.nodes.Image_use:show()
				table.insert(self.costitem, {self.treTrans.u_Exchange[1][1], self.treTrans.u_Exchange[1][2]})
			end
		end
	else
		self.nodes.Text_tips:hide()
		self.nodes.Button_add:show()
	end
end

return UITreasureChange