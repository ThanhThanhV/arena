local UISpaceCode = class('UISpaceCode',UIBase)

function UISpaceCode:onInit()
    self.csbPath = "res/ccs/UISpaceCode.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    self.TextField_code = g_seekWidgetByName(self._root,"TextField_code")
    self.TextField_2 = g_replaceInputFiled(self.TextField_code, "", self.TextField_code:getColor(), self.TextField_code:getFontSize(),16,nil,nil,0,g_getStrById(727))
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))


end

function UISpaceCode:sure( ... )
    local text = self.TextField_2:getString()
    if text and text ~= "" then
        local reader = activity_pb.MSG_ACTIVITY_GETCDK_REQ()
        reader.cdk = text
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETCDK_REQ, reader)
    else
        g_showListTips(727)
    end
    
        
    
end

function UISpaceCode:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ACTIVITY_GETCDK_RESP then
        self.TextField_2:setString("")
    end
end

return UISpaceCode