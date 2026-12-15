local UIArenaHighRank = class("UIArenaHighRank",UIBase)

function UIArenaHighRank:onInit()
    self.csbPath = "res/ccs/UIArenaHighRank.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self._type = self._args._type

    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
    self.Panel_guild_my = g_seekWidgetByName(self._root,"Panel_guild_my")
    self.ListView_rank = g_seekWidgetByName(self._root,"ListView_rank")

    self.Panel_player_my = g_seekWidgetByName(self._root,"Panel_guild_my")
    self.Text_my_name = g_seekWidgetByName(self.Panel_player_my,"Text_rank_my_name")
    self.Text_my_power = g_seekWidgetByName(self.Panel_player_my,"Text_rankpower_my_num")
    self.Text_mysegment_max = g_seekWidgetByName(self.Panel_player_my,"Text_mysegment_max")
    self.Text_mysegment_num = g_seekWidgetByName(self.Panel_player_my,"Text_tryouts")
    self.Image_my_rank_player = g_seekWidgetByName(self.Panel_player_my,"Image_rank_all_my")
    self.Text_my_rank_player = g_seekWidgetByName(self.Panel_player_my,"Text_rank_all_my")
    self.Image_head = g_seekWidgetByName(self.Panel_player_my,"Image_rankhead_my")
    self.Text_level = g_seekWidgetByName(self.Panel_player_my,"Text_level")
    self.Button_my_likeit = g_seekWidgetByName(self.Panel_player_my,"Button_clickit_my")
    g_gray(self.Button_my_likeit)
    self.Text_my_likeit = g_seekWidgetByName(self.Panel_player_my,"Text_clickit_my")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_104.png",self)
    self.data = {}
    if self._type then
        self.data = ZoneChampion.ChampionRankList
        self:drawRankList()
        self:drawMy()
    else
        -- self.data =   ArenaHighCache.ArenaRankList 
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_REQ)
    end
    if #self.data == 0   then
        self.Image_no_list:show()
    end
   
end
function UIArenaHighRank:drawMy()
    if self._type then
        g_setPlayerIcon(self,self.Image_head,g_player.configid,g_player.head_frame,nil,g_player.lv)
        if ZoneChampion.myRank ~= 0  and ZoneChampion.myRank <4 then
            self.Image_my_rank_player:show()
            self.Text_my_rank_player:hide()
            self.Image_my_rank_player:loadTexture("number_".. ZoneChampion.myRank ..".png",1)
        else
            self.Image_my_rank_player:hide()
            self.Text_my_rank_player:show()
            self.Text_my_rank_player:setString(ZoneChampion.myRank)
            if ZoneChampion.myRank == 0 then
                self.Text_my_rank_player:setString(g_getStrById(660))
            end
        end
        self.Text_my_name:setString(g_player.name)
        self.Text_my_power:setString(g_player.fightpower)
        -- self.Text_level:setString(g_player.lv)
        
        self.Text_my_likeit:setString(ZoneChampion.myPraise)
        self.Text_mysegment_num:setString(g_getStrById(1823).. ZoneChampion.myScore)
    else
        g_setPlayerIcon(self,self.Image_head,g_player.configid,g_player.head_frame,nil,g_player.lv)
        if ArenaHighCache.myRank ~= 0  and ArenaHighCache.myRank <4 then
            self.Image_my_rank_player:show()
            self.Text_my_rank_player:hide()
            self.Image_my_rank_player:loadTexture("number_".. ArenaHighCache.myRank ..".png",1)
        else
            self.Image_my_rank_player:hide()
            self.Text_my_rank_player:show()
            self.Text_my_rank_player:setString(ArenaHighCache.myRank)
            if ArenaHighCache.myRank == 0 then
                self.Text_my_rank_player:setString(g_getStrById(660))
            end
        end
        self.Text_my_name:setString(g_player.name)
        self.Text_my_power:setString(g_player.fightpower)
        
        self.Text_my_likeit:setString(ArenaHighCache.myPraise)
        self.Text_mysegment_num:setString(g_getStrById(1823)..ArenaHighCache.myScore)
    end
   

