local UIGuildRename = class("UIGuildRename",UIBase)

function UIGuildRename:onInit()
	self.csbPath = "res/ccs/UIGuildRename.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_24.png",self)
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_sure")
	g_seekWidgetByName(self._root,"Text_recruit")
	g_seekWidgetByName(self._root,"Text_close")
	local TextField_name = g_seekWidgetByName(self._root,"TextField_name")

	self.TextField_name = g_replaceInputFiled(TextField_name, "", TextField_name:getColor(), 20,nil,nil,nil,1)
	self.TextField_name:setPlaceHolder(g_getStrById(428))

	local Text_money_num = g_seekWidgetByName(self._root,"Text_money_num")
	local Image_money = g_seekWidgetByName(self._root,"Image_money")

	-- local icon = g_tab("TAB_Item",GameConst.IT_DIAMOND,"Icon")
	-- Image_money:loadTexture("item_"..icon..".png",1)
	Text_money_num:setString(g_tab("TAB_GlobleValue",93,"Value"))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.changName))
end

function UIGuildRename:changName()
	if self.TextField_name:getString() == "" then
		print("请输出名字")
		return
	end

	if not g_checkDesIsOk(self.TextField_name:getString()) then
		g_showTipsById(494)
		return
	end

	local Rellen, ZHlen, ENlen = g_strRellen(self.TextField_name:getString())
	local Tollen = ZHlen + math.ceil(ENlen / 2)
	if Tollen < g_tab('TAB_GlobleValue', 10040, 'Value') then
		return g_showTipsById(976)
	elseif Tollen > g_tab('TAB_GlobleValue', 10041, 'Value') then
		return g_showTipsById(975)
	end
	
    if filter_spec_chars(self.TextField_name:getString()) then
        g_showTipsById(2737)
        return
    end
    
    
	local reader = faction_pb.MSG_FACTION_NAME_REQ()
	reader.name = self.TextField_name:getString()
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_NAME_REQ,reader)
end

function UIGuildRename:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_NAME_RESP then
		if reader.returncode == 0 then
			g_showTipsById(1870)
			self:close()
		end
	end
end

return UIGuildRename