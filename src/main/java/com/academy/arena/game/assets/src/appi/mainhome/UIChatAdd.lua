local UIChatAdd = class("UIChatAdd",UIBase)

function UIChatAdd:onInit()
    self.csbPath = "res/ccs/UIChatAdd.csb"
	self:createNode()
    self.Panel_touth = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    dump(self._args)
    self.data = self._args.data
    
    self.Button_add_friend = g_seekWidgetByName(self._root,"Button_add_friend",handler(self,self.addFriend))
    self.Text_add_friend = g_seekWidgetByName(self._root,"Text_add_friend")
    self.Button_sparring = g_seekWidgetByName(self._root,"Button_sparring",handler(self,self.sparring))
    self.Button_blacklist = g_seekWidgetByName(self._root,"Button_blacklist",handler(self,self.addBlack))
    self.Button_reporting = g_seekWidgetByName(self._root,"Button_reporting",handler(self,self.reporting))
    self.Button_sparring_0 = g_seekWidgetByName(self._root,"Button_sparring_0",handler(self,self.toPraviteChat))
    if GAME_NAME == "xiyou" then
        self.Button_sparring_0:hide()
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_176.png",self)
    self.Image_hero_head = g_seekWidgetByName(self._root,"Image_hero_head")
    self.Button_space = g_seekWidgetByName(self._root,"Button_space",handler(self,self.openSpace))
    self.Button_space.data = self.data
    self.power = g_seekWidgetByName(self._root,"power")
    self.power:setString(self.data.power)
    self.Text_player_name = g_seekWidgetByName(self._root,"Text_player_name")
    self.vip = g_seekWidgetByName(self._root,"vip")
    self.vip:setString(self.data.viplv)
    if self.data.viplv and self.data.viplv < 0 then
        self.vip:setString("  ")
        -- self.nodes.Image_vip:hide()
        self.nodes.Text_player_name:setPositionX(190)
    end
    if self.data.viplv and (self.data.viplv >= 10 or self.data.viplv < 0) then
        self.Text_player_name:setPositionX(self.Text_player_name:getPositionX()+10)
    end

    if g_player.serverid ~= self.data.serverid or g_player.toWord then
        self.Text_player_name:setString(string.format("(%s)%s",self.data.server_title,self.data.name))
    else
        self.Text_player_name:setString(self.data.name)
    end
    g_setPlayerIcon(self,self.Image_hero_head,self.data.headid,self.data.frameid,nil,self.data.lv)
    self.Text_segment_des = g_seekWidgetByName(self._root,"Text_segment_des")
    if self.data.toprank and self.data.toprank > 0 then
        self.Text_segment_des:setString(g_tab("TAB_Stage",math.min(#g_tabSrc("TAB_Stage"), self.data.toprank),"s_StageName"))
    end
    self.Text_guild_des = g_seekWidgetByName(self._root,"Text_guild_des")
    if self.data.factionid ~= 0 then
        self.Text_guild_des:setString(self.data.factionname)
    else
        self.Text_guild_des:setString(g_getStrById(517))
    end

    if self._args.linedes  then
        self.nodes.Text_des_1:setString(self._args.linedes)
    end
    
    self.isFriend = false
    for i,v in ipairs(FriendCache.myFriendData ) do
        dump(v)
        if v.id == self.data.playerid then
            print("+++++++++++++++++++")
            self.Text_add_friend:setString(g_getStrById(281))
            self.isFriend = true
            break
        end
    end
    g_gray(self.Button_reporting)
    if self.data.playerid == g_player.id or self.data.instance ~= g_player.instance then
        self.Button_add_friend:hide()
        self.Button_sparring:hide()
        self.Button_blacklist:hide()
        self.Button_reporting:hide()
        self.Button_space:hide()
    end
    if g_player.toWord and self.data.playerid ~= g_player.id then
        self.Button_add_friend:hide()
        self.Button_sparring:show()
        self.Button_blacklist:hide()
        self.Button_reporting:hide()
        self.Button_space:hide()
        self.Button_sparring:setPositionX(360)
    end

    if self.data.playerid == 0 then
        g_gray(self.Button_sparring)
        g_gray(self.Button_blacklist)
        g_gray(self.Button_reporting)
        g_gray(self.Button_add_friend)
        g_gray(self.Button_space)
    end
    table.sort(self.data.hero,function ( a,b )
        return g_sort_table_max(a,b,{"star","fight","configid"})
    end  )
    local heros = table.clone(self.data.hero)
    if self.data.reliefer and self.data.reliefer.configid > 0 then
        table.insert(heros, self.data.reliefer)
    end
    for i,v in ipairs(heros) do
        local Panel_hero_show = self.nodes.Panel_hero_show:clone()
        local nitem
        if self.data.reliefer and self.data.reliefer.configid == v.configid then
            nitem = G_ItemAll:icon({configid = v.configid,netData = v,reliefer = true})
        else
            nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        end
        Panel_hero_show:addChild(nitem)
        UIBase:addTouchEventListenerWithType(Panel_hero_show,function ( sender )
            if self.data.playerid == 0 then
                g_showTipsById(1784)
                return 
            end
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = v,item = self.data.item,totem = self.data.totem})
        end)
        self.nodes.ListView_hero:pushBackCustomItem(Panel_hero_show)
    end
end

function UIChatAdd:toPraviteChat( ... )
    g_openDlgWithName("UIChat"):selectPrivatePlayer(self.data.playerid)
end

function UIChatAdd:openSpace(sender)
    local data = sender
    if self.data.playerid == g_player.id then
        g_showTipsById(2090)
        return
    end
    g_openDlgWithName("UISpace",DlgManager._border,{data = self.data})
end

function UIChatAdd:addFriend()
    local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
    if g_player.lv + GB_VALUE < self.data.lv and  self.isFriend then
        return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
    end
    if self.isFriend then
        local chat = {}
        chat.chat = {}
        chat.chat.playerid = self.data.playerid	
        chat.chatPlayerId = self.data.playerid
        chat.chat.headid = self.data.headid
        chat.chat.headframe = self.data.frameid
        chat.chat.name	= self.data.name
        chat.chat.lv = self.data.lv				
        chat.chat.channel  = 5
        chat.chat.context = nil
        chat.chat.create_time = os.time()
        chat.chat.targerid =  self.data.playerid
        chat.chat.toplayerid = self.data.playerid 
        chat.name = self.data.name
        chat.playerid = self.data.playerid
        chat.chat.targername = self.data.name
        chat.chat.param = 0
        chat.chat.targerid =  self.data.playerid
        chat.chat.targerlv =  self.data.lv
        ChatCahe.addPrivateChatInfo(chat)
        local GB_VALUE = g_tab('TAB_GlobleValue', 10055, 'Value')
        if self.data.lv + GB_VALUE < self.data.lv then
            return g_openTips(string.format(g_getStrById(1186), GB_VALUE))
        end
        self.data.id = self.data.playerid
        g_closeDlgWithName("UIChat")
        g_openDlgWithName("UIChat",nil,{index = 4,id = self.data})
        self:close()
        return 
    end
    if self.data.playerid ~= 0 then
        local maxAppNum = g_tab("TAB_GlobleValue",118,"Value")
        if #FriendCache.myFriendData  >= g_tab("TAB_GlobleValue",116,"Value") then
            g_showTipsById(1886)
            return 
        end
        if g_player.friend_apply_count >= maxAppNum then
            g_showTipsById(1885)
            return
        end
        local reader = nfriend_pb.MSG_NFRIEND_APPLY_REQ()
        reader.playerid = self.data.playerid
        reader.instance = self.data.instance
        NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_APPLY_REQ,reader)
        for i,v in ipairs(FriendCache.myBlackList) do
            if v.id ==self.data.playerid  then
                return 
            end
        end
        
    else
        g_showTipsById(808)
    end
    
