local UISupremeRank = class("UISupremeRank",UIBase)
function UISupremeRank:onInit()
	self.csbPath = "res/ccs/UISupremeRank.csb"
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
    
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANKLIST_REQ)

   -- self:drawUI()
end

function UISupremeRank:drawUI()
    -- dump(TopCompetitionCache.rankList)
    if TopCompetitionCache._myrank == 0 then
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(g_getStrById(660))
    elseif TopCompetitionCache._myrank <= 3 and TopCompetitionCache._myrank ~= 0 then
        self.Text_rank_all_my:hide()
        self.Image_rank_all_my:show()
        self.Image_rank_all_my:loadTexture(self.RankNum[TopCompetitionCache._myrank],1)
    else
        self.Text_rank_all_my:show()
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(TopCompetitionCache._myrank)
    end
   
    g_setPlayerIcon(self,self.Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
    self.Text_rank_my_name:setString(g_player.name)
    self.Text_rankpower_my_num:setString(g_player.fightpower)
    if GuildCache.myGuildData.id == 0 then
        self.Text_my_guild:setString(g_getStrById(324))
    else
        self.Text_my_guild:setString(g_getStrById(675)..GuildCache.myGuildData.name)
    end
    self.ListView_rank:removeAllItems()
    if #TopCompetitionCache.rankList == 0 then
        self.Image_no_list:show()
    end
    if not self.isActiveOpen then
        -- body
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_rank, -- 列表
        num = 1, --每行多少列
        datas = TopCompetitionCache.rankList, --所有数据
        item = self.Panel_rank_show, -- 需要多次创建的控件
        updateFunc =  handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #TopCompetitionCache.rankList, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    if not self.isActiveOpen  then
        if  TopCompetitionCache._myrank <1000 then
        else
            self.Text_rank_all_my:setString(g_getStrById(1924))
            self.Image_rank_all_my:hide()
        end
    end
end

function UISupremeRank:updateItem(item)
    -- dump(123)
    local data = item.data
    local Text_rank_all = g_seekWidgetByName(item,"Text_rank_all")
    local Image_rank_all = g_seekWidgetByName(item,"Image_rank_all")
    local Image_rankhead = g_seekWidgetByName(item,"Image_rankhead")
    local Text_rank_name = g_seekWidgetByName(item,"Text_rank_name")
    local Text_rankpower_num = g_seekWidgetByName(item,"Text_rankpower_num")
    local Text_guild = g_seekWidgetByName(item,"Text_guild")
    local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
    
    if item.index <=3 then
        Text_rank_all:hide()
        Image_rank_all:show()
        Image_rank_all:loadTexture(self.RankNum[item.index],1)
    else
        Text_rank_all:show()
        Image_rank_all:hide()
        Text_rank_all:setString(item.index)
    end
    g_setPlayerIcon(self,Image_rankhead,data.headid,data.frameid,nil,data.lv)
    if data.servernick and data.servernick ~= '' then
        Text_rank_name:setString('['..data.servernick..']'..data.name)
    else
        Text_rank_name:setString(data.name)
    end
    Text_rankpower_num:setString(data.power)
    dump(data.factionname)
    if data.factionname == "" then
        Text_guild:setString(g_getStrById(324))
    else
        Text_guild:setString(g_getStrById(675)..data.factionname)
    end
    Image_rankhead.data = data
    UIBase:addTouchEventListenerWithType(Image_rankhead,handler(self,self.lookPlayer))
    
end

function UISupremeRank:lookPlayer(sender)
    -- if 
    -- if sender.data.playerid == 0 then
    if sender.data.playerid == 0 then
        local reader = topcompetition_pb.MSG_TOPCOMPETITION_LOOK_REQ()
        reader.id = sender.data.id
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LOOK_REQ, reader)
    else
        g_look_other_player({playerid = sender.data.playerid,serverinstance = sender.data.instance})
    -- else
        -- g_look_other_player({playerid = sender.data.playerid})
    end
    
    -- local reader = zone_pb.MSG_ZONE_ARENA_LOOK_REQ()
    -- reader.playerid = sender.data.actorid  --
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOOK_REQ,reader)
end

function UISupremeRank:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_RANK_RESP then
        if reader.returncode == 0 then
            -- if condition then
            --     self.Image_no_list:show()
            -- end
            self:drawUI()
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_RANKLIST_RESP and reader.returncode == 0 then
        self:drawUI()
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_LOOK_RESP and reader.returncode == 0 then
        self.hero = {}
            self.hero.playerid = reader.rivallist.actor.playerid
            self.hero.modelid = reader.rivallist.actor.modelid
            self.hero.actorid = reader.rivallist.actor.actorid
            self.hero.name = reader.rivallist.actor.name
            self.hero.factionid = reader.rivallist.actor.factionid
            self.hero.factionname = reader.rivallist.actor.factionname
            print('reader.rivallist.actor.factionname', reader.rivallist.actor.factionname)
            self.hero.lv = reader.rivallist.actor.lv
            self.hero.headid = reader.rivallist.actor.headid
            self.hero.frameid = reader.rivallist.actor.frameid
            self.hero.title = reader.rivallist.actor.title
            self.hero.power = reader.rivallist.actor.power
            self.hero.praise = reader.rivallist.actor.praise
            self.hero.rank = reader.rivallist.currank
            print('reader.rivallist.currank', reader.rivallist.currank)
            self.hero.toprank = reader.rivallist.toprank
            self.hero.gender =reader.rivallist.actor.gender
            self.hero.rank = reader.rivallist.rank
            self.hero.viplv = reader.rivallist.actor.viplv
            self.hero.hero = {}
            if reader.rivallist.reliefer and reader.rivallist.reliefer.configid >0 then
                self.hero.reliefer = HeroCache.copyReaderData(reader.rivallist.reliefer)
            end
            for i,v in ipairs(reader.rivallist.hero) do
                     
                    table.insert( self.hero.hero, HeroCache.copyReaderData(v) )
            end
            
            self.hero.item = {}
            for i,v in ipairs(reader.rivallist.item) do
                table.insert( self.hero.item, ItemCache.newReaderData(v) )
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
            g_openDlgWithName("UIChatAdd",DlgManager._border,{data = self.hero, linedes = g_getStrById(821)})
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOOK_RESP then
        if reader.returncode == 0 then
            printLog(reader.actor.viplv)
            self.hero = {}
            self.hero.playerid = reader.actor.playerid
            self.hero.actorid = reader.actor.actorid
            self.hero.name = reader.actor.name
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
            self.hero.viplv = reader.actor.viplv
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
                table.insert( self.hero.item, ItemCache.newReaderData(v) )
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

return UISupremeRank