end
function UIArenaHighRank:drawRankList( ... )
    self:stopAllActions()
    self.ListView_rank:removeAllChildren()
    g_createListViewItem(self,self.ListView_rank,1,self.data,self.Panel_rank_show,handler(self,self.updateItem),#self.data)
end

function UIArenaHighRank:updateItem(item)
    local data = item.data
    -- dump(data)
    local Text_my_name = g_seekWidgetByName(item,"Text_rank_name")
    local Text_my_power = g_seekWidgetByName(item,"Text_rankpower_num")
    local Text_segment = g_seekWidgetByName(item,"Text_segment")
    local Text_segment_num = g_seekWidgetByName(item,"Text_tryouts_my")
    local Image_reward_rank = g_seekWidgetByName(item,"Image_rank_all")
    local Text_rank_player = g_seekWidgetByName(item,"Text_rank_all")
    local Image_head = g_seekWidgetByName(item,"Image_rankhead")
    local Button_likeit = g_seekWidgetByName(item,"Button_clickit",handler(self,self.rankPraise))
    local Text_likeit = g_seekWidgetByName(item,"Text_clickit")
    local Image_1 = g_seekWidgetByName(item,"Image_1")
    Button_likeit.data = data
    Button_likeit.index = item.index
    Text_my_name:setString(g_name_decode( data.name))
    Text_my_power:setString(data.power)
    Text_segment_num:setString(g_getStrById(1823)..data.score)
    g_loadRankImage(Image_1,data.rankid,self)
    if data.rankid <4 then
        Image_reward_rank:show()
        Text_rank_player:hide()
        Image_reward_rank:loadTexture("number_".. data.rankid ..".png",1)
    else
        Image_reward_rank:hide()
        Text_rank_player:show()
        Text_rank_player:setString(data.rankid)
    end
    Text_likeit:setString(data.praise)

    if data.isCanPraise == 0 then
        g_gray(Button_likeit)
    end
    UIBase:addTouchEventListenerWithType(Image_head,function(  )
        if data.playerid == g_player.id  then
            return 
        end
        -- g_openDlgWithName("UIChatAdd")
        if self._type  then
            dump(data)
            local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
            reader.playerid = data.actorid  
            NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
        else
            data.linetype = 6
            g_look_other_player(data)
        end
    end)
    g_setPlayerIcon(self,Image_head,data.headid,data.frameid,nil,data.lv)
end

function UIArenaHighRank:rankPraise(sender)
    if self._type then
        if g_tab("TAB_Thumbsup",10004,"Limit") <= ZoneChampion.praisednum  then
            g_showListTips(1611)
            return 
        end
        if sender.data.rankid > g_tab("TAB_Thumbsup",10004,"TopNum") then
            g_openTips(string.format( g_getStrById(1840),g_tab("TAB_Thumbsup",10004,"TopNum") ))
            return 
        end
        g_gray(sender)

        local reader = zone_pb.MSG_ZONE_CHAMP_RANK_PRAISE_REQ()
        reader.rank = sender.index
        self.rankid = sender.index
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_RANK_PRAISE_REQ,reader)
    else
        if g_tab("TAB_Thumbsup",10002,"Limit") <= ArenaHighCache.praisednum  then
            g_showListTips(1611)
            return 
        end
        if sender.data.rankid > g_tab("TAB_Thumbsup",10002,"TopNum") then
            g_openTips(string.format( g_getStrById(1840),g_tab("TAB_Thumbsup",10002,"TopNum") ))
            return 
        end
        g_gray(sender)

        local reader = arena_pb.MSG_ARENA_CHAMP_RANK_PRAISE_REQ()
        reader.rank = sender.index
        self.rankid = sender.index
        NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_PRAISE_REQ,reader)
    end
   
end

