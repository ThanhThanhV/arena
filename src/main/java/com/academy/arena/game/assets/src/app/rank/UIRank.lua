local UIRank = class("UIRank",UIBase)

function UIRank:onInit(  )
    self.csbPath = "res/ccs/UIRank.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.showRank),nil,1.0)
    self.Button_rank.index = 1
    self.Button_all_rank = g_seekWidgetByName(self._root,"Button_all_rank",handler(self,self.showRank),nil,1.0)
    self.Button_all_rank.index = 2
    --副本通关 3    战力4    无尽试炼5  工会16
    local reader = ranking_pb.MSG_RANKING_RANKFIRST_REQ()
    reader.ranktype:append(4)
    reader.ranktype:append(3)
    reader.ranktype:append(5)
    reader.ranktype:append(16)
    NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_RANKFIRST_REQ, reader)

end

function UIRank:showRank(sender)
    local Text_btn = g_seekWidgetByName(self.Button_rank,"Text_btn"):setString(g_getStrById(3329))
    local Text_btn_all = g_seekWidgetByName(self.Button_all_rank,"Text_btn"):setString(g_getStrById(3330))
    if sender.index == 1 then
        self.nodes.ListView_rank:show()
        self.nodes.ListView_rank_0:hide()
        self.Button_all_rank:setBright(true)
        self.Button_rank:setBright(false)
        Text_btn:setColor(cc.c3b(113,49,11 ))
        Text_btn_all:setColor(cc.c3b(242,226,176 ))
        self:drawList()
    else
        if g_tab("TAB_GlobleValue",10291,"Value") > g_player.lv then
            g_openTips(string.format( g_getStrById(3331),g_tab("TAB_GlobleValue",10291,"Value")))
            return
        end
        if not self.isfirst then
            self.isfirst = true
            if g_player.lv >= g_tab("TAB_GlobleValue",10383,"Value") then
                NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_REQ)
            end
            NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_PLAYER_LIST_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_GUILD_LIST_REQ)
            
        else
            self.nodes.ListView_rank:hide()
            self.nodes.ListView_rank_0:show()
            self.Button_all_rank:setBright(false)
            self.Button_rank:setBright(true)
            Text_btn_all:setColor(cc.c3b(113,49,11 ))
            Text_btn:setColor(cc.c3b(242,226,176 ))
            self:drawWorld()
        end
       
    end
end

