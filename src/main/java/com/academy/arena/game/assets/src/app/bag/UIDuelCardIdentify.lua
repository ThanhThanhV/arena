local UIDuelCardIdentify = class('UIDuelCardIdentify', UIBase)

function UIDuelCardIdentify:onInit()
	self.csbPath = "res/ccs/UIDuelCardIdentify.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.groups = {}
	for i,v in ipairs(g_tabSrc('TAB_DuelcardEntrust')) do
		if not self.groups[4 - v.Order] then
			self.groups[4 - v.Order] = v
		end
	end
	local showbtn
	for i=1,3 do
		local card = self.nodes['Panel_card_'..i]
		local item = self.groups[i]
		card.index = i
		local Button_buy = g_seekWidgetByName(card, 'Button_buy'):hide()
		local Panel_item = g_seekWidgetByName(card, 'Panel_item')
		local gitem = G_ItemAll:icon({configid = item.Item})
		Panel_item:addChild(gitem)
		Panel_item.gitem = gitem
		gitem:setCount(ItemCache.getItemCount(item.Item), 1)
		Panel_item:setTouchEnabled(false)
		-- g_showItemTips(Panel_item, {configid = item.Item})
		local Text_card_name = g_seekWidgetByName(card, 'Text_card_name')
		Text_card_name:setString(g_tab('TAB_Item', item.Item, 's_Name'))
		Text_card_name:setColor(g_convertColor(g_tab("TAB_Color",g_tab('TAB_Item', item.Item, 'Quality')+1,"s_Color")))
		if item.SimpleShop == 0 then
			Button_buy:hide()
		else
			if ItemCache.getItemCount(item.Item) == 0 then
				Button_buy.data = item
				Button_buy:show()
				showbtn = true
				self:addTouchEventListenerWithType(Button_buy, handler(self, self.buyCard))	
			end
		end
		card.data = item
		self:addTouchEventListenerWithType(card, handler(self, self.selectCard))
	end
	if not showbtn then
		self.nodes.Panel_cards:setPositionY(self.nodes.Panel_cards:getPositionY() - 20)
	end
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.sureEbt))
	self:selectCard(self.nodes['Panel_card_1'])
end

function UIDuelCardIdentify:updateitem()
	print(':updateitem()')
	for i=1,3 do
		local card = self.nodes['Panel_card_'..i]
		local item = self.groups[i]
		local Panel_item = g_seekWidgetByName(card, 'Panel_item')
		local Button_buy = g_seekWidgetByName(card, 'Button_buy'):hide()
		Panel_item.gitem:setCount(ItemCache.getItemCount(item.Item), 1)
		Panel_item:setTouchEnabled(false)
		if item.SimpleShop == 0 then
			Button_buy:hide()
		else
			if ItemCache.getItemCount(item.Item) == 0 then
				Button_buy:show()
				self:addTouchEventListenerWithType(Button_buy, handler(self, self.buyCard))	
			end
		end
	end
end

function UIDuelCardIdentify:sureEbt()
	if ItemCache.getItemCount(self.select.data.Item) > 0 then
		local reader = card_pb.MSG_CARD_IDENTIFY_REQ()
		reader.index = self._args.index
		reader.id = self.select.data.Item
		print('self._args.index', self._args.index)
		print('self.select.data.Item', self.select.data.Item)
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_IDENTIFY_REQ, reader)
	else
		if self.select.data.SimpleShop > 0 then
			self:buyCard()
		else
			g_showItemNotEnough(self.select.data.Item)
		end
	end
end

function UIDuelCardIdentify:buyCard()
	g_openDlgWithName("UIArenaBuy", nil, {buyid = 3501})
end

function UIDuelCardIdentify:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_CARD_IDENTIFY_RESP and reader.returncode == 0 then
		-- g_openDlgWithName()
		self:close()
	elseif msgid == msg_pb.MSGID_ITEM_CREATE_RESP or msgid == msg_pb.MSGID_ITEM_UPDATE_RESP then
		self:updateitem()
	end
end

function UIDuelCardIdentify:selectCard(sender)
	for i=1,3 do
		local Image_light = g_seekWidgetByName(self.nodes['Panel_card_'..i], 'Image_light')
		if sender.index == i then
			Image_light:show()
		else
			Image_light:hide()
		end
	end
	local weights = {}
	local tolweight = 0
	for i,v in ipairs(g_tabSrc('TAB_DuelcardEntrust')) do
		if v.Item == sender.data.Item then
			table.insert(weights, v)
			tolweight = tolweight + v.Weight
		end
	end
	table.sort(weights, function(a, b)
		if a.GroupId ~= b.GroupId then
			return a.GroupId > b.GroupId
		end
	end)
	for i=1,3 do
		g_seekWidgetByName(self.nodes.Panel_root, 'Text_probably_'..i):setString('')
	end
	dump(weights)
	local FloorNum = {}
	local colorlist = {'1E33AA', '641497', '964B12'}
	for i,v in ipairs(weights) do
		local Text_probably = g_seekWidgetByName(self.nodes.Panel_root, 'Text_probably_'..i)
		Text_probably:setColor(g_convertColor(colorlist[v.GroupId]))
		Text_probably:setString(g_getStrById(3351 + v.GroupId) .. string.format("%.1f", (v.Weight / tolweight * 100)) .. '%')
		if v.FloorNum > 0 then
			table.insert(FloorNum, {string.format(g_getStrById(3417), v.FloorNum, g_getStrById(3351 + v.FloorId)), v.FloorId})
		end
	end
	for i,v in ipairs(FloorNum) do
		local Text_probably = g_seekWidgetByName(self.nodes.Panel_root, 'Text_probably_'..(i + #weights))
		Text_probably:setColor(g_convertColor(colorlist[v[2]]))
		Text_probably:setString(v[1])
	end
	self.nodes.Text_time_identify:setString(g_getLeaveTimeH(sender.data.Time))
	self.select = sender
end

return UIDuelCardIdentify

