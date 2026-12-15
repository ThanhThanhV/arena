local UIArenaHighBili = class("UIArenaHighBili",UIBase)

function UIArenaHighBili:onInit()
    self.csbPath = "res/ccs/UIArenaHighBili.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.TextField_notice_des = g_seekWidgetByName(self._root,"TextField_notice_des")
    self.TextField_notice_des = g_replaceInputFiled(self.TextField_notice_des, "", self.TextField_notice_des:getColor(), self.TextField_notice_des:getFontSize(),nil,nil,nil,0,self.TextField_notice_des:getString())
    self.Text_1 = g_seekWidgetByName(self._root,"Text_1")
    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")

    self.Text_cost_coin = g_seekWidgetByName(self._root,"Text_cost_coin")
    self.Text_cost_des = g_seekWidgetByName(self._root,"Text_cost_des")
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sendBiliMsg))
    self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_8001.png",self)
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    self.Text_cost_coin:setString(g_tab("TAB_GlobleValue",10139,"Value"))
end

function UIArenaHighBili:sendBiliMsg()
    if g_tab("TAB_GlobleValue",10139,"Value") > ItemCache.getItemCount(8001) then
        g_showItemNotEnough(8001)
        return 
    end
    local len = g_strRellen(self.TextField_notice_des:getString())
    if len >40 or len <=  0 then
        g_showListTips(1073)
        return 
    end

    if not g_checkDesIsOk(self.TextField_notice_des:getString()) then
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
    

    
    -- if ItemCache.getItemCount(8002) < 500 then
    --     g_showItemNotEnough(8002)
    --     return 
    -- end
    local reader = arena_pb.MSG_ARENA_CHAMP_SEND_BULLET_REQ()
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        reader.context = self.weiName
    else
        reader.context = self.TextField_notice_des:getString()
    end
   
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_SEND_BULLET_REQ,reader)
end

function UIArenaHighBili:update()
    if g_ArenaBiliTime and  g_ArenaBiliTime - os.time() >0 then
        g_gray(self.Button_sure)
        self.Text_sure:setString(g_getStrById(314)..(g_ArenaBiliTime - os.time()))
    else
        g_disGray(self.Button_sure)
        self.Text_sure:setString(g_getStrById(314))
    end
end

function UIArenaHighBili:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_CHAMP_SEND_BULLET_RESP then
        if reader.returncode == 0 then
            local data = {}
            data.playerid = g_player.id
            data.context = self.TextField_notice_des:getString()
            table.insert( ArenaHighCache.bili  ,data )
            -- g_manager:find("UIArenaHigh"):bilibiliAction(ArenaHighCache.bili,1)
            g_ArenaBiliTime = os.time() + g_tab("TAB_GlobleValue",10140,"Value")
            self:close()
        end
    end
end

return UIArenaHighBili