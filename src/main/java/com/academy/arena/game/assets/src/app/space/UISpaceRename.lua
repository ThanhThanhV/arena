local UISpaceRename = class("UISpaceRename",UIBase)

function UISpaceRename:onInit()
    self.csbPath = "res/ccs/UISpaceRename.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))

    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.changeName))

    self.TextField_name = g_seekWidgetByName(self._root,"TextField_name")
    g_seekWidgetByName(self._root,"Text_name_des")
    self.Text_name_cost = g_seekWidgetByName(self._root,"Text_name_cost"):hide()
    self.Text_name_cost :setString("")
    self.Text_name_free = g_seekWidgetByName(self._root,"Text_name_free"):hide()
    local name = g_createRichLabelByCopy(self.Text_name_cost,string.format(g_getStrById(673),8002,200))

    if g_player.changenamenum == 0 then
        self.Text_name_free:show()
        name:hide()
    else
        self.Text_name_cost:show() 
        name:show() 
    end
    self.TextField_2 = g_replaceInputFiled(self.TextField_name, "", self.TextField_name:getColor(), self.TextField_name:getFontSize(),nil,nil,nil,0,g_getStrById(671))


end

function UISpaceRename:changeName()
    local text = self.TextField_2:getString()
    dump(text)
    if text == "" then
        g_showTipsById(671)
        return 
    end
    if not g_checkDesIsOk(text) then
		g_showTipsById(494)
		return
	end
    local Rellen = g_getUTFLen(text)
    dump(Rellen)
	if Rellen > g_tab('TAB_GlobleValue', 10043, 'Value') then
		return g_showTipsById(1729)
	elseif Rellen < g_tab('TAB_GlobleValue', 10042, 'Value') then
		return g_showTipsById(1728)
    end
    
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        self.weiName,len = g_name_check_Tai(text)
        if len > 64 then
            g_showTipsById(3843)
            return
        end
    else
        if filter_spec_chars(text) then
            g_showTipsById(2737)
            return
        end
    end
    if g_player.changenamenum == 0 then
        g_openDlgWithName("UISureAgain"):setData(g_getStrById(1934),function ()
            local reader = player_pb.MSG_PLAYER_CHANGENAME_REQ() 
            if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
                reader.name = self.weiName
            else
                reader.name = text
            end
            self.name = text
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_CHANGENAME_REQ,reader)
        end,nil,2)
    else
        g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(673),8002,200 ),function ()
            local reader = player_pb.MSG_PLAYER_CHANGENAME_REQ() 
            if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
                reader.name = self.weiName
            else
                reader.name = text
            end
            self.name = text
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_CHANGENAME_REQ,reader)
        end,nil,1)    
    end
    
   
end

function UISpaceRename:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_PLAYER_CHANGENAME_RESP then
        if reader.returncode == 0 then
            g_player.changenamenum = reader.changenamenum
            g_manager:find("UISpace"):changePlayerName(self.name)
            g_showTipsById(1936)
            self:closeUI()
        end
    end
end

function UISpaceRename:closeUI( ... )
    self:close()
end

return UISpaceRename