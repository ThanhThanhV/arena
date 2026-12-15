local UIVideoShareTips = class("UIVideoShareTips",UIBase)

function UIVideoShareTips:onInit()
    self.csbPath = "res/ccs/UIVideoShareTips.csb"
	self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    
    self.data = self._args.data
    self._type = self._args._type or 1
    self.shareData = self._args.shareData
    self.Button_world = g_seekWidgetByName(self._root,"Button_world",handler(self,self.share))
    self.Button_guild = g_seekWidgetByName(self._root,"Button_guild",handler(self,self.share))
    self.Button_service = g_seekWidgetByName(self._root,"Button_service",handler(self,self.share))
    self.Button_world.index = 1
    self.Button_guild.index = 3
    self.Button_service.index = 2
    self.Image_share = g_seekWidgetByName(self._root,"Image_share")
    if self._args.pos then
        self.Image_share:setPosition(self._args.pos.x,self._args.pos.y - self.Image_share:getContentSize().height)
    end
    if GuildCache.myGuildData.id == 0 then
        self.Button_guild:hide()
        self.Button_world:setPositionY(self.Button_world:getPositionY()-self.Button_world:getContentSize().height/2)
        self.Button_service:setPositionY(self.Button_service:getPositionY()+self.Button_service:getContentSize().height/2)
    end
    if g_manager:find('UITowerPurVideo') then
        self.Button_service:hide()
        self.Button_world:setPositionY(self.Button_world:getPositionY()-self.Button_world:getContentSize().height/2)
        self.Button_guild:setPositionY(self.Button_guild:getPositionY()-self.Button_guild:getContentSize().height)
    end
    dump(self.Button_guild:isVisible())
    self.times = {10,15,5}
    -- dump(self.data)
end

function UIVideoShareTips:share( sender )
    dump(sender.index)
    if sender.index == 1 then
        if g_player.levelid >= g_tab("TAB_GlobleValue",10171,"Value") or g_player.vipLv >= g_tab("TAB_GlobleValue",10170,"Value") then

        else
            -- g_showtips()
            g_openTips(string.format( g_getStrById(2238),g_tab("TAB_GlobleValue",10171,"Value"),g_tab("TAB_GlobleValue",10170,"Value")))
            return
        end
    elseif sender.index == 2 then
        if g_player.levelid >= g_tab("TAB_GlobleValue",10173,"Value") or g_player.vipLv >= g_tab("TAB_GlobleValue",10172,"Value") then
            
        else
            -- g_showtips()
            g_openTips(string.format( g_getStrById(2238),g_tab("TAB_GlobleValue",10173,"Value"),g_tab("TAB_GlobleValue",10172,"Value")))
            return
        end

    end
    local time 
    if sender.index == 1 then
        time =  GameUserDefault.getString("worldSahre")
    elseif sender.index == 3 then
        time = GameUserDefault.getString("guildSahre")
    elseif sender.index == 2 then
        time = GameUserDefault.getString("serviceSahre")    
    end
    if time and time ~= "" and os.time() - tonumber(time)  < self.times[sender.index] then
        print(tonumber(time),os.time())
        g_showTipsById(1424)
        return 
    end
    if sender.index == 3 and GuildCache.myGuildData.id == 0 then
        g_showListTips(g_getStrById(435))
        return 
    end
    if self._type == 5 then
        local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
        reader.channel = sender.index
        reader.playerid = g_player.id
        reader.context = g_checkDesIsOk(self.data,true)
        reader.appplatform = 1 
	    NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
    -- elseif self._type == 3 then
            
    --     local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
    --     reader.channel = sender.index
    --     reader.playerid = g_player.id
    --     reader.context = "#C(#5F4A2F)"..g_checkDesIsOk(self.data,true)
    --     if self._type == 3 then
    --         reader.sharefight = 1
    --     end
	--     NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
    else
        g_shareMsg(self.data,self._type,sender.index,g_player.id)
    end
    if sender.index == 1 then
        GameUserDefault.setString("worldSahre",os.time())
    elseif sender.index == 3 then
        GameUserDefault.setString("guildSahre",os.time())
    elseif sender.index == 2 then
        GameUserDefault.setString("serviceSahre",os.time())    
    end
    if self._type ~= 5 then
        -- g_showListTips(g_getStrById(1608))
    end
    -- self:close()
    
end

function UIVideoShareTips:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_CHAT_CHANNEL_RESP then
        if self.shareData then
            local reader = warreport_pb.MSG_WARREPORT_OPERATION_REQ()
            reader.id = self.shareData.id
            reader.fighttype = self.shareData.fighttype
            reader.optype = 3
            
            NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_OPERATION_REQ,reader)
            g_manager:find("UIVideo"):updateShareTime(self.shareData.id)
        end
        g_showListTips(g_getStrById(1423))
        self:close()
    end
end

return UIVideoShareTips