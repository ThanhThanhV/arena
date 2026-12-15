local  UICallKeep = class("UICallKeep",UIBase)

function UICallKeep:onInit( )
    self.csbPath = "res/ccs/UICallKeep.csb"
    self:createNode()
    self.data = self._args  
    dump(self.data)
    self.Text_tips_0 = g_seekWidgetByName(self._root,"Text_tips_0")
    self.Text_tips_0:setString(string.format(g_getStrById(121),g_tab("TAB_GlobleValue",10112,"Value")))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_3.png",self)
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.call))
    if not self.data[1] then
        self.Button_Sure:setBright(false)
        self.Button_Sure:setEnabled(false)
    end
    if g_player.vipLv < g_tab("TAB_GlobleValue",10112,"Value") or not self.data[1]  then
        g_gray(self.Button_Sure)
        -- self.Text_tips_0:setColor(g_getColorOfRGB("ff6060")) 
    else
        -- self.Text_tips_0:setColor(g_getColorOfRGB("1A954A")) 
    end
    if g_player.vipLv < g_tab("TAB_GlobleValue",10112,"Value") then
        self.Text_tips_0:setColor(g_getColorOfRGB("ff6060")) 
    else
        self.Text_tips_0:setColor(g_getColorOfRGB("1A954A")) 
    end

    if GAME_NAME == "xiyou" then
        local LoadingBar_1 = g_seekWidgetByName(self._root,"LoadingBar_1")

        local Text_tips_1 = g_seekWidgetByName(self._root,"Text_tips_1")
        Text_tips_1:setString(g_player.catch_score.."/"..g_tab("TAB_GlobleValue",359,"Value"))
        LoadingBar_1:setPercent(g_player.catch_score*100/g_tab("TAB_GlobleValue",359,"Value"))
        

    end
end

function UICallKeep:call()
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ACCRUED_CATCH_REQ)
end

function UICallKeep:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_HERO_ACCRUED_CATCH_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            -- self:showReddot()
            self:close()
        end
    end
end

return UICallKeep