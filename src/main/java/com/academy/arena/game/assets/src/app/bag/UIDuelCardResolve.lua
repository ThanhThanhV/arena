local UIDuelCardResolve = class('UIDuelCardResolve', UIBase)

function UIDuelCardResolve:onInit()
	self.csbPath = "res/ccs/UIDuelCardResolve.csb"
	self:createNode()
	self.nodes.Panel_item_0:addChild(G_ItemAll:icon({configid = self._args.card.configid}))
	local localduel = g_tab('TAB_DuelCard', g_tab('TAB_Item', self._args.card.configid, 'CardId'))
	local localitem = g_tab('TAB_Item', self._args.card.configid)
	self.nodes.Text_equip_name:setString(localitem.s_Name)
	self.nodes.Text_equip_name:setColor(g_convertColor(g_tab("TAB_Color",localitem.Quality+1,"s_Color")))
	self.nodes.Text_type_name:setString(localitem.s_TypeDesc)
	self:addTouchEventListenerWithType(self.nodes.Button_reduce, handler(self, self.btnreduce))
	self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.btnadd))
	self:addTouchEventListenerWithType(self.nodes.Button_resolve, handler(self, self.resolve))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.TextField_number:hide()
	self.sellnum = 1
	self:setnuum()
end

function UIDuelCardResolve:setnuum()
	self.nodes.Text_number:setString(self.sellnum)
	local localduel = g_tab('TAB_DuelCard', g_tab("TAB_Item", self._args.card.configid, 'CardId'))
	for i=1,2 do
		local Image_expends = g_seekWidgetByName(self.nodes.Panel_aciton, 'Image_expends_'..i)
		if i <= #localduel.u_Resolve then
			local Image_expends_icon = g_seekWidgetByName(Image_expends, 'Image_expends_icon')
			g_loadTextureByCode(Image_expends_icon, 'res/icon/Item/item_'..localduel.u_Resolve[i][1]..'.png', self)
            Image_expends_icon:setScale(0.7)
			local Text_expends_num = g_seekWidgetByName(Image_expends, 'Text_expends_num')
			Text_expends_num:setString(localduel.u_Resolve[i][2] * self.sellnum)
			Image_expends:show()
		else
			Image_expends:hide()
		end
	end
	if #localduel.u_Resolve == 1 and not self.changes then
		self.changes = true
		self.nodes.Image_line:setPositionY(self.nodes.Image_line:getPositionY()+48)
		self.nodes.Button_resolve:setPositionY(self.nodes.Button_resolve:getPositionY()+48)
		self.nodes.Image_Sure_Gg:setContentSize(self.nodes.Image_Sure_Gg:getContentSize().width, self.nodes.Image_Sure_Gg:getContentSize().height - 45)
	end
end

function UIDuelCardResolve:resolve()
	local relinefunc = function()
		local synccard
		local CardId = g_tab("TAB_Item", self._args.card.configid, 'CardId')
		for i,v in ipairs(g_player.lineups) do
			if v[1].cards then
				for j,k in ipairs(v[1].cards) do
					if k == CardId then
						synccard = true
					end
				end
			end
		end
		if synccard then
			print('刷新镶嵌卡片')
			NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_LIST_REQ)
		end
	end
	if g_tab('TAB_DuelCard', g_tab("TAB_Item", self._args.card.configid, 'CardId'), 'NeedConfirm') == 1 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(3416), function()
			local reader = card_pb.MSG_CARD_DELETE_REQ()
			reader.configid:append(self._args.card.configid)
			reader.count = self.sellnum
			NetWorkManager.sendMsg(msg_pb.MSGID_CARD_DELETE_REQ, reader)
			relinefunc()
		end)
	else
		local reader = card_pb.MSG_CARD_DELETE_REQ()
		reader.configid:append(self._args.card.configid)
		reader.count = self.sellnum
		NetWorkManager.sendMsg(msg_pb.MSGID_CARD_DELETE_REQ, reader)
		relinefunc()
	end
end

function UIDuelCardResolve:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_CARD_DELETE_RESP and reader.returncode == 0 then
		g_award(reader)
		self:close()
	end
end

function UIDuelCardResolve:btnreduce()
	if self.sellnum > 1 then
		self.sellnum = self.sellnum - 1
		self:setnuum()
	end
end

function UIDuelCardResolve:btnadd()
	if self._args.card.heroid > 0 then
		if self.sellnum < self._args.card.count - 1 then
			self.sellnum = self.sellnum + 1
			self:setnuum()
		end
	else
		if self.sellnum < self._args.card.count then
			self.sellnum = self.sellnum + 1
			self:setnuum()
		end
	end
end

return UIDuelCardResolve

