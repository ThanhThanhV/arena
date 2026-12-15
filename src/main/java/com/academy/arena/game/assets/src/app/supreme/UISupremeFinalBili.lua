local UISupremeFinalBili = class("UISupremeFinalBili",UIBase)

function UISupremeFinalBili:onInit()
    self.csbPath = "res/ccs/UISupremeFinalBili.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.TextField_notice_des = g_seekWidgetByName(self._root,"TextField_notice_des")
    self.TextField_notice_des_2 = g_replaceInputFiled(self.TextField_notice_des, "", self.TextField_notice_des:getColor(), self.TextField_notice_des:getFontSize(),nil,nil,nil,0,g_getStrById(1074))
    self.Text_1 = g_seekWidgetByName(self._root,"Text_1")
    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    g_seekWidgetByName(self.nodes.Panel_notice,"Text_1"):setString(string.format(g_getStrById(3127), g_tab('TAB_StageFinRule', 1, 'BarrageLong')))

    self.Text_cost_coin = g_seekWidgetByName(self._root,"Text_cost_coin")
    self.Text_cost_des = g_seekWidgetByName(self._root,"Text_cost_des")
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sendBiliMsg))
    self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_8001.png",self)
    self.Text_cost_coin:setString(g_tab('TAB_StageFinRule', 1, 'BarrageCost'))
end

function UISupremeFinalBili:sendBiliMsg()
    if g_tab('TAB_StageFinRule', 1, 'BarrageCost') > ItemCache.getItemCount(8001) then
        g_showItemNotEnough(8001)
        return 
    end
    local len = g_strRellen(self.TextField_notice_des_2:getString())
    if len >g_tab('TAB_StageFinRule', 1, 'BarrageLong')  then
        return g_openTips(string.format(g_getStrById(3127), g_tab('TAB_StageFinRule', 1, 'BarrageLong')))
    end

    if  len <=  0 then
        return g_showListTips(1074)
    end

    if not g_checkDesIsOk(self.TextField_notice_des_2:getString()) then
        g_showTipsById(494)
        return
    end
    

    
    -- if ItemCache.getItemCount(8002) < 500 then
    --     g_showItemNotEnough(8002)
    --     return 
    -- end
    local reader = topcompetition_pb.MSG_TOPCOMPETITION_SEND_BULLET_REQ()
    if string.find(FAXINGNAME,"obt") or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        reader.context = g_encodeURI(self.TextField_notice_des_2:getString())
    else
        reader.context = self.TextField_notice_des_2:getString()
    end
    
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_SEND_BULLET_REQ,reader)
end

function UISupremeFinalBili:update()
    if g_CompetitionBiliTime and  g_CompetitionBiliTime - os.time() >0 then
        g_gray(self.Button_sure)
        self.Text_sure:setString(g_getStrById(314)..(g_CompetitionBiliTime - os.time()))
    else
        g_disGray(self.Button_sure)
        self.Text_sure:setString(g_getStrById(314))
    end
end

function UISupremeFinalBili:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOPCOMPETITION_SEND_BULLET_RESP then
        if reader.returncode == 0 then
            local data = {}
            data.playerid = g_player.id
            data.context = self.TextField_notice_des_2:getString()
            table.insert( TopCompetitionCache.final.bullet  ,data )
            -- g_manager:find("UIArenaHigh"):bilibiliAction(ArenaHighCache.bili,1)
            g_CompetitionBiliTime = os.time() + g_tab("TAB_GlobleValue",10140,"Value")
            self:close()
        end
    end
end

return UISupremeFinalBili