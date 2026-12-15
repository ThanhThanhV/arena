local UIArenaHighGuess = class("UIArenaHighGuess",UIBase)

function UIArenaHighGuess:onInit()
    self.csbPath = "res/ccs/UIArenaHighGuess.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self._type = self._args._type
    if self._type then
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_GUESS_LIST_REQ)
    else
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_GUESS_LIST_REQ)
    end
    
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
    self.Panel_guild_show = g_seekWidgetByName(self._root,"Panel_guild_show")
    self.ListView_mu_video = g_seekWidgetByName(self._root,"ListView_mu_video")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_59.png",self)
    self.Schedule1 = {
        g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036)
    }
    self.Schedule2 = {
        -- g_getStrById(992),g_getStrById(991),g_getStrById(1057)
        g_getStrById(993),g_getStrById(992),g_getStrById(991)
    }
    self.Schedule3 = {
        g_getStrById(990),g_getStrById(989)
    }
    self.Schedule = {
        self.Schedule1,self.Schedule2,self.Schedule3
    }
    

end

function UIArenaHighGuess:updateItem(item)
    local data = item.data
    local Image_player_head = g_seekWidgetByName(item,"Image_player_head")
    local Image_vs = g_seekWidgetByName(item,"Image_vs")
    local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
    local Image_player_head_other = g_seekWidgetByName(item,"Image_player_head_other")
    local Text_player_name_other = g_seekWidgetByName(item,"Text_player_name_other")
    local Panel_round_get = g_seekWidgetByName(item,"Panel_round_get")
    local Text_fight_round = g_seekWidgetByName(item,"Text_fight_round")
    local Text_fight_des = g_seekWidgetByName(item,"Text_fight_des")
    local Image_item_icon = g_seekWidgetByName(item,"Image_item_icon")
    local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
    local Panel_betting = g_seekWidgetByName(item,'Panel_betting')
    local Text_betting_round = g_seekWidgetByName(item,"Text_betting_round")
    local Text_betting_des = g_seekWidgetByName(item,"Text_betting_des")
    local Image_betting_icon = g_seekWidgetByName(item,"Image_betting_icon")
    g_loadTextureByCode(Image_betting_icon,"res/icon/Item/item_"..g_tab("TAB_Item",8029,"Icon")..".png",self)
    g_loadTextureByCode(Image_item_icon,"res/icon/Item/item_"..g_tab("TAB_Item",8029,"Icon")..".png",self)
    local Text_betting_num = g_seekWidgetByName(item,"Text_betting_num")
    local Text_betting_player = g_seekWidgetByName(item,"Text_betting_player")
    local Image_win = g_seekWidgetByName(item,"Image_win")
    local Image_otherwin = g_seekWidgetByName(item,"Image_otherwin")
    local Button_video = g_seekWidgetByName(item,"Button_video",handler(self,self.lookVideo))
    Button_video.data = data
    local Button_new = g_seekWidgetByName(item,"Button_new",handler(self,self.lookNew))
    Button_new.data = data
    local Text_betting_num_0 = g_seekWidgetByName(item,"Text_betting_num_0")
    

    -- optional uint32		atk_id			= 1; //攻方ID
	-- optional string		atk_name		= 2; //攻方名字
	-- optional uint32		atk_lv			= 3; //攻方等级
	-- optional uint32		atk_configid	= 4; //攻方配置ID
	-- optional uint32		atk_headframe	= 5; //攻方头像ID
	-- optional uint32		def_id			= 6; //守方ID
	-- optional string		def_name		= 7; //守方名字
	-- optional uint32		def_lv			= 8; //守方等级
	-- optional uint32		def_configid	= 9; //守方配置ID
	-- optional uint32		def_headframe	= 10; //守方头像ID
	-- optional uint64		battleid		= 11; //战斗id
	-- optional bool		atkwin			= 12; //攻方赢
	-- optional uint32		stage			= 13; //阶段
	-- optional uint32		round			= 14; //轮次
	-- optional uint32		betnum			= 15; //下注数量
    -- optional uint32		awardnum		= 16; //活得数量
    
    Text_player_name:setString(data.atk_name)
    Text_player_name_other:setString(data.def_name)
    g_setPlayerIcon(self,Image_player_head,data.atk_configid,data.atk_headframe)
    g_setPlayerIcon(self,Image_player_head_other,data.def_configid,data.def_headframe)
    if data.awardnum >0   then
        if tonumber(data.atkwin) == 1 then
            Text_betting_player:setString(data.atk_name)
        else
            Text_betting_player:setString(data.def_name)
        end
    else
        if tonumber(data.atkwin) == 1 then
            Text_betting_player:setString(data.def_name)
        else
            Text_betting_player:setString(data.atk_name)
        end
    end
    if tonumber(data.atkwin) == 1 then
        Image_win:show()
        Image_otherwin:hide()
    else
        Image_otherwin:show()
        Image_win:hide()        
    end
    if tonumber(data.stage) == 1 then
        Text_fight_round:setString(string.format( g_getStrById(1036),data.round ))
        Panel_betting:hide()
        Text_item_num:setString(data.awardnum)
        if data.awardnum == 0 then
            Text_fight_des:setString(g_getStrById(1066))
            Text_item_num:setString(data.betnum)
        end
    else
        Text_betting_round:setString(self.Schedule[data.stage][data.round]   )
        Panel_round_get:hide()
        Text_betting_num:setString(data.awardnum)
        Text_betting_num_0:setString(g_getStrById(1065))
        if data.awardnum == 0 then
            Text_betting_num:setString(data.betnum)
            Text_betting_num_0:setString(g_getStrById(1066))
        end
    end
end

function UIArenaHighGuess:lookNew(sender)
    -- if sender.data.challenger == 1 then
        self.leftName = sender.data.atk_name
        self.rightName = sender.data.def_name

        self.battleid = sender.data.battleid
    -- else
    --     self.leftName = sender.data.rival_name
    --     self.rightName = atk_name
    -- end
    g_isNotOpenFight = true
    local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
    reader.battleid = sender.data.battleid
    reader.instance = g_player.instance
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
    -- g_fightVideo(sender.data.battleid)
end
function UIArenaHighGuess:lookVideo(sender)
    g_fightVideo(sender.data.battleid)
    self:close()
end
function UIArenaHighGuess:onMessage( msgId,reader )
    if  msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
        if  reader.returncode == 0 then
            if g_isNotOpenFight then
                g_openDlgWithName("UIFightData",nil,{notes = reader.data.notes,leftName = self.leftName,rightName = self.rightName,battleid =self.battleid,uifrom = "UIArenaHighGuess"  })
                g_isNotOpenFight = false
                self:close()
            end
        end
        
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_LIST_RESP then
        if  reader.returncode == 0 then
            printLog(reader)
            self.data = ArenaHighCache.guessListData
            table.sort( self.data,function(a,b)
                return g_sort_table_max(a,b,{"stage","round"})
            end )

            if next(self.data) then
                self.nodes.Image_no_list:hide()
            end
            g_createListViewItem(self,self.ListView_mu_video,1,self.data,self.Panel_guild_show,handler(self,self.updateItem),#self.data)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_LIST_RESP then
        if  reader.returncode == 0 then
            self.data = ZoneChampion.guessListData
            if next(self.data) then
                self.nodes.Image_no_list:hide()
            end
            g_createListViewItem(self,self.ListView_mu_video,1,self.data,self.Panel_guild_show,handler(self,self.updateItem),#self.data)
        end
    end
end
return UIArenaHighGuess