function UIArenaHighRank:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_CHAMP_RANK_PRAISE_RESP then
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                -- table.insert( data,award )
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end

            -- g_openDlgWithName("UIReward",DlgManager._tips,data)
            print(self.rankid)
            for i,v in ipairs(ArenaHighCache.ArenaRankList) do
                if i == self.rankid then
                    v.praise = v.praise + 1
                    v.isCanPraise =  0
                end
            end
            if self.rankid <4 then
                ArenaHighCache.ArenaMaininfo[self.rankid].praise = ArenaHighCache.ArenaMaininfo[self.rankid].praise + 1
                ArenaHighCache.ArenaMaininfo[self.rankid].isCanPraise = 0
            end
            ArenaHighCache.praisednum = reader.praisednum
            self:drawRankList()
            if g_manager:find("UIArenaMain") then
                g_manager:find("UIArenaMain"):drawHero()
            end
            
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_RANK_RESP then 
        self.data =   ArenaHighCache.ArenaRankList 
        self.Image_no_list:hide()
        if #self.data == 0   then
            self.Image_no_list:show()
        end
        for i,v in ipairs(self.data) do
            if v.playerid == g_player.id then
                ArenaHighCache.myPraise = v.praise
                ArenaHighCache.myScore = v.score
            end
        end
        self:drawRankList()
        self:drawMy() 
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_RANK_PRAISE_RESP then
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.award) do
                local award = {}
                award.configid = v.configid
                award.count = v.count
                -- table.insert( data,award )
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end

            -- g_openDlgWithName("UIReward",DlgManager._tips,data)
            print(self.rankid)
            for i,v in ipairs(ZoneChampion.ChampionRankList) do
                if i == self.rankid then
                    v.praise = v.praise + 1
                    v.isCanPraise =  0
                end
            end
            if self.rankid <4 then
                ZoneChampion.ChampionMaininfo[self.rankid].praise = ZoneChampion.ChampionMaininfo[self.rankid].praise + 1
                ZoneChampion.ChampionMaininfo[self.rankid].isCanPraise = 0
            end
            ZoneChampion.praisednum = reader.praisednum
            self:drawRankList()
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOOK_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            self.hero = {}
            self.hero.playerid = reader.actor.playerid
            self.hero.actorid = reader.actor.actorid
            self.hero.name = g_name_decode( reader.actor.name)
            self.hero.factionid = reader.actor.factionid
            self.hero.factionname = reader.actor.factionname
            self.hero.lv = reader.actor.lv
            self.hero.headid = reader.actor.headid
            self.hero.frameid = reader.actor.frameid
            self.hero.title = reader.actor.title
            self.hero.power = reader.actor.power
            self.hero.praise = reader.actor.praise
            self.hero.rank = reader.actor.rank
            self.hero.gender =reader.actor.gender
            self.hero.rank = reader.rank
            self.hero.hero = {}
            for i,v in ipairs(reader.hero) do
                if v.id == reader.lineup.relieferid then
                    self.hero.reliefer = HeroCache.copyReaderData(v)
                else
                    table.insert( self.hero.hero, HeroCache.copyReaderData(v) )
                end
            end
            self.hero.item = {}
            for i,v in ipairs(reader.item) do
                local data = {}
                local data = {}
                data.id				= v.id			
                data.configid		= v.configid	
                data.count			= v.count		
                data.heroid			= v.heroid		
                data.prop			= {}
                if v.score then
                    data.score = v.score
                end
                for k,m in ipairs(v.prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.prop,tempData)
                end
                data.skill			= {}
                for k,m in ipairs(v.skill) do
                    table.insert(data.skill,m)
                end
                data.ready_prop		= {}
                for k,m in ipairs(v.ready_prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.ready_prop,tempData)
                end
                data.ready_skill	= {}
                for k,m in ipairs(v.ready_skill) do
                    table.insert(data.ready_skill,m)
                end
                table.insert( self.hero.item, data )
            end
            self.hero.totem = {}
			if reader.totem then
				for i,v in ipairs(reader.totem) do
					local data = {}
					data.configid = v.configid
					data.lv = v.lv
					data.grade = v.grade
					data.heroid = v.heroid
					table.insert( self.hero.totem, data )
				end
			end
            g_openDlgWithName("UIChatAdd",DlgManager._border,{data = self.hero})    
        end    
    end
end

return UIArenaHighRank