local UIMartialArtsRank = class("UIMartialArtsRank",UIBase)

function UIMartialArtsRank:onInit()
    self.csbPath = "res/ccs/UIMartialArtsRank.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
    self.RankNum = {
        "number_1.png",
        "number_2.png",
        "number_3.png"
    }
    self.week = os.date("%w",g_now_time())
    self.isActiveOpen = false
    if tonumber(self.week) == 6 or tonumber(self.week) == 0 then
        self.isActiveOpen = true
    end
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
    self.ListView_rank = g_seekWidgetByName(self._root,"ListView_rank")

    --my
    self.Text_rank_all_my = g_seekWidgetByName(self._root,"Text_rank_all_my")
    self.Image_rank_all_my = g_seekWidgetByName(self._root,"Image_rank_all_my")
    self.Image_rankhead_my = g_seekWidgetByName(self._root,"Image_rankhead_my")
    self.Text_rankpower_my_num = g_seekWidgetByName(self._root,"Text_rankpower_my_num")
    self.Text_rank_my_name = g_seekWidgetByName(self._root,"Text_rank_my_name")
    self.Text_my_guild = g_seekWidgetByName(self._root,"Text_my_guild")
    
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_RANK_REQ)

--    self:drawUI()
end

function UIMartialArtsRank:drawUI()
    if ZoneCache.myRank == 0 then
        self.Text_rank_all_my:setString(g_getStrById(660))
    elseif    ZoneCache.myRank <=3 and ZoneCache.myRank ~= 0 then
        self.Text_rank_all_my:hide()
        self.Image_rank_all_my:show()
        self.Image_rank_all_my:loadTexture(self.RankNum[ZoneCache.myRank],1)
    else
        self.Text_rank_all_my:show()
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(ZoneCache.myRank)
    end
   
    g_setPlayerIcon(self,self.Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
    self.Text_rank_my_name:setString(g_player.name)
    self.Text_rankpower_my_num:setString(g_player.fightpower)
    if GuildCache.myGuildData.id == 0 then
        self.Text_my_guild:setString(g_getStrById(675)..g_getStrById(517))
    else
        self.Text_my_guild:setString(g_getStrById(675)..GuildCache.myGuildData.name)
    end
    self.ListView_rank:removeAllItems()
    if #ZoneCache.ZoneRankList == 0 then
        self.Image_no_list:show()
    end
    -- if not self.isActiveOpen then
    --     -- body
    -- end
    g_createListViewItem(self,self.ListView_rank,1,ZoneCache.ZoneRankList,self.Panel_rank_show,handler(self,self.updateItem),math.min(100,#ZoneCache.ZoneRankList))
    if not self.isActiveOpen  then
        if  ZoneCache.myRank <1000 then
        else
            self.Text_rank_all_my:setString(g_getStrById(1924))
            self.Image_rank_all_my:hide()
        end
    end
end

function UIMartialArtsRank:updateItem(item)
    local data = item.data
    local Text_rank_all = g_seekWidgetByName(item,"Text_rank_all")
    local Image_rank_all = g_seekWidgetByName(item,"Image_rank_all")
    local Image_rankhead = g_seekWidgetByName(item,"Image_rankhead")
    local Text_rank_name = g_seekWidgetByName(item,"Text_rank_name")
    local Text_rankpower_num = g_seekWidgetByName(item,"Text_rankpower_num")
    local Text_guild = g_seekWidgetByName(item,"Text_guild")

    local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
    
    if data.rank <=3 then
        Text_rank_all:hide()
        Image_rank_all:show()
        Image_rank_all:loadTexture(self.RankNum[data.rank],1)
    else
        Text_rank_all:show()
        Image_rank_all:hide()
        Text_rank_all:setString(data.rank)
    end
    g_setPlayerIcon(self,Image_rankhead,data.headid,data.frameid,nil,data.lv)
    Text_rank_name:setString(g_name_decode(data.name))
    Text_rankpower_num:setString(data.power)
    if data.factionid == 0 then
        Text_guild:setString(g_getStrById(675)..g_getStrById(517))
    else
        Text_guild:setString(g_getStrById(675)..g_name_decode(data.factionname))
    end
    Image_rankhead.data = data
    UIBase:addTouchEventListenerWithType(Image_rankhead,handler(self,self.lookPlayer))
    
end

function UIMartialArtsRank:lookPlayer(sender)
    -- local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
    -- reader.playerid = sender.data.actorid  --
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
    if sender.data.playerid == 0 then
        return
    end
    g_look_other_player({playerid = sender.data.playerid ,serverinstance = sender.data.instance,linetype = 9})
end

function UIMartialArtsRank:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_RANK_RESP then
        if reader.returncode == 0 then
            -- if condition then
            --     self.Image_no_list:show()
            -- end
            self:drawUI()
        end
    elseif msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_REQ and reader.returncode == 0 then
        self:close()
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOOK_RESP then
        if reader.returncode == 0 then
            print("+++++++++++++++++++++++++++++++")
            self.hero = {}
            self.hero.linetype = 1
            self.hero.instance = reader.instance
            self.hero.playerid = reader.actor.playerid
            self.hero.actorid = reader.actor.actorid
            self.hero.name = reader.actor.name
            self.hero.factionid = reader.actor.factionid
            self.hero.factionname = reader.actor.factionname
            self.hero.lv = reader.actor.lv
            self.hero.modelid = reader.actor.modelid
            self.hero.headid = reader.actor.headid
            self.hero.frameid = reader.actor.frameid
            self.hero.title = reader.actor.title
            self.hero.power = reader.actor.power
            self.hero.praise = reader.actor.praise
            self.hero.rank = reader.actor.rank
            self.hero.gender =reader.actor.gender
            self.hero.rank = reader.rank
            self.hero.viplv = reader.actor.viplv
            self.hero.hero = {}
            self.hero.toprank = reader.toprank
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

            self.hero.artifact = {}
            if reader.artifact and reader.artifact.configid and reader.artifact.configid ~= 0 and reader.artifact.lv ~= 0 then
                self.hero.artifact.configid  = reader.artifact.configid --配置id
                self.hero.artifact.exp       = reader.artifact.exp      --经验
                self.hero.artifact.lv        = reader.artifact.lv       --等级
                self.hero.artifact.skilllv   = reader.artifact.skilllv  --技能等级
                self.hero.artifact.refinelv  = reader.artifact.refinelv --静炼等级
                self.hero.artifact.sealcount = reader.artifact.sealcount --封印数量
                self.hero.artifact.skinid    = reader.artifact.skinid
            end
            self.hero.hearten = {}
            if reader.hearten and reader.hearten.configid and reader.hearten.configid ~= 0 and reader.hearten.lv ~= 0 then
                self.hero.hearten.configid       = reader.hearten.configid      
                self.hero.hearten.exp            = reader.hearten.exp           
                self.hero.hearten.lv             = reader.hearten.lv            
                self.hero.hearten.skilllv        = reader.hearten.skilllv       
                self.hero.hearten.refinelv       = reader.hearten.refinelv  
                self.hero.hearten.sealcount      = reader.hearten.sealcount 
                self.hero.hearten.achivesprite   = reader.hearten.achivesprite 
            end
            self.hero.dueldisk = {}
            if reader.dueldisk then
                self.hero.dueldisk.lv = reader.dueldisk.lv
                self.hero.dueldisk.breaklv = reader.dueldisk.breaklv
                self.hero.dueldisk.hole = {}
                for i = 1, 4 do
                    local v = reader.dueldisk.hole[i] or 0
                    table.insert(self.hero.dueldisk.hole, v)
                end
            end
             self.hero.hallows = {}
            if reader.hallows then
                for i,v in ipairs(reader.hallows) do
                    local trick = {}
                    trick.configid = v.configid
                    trick.exp = v.exp
                    trick.lv = v.lv
                    trick.advlv = v.advlv
                    trick.starlv = v.starlv
                    trick.strenglv = v.strenglv
                    table.insert(  self.hero.hallows, trick )
                end
            end
            g_openDlgWithName("UIChatAdd",DlgManager._border,{data = self.hero, showpk = true})
        end
    end
end

return UIMartialArtsRank