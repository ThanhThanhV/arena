local UIBagHeroPiece = class("UIBagHeroPiece",UIBase)

function UIBagHeroPiece:onInit( ... )
    self.csbPath = "res/ccs/UIBagHeroPiece.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Button_Close, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.okCom))
    self:addTouchEventListenerWithType(self.nodes.CheckBox_des, handler(self, self.selectNotAgain))
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    local tData = os.date("*t",g_server_time)
    local set = GameUserDefault.getString(g_player.id..tData.yday)
    if set == "false" or set == "" then
    	self.nodes.CheckBox_des:setSelected(false)
    else
    	self.nodes.CheckBox_des:setSelected(true)
    end

    self.Panel_good = g_seekWidgetByName(self._root,"Panel_good")
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")


    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_GET_HERO_FRAGMENT_REQ)
end

function UIBagHeroPiece:okCom()
	if self.isComb then
		NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_REQ)
	else
		g_showTipsById(3878)
	end
end

function UIBagHeroPiece:selectNotAgain( ... )
	-- GameUserDefault.getString()
	local tData = os.date("*t",g_server_time)
	dump(self.nodes.CheckBox_des:isSelected())
	if self.nodes.CheckBox_des:isSelected() then
		GameUserDefault.setString(g_player.id..tData.yday,"false")
	else
		GameUserDefault.setString(g_player.id..tData.yday,"true")
	end
end

function UIBagHeroPiece:drawUI(reader)
	if reader.itemlist and #reader.itemlist > 0 then
		self.isComb = true
		self.nodes.Image_no_list:hide()
		self.data = {}
		for i,v in ipairs(reader.itemlist) do
			local info = {}
			info.itemid = v.itemid
			info.count = v.count
			info.que = g_tab("TAB_Item",v.itemid,"Quality")
			table.insert(self.data,info)
		end
		table.sort(self.data,function ( a,b )
			return a.que > b.que
		end)
		for i,v in ipairs(self.data) do
			printLog(v)
			local Panel_good = self.Panel_good:clone()
			local nitem = G_ItemAll:icon({configid = v.itemid,netData = {count = v.count}})
			Panel_good:addChild(nitem)
			local Text_item_name = g_seekWidgetByName(Panel_good,"Text_item_name")
			Text_item_name:setString(g_tab("TAB_Item",v.itemid,"s_Name"))
			self.ListView_goods:pushBackCustomItem(Panel_good)
		end
	else
		self.isComb = false
		self.nodes.Image_no_list:show()
		self.ListView_goods:hide()
	end

end

function UIBagHeroPiece:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ITEM_GET_HERO_FRAGMENT_RESP and reader.returncode == 0 then
		printLog(reader)
		self:drawUI(reader)
	elseif msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_RESP and reader.returncode == 0 then
		self:close()
	end
end


return UIBagHeroPiece