local UIRename = class("UIRename",UIBase)

function UIRename:onInit(  )
    --csb路径
    self.csbPath = "res/ccs/UIRename.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.TextField_name = g_seekWidgetByName(self._root,"TextField_name")
    self.name = g_replaceInputFiled(self.TextField_name, "", self.TextField_name:getColor(), self.TextField_name:getFontSize(),nil,nil,nil,0,g_getStrById(168))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.rename))
    if g_player.changenamenum == 0 then
        self.Text_name_free:show()
    else
        self.Text_name_cost:hide()    
    end
end

function UIRename:rename( ... )
   
    self.text = self.name:getString()
    if self.text == "" then
        g_showTipsById(168)
        return 
    end
    g_openDlgWithName("UISureAgain"):setData(g_getStrById(185),function ()
        local reader = player_pb.MSG_PLAYER_CHANGENAME_REQ() 
        reader.name = self.text
        --todo 服务器交互
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_CHANGENAME_REQ,reader)
    end)
   
end

function UIRename:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_PLAYER_CHANGENAME_RESP then
        dump(reader.name)
        if reader.returncode == 0 then
            print("seccess")
            g_manager:find("UIRank"):setName(self.text)
            g_manager:find("UIRank"):btnHide()
            g_name = self.text
            self:closeUI()
        else
            g_showTipsById(reader.returncode)     
        end
    end
end

function UIRename:closeUI( ... )
    self:close()
end

return UIRename