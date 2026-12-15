--战果宝箱
local UIGuildWarBox = class('UIGuildWarBox', UIBase)

function UIGuildWarBox:onInit()
	self.csbPath = 'res/ccs/UIGuildWarBox.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_69.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showdetail))
	self.nodes.Text_times:setString('')
	g_setLabelScale(self.nodes.Text_tips)

	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_BOX_REQ)
end

function UIGuildWarBox:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_BOX_RESP and reader.returncode == 0 then
		self.boxtype = reader.boxtype
		self.boxlist = reader.boxlist
		if self.boxtype == 1 then
			self.nodes.Text_my_guild:setString(g_getStrById(1939))
		else
			self.nodes.Text_my_guild:setString(g_getStrById(1174))
		end
		self:stopAllActions()
		self.nodes.ListView_box:removeAllChildren()
		if #self.boxlist > 0 then
			self.nodes.Image_no_list:hide()
			self.nodes.Image_14:show()
			self.nodes.Text_my_guild:show()
		else
			self.nodes.Image_no_list:show()
			self.nodes.Image_14:hide()
			self.nodes.Text_my_guild:hide()
		end
		-- self:showReddot()
		g_createListViewItem(self,self.nodes.ListView_box,3,self.boxlist,self.nodes.Panel_get_box,handler(self,self.updateItem),#self.boxlist)
	elseif msgid == msg_pb.MSGID_FACTIONWAR_GETBOX_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.boxlist) do
			if v.pos == reader.boxinfo.pos then
				self.boxlist[i] = reader.boxinfo
				self.nodes.ListView_box.cells[i].data = reader.boxinfo
				self:updateItem(self.nodes.ListView_box.cells[i])
				break
			end
		end
		g_award(reader)
	end
end

function UIGuildWarBox:updateItem(item)
	local Image_card = g_seekWidgetByName(item, 'Image_card')
	local Image_box = g_seekWidgetByName(item, 'Image_box')
	if self.boxtype == 1 then --青铜
		Image_box:loadTexture('ui_guildwarbox_1.png', 1)
		Image_card:loadTexture('ui_guildwarbox_3.png', 1)
	else
		Image_box:loadTexture('ui_guildwarbox_2.png', 1)
		Image_card:loadTexture('ui_guildwarbox_4.png', 1)
	end
	local Panel_get_reward = g_seekWidgetByName(item, 'Panel_get_reward')
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	local Text_item_name = g_seekWidgetByName(item, 'Text_item_name')
	if item.data.opendid > 0 then
		Panel_get_reward:show()
		Panel_item:addChild(G_ItemAll:icon({configid = item.data.itemid, netData = {count = item.data.itemnum}}))
		g_showItemTips(Panel_item, {configid = item.data.itemid, netData = {count = item.data.itemnum}})
		Text_item_name:setString(item.data.name)
		Image_box:hide()
	else
		Image_box:show()
		Image_box.data = item.data
		Panel_get_reward:hide()
		self:addTouchEventListenerWithType(Image_box, handler(self, self.reawrdBox))
	end
end

function UIGuildWarBox:reawrdBox(sender)
	if not self._args.canChallenge then
		return g_showTipsById(1911)
	end
	if sender.data.opendid > 0 then
		return g_showTipsById(1755)
	end
	for i,v in ipairs(self.boxlist) do
		if v.opendid == g_player.id then
			return g_showTipsById(1756)
		end
	end
	if self.isFirst then
		return
	end
	self.isFirst = true
	local reader = factionwar_pb.MSG_FACTIONWAR_GETBOX_REQ()
	reader.pos = sender.data.pos
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_GETBOX_REQ, reader)
end

function UIGuildWarBox:showdetail()
	g_openDlgWithName("UIRule",nil,{27})
end

function UIGuildWarBox:update()
	if self._args.eventstate == 3 and g_server_time < self._args.endtime then
		self.nodes.Text_times:setString(string.format(g_getStrById(1176), g_getLeaveTimeH(self._args.endtime - g_server_time)))
	end
end

return UIGuildWarBox