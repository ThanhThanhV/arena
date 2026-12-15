local UIKingWarGuess = class("UIKingWarGuess",UIBase)

function UIKingWarGuess:onInit()
    self.csbPath = "res/ccs/UIKingWarGuess.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self._type = self._args._type
    self.curStage = self._args.curStage
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_guild_show = g_seekWidgetByName(self._root,"Panel_guild_show")
    self.ListView_mu_video = g_seekWidgetByName(self._root,"ListView_mu_video")
    self.guessCoinId = g_tab("TAB_GlobleValue",10423,"Value") or 8046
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
    NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_GUESS_LIST_REQ)
    

end

function UIKingWarGuess:updateItem(item)
    local data = item.data
    local Image_player_head = g_seekWidgetByName(item,"Image_player_head")
    local Image_vs = g_seekWidgetByName(item,"Image_vs")
    local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
    local Image_player_head_other = g_seekWidgetByName(item,"Image_player_head_other")
    local Text_player_name_other = g_seekWidgetByName(item,"Text_player_name_other")
    local Panel_round_get = g_seekWidgetByName(item,"Panel_round_get"):hide()
    local Text_fight_round = g_seekWidgetByName(item,"Text_fight_round")
    local Text_fight_des = g_seekWidgetByName(item,"Text_fight_des")
    local Image_item_icon = g_seekWidgetByName(item,"Image_item_icon")
    local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
    local Panel_betting = g_seekWidgetByName(item,'Panel_betting')
    local Text_betting_round = g_seekWidgetByName(item,"Text_betting_round")
    local Text_betting_des = g_seekWidgetByName(item,"Text_betting_des")
    local Image_betting_icon = g_seekWidgetByName(item,"Image_betting_icon")
    -- g_loadTextureByCode(Image_betting_icon,"res/icon/Item/item_"..g_tab("TAB_Item",8002,"Icon")..".png",self)
    -- g_loadTextureByCode(Image_betting_icon,"res/icon/Item/item_"..g_tab("TAB_Item",self.guessCoinId,"Icon")..".png",self)
    g_createClickIcon(Image_betting_icon,  self.guessCoinId, self)
    local Text_betting_num = g_seekWidgetByName(item,"Text_betting_num")
    local Text_betting_player = g_seekWidgetByName(item,"Text_betting_player")
    local Image_win = g_seekWidgetByName(item,"Image_win")
    local Image_otherwin = g_seekWidgetByName(item,"Image_otherwin")
    local Button_video = g_seekWidgetByName(item,"Button_video",handler(self,self.lookVideo))
    Button_video.data = data
    Button_video:show()
    -- if data.MatchInfo.round == CrosspvpCache.round and self.curStage <= 3 then
    --     Button_video:hide()
    -- end
    if not next(data.MatchInfo.battle_ids )then
        Button_video:hide()
    end
    local Button_new = g_seekWidgetByName(item,"Button_new",handler(self,self.lookNew)):hide()
    Button_new.data = data
    local Text_betting_num_0 = g_seekWidgetByName(item,"Text_betting_num_0")
 --    "MatchInfo" = {
 --     "guess1" = {
 --     }
 --     "guess2" = {
 --     }
 --     "matchid"       = 4294967298
 --     "number"        = 2
 --     "player1" = {
 --         "fightpower"      = 3851
 --         "final_hide"      = 0
 --         "final_lineups" = {
 --         }
 --         "final_praise"    = 2
 --         "frameid"         = 1
 --         "headid"          = 1
 --         "level"           = 164
 --         "lineups" = {
 --         }
 --         "modelid"         = 114071
 --         "name"            = "1022"
 --         "playerid"        = 1049053
 --         "praise"          = 0
 --         "score"           = 1000
 --         "server_instance" = "GAMESERVER_001"
 --         "server_title"    = "103A"
 --         "serverid"        = 1
 --     }
 --     "player2" = {
 --         "fightpower"      = 3065
 --         "final_hide"      = 0
 --         "final_lineups" = {
 --         }
 --         "final_praise"    = 1
 --         "frameid"         = 1
 --         "headid"          = 1
 --         "level"           = 164
 --         "lineups" = {
 --         }
 --         "modelid"         = 114071
 --         "name"            = "1023"
 --         "playerid"        = 1049054
 --         "praise"          = 0
 --         "score"           = 1000
 --         "server_instance" = "GAMESERVER_001"
 --         "server_title"    = "103A"
 --         "serverid"        = 1
 --     }
 --     "round"         = 6
 --     "win_player_id" = 0
 -- }
 -- "guess_player_id" = 1049053
 -- "guess_score"     = 362
    Text_player_name:setString(data.MatchInfo.player1.name)
    Text_player_name_other:setString(data.MatchInfo.player2.name)
    g_setPlayerIcon(self,Image_player_head,data.MatchInfo.player1.headid,data.MatchInfo.player1.frameid)
    g_setPlayerIcon(self,Image_player_head_other,data.MatchInfo.player2.headid,data.MatchInfo.player2.frameid)
    Text_betting_num:setString(data.guess_score)
    Text_betting_round:setString(string.format(g_getStrById(4239),data.MatchInfo.round))
    if data.MatchInfo.win_player_id == 0 then
        Image_win:hide()
        Image_otherwin:hide()
        Text_betting_num_0:setString(g_getStrById(1067))
    else
        if data.MatchInfo.win_player_id == data.MatchInfo.player1.playerid then
            Image_win:show()
            Image_otherwin:hide()
        else
            Image_win:hide()
            Image_otherwin:show()
        end
        if data.guess_player_id == data.MatchInfo.win_player_id then
            Text_betting_num:setString(data.guess_score * (tonumber(g_tab("TAB_CrossPvpBet",CrosspvpCache.round,"Odds") / 100)))
            Text_betting_num_0:setString(g_getStrById(1065))
        else
            Text_betting_num_0:setString(g_getStrById(1066))
        end
    end
    if data.guess_player_id == data.MatchInfo.player1.playerid then
        Text_betting_player:setString(data.MatchInfo.player1.name)
    else
        Text_betting_player:setString(data.MatchInfo.player2.name)
    end

    -- if data.stage == 1 then
    --     Text_fight_round:setString(string.format( g_getStrById(1036),data.round ))
    --     Panel_betting:hide()
    --     Text_item_num:setString(data.awardnum)
    --     if data.awardnum == 0 then
    --         Text_fight_des:setString(g_getStrById(1066))
    --         Text_item_num:setString(data.betnum)
    --     end
    -- else
        
    --     Text_betting_num:setString(data.awardnum)
    --     Text_betting_num_0:setString(g_getStrById(1065))
    --     if data.awardnum == 0 then
    --         Text_betting_num:setString(data.betnum)
    --         Text_betting_num_0:setString(g_getStrById(1066))
    --     end
    -- end
end

function UIKingWarGuess:lookNew(sender)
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
function UIKingWarGuess:lookVideo(sender)
    -- g_fightVideo(sender.data.battle_ids)
    dump(sender.data.MatchInfo.battle_ids)
    local reader = player_pb.MSG_PLAYER_WATCH_WORLD_REPLAYS_REQ()
    for i,v in ipairs(sender.data.MatchInfo.battle_ids) do
        reader.battle_ids:append(v)
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_WATCH_WORLD_REPLAYS_REQ,reader)
    self:close()
end
function UIKingWarGuess:onMessage( msgId,reader )
   if msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_LIST_RESP then
        if  reader.returncode == 0 then
            if next(CrosspvpCache.GuessList) then
                local data = table.sort( CrosspvpCache.GuessList, function(a,b) 
                    return a.MatchInfo.round > b.MatchInfo.round
                end )
                g_createListViewItem(self,self.ListView_mu_video,1,CrosspvpCache.GuessList,self.Panel_guild_show,handler(self,self.updateItem),#CrosspvpCache.GuessList)
                self.Image_no_list:hide()
            else
                self.Image_no_list:show()
            end
        end
    end
end
return UIKingWarGuess