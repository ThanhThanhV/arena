local UIArenaInfor = class("UIArenaInfor",UIBase)

function UIArenaInfor:onInit()
    self.csbPath = "res/ccs/UIArenaInfor.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local reader = self._args
    -- printLog()
    
    dump(self._args.rodeo.playerid)
    self.Image_head = g_seekWidgetByName(self._root,"Image_head")
    g_setPlayerIcon(self,self.Image_head,self._args.rodeo.headid,self._args.rodeo.frameid)
    self.Text_player_name = g_seekWidgetByName(self._root,"Text_player_name")
    self.Text_player_name:setString(self._args.rodeo.name)
    self.Text_integral = g_seekWidgetByName(self._root,"Text_integral")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    self.Text_integral_num = g_seekWidgetByName(self._root,"Text_integral_num")
    self.Text_integral_num:setString(self._args.rodeo.score)
    self.Text_power = g_seekWidgetByName(self._root,"Text_power")
    self.Text_power:setString(self._args.rodeo.power)
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challenge))
    self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")

    self.heroData = {}
    for i,v in ipairs(self._args.hero) do
        table.insert( self.heroData, HeroCache.copyReaderData(v))
    end
    self.item = {}
    self.totem = {}
    if self._args.totem then
        for i,v in ipairs(self._args.totem) do
            local data = {}
            data.configid = v.configid
            data.lv = v.lv
            data.grade = v.grade
            data.heroid = v.heroid
            table.insert( self.totem, data )
        end
    end
    for i,v in ipairs(self._args.item) do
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
        table.insert( self.item, data )
    end
    -- dump(self.item)
    local reliefer
    for i,v in ipairs(self.heroData) do
        if self._args.relieferid == v.id then
            reliefer = v
            table.remove(self.heroData, i)
        end
    end
    if reliefer then
        table.insert(self.heroData, reliefer)
    end
    self.tricklist = {}
    if self._args.tricklist then
        for i,v in ipairs(self._args.tricklist) do
            local trick = {}
            trick.profession = v.profession
            trick.pos = v.pos
            trick.lv = v.lv
            trick.skilltype = v.skilltype
            trick.resetcount = v.resetcount
            self.tricklist[trick.profession] = self.tricklist[trick.profession] or {}
            table.insert( self.tricklist[trick.profession], trick )
        end
    end
    self.hallows = {}
    if self._args.hallows then
        for i,v in ipairs(self._args.hallows) do
            local trick = {}
            trick.configid = v.configid
            trick.exp = v.exp
            trick.lv = v.lv
            trick.advlv = v.advlv
            trick.starlv = v.starlv
            table.insert( self.hallows, trick )
        end
    end
    self.exclusives = {}
    if self._args.exclusives then
        for i,v in ipairs(self._args.exclusives) do
            local trick = {}
            trick.id = v.id
            trick.configid = v.configid
            trick.heroid = v.heroid
            trick.level = v.level
            trick.grade = v.grade
            table.insert(self.exclusives, trick)
        end
    end
    for i,v in ipairs(self.heroData) do
        local item = self.Panel_hero:clone()
        local nitem
        if self._args.relieferid == v.id then
            nitem = G_ItemAll:icon({configid = v.configid,netData = v,reliefer = true})
        else
            nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        end
        item:addChild(nitem)
        item.data = v
        UIBase:addTouchEventListenerWithType(item,handler(self,self.openHeroAtt))
        self.ListView_hero:pushBackCustomItem(item)
    end
end

function UIArenaInfor:openHeroAtt(sender)
    g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{
        heroData = sender.data,
        item = self.item,
        totem = self.totem,
        tricklist = self.tricklist, 
        exclusive = self.exclusives, 
        hallows = self.hallows})
end

function UIArenaInfor:challenge()
    if g_tab("TAB_Vip",114,"u_Configure")[1] -g_player.rank_free_atk_num  <1   then
        if ItemCache.getItemCount(1007) < 1 then
            g_showItemNotEnough(1007)
            return 
        end
    end
    local reader = arena_pb.MSG_ARENA_RANK_CHALLENGE_REQ()
    reader.playerid = self._args.rodeo.playerid
    reader.jump = 0
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_CHALLENGE_REQ,reader)
    printLog(self._args.rodeo)

    -- for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = self._args.rodeo.playerid
        data.name = self._args.rodeo.name
        data.power = self._args.rodeo.power
        data.title = self._args.rodeo.title
        data.lv = self._args.rodeo.lv
        data.headid = self._args.rodeo.headid
        data.frameid = self._args.rodeo.frameid
        data.modelid = self._args.rodeo.modelid
        data.praise = self._args.rodeo.praise
        data.score = self._args.rodeo.score
        -- table.insert( ArenaCache.ArenaRank, data )
    -- end
    ArenaCache.other = data

    self:close()
end

return UIArenaInfor