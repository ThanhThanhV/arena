local UIGuildOperate = class("UIGuildOperate",UIBase)

function UIGuildOperate:onInit()
    self.csbPath = "res/ccs/UIGuildOperate.csb"
    self:createNode()
    self.data = self._args
    dump(self.data)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_28.png",self)
    self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
    self.Text_tips:setString(string.format(g_getStrById(447),self.data.name))
    self.Button_transfer_master = g_seekWidgetByName(self._root,"Button_transfer_master",handler(self,self.master))
    self.Button_appoint = g_seekWidgetByName(self._root,"Button_appoint",handler(self,self.sureAppoint))
    self.Button_removed = g_seekWidgetByName(self._root,"Button_removed",handler(self,self.deleteMember))
    self.Text_appoint = g_seekWidgetByName(self._root,"Text_appoint")
    self.authority = self.data.authority
    if self.data.authority == 2 then
        self.Text_appoint:setString(g_getStrById(909))
    elseif self.data.authority == 1 then
        self.Text_appoint:setString(g_getStrById(449))
    end

    if GuildCache.myGuildData.authority == 2 then
        self.Button_transfer_master:hide()
        self.Button_appoint:hide()
        self.Button_removed:setPositionY(self.Button_appoint:getPositionY())
    else
        self.Button_transfer_master:show()
        self.Button_appoint:show()
    end

    g_seekWidgetByName(self._root,"Text_transfer_master")
    g_seekWidgetByName(self._root,"Text_removed")
end

function UIGuildOperate:master( ... )
    g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(460),self.data.name),function( ... )
        self.authority = 3
        self:setGuild()
    end)
end

function UIGuildOperate:sureAppoint( ... )
    local str
    print("-=-=-=-=-=",self.authority)
    if self.authority == 1 then
        str = string.format(g_getStrById(1662),self.data.name)
    else
        str = string.format(g_getStrById(1663),self.data.name)
    end
    g_openDlgWithName("UISureAgain"):setData(str,handler(self,self.appoint))
end

function UIGuildOperate:appoint(  )
     if self.data.authority == 2 then
        self.authority = 1
    elseif self.data.authority == 1 then
        self.authority = 2
    end
    self:setGuild()
end

function UIGuildOperate:removed(  )
    self.ostime = string.split(os.date("%w %H",g_server_time), ' ')
    -- dump(self.ostime)
    -- print("=========================removed",GuildCache.myGuildData.lv >= g_tab('TAB_GlobleValue', 10072, 'Value'),self.ostime[1] == 1)
    if GuildCache.myGuildData.lv >= g_tab('TAB_GlobleValue', 10072, 'Value') and (tonumber(self.ostime[1]) == 1 or tonumber(self.ostime[1]) == 3 or tonumber(self.ostime[1]) == 5) then
        g_showTipsById(1915)
        return
    end
    local reader = faction_pb.MSG_FACTION_CLICK_REQ()
    reader.playerid = self.data.playerid
    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_CLICK_REQ,reader)
    self:close()
end

function UIGuildOperate:deleteMember()
    if #GuildCache.myGuildData.member < g_tab("TAB_GlobleValue",10413,"Value") then
            g_showTipsById(4293)
        return
    end
    self.ostime = string.split(os.date("%w %H",g_server_time), ' ')
    if (tonumber(self.ostime[1]) == 1 or tonumber(self.ostime[1]) == 3 or tonumber(self.ostime[1]) == 5) then
        g_showTipsById(1915)
        return
    end
	g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(916),self.data.name),handler(self,self.removed))
end

function UIGuildOperate:setGuild(  )
    local reader = faction_pb.MSG_FACTION_AUTHORITY_REQ()
    reader.playerid = self.data.playerid
    reader.authority = self.authority
    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_AUTHORITY_REQ,reader)
    self:close()
end



return UIGuildOperate