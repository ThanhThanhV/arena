local UIHeroUniqueResolve = class("UIHeroUniqueResolve",UIBase)

function UIHeroUniqueResolve:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueResolve.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.costid = g_tab('TAB_Exclusive', self._args.item.configid, 'u_ActivateCost')[1]
	self.localitem = g_tab('TAB_Item', self.costid)
	self.nodes.Text_equip_name:setString(self.localitem.s_Name)
	self.nodes.Text_equip_name:setColor(g_convertColor(g_tab("TAB_Color",self.localitem.Quality+1,"s_Color")))
	self.nodes.Text_type:setString(string.format(g_getStrById(3554), g_tab('TAB_Hero', g_tab('TAB_Exclusive', self._args.item.configid, 'Hero'), 's_Name')))
	self:addTouchEventListenerWithType(self.nodes.Button_resolve, handler(self, self.resolve))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.TextField_number:hide()
	self.sellnum = 1
	self:setnuum()
end

function UIHeroUniqueResolve:setnuum()
	self.nodes.Text_number:setString(self.sellnum)
	for i=1,1 do
		local Image_expends = g_seekWidgetByName(self.nodes.Panel_aciton, 'Image_expends_'..i)
		if i <= #self.localitem.u_Decompose then
			local Image_expends_icon = g_seekWidgetByName(Image_expends, 'Image_expends_icon')
			g_loadTextureByCode(Image_expends_icon, 'res/icon/Item/item_'..self.localitem.u_Decompose[i][1]..'.png', self)
			local Text_expends_num = g_seekWidgetByName(Image_expends, 'Text_expends_num')
			Text_expends_num:setString(self.localitem.u_Decompose[i][2] * self.sellnum)
			Image_expends:show()
		else
			Image_expends:hide()
		end
	end
end

function UIHeroUniqueResolve:resolve()
 	local reader = item_pb.MSG_ITEM_RESOLVE_REQ()
    reader.itemid = self.data.data.id
    reader.count = self.sellnum 
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RESOLVE_REQ,reader) 
end

function UIHeroUniqueResolve:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ITEM_RESOLVE_RESP and reader.returncode == 0 then
		g_award(reader)
		self:close()
	end
end

function UIHeroUniqueResolve:btnreduce()
	if self.sellnum > 1 then
		self.sellnum = self.sellnum - 1
		self:setnuum()
	end
end

function UIHeroUniqueResolve:btnadd()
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

return UIHeroUniqueResolve