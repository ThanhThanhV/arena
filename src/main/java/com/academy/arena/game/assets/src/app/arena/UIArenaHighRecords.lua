local UIArenaHighRecords = class("UIArenaHighRecords",UIBase)

function UIArenaHighRecords:onInit()
    self.csbPath = "res/ccs/UIArenaHighRecords.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self._type = self._args._type
    self.ListView_mu_video = g_seekWidgetByName(self._root,"ListView_mu_video")
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
    self.Panel_guild_show = g_seekWidgetByName(self._root,"Panel_guild_show")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_58.png",self)
    if self._type then
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_LOG_REQ)
    else
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_LOG_REQ)
    end
    self.Schedule1 = {
        g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036), g_getStrById(1036)
    }
    self.Schedule2 = {
        -- g_getStrById(992),g_getStrById(991),g_getStrById(1057)
        g_getStrById(993),g_getStrById(992),g_getStrById(991)
    }
    self.Schedule4 = {
        g_getStrById(993),g_getStrById(992),g_getStrById(991)
    }
    self.Schedule3 = {
        g_getStrById(990),g_getStrById(989)
    }
    self.Schedule5 = {
        g_getStrById(1057),g_getStrById(990),g_getStrById(989)
    }
    self.Schedule = {
        self.Schedule1,self.Schedule2,self.Schedule3
    }
    if self._type then
        self.Schedule = {
            self.Schedule1,self.Schedule4,self.Schedule5
        }
    end

    self.Schedule = {
        self.Schedule1,self.Schedule2,self.Schedule3
    }
end

function UIArenaHighRecords:updateItem(item)
    local data = item.data
    local Image_player_head = g_seekWidgetByName(item,"Image_player_head")
    local Image_vs = g_seekWidgetByName(item,"Image_vs")
    local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
    local Image_player_head_other = g_seekWidgetByName(item,"Image_player_head_other")
    local Text_player_name_other = g_seekWidgetByName(item,"Text_player_name_other")
    local Text_race = g_seekWidgetByName(item,"Text_race")
    local Panel_round = g_seekWidgetByName(item,"Panel_round")
    local Text_fight_round = g_seekWidgetByName(item,"Text_fight_round")
    local Text_fight_intger = g_seekWidgetByName(item,"Text_fight_intger")
    local Image_win = g_seekWidgetByName(item,"Image_win")
    local Image_otherwin = g_seekWidgetByName(item,"Image_otherwin")
    local Button_video = g_seekWidgetByName(item,"Button_video",handler(self,self.lookVideo))
    Button_video.data = data
    local Button_new = g_seekWidgetByName(item,"Button_new",handler(self,self.lookNew))
    Button_new.data = data
    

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
	-- optional int32		off_score		= 13; //积分变化
	-- optional uint32		stage			= 14; //阶段
	-- optional uint32		round			= 15; //轮次
    
    
    Text_player_name:setString(g_name_decode( data.atk_name))
    Text_player_name_other:setString(g_name_decode( data.def_name))
    g_setPlayerIcon(self,Image_player_head,data.atk_configid,data.atk_headframe)
    g_setPlayerIcon(self,Image_player_head_other,data.def_configid,data.def_headframe)
    dump(data.atkwin)
    if tonumber(data.atk_id) == g_player.id then
        if tonumber(data.atkwin) == 1 then
            Image_win:show()
            Image_otherwin:hide()
        else
            Image_win:hide()
            Image_otherwin:show()
        end
        
    else
        if tonumber(data.atkwin) == 0 then
            Image_win:hide()
            Image_otherwin:show()
        else
            Image_win:show()
            Image_otherwin:hide()
        end
    end
   
    Text_fight_intger:setString(string.format( g_getStrById(1062),data.off_score))

    -- local battleData = self:findBattleId(data.battleid)
    if tonumber(data.stage) == 1 then
        Text_fight_round:setString(string.format( g_getStrById(1036),data.round ))
        Text_race:hide()
        Panel_round:show()
    else
        Panel_round:hide()
        Text_race:show()
        Text_race:setString(self.Schedule[data.stage][data.round]   )
    end


end


function UIArenaHighRecords:findBattleId(id)
    
    for i,v in ipairs(ArenaHighCache.matchStateData) do
        if v.battleid == id then
            v.stage = 1
            return v
        end
    end
    for i,v in ipairs(ArenaHighCache.matchStateData32) do
        if v.battleid == id then
            v.stage = 2
            return v
        end
    end
    for i,v in ipairs(ArenaHighCache.matchStateData4) do
        if v.battleid == id then
            v.stage = 3
            return v
        end
    end
end

function UIArenaHighRecords:lookVideo(sender)
    -- body
    
    g_fightVideo(sender.data.battleid)
    self:close()
end
function UIArenaHighRecords:lookNew(sender)
    if sender.data.atk_name == g_player.name and sender.data.atkwin == 1 then
        self.leftName = sender.data.atk_name
        self.rightName = sender.data.def_name
    else
        self.leftName = sender.data.def_name
        self.rightName = sender.data.atk_name
    end
    g_isNotOpenFight = true
    self.battleid =sender.data.battleid
    -- g_fightVideo(sender.data.battleid)
    local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
    reader.battleid = sender.data.battleid
    reader.instance = g_player.instance
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
end

function UIArenaHighRecords:onMessage(msgId,reader)
    
end

function UIArenaHighRecords:onMessage( msgId,reader )
    if  msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
        if  reader.returncode == 0 then
            if g_isNotOpenFight then
                g_openDlgWithName("UIFightData",nil,{notes = reader.data.notes,leftName = self.leftName,rightName = self.rightName,battleid = self.battleid,uifrom = "UIArenaHighRecords"})
                g_isNotOpenFight = false
                if g_manager:find('UIArenaHighRecords') then
                    self:close()
                end
            end
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_LOG_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            self.data = ArenaHighCache.matchLog
            table.sort( self.data,function(a,b)
                return g_sort_table_max(a,b,{"stage","round"})
            end )
            if next(self.data) then
                self.nodes.Image_no_list:hide()
            end
            g_createListViewItem(self,self.ListView_mu_video,1,self.data,self.Panel_guild_show,handler(self,self.updateItem),#self.data)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_LOG_RESP then  
        if reader.returncode == 0 then
            printLog(reader)
            print("=============================+++++++++++++++++++++++++")
            self.data = ZoneChampion.matchLog
            -- dump(self.data)
            if next(self.data) then
                self.nodes.Image_no_list:hide()
            end
            g_createListViewItem(self,self.ListView_mu_video,1,self.data,self.Panel_guild_show,handler(self,self.updateItem),#self.data)
        end      
    end
end

return UIArenaHighRecords