local UIMazeDivine = class("UIMazeDivine",UIBase)

function UIMazeDivine:onInit()
	self.csbPath = 'res/ccs/UIMazeDivine.csb'
	self:createNode()

	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self.sortCard = {}
	for i,v in ipairs(g_tabSrc("TAB_LabyrinthDivine")) do
		local data = {}
		data.costid = v.u_Price[1]
		data.costNum = v.u_Price[2]
		data.index = i
		table.insert(self.sortCard,data)
	end
	table.sort(self.sortCard,function (a,b)
		return g_sort_table_max(a,b,{"costid","costNum"})
	end)
-- dump(self.sortCard)
	self.index = self.sortCard[#self.sortCard].index
	self.price = self.sortCard[#self.sortCard].costNum
	self.costid = self.sortCard[#self.sortCard].costid
	for i,v in ipairs(self.sortCard) do
		if ItemCache.getItemCount(v.costid) > v.costNum then
			self.index = v.index
			self.price = v.costNum
			self.costid = v.costid
			break
		end
	end

	self.cards = {self.nodes.Panel_card_1,self.nodes.Panel_card_2,self.nodes.Panel_card_3,self.nodes.Panel_card_4}
	-- self.nodes.Panel_card_1.index = 3
	-- self.nodes.Panel_card_2.index = 4
	-- self.nodes.Panel_card_3.index = 1
	-- self.nodes.Panel_card_4.index = 2
	for i,v in ipairs(self.cards) do
		self:addTouchEventListenerWithType(v, handler(self, self.choose))
		v.Image_fold = g_seekWidgetByName(v,"Image_fold"):hide()
		v.Text_fold = g_seekWidgetByName(v,"Text_fold"):hide()
		v.Image_select = g_seekWidgetByName(v,"Image_select"):hide()
		v.Image_coin = g_seekWidgetByName(v,"Image_coin")
		v.Text_coin = g_seekWidgetByName(v,"Text_coin")
		v.Panel_effect = g_seekWidgetByName(v,"Panel_effect")
		v.Image_card = g_seekWidgetByName(v,"Image_card")
		local data = g_tab("TAB_LabyrinthDivine",i)

		g_loadTextureByCode(v.Image_coin,"res/icon/Item/item_"..data.u_Price[1] ..".png",self)
		v.Text_coin:setString(data.u_Price[2])
		v.index = i
		v.price = data.u_Price[2]
		v.costid = data.u_Price[1]
	end
	self:addTouchEventListenerWithType(self.nodes.Button_3,handler(self, self.sure))

	self:choose({index = self.index,price = self.price,costid = self.costid})
end

function UIMazeDivine:sure( ... )
	print("-=-=-=-=-=-=-=sure",ItemCache.getItemCount(self.costid),self.price,self.index,self.costid)
	if ItemCache.getItemCount(self.costid) < self.price then
		g_showItemNotEnough(self.costid)
		return
	end
	self.isDivinesend = true
	local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
	reader.openpos = self._args.pos
	reader.val = self.index
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
end

function UIMazeDivine:choose( sender)
	self.index = sender.index
	self.price = sender.price
	self.costid = sender.costid
	-- print("iiiiiiiiiiiiiiiiiiiiiiiii",self.index)
	for i,v in ipairs(self.cards) do
		if v.index == self.index then
			v.Image_select:show()
			v.Panel_effect:removeAllChildren()
			local effect = GameEffect.createEffect(self,4, 61, nil, nil, false, true)
			effect:setPosition(cc.p(v.Panel_effect:getContentSize().width / 2, v.Panel_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation",true)
			effect:addTo(v.Panel_effect)
		else
			v.Image_select:hide()
			v.Panel_effect:removeAllChildren()
		end
	end
end

function UIMazeDivine:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP then
		if reader.returncode == 0 and self.isDivinesend then
			self.isDivinesend = false
			for i,v in ipairs(self.cards) do
				v.Panel_effect:removeAllChildren()
				if v.index == self.index then
					v.Image_fold:show()
					v.Text_fold:show()
					v.Image_card:hide()
					print("======================",self.price)
					printLog(reader.award)
					v.Text_fold:setString(string.format(g_getStrById(1397),reader.award[1].count / self.price))
				end
			end

			self:delayFunc(function (  )
			-- g_award(reader)
			self:close()
			end,1)
		end
	end
end

return UIMazeDivine