function UIRank:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_RANKING_RANKFIRST_RESP and reader.returncode == 0 then
        self.list = {}
        for i,v in ipairs(reader.list) do
            self.list[i] = v
        end
        self.list[#self.list + 1] = ArenaCache.ArenaRankList[1]
        self:showRank({index = 1})
    elseif msgid == msg_pb.MSGID_WORLDRANK_PLAYER_LIST_RESP and reader.returncode == 0 then
        self.PalyerList = {}
        for i,v in ipairs(reader.list) do
            self.PalyerList[i] = v
        end
        self.myInfo = reader.player

    elseif msgid == msg_pb.MSGID_WORLDRANK_GUILD_LIST_RESP and reader.returncode == 0 then
        self.guildList = {}
        for i,v in ipairs(reader.list) do
            self.guildList[i] = v
        end
        if g_tab("TAB_GlobleValue",10291,"Value") > g_player.lv then
            g_openTips(string.format( g_getStrById(3331),g_tab("TAB_GlobleValue",10291,"Value")))
            return
        end
        local Text_btn = g_seekWidgetByName(self.Button_rank,"Text_btn"):setString(g_getStrById(3329))
        local Text_btn_all = g_seekWidgetByName(self.Button_all_rank,"Text_btn"):setString(g_getStrById(3330))
        self.nodes.ListView_rank:hide()
        self.nodes.ListView_rank_0:show()
        self.Button_all_rank:setBright(false)
        self.Button_rank:setBright(true)
        Text_btn_all:setColor(cc.c3b(113,49,11 ))
        Text_btn:setColor(cc.c3b(242,226,176 ))
        self:drawWorld()
    elseif msgid == msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_RESP  and reader.returncode == 0 then
        self.fellowerlist = RankCache.FollowerInfo
     elseif msgid == msg_pb.MSGID_HERO_ATTENDANT_INFO_RESP   and reader.returncode == 0  then
        if reader.returncode == 0 then
            local herodata = HeroCache.copyReaderData(reader.hero)
            -- 玩家道具
            local items = {}
            for i, v in ipairs(reader.item) do
                local data    = {}
                data.id       = v.id
                data.configid = v.configid
                data.count    = v.count
                data.heroid   = v.heroid
                data.prop     = {}
                if v.score then
                    data.score = v.score
                end
                for k, m in ipairs(v.prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.prop, tempData)
                end
                data.skill = {}
                for k, m in ipairs(v.skill) do
                    table.insert(data.skill, m)
                end
                data.ready_prop = {}
                for k, m in ipairs(v.ready_prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.ready_prop, tempData)
                end
                data.ready_skill = {}
                for k, m in ipairs(v.ready_skill) do
                    table.insert(data.ready_skill, m)
                end
                table.insert(items, data)
            end
            -- 玩家塔罗牌
            local totems = {}
            for i, v in ipairs(reader.totem) do
                local totem = {}
                totem.configid = v.configid
                totem.lv = v.lv
                totem.grade = v.grade
                totem.heroid = v.heroid
                table.insert(totems, totem)
            end
            -- 玩家专属
            local exclusives = {}
            for i, v in ipairs(reader.exclusives) do
                local exclusive = {}
                exclusive.id = v.id
                exclusive.configid = v.configid
                exclusive.heroid = v.heroid
                exclusive.level = v.level
                exclusive.grade = v.grade
                table.insert(exclusives, exclusive)
            end
            g_openDlgWithName("UISpaceHeroMessage", DlgManager._ui,{ heroData = herodata, item = items, totem = totems, exclusive = exclusives })
        end
    end
end

function UIRank:drawList()
    local rewardType = {}
    for i,v in ipairs(g_tabSrc('TAB_RankReward')) do
        if not table.indexOf(rewardType, v.RankId) then
            table.insert(rewardType, v.RankId)
        end
    end
    self.nodes.ListView_rank:removeAllChildren()
    for i,v in ipairs(self.list) do
        local Panel_Tran = self.nodes.Panel_Tran:clone()
        local Image_guild = g_seekWidgetByName(Panel_Tran, 'Image_guild'):hide()
        local Panel_head = g_seekWidgetByName(Panel_Tran, 'Panel_head')
        local Image_head = g_seekWidgetByName(Panel_head, 'Image_head'):hide()
        local Image_rank = g_seekWidgetByName(Panel_Tran, 'Image_rank'):hide()
        local Button_box = g_seekWidgetByName(Panel_Tran, 'Button_box'):hide()
        local Image_Tran = g_seekWidgetByName(Panel_Tran, 'Image_Tran')
        local Text_player_name = g_seekWidgetByName(Panel_Tran, 'Text_player_name')

        local Panel_fight = g_seekWidgetByName(Panel_Tran, 'Panel_fight'):hide()
        local Panel_fight_total = g_seekWidgetByName(Panel_Tran, 'Panel_fight_total'):hide()
        local Panel_arena = g_seekWidgetByName(Panel_Tran, 'Panel_arena'):hide()
        local Text_level = g_seekWidgetByName(Panel_Tran, 'Text_level'):hide()
        local Text_layers = g_seekWidgetByName(Panel_Tran, 'Text_layers'):hide()

        if table.indexOf(rewardType, v.rank) ~= nil then
            Button_box:show()
            self:addReddot(self.__cname, Button_box, -5, -5, RankCache.reddotBoxType, 1, v.rank)
        end

        Text_player_name:setString(g_name_decode(v.name))

        -- print('v.rank:', v.rank)

        --1战力排行(战力） 2关卡进度(关卡)  3无尽之塔(层数)  4公会排行(总战力)  5竞技场排行(积分)
        if v.rank == 4 then
            Image_head:show()
            Image_rank:show()
            g_setPlayerIcon(self,Image_head, v.configid, v.headframe, nil, v.lv)
            Panel_fight:show()
            g_seekWidgetByName(Panel_fight, 'Text_fight'):setString(v.power)
            Image_Tran:loadTexture('ui_rank_1.png', 1)
            Panel_Tran.index = 25
        elseif v.rank == 3 then
            Image_head:show()
            Image_rank:show()
            g_setPlayerIcon(self,Image_head, v.configid, v.headframe, nil, v.lv)
            Text_level:show()
            local levelname = g_tab('TAB_Level', v.param, 's_Name')
            if levelname then
                Text_level:setString(g_name_decode(levelname))
            else
                levelname = ''
                Text_level:setString(g_name_decode(levelname))
            end
            Image_Tran:loadTexture('ui_rank_2.png', 1)
            Panel_Tran.index = 26
        elseif v.rank == 5 then
            Image_head:show()
            Image_rank:show()
            g_setPlayerIcon(self,Image_head, v.configid, v.headframe, nil, v.lv)
            Text_layers:show()
            Text_layers:setString(string.format(g_getStrById(1473), g_name_decode(v.param)))
            Image_Tran:loadTexture('ui_rank_3.png', 1)
            Panel_Tran.index = 27
        elseif v.rank == 16 then
            Text_player_name:setString(g_name_decode(v.value))
            Image_guild:show()
            Image_rank:show()
            Panel_fight_total:show()
            g_seekWidgetByName(Panel_fight_total, 'Text_fight_total'):setString(g_name_decode(v.param2))
            Image_Tran:loadTexture('ui_rank_4.png', 1)
            Panel_Tran.index = 28
            
            if GAME_NAME == "xiyou" then
                Panel_head:hide()
            end
        elseif v.praise ~= nil then --竞技场
            Image_head:show() 
            Image_rank:show()
            g_setPlayerIcon(self,Image_head, v.headid, v.frameid, nil, v.lv)
            Panel_arena:show()
            g_seekWidgetByName(Panel_arena, 'Text_arena_num'):setString(v.score)
            Image_Tran:loadTexture('ui_rank_5.png', 1)
            Panel_Tran.index = 29
        end
        Panel_Tran.ranktype = v.rank
        self:addTouchEventListenerWithType(Panel_Tran, handler(self, self.openUI))
        Button_box.ranktype = v.rank
        self:addTouchEventListenerWithType(Button_box, handler(self, self.openBox))
        Panel_head.playerid = v.id
        if not Panel_head.playerid then
            Panel_head.playerid = v.playerid --竞技场id
        end
        if Image_head:isVisible() then
            g_player.toWord = false
            self:addTouchEventListenerWithType(Panel_head, handler(self, self.openInfo))
        end
        self.nodes.ListView_rank:pushBackCustomItem(Panel_Tran)
    end
    self:showReddot()
end

function UIRank:drawWorld()

    self.nodes.ListView_rank_0:removeAllChildren()

    if (self.PalyerList and self.PalyerList[1]) then
        for i = 1,3 do
            local Panel_Tran = self.nodes.Panel_Tran:clone()
            local Image_guild = g_seekWidgetByName(Panel_Tran, 'Image_guild'):hide()
            local Panel_head = g_seekWidgetByName(Panel_Tran, 'Panel_head')
            local Image_head = g_seekWidgetByName(Panel_head, 'Image_head'):hide()
            local Image_rank = g_seekWidgetByName(Panel_Tran, 'Image_rank'):hide()
            local Button_box = g_seekWidgetByName(Panel_Tran, 'Button_box'):hide()
            local Image_Tran = g_seekWidgetByName(Panel_Tran, 'Image_Tran')
            local Text_player_name = g_seekWidgetByName(Panel_Tran, 'Text_player_name')
            local Panel_fight = g_seekWidgetByName(Panel_Tran, 'Panel_fight'):hide()
            local Panel_fight_total = g_seekWidgetByName(Panel_Tran, 'Panel_fight_total'):hide()
            local Panel_arena = g_seekWidgetByName(Panel_Tran, 'Panel_arena'):hide()
            local Text_level = g_seekWidgetByName(Panel_Tran, 'Text_level'):hide()
            local Text_layers = g_seekWidgetByName(Panel_Tran, 'Text_layers'):hide()

            if i == 1 and self.PalyerList then
                Image_head:show()
                Image_rank:show()
                Text_player_name:setString(string.format("(%s)%s",self.PalyerList[1].srvinfo.flag , g_name_decode(self.PalyerList[1].name)))
                g_setPlayerIcon(self,Image_head, self.PalyerList[1].headid, self.PalyerList[1].frameid, nil, self.PalyerList[1].lv)
                Panel_fight:show()
                g_seekWidgetByName(Panel_fight, 'Text_fight'):setString(self.PalyerList[1].power)
                Image_Tran:loadTexture('ui_rank_6.png', 1)
                Panel_Tran.index = i
                self:addTouchEventListenerWithType(Panel_Tran, handler(self, self.openWordRank))
                self.nodes.ListView_rank_0:pushBackCustomItem(Panel_Tran)
                Panel_head.playerid = self.PalyerList[1].playerid
                Panel_head.instance = self.PalyerList[1].srvinfo.instance
                if not Panel_head.playerid then
                    Panel_head.playerid = self.PalyerList[1].playerid --竞技场id
                end
                if Image_head:isVisible() then
                    g_player.toWord = true
                    self:addTouchEventListenerWithType(Panel_head, handler(self, self.openInfo))
                end
            elseif i == 2 and self.guildList and self.guildList[1] then
                Text_player_name:setString(string.format("(%s)%s",self.guildList[1].srvinfo.flag,g_name_decode(self.guildList[1].name)))
                Image_guild:show()
                Image_rank:show()
                Panel_fight_total:show()
                g_seekWidgetByName(Panel_fight_total, 'Text_fight_total'):setString(self.guildList[1].power)
                Image_Tran:loadTexture('ui_rank_7.png', 1)
                Panel_Tran.index = i
                self:addTouchEventListenerWithType(Panel_Tran, handler(self, self.openWordRank))
                self.nodes.ListView_rank_0:pushBackCustomItem(Panel_Tran)
            elseif i == 3 and self.fellowerlist and self.fellowerlist[1] then
                Text_player_name:setString(string.format("(%s)%s",self.fellowerlist[1].srvinfo.flag,g_name_decode(self.fellowerlist[1].name)))
                -- g_setPlayerIcon(self,Image_head, self.fellowerlist[1].headid, self.fellowerlist[1].frameid, nil, self.fellowerlist[1].lv)
                Image_guild:hide()
                Image_rank:show()
                Panel_fight_total:show()
                g_seekWidgetByName(Panel_fight_total, 'Text_fight_total'):setString(self.fellowerlist[1].fight)
                Image_Tran:loadTexture('ui_rank_8.png', 1)
                Panel_Tran.index = i
                local nItem = G_ItemAll:icon({configid = self.fellowerlist[1].configid,netData = self.fellowerlist[1]})
                Panel_head:addChild(nItem)
                self:addTouchEventListenerWithType(Panel_head,function()
                    local reader = hero_pb.MSG_HERO_ATTENDANT_INFO_REQ()
                    reader.serverid = self.fellowerlist[1].srvinfo.serverid
                    reader.playerid = self.fellowerlist[1].playerid
                    reader.hero_id = self.fellowerlist[1].heroid
                    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_INFO_REQ, reader)
                end)
                self:addTouchEventListenerWithType(Panel_Tran, function()
                    g_openDlgWithName("UIMyHeroFollowerRank", DlgManager._ui )
                    -- NetWorkManager.sendMsg(msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_REQ)
                end)
                self.nodes.ListView_rank_0:pushBackCustomItem(Panel_Tran)
            end
        end
    end
end

function UIRank:openUI(sender)
    --print(sender.index, sender.ranktype)
    if sender.ranktype == 16 then
        g_openDlgWithName("UIGuildRank", nil, sender.ranktype)
    else
        g_openUIBySouceType(sender.index, sender.ranktype)
    end
end

function UIRank:openWordRank(sender)
    if sender.index == 1 then
        g_openDlgWithName("UIFightRank",nil,{worldrank = self.PalyerList})
    else
        g_openDlgWithName("UIGuildRank", nil,{guildrank = self.guildList})
    end


end

function UIRank:openBox(sender)
    g_openDlgWithName('UIRankReward', nil, sender.ranktype)
end

function UIRank:openInfo(sender)
    if g_player.toWord then
        g_look_other_player({playerid = sender.playerid,serverinstance = sender.instance })
    else
        g_look_other_player({playerid = sender.playerid})
    end
end

return UIRank