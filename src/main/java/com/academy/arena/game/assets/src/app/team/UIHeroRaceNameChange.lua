local UIHeroRaceNameChange = class("UIHeroRaceNameChange",UIBase)

function UIHeroRaceNameChange:onInit()
	self.csbPath = "res/ccs/UIHeroRaceNameChange.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_124.png",self)
	g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.changeName))
	self.TextField_name = g_seekWidgetByName(self._root,"TextField_name")
	self.TextteamName = g_replaceInputFiled(self.TextField_name, nil, self.TextField_name:getColor(), self.TextField_name:getFontSize(),nil,nil,nil,1,g_getStrById(2368))
	
end

function UIHeroRaceNameChange:changeName( ... )
	if self.TextteamName:getString() == "" then
		-- g_openTips("请输入队伍新名字")
		g_showTipsById(2368)
		return
	end
	if not g_checkDesIsOk(self.TextteamName:getString()) then
		g_showTipsById(494)
		return
	end
	if string.find(self.TextteamName:getString()," ") then
		g_showTipsById(494)
		return
	end
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
    	self.weiName,len = g_name_check_Tai(self.TextteamName:getString())
    	if len > 64 then
    		g_showTipsById(3843)
    		return
    	end
    else
	    if filter_spec_chars(self.TextteamName:getString()) then
	    	g_showTipsById(2737)
	    	return
	    end
	end
	local reader = team_pb.MSG_TEAM_CHANGE_NAME_REQ()
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		reader.name = self.weiName
	else
		reader.name = self.TextteamName:getString()
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_TEAM_CHANGE_NAME_REQ,reader)
	self:close()
end

return UIHeroRaceNameChange