end

function UIChatAdd:sparring()
    local reader = player_pb.MSG_PLAYER_PLAY_REQ()
    
    reader.playerid = self.data.playerid
    reader.instance = self.data.instance
    reader.linetype = self.data.linetype
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_REQ,reader)
end
function UIChatAdd:addBlack()
    g_openDlgWithName("UISureAgain", DlgManager._border):setData(string.format(g_getStrById(2174), self.data.name), function( ... )
        local reader = nfriend_pb.MSG_NFRIEND_ADD_BLACK_REQ()
        dump(self.data)
        reader.playerid = self.data.playerid
        reader.name      = self.data.name
        reader.configid  = self.data.modelid
        reader.headframe = self.data.frameid
        reader.headid    = self.data.headid
        reader.lv        = self.data.lv
        reader.power     = self.data.power
        NetWorkManager.sendMsg(msg_pb.MSGID_NFRIEND_ADD_BLACK_REQ,reader)
    end)
end
function UIChatAdd:reporting()
    
end

function UIChatAdd:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_PLAYER_PLAY_RESP then
        -- printLog(reader)
        if reader.returncode == 0 then
            local battleData = UILine:getBattleData(reader)
            FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_100, self.data.name, g_player.name, self.data.name, reader.award, {})
            FightCache.setBattleData(battleData,1,1)
            
            g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_100,line_type = 1,reader = reader, battleData = battleData})
            self:close()
            g_closeDlgWithName('UIChat')
            g_closeDlgWithName('UIChatAdd')
            g_closeDlgWithName('UIFightRank')
            if g_main_chat and g_main_chat.show then
                g_main_chat:show()
            end

            if g_manager:find("UIArenaHighRank") then
               g_manager:find("UIArenaHighRank"):hide()
            end

            if g_manager:find("UILevelRank") then
                g_manager:find("UILevelRank"):hide()
            end
            if g_manager:find("UIAdventureTrialRank") then
                g_manager:find("UIAdventureTrialRank"):hide()
            end

            if g_manager:find("UIGuildRank") then
                g_manager:find("UIGuildRank"):hide()
            end

            if g_manager:find("UIMazeRank") then
                g_manager:find("UIMazeRank"):hide()
            end

            if g_manager:find("UIGuildWarRank") then
                g_manager:find("UIGuildWarRank"):hide()
            end

            g_closeDlgWithName("UIRankReward")

        end
    elseif msgId == msg_pb.MSGID_NFRIEND_ADD_BLACK_RESP then
        if    reader.returncode == 0 then
            self:close()
            g_showTipsById(750)
        end    
        
    end
end

return UIChatAdd